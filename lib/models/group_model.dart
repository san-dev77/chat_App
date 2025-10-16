import 'package:cloud_firestore/cloud_firestore.dart';

class GroupModel {
  final String id;
  final String name;
  final String? description;
  final String? groupIcon; // URL de l'icône du groupe
  final String creatorId;
  final List<String> members; // Liste des IDs des membres
  final List<String> admins; // Liste des IDs des admins
  final String lastMessage;
  final DateTime? lastMessageTime;
  final String? lastMessageId;
  final Map<String, int> unreadCount; // userId -> nombre de messages non lus
  final DateTime createdAt;
  final List<String> hiddenBy; // Utilisateurs qui ont masqué ce groupe

  GroupModel({
    required this.id,
    required this.name,
    this.description,
    this.groupIcon,
    required this.creatorId,
    required this.members,
    required this.admins,
    this.lastMessage = '',
    this.lastMessageTime,
    this.lastMessageId,
    required this.unreadCount,
    required this.createdAt,
    List<String>? hiddenBy,
  }) : hiddenBy = hiddenBy ?? [];

  factory GroupModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return GroupModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'],
      groupIcon: data['groupIcon'],
      creatorId: data['creatorId'] ?? '',
      members: List<String>.from(data['members'] ?? []),
      admins: List<String>.from(data['admins'] ?? []),
      lastMessage: data['lastMessage'] ?? '',
      lastMessageTime: data['lastMessageTime'] != null
          ? (data['lastMessageTime'] as Timestamp).toDate()
          : null,
      lastMessageId: data['lastMessageId'],
      unreadCount: Map<String, int>.from(data['unreadCount'] ?? {}),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      hiddenBy: List<String>.from(data['hiddenBy'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'groupIcon': groupIcon,
      'creatorId': creatorId,
      'members': members,
      'admins': admins,
      'lastMessage': lastMessage,
      'lastMessageTime':
          lastMessageTime != null ? Timestamp.fromDate(lastMessageTime!) : null,
      'lastMessageId': lastMessageId,
      'unreadCount': unreadCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'hiddenBy': hiddenBy,
    };
  }

  // Vérifier si masqué pour un utilisateur
  bool isHiddenFor(String userId) => hiddenBy.contains(userId);

  // Vérifier si un utilisateur est membre
  bool isMember(String userId) => members.contains(userId);

  // Vérifier si un utilisateur est admin
  bool isAdmin(String userId) => admins.contains(userId);

  // Obtenir le nombre de membres
  int get memberCount => members.length;
}
