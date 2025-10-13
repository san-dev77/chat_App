import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Inscription
  Future<UserModel?> signUp({
    required String email,
    required String password,
    required String username,
    required String fullName,
    String? phoneNumber,
    String? countryCode,
    required String emojiAvatar,
    String? photoUrl,
  }) async {
    try {
      UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      UserModel newUser = UserModel(
        uid: userCredential.user!.uid,
        email: email,
        username: username,
        fullName: fullName,
        phoneNumber: phoneNumber,
        countryCode: countryCode,
        emojiAvatar: emojiAvatar,
        photoUrl: photoUrl,
        createdAt: DateTime.now(),
        isOnline: true,
        bio: null,
        bannerColor: '#334155', // Couleur par défaut
        chatBackground: 'default', // Fond par défaut
        chatBackgroundPattern: 'none', // Pas de motif par défaut
      );

      await _firestore
          .collection('users')
          .doc(newUser.uid)
          .set(newUser.toFirestore());

      return newUser;
    } catch (e) {
      print('Erreur inscription: $e');
      rethrow;
    }
  }

  // Connexion
  Future<UserModel?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      await _firestore
          .collection('users')
          .doc(userCredential.user!.uid)
          .update({
        'isOnline': true,
        'lastSeen': FieldValue.serverTimestamp(),
      });

      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(userCredential.user!.uid)
          .get();

      return UserModel.fromFirestore(doc);
    } catch (e) {
      print('Erreur connexion: $e');
      rethrow;
    }
  }

  // Déconnexion
  Future<void> signOut() async {
    try {
      if (currentUser != null) {
        await _firestore.collection('users').doc(currentUser!.uid).update({
          'isOnline': false,
          'lastSeen': FieldValue.serverTimestamp(),
        });
      }
      await _auth.signOut();
    } catch (e) {
      print('Erreur déconnexion: $e');
      rethrow;
    }
  }

  // Récupérer un utilisateur
  Future<UserModel?> getUserData(String uid) async {
    try {
      DocumentSnapshot doc =
          await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Erreur récupération user: $e');
      return null;
    }
  }
}
