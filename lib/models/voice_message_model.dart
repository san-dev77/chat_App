import 'package:cloud_firestore/cloud_firestore.dart';

class VoiceMessageModel {
  final String id;
  final String conversationId;
  final String senderId;
  final String audioUrl;
  final int duration; // Durée en secondes (max 10)
  final DateTime timestamp;
  final bool isRead;
  final bool isListened; // Si le vocal a été écouté (>1s de lecture)
  final DateTime expiresAt; // Expire après 2h
  final String? deletedBy;
  final DateTime? deletedAt;
  final String? viewOnceMessageId; // ID du message vue unique associé
  final String type; // 'voice' ou 'viewOnce'
  final List<String>
      hiddenBy; // Utilisateurs qui ont masqué ce message (pour eux uniquement)

  VoiceMessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.audioUrl,
    required this.duration,
    required this.timestamp,
    this.isRead = false,
    this.isListened = false,
    required this.expiresAt,
    this.deletedBy,
    this.deletedAt,
    this.viewOnceMessageId,
    this.type = 'voice',
    List<String>? hiddenBy,
  }) : hiddenBy = hiddenBy ?? [];

  bool get isDeleted => deletedBy != null;
  bool isHiddenFor(String userId) => hiddenBy.contains(userId);

  factory VoiceMessageModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return VoiceMessageModel(
      id: doc.id,
      conversationId: data['conversationId'] ?? '',
      senderId: data['senderId'] ?? '',
      audioUrl: data['audioUrl'] ?? '',
      duration: data['duration'] ?? 0,
      timestamp: data['timestamp'] != null
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      isRead: data['isRead'] ?? false,
      isListened: data['isListened'] ?? false,
      expiresAt: data['expiresAt'] != null
          ? (data['expiresAt'] as Timestamp).toDate()
          : DateTime.now().add(const Duration(minutes: 10)),
      deletedBy: data['deletedBy'],
      deletedAt: data['deletedAt'] != null
          ? (data['deletedAt'] as Timestamp).toDate()
          : null,
      viewOnceMessageId: data['viewOnceMessageId'],
      type: data['type'] ?? 'voice',
      hiddenBy: List<String>.from(data['hiddenBy'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'conversationId': conversationId,
      'senderId': senderId,
      'audioUrl': audioUrl,
      'duration': duration,
      'timestamp': Timestamp.fromDate(timestamp),
      'isRead': isRead,
      'isListened': isListened,
      'expiresAt': Timestamp.fromDate(expiresAt),
      'deletedBy': deletedBy,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt!) : null,
      'viewOnceMessageId': viewOnceMessageId,
      'type': type,
      'hiddenBy': hiddenBy,
    };
  }

  // Vérifier si le message a expiré
  bool get isExpired => DateTime.now().isAfter(expiresAt);
}
