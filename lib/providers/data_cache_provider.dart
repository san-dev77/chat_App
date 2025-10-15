import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../models/conversation_model.dart';
import '../models/group_model.dart';

/// Cache centralisé SIMPLE pour les conversations et groupes
/// Écoute Firestore UNE SEULE FOIS
class DataCacheProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Cache
  List<ConversationModel> _conversations = [];
  List<ConversationModel> _voiceConversations = [];
  List<GroupModel> _groups = [];

  // Subscriptions (max 3)
  StreamSubscription? _convSub;
  StreamSubscription? _voiceSub;
  StreamSubscription? _groupSub;

  String? _userId;
  bool _isInitialized = false;

  // Getters
  List<ConversationModel> get conversations => _conversations;
  List<ConversationModel> get voiceConversations => _voiceConversations;
  List<GroupModel> get groups => _groups;
  bool get isInitialized => _isInitialized;

  // Compteurs de non-lus
  int getUnreadMessagesCount() {
    return _conversations.fold(
        0, (sum, conv) => sum + (conv.unreadCount[_userId] ?? 0));
  }

  int getUnreadGroupsCount() {
    return _groups.fold(
        0, (sum, group) => sum + (group.unreadCount[_userId] ?? 0));
  }

  int getUnreadVoiceCount() {
    return _voiceConversations.fold(
        0, (sum, conv) => sum + (conv.unreadCount[_userId] ?? 0));
  }

  /// Initialiser le cache (appeler UNE FOIS au login)
  void init(String userId) {
    if (_userId == userId && _isInitialized) return;

    _userId = userId;
    _cleanup();

    // 1. Écouter les conversations texte
    _convSub = _firestore
        .collection('conversations')
        .where('participants', arrayContains: userId)
        .snapshots()
        .listen((snapshot) {
      _conversations = snapshot.docs
          .map((doc) => ConversationModel.fromFirestore(doc))
          .where((conv) => conv.lastMessageTime != null)
          .toList();

      _conversations.sort((a, b) {
        if (a.lastMessageTime == null) return 1;
        if (b.lastMessageTime == null) return -1;
        return b.lastMessageTime!.compareTo(a.lastMessageTime!);
      });

      _isInitialized = true;
      notifyListeners();
    });

    // 2. Écouter les conversations vocales
    _voiceSub = _firestore
        .collection('voiceConversations')
        .where('participants', arrayContains: userId)
        .snapshots()
        .listen((snapshot) {
      _voiceConversations = snapshot.docs
          .map((doc) => ConversationModel.fromFirestore(doc))
          .toList();

      _voiceConversations.sort((a, b) {
        final aTime = a.lastMessageTime ?? DateTime(1970);
        final bTime = b.lastMessageTime ?? DateTime(1970);
        return bTime.compareTo(aTime);
      });

      notifyListeners();
    });

    // 3. Écouter les groupes
    _groupSub = _firestore
        .collection('groups')
        .where('members', arrayContains: userId)
        .snapshots()
        .listen((snapshot) {
      _groups =
          snapshot.docs.map((doc) => GroupModel.fromFirestore(doc)).toList();

      _groups.sort((a, b) {
        final aTime = a.lastMessageTime ?? DateTime(1970);
        final bTime = b.lastMessageTime ?? DateTime(1970);
        return bTime.compareTo(aTime);
      });

      notifyListeners();
    });
  }

  /// Nettoyer
  void _cleanup() {
    _convSub?.cancel();
    _voiceSub?.cancel();
    _groupSub?.cancel();
    _conversations = [];
    _voiceConversations = [];
    _groups = [];
    _isInitialized = false;
  }

  @override
  void dispose() {
    _cleanup();
    super.dispose();
  }
}

