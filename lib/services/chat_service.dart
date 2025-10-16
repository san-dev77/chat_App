import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Créer ou récupérer une conversation
  Future<String> getOrCreateConversation(String user1Id, String user2Id) async {
    // Chercher une conversation existante
    final existingConversations = await _firestore
        .collection('conversations')
        .where('participants', arrayContains: user1Id)
        .get();

    for (var doc in existingConversations.docs) {
      final conv = ConversationModel.fromFirestore(doc);
      if (conv.participants.contains(user2Id)) {
        return doc.id;
      }
    }

    // Créer une nouvelle conversation
    final newConv = ConversationModel(
      id: '',
      participants: [user1Id, user2Id],
      unreadCount: {user1Id: 0, user2Id: 0},
    );

    final docRef =
        await _firestore.collection('conversations').add(newConv.toFirestore());
    return docRef.id;
  }

  // Envoyer un message
  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String text,
    String? replyToId,
    String? replyToText,
    String? replyToSenderId,
  }) async {
    // Vérifier si l'utilisateur est bloqué
    final convDoc =
        await _firestore.collection('conversations').doc(conversationId).get();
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

    final message = MessageModel(
      id: '',
      conversationId: conversationId,
      senderId: senderId,
      text: text,
      timestamp: DateTime.now(),
      isRead: false,
      type: 'text',
      duration: null,
      replyToId: replyToId,
      replyToText: replyToText,
      replyToSenderId: replyToSenderId,
    );

    // Ajouter le message et récupérer son ID
    final messageRef =
        await _firestore.collection('messages').add(message.toFirestore());

    // Mettre à jour la conversation (réutiliser les variables du début)
    final updatedUnreadCount = Map<String, int>.from(conv.unreadCount);
    updatedUnreadCount[otherUserId] =
        (updatedUnreadCount[otherUserId] ?? 0) + 1;

    await _firestore.collection('conversations').doc(conversationId).update({
      'lastMessage': text,
      'lastMessageTime': FieldValue.serverTimestamp(),
      'lastMessageSenderId': senderId,
      'lastMessageId': messageRef.id,
      'unreadCount': updatedUnreadCount,
      // Démasquer la conversation pour le destinataire s'il l'avait masquée
      'hiddenBy': FieldValue.arrayRemove([otherUserId]),
    });
  }

  // Récupérer les messages d'une conversation
  Stream<List<MessageModel>> getMessages(String conversationId,
      {String? userId}) {
    return _firestore
        .collection('messages')
        .where('conversationId', isEqualTo: conversationId)
        .snapshots() // Pas de metadata changes ici pour éviter les rechargements
        .map((snapshot) {
      final messages =
          snapshot.docs.map((doc) => MessageModel.fromFirestore(doc)).toList();

      // Filtrer les messages masqués pour l'utilisateur actuel
      final filteredMessages = userId != null
          ? messages.where((msg) => !msg.isHiddenFor(userId)).toList()
          : messages;

      // Trier côté client par timestamp (du plus récent au plus ancien)
      filteredMessages.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return filteredMessages;
    });
  }

  // Vérifier si un message a des écritures en attente (offline)
  Stream<bool> isMessagePending(String messageId) {
    return _firestore
        .collection('messages')
        .doc(messageId)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) => snapshot.metadata.hasPendingWrites);
  }

  // Récupérer les conversations d'un utilisateur
  Stream<List<ConversationModel>> getUserConversations(String userId) {
    return _firestore
        .collection('conversations')
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      final conversations = snapshot.docs
          .map((doc) => ConversationModel.fromFirestore(doc))
          // Ne garder que les conversations avec au moins un message
          .where((conv) => conv.lastMessageTime != null)
          .toList();
      // Trier côté client par date du dernier message
      conversations.sort((a, b) {
        if (a.lastMessageTime == null) return 1;
        if (b.lastMessageTime == null) return -1;
        return b.lastMessageTime!.compareTo(a.lastMessageTime!);
      });
      return conversations;
    });
  }

  // Marquer les messages comme lus
  Future<void> markAsRead(String conversationId, String userId) async {
    try {
      // Mettre à jour le compteur de non lus dans la conversation
      await _firestore.collection('conversations').doc(conversationId).update({
        'unreadCount.$userId': 0,
      });

      // Marquer tous les messages de cette conversation comme lus
      final messages = await _firestore
          .collection('messages')
          .where('conversationId', isEqualTo: conversationId)
          .get();

      // Filtrer et mettre à jour côté client
      final batch = _firestore.batch();
      for (var doc in messages.docs) {
        final data = doc.data();
        // Marquer comme lu uniquement si c'est un message de l'autre personne et non lu
        if (data['senderId'] != userId && data['isRead'] == false) {
          batch.update(doc.reference, {'isRead': true});
        }
      }

      await batch.commit();
    } catch (e) {
      print('Erreur markAsRead: $e');
    }
  }

  // Supprimer des messages (marquer comme supprimés)
  Future<void> deleteMessages({
    required List<String> messageIds,
    required String userId,
  }) async {
    final batch = _firestore.batch();
    final now = Timestamp.now();

    for (final messageId in messageIds) {
      final messageRef = _firestore.collection('messages').doc(messageId);
      batch.update(messageRef, {
        'deletedBy': userId,
        'deletedAt': now,
      });
    }

    await batch.commit();

    // Mettre à jour le lastMessage de la conversation si nécessaire
    for (final messageId in messageIds) {
      final messageDoc =
          await _firestore.collection('messages').doc(messageId).get();
      if (messageDoc.exists) {
        final message = MessageModel.fromFirestore(messageDoc);
        final convDoc = await _firestore
            .collection('conversations')
            .doc(message.conversationId)
            .get();

        if (convDoc.exists) {
          // Vérifier si c'est le dernier message
          final allMessages = await _firestore
              .collection('messages')
              .where('conversationId', isEqualTo: message.conversationId)
              .get();

          final messages = allMessages.docs
              .map((doc) => MessageModel.fromFirestore(doc))
              .toList();
          messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));

          if (messages.isNotEmpty && messages.first.id == messageId) {
            // C'est le dernier message, mettre à jour la conversation
            await _firestore
                .collection('conversations')
                .doc(message.conversationId)
                .update({
              'lastMessage': 'Ce message a été supprimé',
            });
          }
        }
      }
    }
  }

  // Ajouter ou retirer une réaction
  Future<void> toggleReaction({
    required String messageId,
    required String userId,
    required String emoji,
  }) async {
    try {
      print('Toggle reaction: $emoji sur message $messageId par user $userId');

      final messageDoc =
          await _firestore.collection('messages').doc(messageId).get();

      if (!messageDoc.exists) {
        print('Message n\'existe pas');
        return;
      }

      final data = messageDoc.data() as Map<String, dynamic>;
      Map<String, dynamic> reactions =
          Map<String, dynamic>.from(data['reactions'] ?? {});

      print('Réactions avant: $reactions');

      // Si l'emoji existe déjà
      if (reactions.containsKey(emoji)) {
        List<String> users = List<String>.from(reactions[emoji]);

        if (users.contains(userId)) {
          // Retirer la réaction
          print('Retrait réaction');
          users.remove(userId);
          if (users.isEmpty) {
            reactions.remove(emoji);
          } else {
            reactions[emoji] = users;
          }
        } else {
          // Ajouter la réaction
          print('Ajout réaction à liste existante');
          users.add(userId);
          reactions[emoji] = users;
        }
      } else {
        // Créer la réaction
        print('Création nouvelle réaction');
        reactions[emoji] = [userId];
      }

      print('Réactions après: $reactions');

      await _firestore.collection('messages').doc(messageId).update({
        'reactions': reactions,
      });

      print('Réaction sauvegardée avec succès');
    } catch (e) {
      print('Erreur réaction: $e');
      rethrow;
    }
  }
}
