import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../models/group_model.dart';
import '../models/group_message_model.dart';

class GroupService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Créer un nouveau groupe
  Future<String> createGroup({
    required String name,
    required String creatorId,
    required List<String> memberIds,
    String? description,
    String? groupIcon,
  }) async {
    // Ajouter le créateur aux membres s'il n'y est pas
    if (!memberIds.contains(creatorId)) {
      memberIds.add(creatorId);
    }

    // Initialiser les unread counts à 0 pour tous les membres
    final unreadCount = <String, int>{};
    for (var memberId in memberIds) {
      unreadCount[memberId] = 0;
    }

    final group = GroupModel(
      id: '',
      name: name,
      description: description,
      groupIcon: groupIcon,
      creatorId: creatorId,
      members: memberIds,
      admins: [creatorId], // Le créateur est admin par défaut
      lastMessage: '',
      lastMessageTime: null,
      unreadCount: unreadCount,
      createdAt: DateTime.now(),
    );

    final docRef =
        await _firestore.collection('groups').add(group.toFirestore());
    return docRef.id;
  }

  // Envoyer un message dans un groupe
  Future<void> sendGroupMessage({
    required String groupId,
    required String senderId,
    required String text,
    String? replyToId,
    String? replyToText,
    String? replyToSenderId,
  }) async {
    final message = GroupMessageModel(
      id: '',
      groupId: groupId,
      senderId: senderId,
      text: text,
      timestamp: DateTime.now(),
      readBy: {senderId: true}, // L'expéditeur a déjà "lu" son message
      replyToId: replyToId,
      replyToText: replyToText,
      replyToSenderId: replyToSenderId,
    );

    // Ajouter le message et récupérer son ID
    final messageRef =
        await _firestore.collection('groupMessages').add(message.toFirestore());

    // Mettre à jour le groupe
    final groupDoc = await _firestore.collection('groups').doc(groupId).get();
    final group = GroupModel.fromFirestore(groupDoc);

    // Incrémenter les unread counts pour tous sauf l'expéditeur
    final updatedUnreadCount = Map<String, int>.from(group.unreadCount);
    for (var memberId in group.members) {
      if (memberId != senderId) {
        updatedUnreadCount[memberId] = (updatedUnreadCount[memberId] ?? 0) + 1;
      }
    }

    await _firestore.collection('groups').doc(groupId).update({
      'lastMessage': text,
      'lastMessageTime': Timestamp.fromDate(DateTime.now()),
      'lastMessageId': messageRef.id,
      'unreadCount': updatedUnreadCount,
      // Démasquer le groupe pour tous les membres qui l'avaient masqué
      'hiddenBy': [],
    });
  }

  // Marquer les messages comme lus
  Future<void> markMessagesAsRead({
    required String groupId,
    required String userId,
  }) async {
    // Réinitialiser le compteur
    final groupDoc = await _firestore.collection('groups').doc(groupId).get();
    final group = GroupModel.fromFirestore(groupDoc);

    final updatedUnreadCount = Map<String, int>.from(group.unreadCount);
    updatedUnreadCount[userId] = 0;

    await _firestore.collection('groups').doc(groupId).update({
      'unreadCount': updatedUnreadCount,
    });

    // Marquer les messages comme lus
    final messagesSnapshot = await _firestore
        .collection('groupMessages')
        .where('groupId', isEqualTo: groupId)
        .get();

    final batch = _firestore.batch();
    for (var doc in messagesSnapshot.docs) {
      final message = GroupMessageModel.fromFirestore(doc);
      if (!message.isReadBy(userId)) {
        final updatedReadBy = Map<String, bool>.from(message.readBy);
        updatedReadBy[userId] = true;
        batch.update(doc.reference, {'readBy': updatedReadBy});
      }
    }
    await batch.commit();
  }

  // Ajouter un membre au groupe
  Future<void> addMember({
    required String groupId,
    required String userId,
    required String memberId,
  }) async {
    final groupDoc = await _firestore.collection('groups').doc(groupId).get();
    final group = GroupModel.fromFirestore(groupDoc);

    // Vérifier que l'utilisateur est admin
    if (!group.isAdmin(userId)) {
      throw Exception('Seuls les admins peuvent ajouter des membres');
    }

    if (!group.members.contains(memberId)) {
      final updatedMembers = List<String>.from(group.members)..add(memberId);
      final updatedUnreadCount = Map<String, int>.from(group.unreadCount);
      updatedUnreadCount[memberId] = 0;

      await _firestore.collection('groups').doc(groupId).update({
        'members': updatedMembers,
        'unreadCount': updatedUnreadCount,
      });
    }
  }

  // Retirer un membre du groupe
  Future<void> removeMember({
    required String groupId,
    required String userId,
    required String memberId,
  }) async {
    final groupDoc = await _firestore.collection('groups').doc(groupId).get();
    final group = GroupModel.fromFirestore(groupDoc);

    // Vérifier que l'utilisateur est admin
    if (!group.isAdmin(userId)) {
      throw Exception('Seuls les admins peuvent retirer des membres');
    }

    // Ne pas permettre de retirer le créateur
    if (memberId == group.creatorId) {
      throw Exception('Impossible de retirer le créateur du groupe');
    }

    final updatedMembers = List<String>.from(group.members)..remove(memberId);
    final updatedUnreadCount = Map<String, int>.from(group.unreadCount);
    updatedUnreadCount.remove(memberId);

    await _firestore.collection('groups').doc(groupId).update({
      'members': updatedMembers,
      'unreadCount': updatedUnreadCount,
    });
  }

  // Quitter le groupe
  Future<void> leaveGroup({
    required String groupId,
    required String userId,
  }) async {
    final groupDoc = await _firestore.collection('groups').doc(groupId).get();
    final group = GroupModel.fromFirestore(groupDoc);

    // Le créateur ne peut pas quitter
    if (userId == group.creatorId) {
      throw Exception(
          'Le créateur ne peut pas quitter le groupe. Supprimez-le à la place.');
    }

    final updatedMembers = List<String>.from(group.members)..remove(userId);
    final updatedAdmins = List<String>.from(group.admins)..remove(userId);
    final updatedUnreadCount = Map<String, int>.from(group.unreadCount);
    updatedUnreadCount.remove(userId);

    await _firestore.collection('groups').doc(groupId).update({
      'members': updatedMembers,
      'admins': updatedAdmins,
      'unreadCount': updatedUnreadCount,
    });
  }

  // Supprimer le groupe (seulement le créateur)
  Future<void> deleteGroup({
    required String groupId,
    required String userId,
  }) async {
    final groupDoc = await _firestore.collection('groups').doc(groupId).get();
    final group = GroupModel.fromFirestore(groupDoc);

    if (userId != group.creatorId) {
      throw Exception('Seul le créateur peut supprimer le groupe');
    }

    // Supprimer tous les messages du groupe
    final messagesSnapshot = await _firestore
        .collection('groupMessages')
        .where('groupId', isEqualTo: groupId)
        .get();

    final batch = _firestore.batch();
    for (var doc in messagesSnapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();

    // Supprimer le groupe
    await _firestore.collection('groups').doc(groupId).delete();
  }

  // Uploader une image de groupe
  Future<String> uploadGroupIcon({
    required String groupId,
    required File imageFile,
  }) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final storageRef =
          _storage.ref().child('group_icons/$groupId/icon_$timestamp.jpg');

      await storageRef.putFile(imageFile);
      final imageUrl = await storageRef.getDownloadURL();

      return imageUrl;
    } catch (e) {
      print('Erreur upload icône groupe: $e');
      throw e;
    }
  }

  // Mettre à jour les infos du groupe
  Future<void> updateGroupInfo({
    required String groupId,
    required String userId,
    String? name,
    String? description,
    String? groupIcon,
  }) async {
    final groupDoc = await _firestore.collection('groups').doc(groupId).get();
    final group = GroupModel.fromFirestore(groupDoc);

    if (!group.isAdmin(userId)) {
      throw Exception('Seuls les admins peuvent modifier les infos du groupe');
    }

    final updates = <String, dynamic>{};
    if (name != null) updates['name'] = name;
    if (description != null) updates['description'] = description;
    if (groupIcon != null) updates['groupIcon'] = groupIcon;

    await _firestore.collection('groups').doc(groupId).update(updates);
  }

  // Stream des messages du groupe
  Stream<List<GroupMessageModel>> getGroupMessages(String groupId,
      {String? userId}) {
    return _firestore
        .collection('groupMessages')
        .where('groupId', isEqualTo: groupId)
        .snapshots()
        .map((snapshot) {
      var messages = snapshot.docs
          .map((doc) => GroupMessageModel.fromFirestore(doc))
          .toList();

      // Filtrer les messages masqués pour cet utilisateur
      if (userId != null) {
        messages = messages.where((msg) => !msg.isHiddenFor(userId)).toList();
      }

      // Trier du plus récent au plus ancien
      messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      return messages;
    });
  }

  // Vérifier si un message de groupe a des écritures en attente (offline)
  Stream<bool> isGroupMessagePending(String messageId) {
    return _firestore
        .collection('groupMessages')
        .doc(messageId)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) => snapshot.metadata.hasPendingWrites);
  }

  // Stream des groupes d'un utilisateur
  Stream<List<GroupModel>> getUserGroups(String userId) {
    return _firestore
        .collection('groups')
        .where('members', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      final groups =
          snapshot.docs.map((doc) => GroupModel.fromFirestore(doc)).toList();

      // Trier par dernier message
      groups.sort((a, b) {
        final aTime = a.lastMessageTime ?? DateTime(1970);
        final bTime = b.lastMessageTime ?? DateTime(1970);
        return bTime.compareTo(aTime);
      });

      return groups;
    });
  }

  // Supprimer des messages (marquer comme supprimés)
  Future<void> deleteMessages({
    required List<String> messageIds,
    required String userId,
  }) async {
    final batch = _firestore.batch();
    final now = Timestamp.now();

    for (final messageId in messageIds) {
      final messageRef = _firestore.collection('groupMessages').doc(messageId);
      batch.update(messageRef, {
        'deletedBy': userId,
        'deletedAt': now,
      });
    }

    await batch.commit();

    // Mettre à jour le lastMessage du groupe si nécessaire
    for (final messageId in messageIds) {
      final messageDoc =
          await _firestore.collection('groupMessages').doc(messageId).get();
      if (messageDoc.exists) {
        final message = GroupMessageModel.fromFirestore(messageDoc);
        final groupDoc =
            await _firestore.collection('groups').doc(message.groupId).get();

        if (groupDoc.exists) {
          // Vérifier si c'est le dernier message
          final allMessages = await _firestore
              .collection('groupMessages')
              .where('groupId', isEqualTo: message.groupId)
              .get();

          final messages = allMessages.docs
              .map((doc) => GroupMessageModel.fromFirestore(doc))
              .toList();
          messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));

          if (messages.isNotEmpty && messages.first.id == messageId) {
            // C'est le dernier message, mettre à jour le groupe
            await _firestore.collection('groups').doc(message.groupId).update({
              'lastMessage': 'Ce message a été supprimé',
            });
          }
        }
      }
    }
  }

  // Toggle réaction
  Future<void> toggleReaction({
    required String messageId,
    required String userId,
    required String emoji,
  }) async {
    final messageDoc =
        await _firestore.collection('groupMessages').doc(messageId).get();
    final message = GroupMessageModel.fromFirestore(messageDoc);

    final updatedReactions = Map<String, List<String>>.from(message.reactions);
    final userList = List<String>.from(updatedReactions[emoji] ?? []);

    if (userList.contains(userId)) {
      userList.remove(userId);
    } else {
      userList.add(userId);
    }

    if (userList.isEmpty) {
      updatedReactions.remove(emoji);
    } else {
      updatedReactions[emoji] = userList;
    }

    await _firestore
        .collection('groupMessages')
        .doc(messageId)
        .update({'reactions': updatedReactions});
  }
}
