import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String username;
  final String emojiAvatar;
  final DateTime createdAt;
  final bool isOnline;
  final DateTime? lastSeen;
  final String? bio;
  final String bannerColor;

  UserModel({
    required this.uid,
    required this.email,
    required this.username,
    required this.emojiAvatar,
    required this.createdAt,
    this.isOnline = false,
    this.lastSeen,
    this.bio,
    this.bannerColor = '#334155', // slate-700 par défaut
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] ?? '',
      username: data['username'] ?? '',
      emojiAvatar: data['emojiAvatar'] ?? '😊',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      isOnline: data['isOnline'] ?? false,
      lastSeen: data['lastSeen'] != null
          ? (data['lastSeen'] as Timestamp).toDate()
          : null,
      bio: data['bio'],
      bannerColor: data['bannerColor'] ?? '#334155',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'username': username,
      'emojiAvatar': emojiAvatar,
      'createdAt': Timestamp.fromDate(createdAt),
      'isOnline': isOnline,
      'lastSeen': lastSeen != null ? Timestamp.fromDate(lastSeen!) : null,
      'bio': bio,
      'bannerColor': bannerColor,
    };
  }
}
