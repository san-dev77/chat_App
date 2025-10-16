import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String id;
  final String conversationId;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final bool isRead;
  final String type; // 'text' ou 'voice'
  final int? duration; // Durée en secondes pour les vocaux
  final Map<String, List<String>> reactions; // emoji -> [userId1, userId2...]
  final String? replyToId; // ID du message auquel on répond
  final String? replyToText; // Texte du message auquel on répond
  final String? replyToSenderId; // ID de l'expéditeur du message d'origine
  final String? deletedBy; // ID de l'utilisateur qui a supprimé le message
  final DateTime? deletedAt; // Date de suppression
  final String? viewOnceMessageId; // ID du message vue unique associé
  final List<String>
      hiddenBy; // Utilisateurs qui ont masqué ce message (pour eux uniquement)

  MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    required this.timestamp,
    this.isRead = false,
    this.type = 'text',
    this.duration,
    this.reactions = const {},
    this.replyToId,
    this.replyToText,
    this.replyToSenderId,
    this.deletedBy,
    this.deletedAt,
    this.viewOnceMessageId,
    List<String>? hiddenBy,
  }) : hiddenBy = hiddenBy ?? [];

  bool get isDeleted => deletedBy != null;
  bool isHiddenFor(String userId) => hiddenBy.contains(userId);

  factory MessageModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return MessageModel(
      id: doc.id,
      conversationId: data['conversationId'] ?? '',
      senderId: data['senderId'] ?? '',
      text: data['text'] ?? '',
      timestamp: data['timestamp'] != null
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      isRead: data['isRead'] ?? false,
      type: data['type'] ?? 'text',
      duration: data['duration'],
      reactions: data['reactions'] != null
          ? Map<String, List<String>>.from(
              (data['reactions'] as Map).map(
                (key, value) => MapEntry(
                  key.toString(),
                  List<String>.from(value ?? []),
                ),
              ),
            )
          : {},
      replyToId: data['replyToId'],
      replyToText: data['replyToText'],
      replyToSenderId: data['replyToSenderId'],
      deletedBy: data['deletedBy'],
      deletedAt: data['deletedAt'] != null
          ? (data['deletedAt'] as Timestamp).toDate()
          : null,
      viewOnceMessageId: data['viewOnceMessageId'],
      hiddenBy: List<String>.from(data['hiddenBy'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'conversationId': conversationId,
      'senderId': senderId,
      'text': text,
      'timestamp': Timestamp.fromDate(timestamp),
      'isRead': isRead,
      'type': type,
      'duration': duration,
      'reactions': reactions,
      'replyToId': replyToId,
      'replyToText': replyToText,
      'replyToSenderId': replyToSenderId,
      'deletedBy': deletedBy,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt!) : null,
      'viewOnceMessageId': viewOnceMessageId,
      'hiddenBy': hiddenBy,
    };
  }
}
