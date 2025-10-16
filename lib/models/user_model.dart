import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String username;
  final String fullName;
  final String? phoneNumber;
  final String? countryCode;
  final String emojiAvatar;
  final String? photoUrl;
  final DateTime createdAt;
  final bool isOnline;
  final DateTime? lastSeen;
  final String? bio;
  final String bannerColor;
  final String chatBackground;
  final String chatBackgroundPattern;
  final List<String> blockedUsers; // Liste des UIDs des utilisateurs bloqués

  UserModel({
    required this.uid,
    required this.email,
    required this.username,
    required this.fullName,
    this.phoneNumber,
    this.countryCode,
    required this.emojiAvatar,
    this.photoUrl,
    required this.createdAt,
    this.isOnline = false,
    this.lastSeen,
    this.bio,
    this.bannerColor = '#334155', // slate-700 par défaut
    this.chatBackground = 'default', // Fond par défaut
    this.chatBackgroundPattern = 'none', // Pas de motif par défaut
    this.blockedUsers = const [],
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] ?? '',
      username: data['username'] ?? '',
      fullName: data['fullName'] ?? '',
      phoneNumber: data['phoneNumber'],
      countryCode: data['countryCode'],
      emojiAvatar: data['emojiAvatar'] ?? '😊',
      photoUrl: data['photoUrl'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      isOnline: data['isOnline'] ?? false,
      lastSeen: data['lastSeen'] != null
          ? (data['lastSeen'] as Timestamp).toDate()
          : null,
      bio: data['bio'],
      bannerColor: data['bannerColor'] ?? '#334155',
      chatBackground: data['chatBackground'] ?? 'default',
      chatBackgroundPattern: data['chatBackgroundPattern'] ?? 'none',
      blockedUsers: data['blockedUsers'] != null
          ? List<String>.from(data['blockedUsers'])
          : [],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'username': username,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'countryCode': countryCode,
      'emojiAvatar': emojiAvatar,
      'photoUrl': photoUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'isOnline': isOnline,
      'lastSeen': lastSeen != null ? Timestamp.fromDate(lastSeen!) : null,
      'bio': bio,
      'bannerColor': bannerColor,
      'chatBackground': chatBackground,
      'chatBackgroundPattern': chatBackgroundPattern,
      'blockedUsers': blockedUsers,
    };
  }
}
