import 'package:cloud_firestore/cloud_firestore.dart';

class ViewOnceMessageModel {
  final String id;
  final String senderId;
  final String receiverId;
  final String imageUrl;
  final DateTime sentAt;
  final bool viewedByReceiver;
  final DateTime? viewedAt;
  final bool deletedFromStorage;

  ViewOnceMessageModel({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.imageUrl,
    required this.sentAt,
    this.viewedByReceiver = false,
    this.viewedAt,
    this.deletedFromStorage = false,
  });

  // Vérifier si c'est visible pour l'utilisateur actuel
  bool isVisibleFor(String userId) {
    // L'expéditeur ne peut jamais voir l'image après envoi
    if (userId == senderId) return false;

    // Le destinataire peut voir si pas encore vu
    if (userId == receiverId && !viewedByReceiver && !deletedFromStorage) {
      return true;
    }

    return false;
  }

  factory ViewOnceMessageModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ViewOnceMessageModel(
      id: doc.id,
      senderId: data['senderId'] ?? '',
      receiverId: data['receiverId'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      sentAt: (data['sentAt'] as Timestamp).toDate(),
      viewedByReceiver: data['viewedByReceiver'] ?? false,
      viewedAt: data['viewedAt'] != null
          ? (data['viewedAt'] as Timestamp).toDate()
          : null,
      deletedFromStorage: data['deletedFromStorage'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'senderId': senderId,
      'receiverId': receiverId,
      'imageUrl': imageUrl,
      'sentAt': Timestamp.fromDate(sentAt),
      'viewedByReceiver': viewedByReceiver,
      'viewedAt': viewedAt != null ? Timestamp.fromDate(viewedAt!) : null,
      'deletedFromStorage': deletedFromStorage,
    };
  }

  ViewOnceMessageModel copyWith({
    String? id,
    String? senderId,
    String? receiverId,
    String? imageUrl,
    DateTime? sentAt,
    bool? viewedByReceiver,
    DateTime? viewedAt,
    bool? deletedFromStorage,
  }) {
    return ViewOnceMessageModel(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      imageUrl: imageUrl ?? this.imageUrl,
      sentAt: sentAt ?? this.sentAt,
      viewedByReceiver: viewedByReceiver ?? this.viewedByReceiver,
      viewedAt: viewedAt ?? this.viewedAt,
      deletedFromStorage: deletedFromStorage ?? this.deletedFromStorage,
    );
  }
}
