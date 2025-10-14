import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/status_model.dart';

class StatusService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Vérifier le nombre d'images postées aujourd'hui (côté client pour éviter index)
  Future<int> getImageStatusCountToday(String userId) async {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);

    final snapshot = await _firestore
        .collection('statuses')
        .where('userId', isEqualTo: userId)
        .get();

    // Filtrer côté client
    final imageStatusesToday = snapshot.docs
        .map((doc) => StatusModel.fromFirestore(doc))
        .where((status) =>
            status.type == 'image' && status.createdAt.isAfter(startOfDay))
        .length;

    return imageStatusesToday;
  }

  // Créer un statut texte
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
      type: 'text',
      createdAt: now,
      expiresAt: now.add(const Duration(hours: 24)),
      viewedBy: [],
      likedBy: [],
    );

    await _firestore.collection('statuses').add(status.toFirestore());
  }

  // Créer un statut image (limité à 3 par jour)
  Future<String?> createImageStatus({
    required String userId,
    required String imageUrl,
    String? caption,
  }) async {
    // Vérifier la limite
    final imageCount = await getImageStatusCountToday(userId);
    if (imageCount >= 3) {
      return 'Vous avez atteint la limite de 3 images par jour';
    }

    final now = DateTime.now();
    final status = StatusModel(
      id: '',
      userId: userId,
      text: caption ?? '',
      backgroundColor: '#000000',
      imageUrl: imageUrl,
      type: 'image',
      createdAt: now,
      expiresAt: now.add(const Duration(hours: 24)),
      viewedBy: [],
      likedBy: [],
    );

    await _firestore.collection('statuses').add(status.toFirestore());
    return null; // Succès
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

  // Supprimer un statut (et son image si existe)
  Future<void> deleteStatus(String statusId) async {
    final doc = await _firestore.collection('statuses').doc(statusId).get();
    if (doc.exists) {
      final status = StatusModel.fromFirestore(doc);

      // Supprimer l'image si c'est un statut image
      if (status.isImageStatus) {
        try {
          final ref = FirebaseStorage.instance.refFromURL(status.imageUrl!);
          await ref.delete();
        } catch (e) {
          print('Image déjà supprimée ou erreur: $e');
        }
      }
    }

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
      final status = StatusModel.fromFirestore(doc);

      // Supprimer l'image si c'est un statut image
      if (status.isImageStatus) {
        try {
          final ref = FirebaseStorage.instance.refFromURL(status.imageUrl!);
          await ref.delete();
        } catch (e) {
          print('Image déjà supprimée: $e');
        }
      }

      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
