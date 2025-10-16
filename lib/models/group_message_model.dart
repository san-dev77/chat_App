import 'package:cloud_firestore/cloud_firestore.dart';

class GroupMessageModel {
  final String id;
  final String groupId;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final Map<String, bool> readBy; // userId -> true si lu
  final Map<String, List<String>> reactions; // emoji -> [userId1, userId2...]
  final String? replyToId;
  final String? replyToText;
  final String? replyToSenderId;
  final String? deletedBy;
  final DateTime? deletedAt;
  final List<String> hiddenBy; // Liste des UIDs qui ont masqué ce message

  GroupMessageModel({
    required this.id,
    required this.groupId,
    required this.senderId,
    required this.text,
    required this.timestamp,
    this.readBy = const {},
    this.reactions = const {},
    this.replyToId,
    this.replyToText,
    this.replyToSenderId,
    this.deletedBy,
    this.deletedAt,
    this.hiddenBy = const [],
  });

  bool get isDeleted => deletedBy != null;
  bool isHiddenFor(String userId) => hiddenBy.contains(userId);

  factory GroupMessageModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return GroupMessageModel(
      id: doc.id,
      groupId: data['groupId'] ?? '',
      senderId: data['senderId'] ?? '',
      text: data['text'] ?? '',
      timestamp: data['timestamp'] != null
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      readBy:
          data['readBy'] != null ? Map<String, bool>.from(data['readBy']) : {},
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
      hiddenBy:
          data['hiddenBy'] != null ? List<String>.from(data['hiddenBy']) : [],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'senderId': senderId,
      'text': text,
      'timestamp': Timestamp.fromDate(timestamp),
      'readBy': readBy,
      'reactions': reactions,
      'replyToId': replyToId,
      'replyToText': replyToText,
      'replyToSenderId': replyToSenderId,
      'deletedBy': deletedBy,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt!) : null,
      'hiddenBy': hiddenBy,
    };
  }

  // Vérifier si le message a été lu par un utilisateur
  bool isReadBy(String userId) => readBy[userId] ?? false;

  // Nombre d'utilisateurs qui ont lu
  int get readCount => readBy.values.where((read) => read).length;
}
