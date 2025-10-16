import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/voice_message_model.dart';
import '../models/conversation_model.dart';
import '../models/user_model.dart';
import 'dart:io';

class VoiceConversationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  static const int MAX_VOICE_MESSAGES = 10;
  static const int MAX_DURATION_SECONDS = 60; // 1 minute max

  // Obtenir ou créer une conversation vocale
  Future<String> getOrCreateVoiceConversation({
    required String user1Id,
    required String user2Id,
  }) async {
    // Chercher une conversation existante
    final participants = [user1Id, user2Id]..sort();
    final query = await _firestore
        .collection('voiceConversations')
        .where('participants', isEqualTo: participants)
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      return query.docs.first.id;
    }

    // Créer une nouvelle conversation
    final newConv = ConversationModel(
      id: '',
      participants: participants,
      lastMessage: '',
      lastMessageTime: DateTime.now(),
      unreadCount: {user1Id: 0, user2Id: 0},
    );

    final docRef = await _firestore
        .collection('voiceConversations')
        .add(newConv.toFirestore());
    return docRef.id;
  }

  // Vérifier le nombre de messages vocaux dans la conversation
  Future<int> getVoiceMessageCount(String conversationId) async {
    final snapshot = await _firestore
        .collection('voiceMessages')
        .where('conversationId', isEqualTo: conversationId)
        .get();

    return snapshot.docs.length;
  }

  // Stream du nombre de messages vocaux non supprimés dans la conversation
  Stream<int> getVoiceMessageCountStream(String conversationId,
      {String? userId}) {
    return _firestore
        .collection('voiceMessages')
        .where('conversationId', isEqualTo: conversationId)
        .snapshots()
        .map((snapshot) {
      // Filtrer les messages supprimés et masqués
      final validMessages = snapshot.docs
          .map((doc) => VoiceMessageModel.fromFirestore(doc))
          .where((msg) {
        // Exclure les messages supprimés
        if (msg.isDeleted) return false;
        // Exclure les messages masqués pour cet utilisateur
        if (userId != null && msg.isHiddenFor(userId)) return false;
        return true;
      }).toList();

      return validMessages.length;
    });
  }

  // Envoyer un message vocal
  Future<bool> sendVoiceMessage({
    required String conversationId,
    required String senderId,
    required File audioFile,
    required int duration,
  }) async {
    // Vérifier la durée
    if (duration > MAX_DURATION_SECONDS) {
      throw Exception(
          'La durée maximale est de $MAX_DURATION_SECONDS secondes');
    }

    // Vérifier le nombre de messages
    final count = await getVoiceMessageCount(conversationId);
    if (count >= MAX_VOICE_MESSAGES) {
      return false; // Limite atteinte
    }

    // Vérifier si l'utilisateur est bloqué
    final convDoc = await _firestore
        .collection('voiceConversations')
        .doc(conversationId)
        .get();
    if (!convDoc.exists) throw Exception('Conversation introuvable');

    final conv = ConversationModel.fromFirestore(convDoc);
    final otherUserId = conv.getOtherUserId(senderId);

    // Vérifier si le destinataire a bloqué l'expéditeur
    final otherUserDoc =
        await _firestore.collection('users').doc(otherUserId).get();
    if (otherUserDoc.exists) {
      final otherUser = UserModel.fromFirestore(otherUserDoc);
      if (otherUser.blockedUsers.contains(senderId)) {
        throw Exception(
            'Vous ne pouvez pas envoyer de messages à cet utilisateur');
      }
    }

    try {
      // Upload du fichier audio vers Firebase Storage (AAC compressé)
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final storageRef = _storage
          .ref()
          .child('voice_messages/$conversationId/${senderId}_$timestamp.aac');

      await storageRef.putFile(audioFile);
      final audioUrl = await storageRef.getDownloadURL();

      // Créer le message vocal
      final now = DateTime.now();
      final expiresAt = now.add(const Duration(minutes: 10));

      final voiceMessage = VoiceMessageModel(
        id: '',
        conversationId: conversationId,
        senderId: senderId,
        audioUrl: audioUrl,
        duration: duration,
        timestamp: now,
        isRead: false,
        expiresAt: expiresAt,
      );

      // Ajouter le message à Firestore et récupérer son ID
      final messageRef = await _firestore
          .collection('voiceMessages')
          .add(voiceMessage.toFirestore());

      // Mettre à jour la conversation
      final convDoc = await _firestore
          .collection('voiceConversations')
          .doc(conversationId)
          .get();
      final conv = ConversationModel.fromFirestore(convDoc);

      final otherUserId = conv.getOtherUserId(senderId);
      final updatedUnreadCount = Map<String, int>.from(conv.unreadCount);
      updatedUnreadCount[otherUserId] =
          (updatedUnreadCount[otherUserId] ?? 0) + 1;

      await _firestore
          .collection('voiceConversations')
          .doc(conversationId)
          .update({
        'lastMessage': '🎤 Message vocal ($duration")',
        'lastMessageTime': Timestamp.fromDate(now),
        'lastMessageId': messageRef.id,
        'unreadCount': updatedUnreadCount,
        // Démasquer la conversation pour le destinataire s'il l'avait masquée
        'hiddenBy': FieldValue.arrayRemove([otherUserId]),
      });

      return true;
    } catch (e) {
      print('Erreur lors de l\'envoi du message vocal: $e');
      throw e;
    }
  }

  // Supprimer tous les messages d'une conversation
  Future<void> deleteAllVoiceMessages(String conversationId) async {
    try {
      // Récupérer tous les messages
      final snapshot = await _firestore
          .collection('voiceMessages')
          .where('conversationId', isEqualTo: conversationId)
          .get();

      // Supprimer les fichiers audio du Storage
      for (var doc in snapshot.docs) {
        final message = VoiceMessageModel.fromFirestore(doc);
        try {
          final ref = _storage.refFromURL(message.audioUrl);
          await ref.delete();
        } catch (e) {
          print('Erreur suppression audio: $e');
        }
      }

      // Supprimer les documents Firestore
      final batch = _firestore.batch();
      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      // Réinitialiser la conversation
      await _firestore
          .collection('voiceConversations')
          .doc(conversationId)
          .update({
        'lastMessage': '',
        'lastMessageTime': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      print('Erreur lors de la suppression des messages: $e');
      throw e;
    }
  }

  // Marquer un vocal comme écouté (après 1 seconde de lecture)
  Future<void> markAsListened(String messageId) async {
    try {
      await _firestore.collection('voiceMessages').doc(messageId).update({
        'isListened': true,
      });
      print('✅ Message vocal marqué comme écouté: $messageId');
    } catch (e) {
      print('❌ Erreur marquage écouté: $e');
    }
  }

  // Vérifier si un message vocal a des écritures en attente (offline)
  Stream<bool> isVoiceMessagePending(String messageId) {
    return _firestore
        .collection('voiceMessages')
        .doc(messageId)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) => snapshot.metadata.hasPendingWrites);
  }

  // Supprimer des messages vocaux (marquer comme supprimés ET supprimer l'audio)
  Future<void> deleteMessages({
    required List<String> messageIds,
    required String userId,
  }) async {
    final batch = _firestore.batch();
    final now = Timestamp.now();
    final storagePromises = <Future>[];
    final conversationIds = <String>{};

    for (final messageId in messageIds) {
      // Récupérer le message pour obtenir l'URL audio
      final messageDoc =
          await _firestore.collection('voiceMessages').doc(messageId).get();

      if (messageDoc.exists) {
        final message = VoiceMessageModel.fromFirestore(messageDoc);
        conversationIds.add(message.conversationId);

        // Supprimer le fichier audio du Storage
        if (message.audioUrl.isNotEmpty) {
          storagePromises.add(
            _storage.refFromURL(message.audioUrl).delete().catchError((e) {
              print('❌ Erreur suppression audio: $e');
            }),
          );
        }
      }

      // Marquer le message comme supprimé dans Firestore
      final messageRef = _firestore.collection('voiceMessages').doc(messageId);
      batch.update(messageRef, {
        'deletedBy': userId,
        'deletedAt': now,
      });
    }

    // Attendre la suppression de tous les fichiers audio
    await Future.wait(storagePromises);

    // Exécuter le batch
    await batch.commit();

    // Récupérer le nom de l'utilisateur qui supprime
    String deleterName = 'Utilisateur';
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        deleterName = (userDoc.data() as Map<String, dynamic>)['fullName'] ??
            'Utilisateur';
      }
    } catch (e) {
      print('❌ Erreur récupération nom: $e');
    }

    // Mettre à jour le lastMessage de chaque conversation affectée
    for (final conversationId in conversationIds) {
      final allMessages = await _firestore
          .collection('voiceMessages')
          .where('conversationId', isEqualTo: conversationId)
          .get();

      // Filtrer les messages valides (non supprimés, non expirés)
      final validMessages = allMessages.docs
          .map((doc) => VoiceMessageModel.fromFirestore(doc))
          .where((msg) => !msg.isDeleted && !msg.isExpired)
          .toList();

      validMessages.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      // Mettre à jour le lastMessage de la conversation
      if (validMessages.isEmpty) {
        // Plus aucun message valide → afficher message supprimé
        await _firestore
            .collection('voiceConversations')
            .doc(conversationId)
            .update({
          'lastMessage': 'Message vocal supprimé par $deleterName',
        });
        print(
            '✅ Conversation $conversationId: dernier message supprimé par $deleterName');
      } else {
        // Il reste des messages valides → afficher le dernier
        await _firestore
            .collection('voiceConversations')
            .doc(conversationId)
            .update({
          'lastMessage': '🎤 Message vocal',
        });
      }
    }

    print('✅ ${messageIds.length} messages vocaux supprimés');
  }

  // Marquer comme lu
  Future<void> markAsRead({
    required String conversationId,
    required String userId,
  }) async {
    final convDoc = await _firestore
        .collection('voiceConversations')
        .doc(conversationId)
        .get();
    final conv = ConversationModel.fromFirestore(convDoc);

    final updatedUnreadCount = Map<String, int>.from(conv.unreadCount);
    updatedUnreadCount[userId] = 0;

    await _firestore
        .collection('voiceConversations')
        .doc(conversationId)
        .update({
      'unreadCount': updatedUnreadCount,
    });
  }

  // Stream des messages vocaux
  Stream<List<VoiceMessageModel>> getVoiceMessages(String conversationId,
      {String? userId}) {
    return _firestore
        .collection('voiceMessages')
        .where('conversationId', isEqualTo: conversationId)
        .snapshots()
        .asyncMap((snapshot) async {
      // Filtrer et trier côté client pour éviter un index composite
      final allMessages = snapshot.docs
          .map((doc) => VoiceMessageModel.fromFirestore(doc))
          .toList();

      // Filtrer les messages masqués pour l'utilisateur actuel
      final filteredMessages = userId != null
          ? allMessages.where((msg) => !msg.isHiddenFor(userId)).toList()
          : allMessages;

      // Séparer les messages valides et expirés
      final validMessages = <VoiceMessageModel>[];
      final expiredMessages = <VoiceMessageModel>[];

      for (var msg in filteredMessages) {
        if (msg.isExpired) {
          expiredMessages.add(msg);
        } else {
          validMessages.add(msg);
        }
      }

      // Supprimer immédiatement les messages expirés
      if (expiredMessages.isNotEmpty) {
        _deleteExpiredMessages(expiredMessages);
      }

      // Trier du plus récent au plus ancien
      validMessages.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      return validMessages;
    });
  }

  // Supprimer les messages expirés (Storage + Firestore)
  Future<void> _deleteExpiredMessages(List<VoiceMessageModel> messages) async {
    final conversationIds = <String>{};

    for (var message in messages) {
      conversationIds.add(message.conversationId);

      try {
        // Supprimer le fichier audio du Storage
        final ref = _storage.refFromURL(message.audioUrl);
        await ref.delete();
        print('✅ Fichier audio expiré supprimé: ${message.id}');
      } catch (e) {
        print('❌ Erreur suppression audio: $e');
      }

      try {
        // Supprimer le document Firestore
        await _firestore.collection('voiceMessages').doc(message.id).delete();
        print('✅ Document expiré supprimé: ${message.id}');
      } catch (e) {
        print('❌ Erreur suppression document: $e');
      }
    }

    // Vérifier s'il reste des messages dans chaque conversation affectée
    for (var conversationId in conversationIds) {
      final remainingMessages = await _firestore
          .collection('voiceMessages')
          .where('conversationId', isEqualTo: conversationId)
          .get();

      // Si plus de messages, mettre à jour la conversation
      if (remainingMessages.docs.isEmpty) {
        await _firestore
            .collection('voiceConversations')
            .doc(conversationId)
            .update({
          'lastMessage': '',
        });
        print('✅ Conversation $conversationId vidée (plus de messages)');
      }
    }
  }

  // Stream des conversations vocales
  Stream<List<ConversationModel>> getVoiceConversations(String userId) {
    return _firestore
        .collection('voiceConversations')
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      // Trier côté client pour éviter un index composite
      final conversations = snapshot.docs
          .map((doc) => ConversationModel.fromFirestore(doc))
          .toList();

      conversations.sort((a, b) {
        final aTime = a.lastMessageTime ?? DateTime(1970);
        final bTime = b.lastMessageTime ?? DateTime(1970);
        return bTime.compareTo(aTime);
      });

      return conversations;
    });
  }
}
