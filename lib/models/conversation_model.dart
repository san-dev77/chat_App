import 'package:cloud_firestore/cloud_firestore.dart';

class ConversationModel {
  final String id;
  final List<String> participants;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final String? lastMessageSenderId;
  final String? lastMessageId;
  final Map<String, int> unreadCount;
  final List<String> hiddenBy; // Utilisateurs qui ont masqué cette conversation

  ConversationModel({
    required this.id,
    required this.participants,
    this.lastMessage,
    this.lastMessageTime,
    this.lastMessageSenderId,
    this.lastMessageId,
    Map<String, int>? unreadCount,
    List<String>? hiddenBy,
  })  : unreadCount = unreadCount ?? {},
        hiddenBy = hiddenBy ?? [];

  factory ConversationModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return ConversationModel(
      id: doc.id,
      participants: List<String>.from(data['participants'] ?? []),
      lastMessage: data['lastMessage'],
      lastMessageTime: data['lastMessageTime'] != null
          ? (data['lastMessageTime'] as Timestamp).toDate()
          : null,
      lastMessageSenderId: data['lastMessageSenderId'],
      lastMessageId: data['lastMessageId'],
      unreadCount: Map<String, int>.from(data['unreadCount'] ?? {}),
      hiddenBy: List<String>.from(data['hiddenBy'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'participants': participants,
      'lastMessage': lastMessage,
      'lastMessageTime':
          lastMessageTime != null ? Timestamp.fromDate(lastMessageTime!) : null,
      'lastMessageSenderId': lastMessageSenderId,
      'lastMessageId': lastMessageId,
      'unreadCount': unreadCount,
      'hiddenBy': hiddenBy,
    };
  }

  // Vérifier si masquée pour un utilisateur
  bool isHiddenFor(String userId) => hiddenBy.contains(userId);

  String getOtherUserId(String currentUserId) {
    return participants.firstWhere((id) => id != currentUserId);
  }
}
