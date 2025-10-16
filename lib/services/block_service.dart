import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class BlockService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Bloquer un utilisateur
  Future<void> blockUser(String currentUserId, String userIdToBlock) async {
    try {
      await _firestore.collection('users').doc(currentUserId).update({
        'blockedUsers': FieldValue.arrayUnion([userIdToBlock]),
      });
      print('✅ Utilisateur $userIdToBlock bloqué');
    } catch (e) {
      print('❌ Erreur blocage: $e');
      rethrow;
    }
  }

  /// Débloquer un utilisateur
  Future<void> unblockUser(String currentUserId, String userIdToUnblock) async {
    try {
      await _firestore.collection('users').doc(currentUserId).update({
        'blockedUsers': FieldValue.arrayRemove([userIdToUnblock]),
      });
      print('✅ Utilisateur $userIdToUnblock débloqué');
    } catch (e) {
      print('❌ Erreur déblocage: $e');
      rethrow;
    }
  }

  /// Vérifier si un utilisateur est bloqué
  Future<bool> isUserBlocked(String currentUserId, String otherUserId) async {
    try {
      final doc = await _firestore.collection('users').doc(currentUserId).get();
      if (!doc.exists) return false;

      final user = UserModel.fromFirestore(doc);
      return user.blockedUsers.contains(otherUserId);
    } catch (e) {
      print('❌ Erreur vérification blocage: $e');
      return false;
    }
  }

  /// Vérifier si l'utilisateur actuel a été bloqué par l'autre utilisateur
  Future<bool> isBlockedBy(String currentUserId, String otherUserId) async {
    try {
      final doc = await _firestore.collection('users').doc(otherUserId).get();
      if (!doc.exists) return false;

      final user = UserModel.fromFirestore(doc);
      return user.blockedUsers.contains(currentUserId);
    } catch (e) {
      print('❌ Erreur vérification blocage: $e');
      return false;
    }
  }

  /// Obtenir la liste des utilisateurs bloqués
  Stream<List<UserModel>> getBlockedUsers(String currentUserId) {
    return _firestore
        .collection('users')
        .doc(currentUserId)
        .snapshots()
        .asyncMap((doc) async {
      if (!doc.exists) return [];

      final user = UserModel.fromFirestore(doc);
      if (user.blockedUsers.isEmpty) return [];

      // Récupérer les détails de chaque utilisateur bloqué
      final List<UserModel> blockedUsersList = [];
      for (String blockedUserId in user.blockedUsers) {
        try {
          final blockedUserDoc =
              await _firestore.collection('users').doc(blockedUserId).get();

          if (blockedUserDoc.exists) {
            blockedUsersList.add(UserModel.fromFirestore(blockedUserDoc));
          }
        } catch (e) {
          print('Erreur récupération utilisateur bloqué: $e');
        }
      }

      return blockedUsersList;
    });
  }
}

