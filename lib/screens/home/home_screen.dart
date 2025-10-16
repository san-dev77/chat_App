import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../models/user_model.dart';
import '../../models/conversation_model.dart';
import '../../models/group_model.dart';
import '../../models/status_model.dart';
import '../../services/block_service.dart';
import '../../utils/constants.dart';
import '../../widgets/user_avatar.dart';
import '../profile/profile_screen.dart';
import '../users/users_list_screen.dart';
import '../status/create_status_screen.dart';
import '../group/create_group_screen.dart';
import 'widgets/tabs/messages_tab.dart';
import 'widgets/tabs/groups_tab.dart';
import 'widgets/tabs/voice_tab.dart';
import 'widgets/tabs/status_tab.dart';
import 'widgets/dialogs/block_user_dialog.dart';
import 'widgets/dialogs/delete_conversation_dialog.dart';
import 'widgets/dialogs/delete_group_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Set<String> _selectedItems = {};
  bool _isSelectionMode = false;
  String _selectionType = ''; // 'conversation', 'voice', 'group'

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {}); // Pour mettre à jour les badges
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _toggleItemSelection(String itemId, String type) {
    setState(() {
      if (_selectedItems.contains(itemId)) {
        _selectedItems.remove(itemId);
        if (_selectedItems.isEmpty) {
          _isSelectionMode = false;
          _selectionType = '';
        }
      } else {
        _selectedItems.add(itemId);
        _isSelectionMode = true;
        _selectionType = type;
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _selectedItems.clear();
      _isSelectionMode = false;
      _selectionType = '';
    });
  }

  // Bloquer l'utilisateur sélectionné
  Future<void> _blockSelectedUser(UserModel currentUser) async {
    if (_selectedItems.isEmpty || _selectedItems.length > 1) return;

    final conversationId = _selectedItems.first;
    final isDark = context.read<ThemeProvider>().isDarkMode;

    try {
      final collection = _selectionType == 'conversation'
          ? 'conversations'
          : 'voiceConversations';
      final convDoc = await FirebaseFirestore.instance
          .collection(collection)
          .doc(conversationId)
          .get();

      if (!convDoc.exists) return;

      final conv = ConversationModel.fromFirestore(convDoc);
      final otherUserId = conv.getOtherUserId(currentUser.uid);

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(otherUserId)
          .get();
      if (!userDoc.exists) return;

      final otherUser = UserModel.fromFirestore(userDoc);

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) =>
            BlockUserDialog(userToBlock: otherUser, isDark: isDark),
      );

      if (confirmed == true && mounted) {
        await BlockService().blockUser(currentUser.uid, otherUserId);
        _exitSelectionMode();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  Text('${otherUser.fullName} a été bloqué',
                      style: GoogleFonts.inter()),
                ],
              ),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      print('Erreur blocage: $e');
    }
  }

  void _deleteSelectedItems(UserModel currentUser) {
    if (_selectedItems.isEmpty) return;

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final itemCount = _selectedItems.length;
    final itemIds = _selectedItems.toList();
    final isDark = context.read<ThemeProvider>().isDarkMode;

    if (_selectionType == 'group') {
      _showGroupDeleteDialog(
          currentUser, itemIds, itemCount, isDark, scaffoldMessenger);
    } else {
      _showDeleteChoiceDialog(currentUser, itemIds, _selectionType, itemCount,
          isDark, scaffoldMessenger);
    }
  }

  void _showDeleteChoiceDialog(
    UserModel currentUser,
    List<String> itemIds,
    String selectionType,
    int itemCount,
    bool isDark,
    ScaffoldMessengerState scaffoldMessenger,
  ) {
    showDialog(
      context: context,
      builder: (context) => DeleteConversationDialog(
        selectionType: selectionType,
        itemCount: itemCount,
        isDark: isDark,
        onConfirm: (deleteForEveryone) async {
          if (deleteForEveryone) {
            await _performDeletion(currentUser, itemIds, selectionType,
                scaffoldMessenger, itemCount);
          } else {
            await _performHiding(currentUser.uid, itemIds, selectionType,
                scaffoldMessenger, itemCount);
          }
        },
      ),
    );
  }

  void _showGroupDeleteDialog(
    UserModel currentUser,
    List<String> itemIds,
    int itemCount,
    bool isDark,
    ScaffoldMessengerState scaffoldMessenger,
  ) {
    showDialog(
      context: context,
      builder: (context) => DeleteGroupDialog(
        itemCount: itemCount,
        isDark: isDark,
        onConfirm: () async {
          await _performDeletion(
              currentUser, itemIds, 'group', scaffoldMessenger, itemCount);
        },
      ),
    );
  }

  Future<void> _performHiding(
    String userId,
    List<String> itemIds,
    String selectionType,
    ScaffoldMessengerState scaffoldMessenger,
    int itemCount,
  ) async {
    try {
      final collection = selectionType == 'conversation'
          ? 'conversations'
          : 'voiceConversations';
      final messageCollection =
          selectionType == 'conversation' ? 'messages' : 'voiceMessages';

      for (final id in itemIds) {
        await FirebaseFirestore.instance.collection(collection).doc(id).update({
          'hiddenBy': FieldValue.arrayUnion([userId]),
        });

        final messages = await FirebaseFirestore.instance
            .collection(messageCollection)
            .where('conversationId', isEqualTo: id)
            .get();

        if (messages.docs.isNotEmpty) {
          final batch = FirebaseFirestore.instance.batch();
          for (var msg in messages.docs) {
            batch.update(msg.reference, {
              'hiddenBy': FieldValue.arrayUnion([userId])
            });
          }
          await batch.commit();
        }
      }

      _exitSelectionMode();

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Text(
                  '$itemCount conversation${itemCount > 1 ? 's' : ''} masquée${itemCount > 1 ? 's' : ''}'),
            ],
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Erreur masquage: $e');
    }
  }

  Future<void> _performDeletion(
    UserModel currentUser,
    List<String> itemIds,
    String selectionType,
    ScaffoldMessengerState scaffoldMessenger,
    int itemCount,
  ) async {
    try {
      if (selectionType == 'group') {
        for (final groupId in itemIds) {
          final groupDoc = await FirebaseFirestore.instance
              .collection('groups')
              .doc(groupId)
              .get();
          final group = GroupModel.fromFirestore(groupDoc);

          if (group.creatorId == currentUser.uid) {
            // Supprimer tout
            await FirebaseFirestore.instance
                .collection('groups')
                .doc(groupId)
                .delete();
          } else {
            // Quitter le groupe
            await FirebaseFirestore.instance
                .collection('groups')
                .doc(groupId)
                .update({
              'members': FieldValue.arrayRemove([currentUser.uid]),
            });
          }
        }
      } else {
        final collection = selectionType == 'conversation'
            ? 'conversations'
            : 'voiceConversations';
        final messageCollection =
            selectionType == 'conversation' ? 'messages' : 'voiceMessages';

        for (final id in itemIds) {
          await FirebaseFirestore.instance
              .collection(collection)
              .doc(id)
              .delete();

          final messages = await FirebaseFirestore.instance
              .collection(messageCollection)
              .where('conversationId', isEqualTo: id)
              .get();

          for (var msg in messages.docs) {
            await msg.reference.delete();
          }
        }
      }

      _exitSelectionMode();

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Text(
                  '$itemCount élément${itemCount > 1 ? 's' : ''} supprimé${itemCount > 1 ? 's' : ''}'),
            ],
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Erreur suppression: $e');
    }
  }

  int _getUnreadCount(String type, DataCacheProvider cache, String userId) {
    switch (type) {
      case 'messages':
        return cache.getUnreadMessagesCount(userId);
      case 'groups':
        return cache.getUnreadGroupsCount(userId);
      case 'voice':
        return cache.getUnreadVoiceCount(userId);
      default:
        return 0;
    }
  }

  Stream<int> _getStatusUnreadStream(String userId) {
    return FirebaseFirestore.instance
        .collection('statuses')
        .snapshots()
        .asyncMap((snapshot) async {
      int newStatusCount = 0;

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();
      if (!userDoc.exists) return 0;

      final userData = userDoc.data() as Map<String, dynamic>;
      final visibleUsers = Set<String>.from(userData['contacts'] ?? []);

      final conversations = await FirebaseFirestore.instance
          .collection('conversations')
          .where('participants', arrayContains: userId)
          .get();

      for (var conv in conversations.docs) {
        final data = conv.data();
        final participants = List<String>.from(data['participants'] ?? []);
        visibleUsers.addAll(participants.where((id) => id != userId));
      }

      final voiceConvs = await FirebaseFirestore.instance
          .collection('voiceConversations')
          .where('participants', arrayContains: userId)
          .get();

      for (var conv in voiceConvs.docs) {
        final data = conv.data();
        final participants = List<String>.from(data['participants'] ?? []);
        visibleUsers.addAll(participants.where((id) => id != userId));
      }

      final groups = await FirebaseFirestore.instance
          .collection('groups')
          .where('members', arrayContains: userId)
          .get();

      for (var group in groups.docs) {
        final data = group.data();
        final members = List<String>.from(data['members'] ?? []);
        visibleUsers.addAll(members.where((id) => id != userId));
      }

      for (var doc in snapshot.docs) {
        final status = StatusModel.fromFirestore(doc);
        final isMe = status.userId == userId;
        final isVisible = visibleUsers.contains(status.userId);
        final isViewed = status.hasBeenViewedBy(userId);

        if (!isMe && isVisible && !isViewed) {
          newStatusCount++;
        }
      }

      return newStatusCount;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Initialiser le cache une seule fois
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DataCacheProvider>().init(user.uid);
    });

    return _buildMainContent(user);
  }

  Widget _buildMainContent(UserModel user) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;

    return WillPopScope(
      onWillPop: () async {
        if (_isSelectionMode) {
          _exitSelectionMode();
          return false;
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: ThemeColors.background(isDark),
        appBar: _buildAppBar(user, isDark),
        body: TabBarView(
          controller: _tabController,
          children: [
            MessagesTab(
                user: user,
                selectedItems: _selectedItems,
                onToggleSelection: _toggleItemSelection),
            GroupsTab(
                user: user,
                selectedItems: _selectedItems,
                onToggleSelection: _toggleItemSelection),
            VoiceTab(
                user: user,
                selectedItems: _selectedItems,
                onToggleSelection: _toggleItemSelection),
            StatusTab(user: user),
          ],
        ),
        floatingActionButton: _buildFAB(user, isDark),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(UserModel user, bool isDark) {
    return AppBar(
      elevation: 0,
      backgroundColor: isDark ? DarkColors.surface : Colors.white,
      toolbarHeight: 70,
      leading: _isSelectionMode
          ? IconButton(
              icon: Icon(Icons.close, color: ThemeColors.textPrimary(isDark)),
              onPressed: _exitSelectionMode,
            )
          : null,
      title: _isSelectionMode
          ? Text('${_selectedItems.length}',
              style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: ThemeColors.textPrimary(isDark)))
          : Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: BrandColors.blueElectric.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset('assets/logo.png', fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 16),
                Text('ChatApp',
                    style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: ThemeColors.textPrimary(isDark),
                        letterSpacing: -0.5)),
              ],
            ),
      actions: _isSelectionMode
          ? [
              if (_selectedItems.length == 1 && _selectionType != 'group')
                IconButton(
                  icon: const Icon(Icons.block, color: Colors.orange),
                  onPressed: () => _blockSelectedUser(user),
                  tooltip: 'Bloquer',
                ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () => _deleteSelectedItems(user),
                tooltip: 'Supprimer',
              ),
            ]
          : [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _buildConnectionBadge(isDark),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const ProfileScreen()));
                  },
                  child: UserAvatar(
                      user: user,
                      size: 46,
                      showOnlineIndicator: false,
                      enableTap: false),
                ),
              ),
            ],
      bottom: TabBar(
        controller: _tabController,
        indicatorColor: BrandColors.blueElectric,
        indicatorWeight: 3,
        labelColor: isDark ? Colors.white : BrandColors.bluePrimary,
        unselectedLabelColor: ThemeColors.textSecondary(isDark),
        labelStyle:
            GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
        tabs: [
          _buildTabWithBadge(
              icon: Icons.message,
              text: 'Messages',
              user: user,
              type: 'messages',
              isDark: isDark),
          _buildTabWithBadge(
              icon: Icons.group,
              text: 'Groupes',
              user: user,
              type: 'groups',
              isDark: isDark),
          _buildTabWithBadge(
              icon: Icons.mic_rounded,
              text: 'Vocaux',
              user: user,
              type: 'voice',
              isDark: isDark),
          _buildTabWithBadge(
              icon: Icons.article,
              text: 'Statuts',
              user: user,
              type: 'status',
              isDark: isDark),
        ],
      ),
    );
  }

  Widget _buildTabWithBadge({
    required IconData icon,
    required String text,
    required UserModel user,
    required String type,
    required bool isDark,
  }) {
    return Tab(
      height: 65,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon),
              const SizedBox(height: 4),
              Text(text, style: const TextStyle(fontSize: 12)),
            ],
          ),
          // Badge
          if (type == 'status')
            StreamBuilder<int>(
              stream: _getStatusUnreadStream(user.uid),
              builder: (context, snapshot) {
                final count = snapshot.data ?? 0;
                if (count == 0) return const SizedBox.shrink();

                final tabIndex = 3;
                if (_tabController.index == tabIndex)
                  return const SizedBox.shrink();

                return _buildBadgeIndicator(count);
              },
            )
          else
            AnimatedBuilder(
              animation: _tabController,
              builder: (context, _) {
                final dataCache = context.watch<DataCacheProvider>();
                final count = _getUnreadCount(type, dataCache, user.uid);

                if (count == 0) return const SizedBox.shrink();

                final tabIndex = type == 'messages'
                    ? 0
                    : type == 'groups'
                        ? 1
                        : 2;
                if (_tabController.index == tabIndex)
                  return const SizedBox.shrink();

                return _buildBadgeIndicator(count);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildBadgeIndicator(int count) {
    return Positioned(
      right: -8,
      top: -2,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 300),
        builder: (context, value, child) {
          return Transform.scale(
            scale: value,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: BrandColors.blueElectric,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: BrandColors.blueElectric.withOpacity(0.5),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildConnectionBadge(bool isDark) {
    final isOnline = context.watch<ConnectivityProvider>().isOnline;

    return GestureDetector(
      onTap: () => _showConnectionStatus(isDark),
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: isOnline ? Colors.green : Colors.orange,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: (isOnline ? Colors.green : Colors.orange).withOpacity(0.5),
              blurRadius: 6,
              spreadRadius: 1,
            ),
          ],
        ),
      ),
    );
  }

  void _showConnectionStatus(bool isDark) {
    final isOnline = context.watch<ConnectivityProvider>().isOnline;
    final dataCache = context.watch<DataCacheProvider>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? DarkColors.surface : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('État de la connexion',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(isOnline ? Icons.check_circle : Icons.warning,
                    color: isOnline ? Colors.green : Colors.orange, size: 20),
                const SizedBox(width: 8),
                Text(isOnline ? 'Connecté' : 'Hors ligne',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 12),
            Text('Conversations: ${dataCache.conversations.length} en cache',
                style: GoogleFonts.inter(fontSize: 14)),
            Text('Groupes: ${dataCache.groups.length} en cache',
                style: GoogleFonts.inter(fontSize: 14)),
            Text('Vocaux: ${dataCache.voiceConversations.length} en cache',
                style: GoogleFonts.inter(fontSize: 14)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK', style: GoogleFonts.inter()),
          ),
        ],
      ),
    );
  }

  Widget _buildFAB(UserModel user, bool isDark) {
    return AnimatedBuilder(
      animation: _tabController,
      builder: (context, child) {
        final currentIndex = _tabController.index;

        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.95, end: 1.0),
          duration: const Duration(milliseconds: 1200),
          curve: Curves.easeInOut,
          builder: (context, scale, child) {
            return Transform.scale(
              scale: scale,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: BrandColors.mainGradient,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: BrandColors.blueElectric.withOpacity(0.4),
                      blurRadius: 24,
                      spreadRadius: 2,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      if (currentIndex == 0) {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const UsersListScreen()));
                      } else if (currentIndex == 1) {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    const CreateGroupScreen()));
                      } else if (currentIndex == 2) {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    const UsersListScreen(isVoiceChat: true)));
                      } else {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    const CreateStatusScreen()));
                      }
                    },
                    borderRadius: BorderRadius.circular(18),
                    child: Center(
                      child: Icon(
                        currentIndex == 0
                            ? Icons.edit
                            : currentIndex == 1
                                ? Icons.group_add
                                : currentIndex == 2
                                    ? Icons.mic
                                    : Icons.add,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
