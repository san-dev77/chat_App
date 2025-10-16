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

  // Compteurs de non-lus - PRENDRE LE USERID EN PARAMÈTRE
  int getUnreadMessagesCount(String userId) {
    final count = _conversations.fold(
        0, (sum, conv) => sum + (conv.unreadCount[userId] ?? 0));
    print('💬 Messages non lus: $count (userId: $userId, _userId: $_userId)');
    return count;
  }

  int getUnreadGroupsCount(String userId) {
    final count =
        _groups.fold(0, (sum, group) => sum + (group.unreadCount[userId] ?? 0));
    print('👥 Groupes non lus: $count (userId: $userId, _userId: $_userId)');
    return count;
  }

  int getUnreadVoiceCount(String userId) {
    final count = _voiceConversations.fold(
        0, (sum, conv) => sum + (conv.unreadCount[userId] ?? 0));
    print('🎤 Vocaux non lus: $count (userId: $userId, _userId: $_userId)');
    return count;
  }

  /// Initialiser le cache (appeler UNE FOIS au login)
  void init(String userId) {
    if (_userId == userId && _isInitialized) {
      print('⚠️ Cache déjà initialisé pour $userId');
      return;
    }

    print('🚀 INITIALISATION DU CACHE pour $userId');
    _userId = userId;
    _cleanup();

    // 1. Écouter les conversations texte
    _convSub = _firestore
        .collection('conversations')
        .where('participants', arrayContains: userId)
        .snapshots()
        .asyncMap((snapshot) async {
      // Récupérer les utilisateurs bloqués
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final blockedUsers = userDoc.exists
          ? List<String>.from(
              (userDoc.data() as Map<String, dynamic>)['blockedUsers'] ?? [])
          : <String>[];

      return snapshot.docs
          .map((doc) => ConversationModel.fromFirestore(doc))
          .where((conv) {
        // Filtrer les conversations masquées
        if (conv.isHiddenFor(userId)) return false;
        // Filtrer les conversations avec des utilisateurs bloqués
        final otherUserId = conv.getOtherUserId(userId);
        if (blockedUsers.contains(otherUserId)) return false;
        // Garder seulement celles avec lastMessageTime
        return conv.lastMessageTime != null;
      }).toList();
    }).listen((conversations) {
      _conversations = conversations;

      _conversations.sort((a, b) {
        if (a.lastMessageTime == null) return 1;
        if (b.lastMessageTime == null) return -1;
        return b.lastMessageTime!.compareTo(a.lastMessageTime!);
      });

      // Debug: afficher les unreadCount
      for (var conv in _conversations) {
        final unread = conv.unreadCount[userId] ?? 0;
        if (unread > 0) {
          print('💬 Conv texte ${conv.id}: $unread non lus');
        }
      }

      _isInitialized = true;
      notifyListeners();
    });

    // 2. Écouter les conversations vocales
    _voiceSub = _firestore
        .collection('voiceConversations')
        .where('participants', arrayContains: userId)
        .snapshots()
        .asyncMap((snapshot) async {
      print(
          '🔊 CACHE VOCAL: ${snapshot.docs.length} conversations vocales reçues');

      // Récupérer les utilisateurs bloqués
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final blockedUsers = userDoc.exists
          ? List<String>.from(
              (userDoc.data() as Map<String, dynamic>)['blockedUsers'] ?? [])
          : <String>[];

      return snapshot.docs
          .map((doc) => ConversationModel.fromFirestore(doc))
          .where((conv) {
        // Filtrer les conversations masquées
        if (conv.isHiddenFor(userId)) return false;
        // Filtrer les conversations avec des utilisateurs bloqués
        final otherUserId = conv.getOtherUserId(userId);
        if (blockedUsers.contains(otherUserId)) return false;
        return true;
      }).toList();
    }).listen((voiceConversations) {
      _voiceConversations = voiceConversations;

      print('🔊 CACHE VOCAL: ${_voiceConversations.length} après filtrage');

      _voiceConversations.sort((a, b) {
        final aTime = a.lastMessageTime ?? DateTime(1970);
        final bTime = b.lastMessageTime ?? DateTime(1970);
        return bTime.compareTo(aTime);
      });

      // Debug: afficher les unreadCount pour TOUTES les conversations
      for (var conv in _voiceConversations) {
        final unread = conv.unreadCount[userId] ?? 0;
        print(
            '🎤 Conv vocale ${conv.id}: $unread non lus (total map: ${conv.unreadCount})');
      }

      notifyListeners();
    });

    // 3. Écouter les groupes
    _groupSub = _firestore
        .collection('groups')
        .where('members', arrayContains: userId)
        .snapshots()
        .listen((snapshot) {
      _groups = snapshot.docs
          .map((doc) => GroupModel.fromFirestore(doc))
          .where((group) => !group.isHiddenFor(userId))
          .toList();

      _groups.sort((a, b) {
        final aTime = a.lastMessageTime ?? DateTime(1970);
        final bTime = b.lastMessageTime ?? DateTime(1970);
        return bTime.compareTo(aTime);
      });

      // Debug: afficher les unreadCount
      for (var group in _groups) {
        final unread = group.unreadCount[userId] ?? 0;
        if (unread > 0) {
          print('👥 Groupe ${group.id} (${group.name}): $unread non lus');
        }
      }

      notifyListeners();
    });
  }

  /// Nettoyer et réinitialiser le cache (appeler lors de la déconnexion)
  void clearCache() {
    _cleanup();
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
    _userId = null;
  }

  @override
  void dispose() {
    _cleanup();
    super.dispose();
  }
}
