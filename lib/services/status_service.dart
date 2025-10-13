import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/status_model.dart';

class StatusService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Créer un statut
  Future<void> createStatus({
    required String userId,
    required String text,
    required String backgroundColor,
  }) async {
    final now = DateTime.now();
    final status = StatusModel(
      id: '',
      userId: userId,
      text: text,
      backgroundColor: backgroundColor,
      createdAt: now,
      expiresAt: now.add(const Duration(hours: 24)),
      viewedBy: [],
      likedBy: [],
    );

    await _firestore.collection('statuses').add(status.toFirestore());
  }

  // Récupérer les statuts des personnes avec qui on discute
  Stream<List<StatusModel>> getContactsStatuses(String currentUserId) {
    return _firestore
        .collection('statuses')
        .snapshots()
        .asyncMap((snapshot) async {
      // Récupérer les conversations de l'utilisateur
      final conversations = await _firestore
          .collection('conversations')
          .where('participants', arrayContains: currentUserId)
          .get();

      // Extraire les IDs des contacts (seulement ceux qui ont échangé des messages)
      final contactIds = <String>{};
      for (var conv in conversations.docs) {
        final data = conv.data();
        // Ne garder que les conversations avec au moins un message
        if (data['lastMessageTime'] != null) {
          final participants = List<String>.from(data['participants']);
          contactIds.addAll(participants.where((id) => id != currentUserId));
        }
      }

      // Filtrer et trier les statuts côté client
      final statuses = snapshot.docs
          .map((doc) => StatusModel.fromFirestore(doc))
          .where((status) =>
              !status.isExpired &&
              (contactIds.contains(status.userId) ||
                  status.userId == currentUserId))
          .toList();

      // Trier par date de création (plus ancien en premier)
      statuses.sort((a, b) => a.createdAt.compareTo(b.createdAt));

      return statuses;
    });
  }

  // Récupérer les statuts d'un utilisateur
  Stream<List<StatusModel>> getUserStatuses(String userId) {
    return _firestore
        .collection('statuses')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final statuses = snapshot.docs
          .map((doc) => StatusModel.fromFirestore(doc))
          .where((status) => !status.isExpired)
          .toList();

      // Trier par date de création (plus ancien en premier)
      statuses.sort((a, b) => a.createdAt.compareTo(b.createdAt));

      return statuses;
    });
  }

  // Marquer un statut comme vu
  Future<void> markStatusAsViewed(String statusId, String userId) async {
    final statusDoc =
        await _firestore.collection('statuses').doc(statusId).get();
    if (statusDoc.exists) {
      final status = StatusModel.fromFirestore(statusDoc);
      if (!status.hasBeenViewedBy(userId)) {
        await _firestore.collection('statuses').doc(statusId).update({
          'viewedBy': FieldValue.arrayUnion([userId]),
        });
      }
    }
  }

  // Liker/Unliker un statut
  Future<void> toggleLike(String statusId, String userId) async {
    final statusDoc =
        await _firestore.collection('statuses').doc(statusId).get();
    if (statusDoc.exists) {
      final status = StatusModel.fromFirestore(statusDoc);
      if (status.hasBeenLikedBy(userId)) {
        // Retirer le like
        await _firestore.collection('statuses').doc(statusId).update({
          'likedBy': FieldValue.arrayRemove([userId]),
        });
      } else {
        // Ajouter le like
        await _firestore.collection('statuses').doc(statusId).update({
          'likedBy': FieldValue.arrayUnion([userId]),
        });
      }
    }
  }

  // Supprimer un statut
  Future<void> deleteStatus(String statusId) async {
    await _firestore.collection('statuses').doc(statusId).delete();
  }

  // Supprimer les statuts expirés (à appeler périodiquement)
  Future<void> deleteExpiredStatuses() async {
    final expiredStatuses = await _firestore
        .collection('statuses')
        .where('expiresAt', isLessThan: Timestamp.now())
        .get();

    final batch = _firestore.batch();
    for (var doc in expiredStatuses.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
