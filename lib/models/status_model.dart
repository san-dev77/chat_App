import 'package:cloud_firestore/cloud_firestore.dart';

class StatusModel {
  final String id;
  final String userId;
  final String text;
  final String backgroundColor;
  final String? imageUrl; // URL de l'image si c'est un statut image
  final String type; // 'text' ou 'image'
  final DateTime createdAt;
  final DateTime expiresAt;
  final List<String> viewedBy;
  final List<String> likedBy;

  StatusModel({
    required this.id,
    required this.userId,
    required this.text,
    required this.backgroundColor,
    this.imageUrl,
    this.type = 'text',
    required this.createdAt,
    required this.expiresAt,
    this.viewedBy = const [],
    this.likedBy = const [],
  });

  factory StatusModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return StatusModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      text: data['text'] ?? '',
      backgroundColor: data['backgroundColor'] ?? '#334155',
      imageUrl: data['imageUrl'],
      type: data['type'] ?? 'text',
      createdAt: data['createdAt'] != null 
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      expiresAt: data['expiresAt'] != null
          ? (data['expiresAt'] as Timestamp).toDate()
          : DateTime.now().add(const Duration(hours: 24)),
      viewedBy: List<String>.from(data['viewedBy'] ?? []),
      likedBy: List<String>.from(data['likedBy'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'text': text,
      'backgroundColor': backgroundColor,
      'imageUrl': imageUrl,
      'type': type,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'viewedBy': viewedBy,
      'likedBy': likedBy,
    };
  }

  bool get isImageStatus => type == 'image' && imageUrl != null;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  bool hasBeenViewedBy(String userId) {
    return viewedBy.contains(userId);
  }

  bool hasBeenLikedBy(String userId) {
    return likedBy.contains(userId);
  }

  int get viewCount => viewedBy.length;
  int get likeCount => likedBy.length;
}
