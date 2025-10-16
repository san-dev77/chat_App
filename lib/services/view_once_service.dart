import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/view_once_message_model.dart';
import '../models/user_model.dart';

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
    // Vérifier si le destinataire a bloqué l'expéditeur
    final receiverDoc =
        await _firestore.collection('users').doc(receiverId).get();
    if (receiverDoc.exists) {
      final receiverUser = UserModel.fromFirestore(receiverDoc);
      if (receiverUser.blockedUsers.contains(senderId)) {
        throw Exception(
            'Vous ne pouvez pas envoyer de messages à cet utilisateur');
      }
    }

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

      // 4. Mettre à jour la conversation avec lastMessageId pour les badges
      await _firestore.collection(collection).doc(conversationId).update({
        'lastMessage': '🔒 Photo en vue unique',
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastMessageId': messageRef.id,
        'unreadCount.$receiverId': FieldValue.increment(1),
        // Démasquer la conversation pour le destinataire s'il l'avait masquée
        'hiddenBy': FieldValue.arrayRemove([receiverId]),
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
      print('🔥 Début suppression vue unique: $viewOnceMessageId');

      final collection =
          isVoiceConversation ? 'voiceConversations' : 'conversations';

      final docRef = _firestore
          .collection(collection)
          .doc(conversationId)
          .collection('viewOnceMessages')
          .doc(viewOnceMessageId);

      final doc = await docRef.get();
      if (!doc.exists) {
        print('⚠️ Document viewOnce n\'existe pas');
        return;
      }

      final data = doc.data() as Map<String, dynamic>;
      final storagePath = data['storagePath'] as String?;

      print('📄 Document trouvé, storagePath: $storagePath');

      // 1. Supprimer de Storage EN PREMIER (important !)
      if (storagePath != null) {
        try {
          await _storage.ref(storagePath).delete();
          print('✅ Fichier Storage supprimé: $storagePath');
        } catch (e) {
          print('❌ Erreur suppression Storage: $e');
        }
      }

      // 2. Marquer comme vu et supprimé du Storage
      await docRef.update({
        'viewedByReceiver': true,
        'viewedAt': FieldValue.serverTimestamp(),
        'deletedFromStorage': true,
      });
      print('✅ Marqué comme consulté');

      // 3. NE PAS supprimer le document - on le garde pour afficher "Consulté"
      print('📌 Document conservé pour afficher le statut "Consulté"');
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
