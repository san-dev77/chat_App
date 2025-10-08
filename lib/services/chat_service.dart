import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';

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
    String type = 'text',
    int? duration,
  }) async {
    final message = MessageModel(
      id: '',
      conversationId: conversationId,
      senderId: senderId,
      text: text,
      timestamp: DateTime.now(),
      isRead: false,
      type: type,
      duration: duration,
    );

    // Ajouter le message
    await _firestore.collection('messages').add(message.toFirestore());

    // Mettre à jour la conversation
    final convDoc =
        await _firestore.collection('conversations').doc(conversationId).get();
    final conv = ConversationModel.fromFirestore(convDoc);

    final otherUserId = conv.getOtherUserId(senderId);
    final updatedUnreadCount = Map<String, int>.from(conv.unreadCount);
    updatedUnreadCount[otherUserId] =
        (updatedUnreadCount[otherUserId] ?? 0) + 1;

    await _firestore.collection('conversations').doc(conversationId).update({
      'lastMessage': text,
      'lastMessageTime': FieldValue.serverTimestamp(),
      'lastMessageSenderId': senderId,
      'unreadCount': updatedUnreadCount,
    });
  }

  // Récupérer les messages d'une conversation
  Stream<List<MessageModel>> getMessages(String conversationId) {
    return _firestore
        .collection('messages')
        .where('conversationId', isEqualTo: conversationId)
        .snapshots()
        .map((snapshot) {
      final messages =
          snapshot.docs.map((doc) => MessageModel.fromFirestore(doc)).toList();
      // Trier côté client par timestamp (du plus récent au plus ancien)
      messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return messages;
    });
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
      // Requête ultra-simple avec un seul where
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
}
