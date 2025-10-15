import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/view_once_message_model.dart';

class ViewOnceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Envoyer une image en vue unique
  Future<String> sendViewOnceImage({
    required String conversationId,
    required String senderId,
    required String receiverId,
    required File imageFile,
    required bool isVoiceConversation,
  }) async {
    try {
      // 1. Upload de l'image sur Storage
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'view_once_${timestamp}_${senderId}.jpg';
      final storagePath = 'view_once_images/$conversationId/$fileName';

      final uploadTask = _storage.ref(storagePath).putFile(imageFile);
      final snapshot = await uploadTask;
      final imageUrl = await snapshot.ref.getDownloadURL();

      // 2. Créer le document dans Firestore
      final collection =
          isVoiceConversation ? 'voiceConversations' : 'conversations';

      final viewOnceRef = await _firestore
          .collection(collection)
          .doc(conversationId)
          .collection('viewOnceMessages')
          .add({
        'senderId': senderId,
        'receiverId': receiverId,
        'imageUrl': imageUrl,
        'storagePath': storagePath,
        'sentAt': FieldValue.serverTimestamp(),
        'viewedByReceiver': false,
        'viewedAt': null,
        'deletedFromStorage': false,
      });

      // 3. Créer un message normal avec référence dans la collection appropriée
      final messageCollection =
          isVoiceConversation ? 'voiceMessages' : 'messages';
      final messageRef = await _firestore.collection(messageCollection).add({
        'conversationId': conversationId,
        'senderId': senderId,
        'text': '', // Texte vide pour les messages vue unique
        'type': 'viewOnce',
        'viewOnceMessageId': viewOnceRef.id,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
        'isDeleted': false,
        'isListened': false, // Pour les vocaux
        'reactions': {},
        'expiresAt': isVoiceConversation
            ? Timestamp.fromDate(
                DateTime.now().add(const Duration(minutes: 10)))
            : null,
      });

      print(
          '✅ Message vue unique créé: ${messageRef.id}, viewOnceId: ${viewOnceRef.id}');

      // 4. Mettre à jour la conversation
      await _firestore.collection(collection).doc(conversationId).update({
        'lastMessage': '🔒 Photo en vue unique',
        'lastMessageTime': FieldValue.serverTimestamp(),
        'unreadCount.$receiverId': FieldValue.increment(1),
      });

      return viewOnceRef.id;
    } catch (e) {
      print('Erreur envoi vue unique: $e');
      rethrow;
    }
  }

  /// Marquer comme vu et supprimer
  Future<void> markAsViewedAndDelete({
    required String conversationId,
    required String viewOnceMessageId,
    required bool isVoiceConversation,
  }) async {
    try {
      final collection =
          isVoiceConversation ? 'voiceConversations' : 'conversations';

      final docRef = _firestore
          .collection(collection)
          .doc(conversationId)
          .collection('viewOnceMessages')
          .doc(viewOnceMessageId);

      final doc = await docRef.get();
      if (!doc.exists) return;

      final data = doc.data() as Map<String, dynamic>;
      final storagePath = data['storagePath'] as String?;

      // 1. Marquer comme vu
      await docRef.update({
        'viewedByReceiver': true,
        'viewedAt': FieldValue.serverTimestamp(),
        'deletedFromStorage': true,
      });

      // 2. Supprimer de Storage
      if (storagePath != null) {
        try {
          await _storage.ref(storagePath).delete();
        } catch (e) {
          print('Erreur suppression Storage: $e');
        }
      }

      // 3. Supprimer le document après un délai (optionnel)
      Future.delayed(const Duration(seconds: 2), () async {
        try {
          await docRef.delete();
        } catch (e) {
          print('Erreur suppression document: $e');
        }
      });
    } catch (e) {
      print('Erreur markAsViewedAndDelete: $e');
      rethrow;
    }
  }

  /// Stream pour écouter les messages vue unique d'une conversation
  Stream<List<ViewOnceMessageModel>> getViewOnceMessages({
    required String conversationId,
    required bool isVoiceConversation,
  }) {
    final collection =
        isVoiceConversation ? 'voiceConversations' : 'conversations';

    return _firestore
        .collection(collection)
        .doc(conversationId)
        .collection('viewOnceMessages')
        .orderBy('sentAt', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ViewOnceMessageModel.fromFirestore(doc))
            .toList());
  }

  /// Récupérer un message vue unique spécifique
  Future<ViewOnceMessageModel?> getViewOnceMessage({
    required String conversationId,
    required String viewOnceMessageId,
    required bool isVoiceConversation,
  }) async {
    try {
      final collection =
          isVoiceConversation ? 'voiceConversations' : 'conversations';

      final doc = await _firestore
          .collection(collection)
          .doc(conversationId)
          .collection('viewOnceMessages')
          .doc(viewOnceMessageId)
          .get();

      if (!doc.exists) return null;

      return ViewOnceMessageModel.fromFirestore(doc);
    } catch (e) {
      print('Erreur getViewOnceMessage: $e');
      return null;
    }
  }
}
