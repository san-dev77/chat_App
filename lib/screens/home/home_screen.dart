import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../models/user_model.dart';
import '../../models/conversation_model.dart';
import '../../models/status_model.dart';
import '../../services/chat_service.dart';
import '../../services/status_service.dart';
import '../../utils/constants.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/status_card.dart';
import '../profile/profile_screen.dart';
import '../users/users_list_screen.dart';
import '../chat/chat_screen.dart';
import '../status/create_status_screen.dart';
import '../status/status_view_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final currentUserId = authProvider.currentUser?.uid;

    if (currentUserId == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = UserModel.fromFirestore(snapshot.data!);

        return _buildHomeContent(context, user, authProvider);
      },
    );
  }

  Widget _buildHomeContent(
      BuildContext context, UserModel user, AuthProvider authProvider) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;

    return Scaffold(
      backgroundColor: ThemeColors.background(isDark),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: isDark ? DarkColors.surface : Colors.white,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 70,
        title: Row(
          children: [
            // Logo simple
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: BrandColors.bluePrimary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                '💬',
                style: TextStyle(fontSize: 24),
              ),
            ),
            const SizedBox(width: 16),
            // Titre simple
            Text(
              'ChatApp',
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: ThemeColors.textPrimary(isDark),
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        actions: [
          // Avatar cliquable
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProfileScreen(),
                  ),
                );
              },
              child: UserAvatar(
                user: user,
                size: 46,
                showOnlineIndicator: false,
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: BrandColors.blueElectric,
          indicatorWeight: 3,
          labelColor: isDark ? Colors.white : BrandColors.bluePrimary,
          unselectedLabelColor: ThemeColors.textSecondary(isDark),
          labelStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
          tabs: const [
            Tab(
              icon: Icon(Icons.chat_bubble_rounded, size: 20),
              text: 'Messages',
            ),
            Tab(
              icon: Icon(Icons.circle_outlined, size: 20),
              text: 'Statuts',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Onglet Messages
          _buildMessagesTab(user, isDark),
          // Onglet Statuts
          _buildStatusTab(user, isDark),
        ],
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (context, child) {
          final isMessagesTab = _tabController.index == 0;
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
                      BoxShadow(
                        color: BrandColors.bluePrimary.withOpacity(0.3),
                        blurRadius: 40,
                        spreadRadius: 5,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        if (isMessagesTab) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const UsersListScreen(),
                            ),
                          );
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const CreateStatusScreen(),
                            ),
                          );
                        }
                      },
                      child: Center(
                        child: Icon(
                          isMessagesTab
                              ? Icons.add_comment_rounded
                              : Icons.add_circle_outline,
                          size: 28,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildMessagesTab(UserModel user, bool isDark) {
    return StreamBuilder<List<ConversationModel>>(
      stream: ChatService().getUserConversations(user.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Erreur de chargement',
              style: GoogleFonts.inter(color: AppColors.slate600),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final conversations = snapshot.data!;

        if (conversations.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: isDark ? DarkColors.surface : AppColors.slate100,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Center(
                      child: Text(
                        '💬',
                        style: TextStyle(fontSize: 60),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Aucune conversation',
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: ThemeColors.textPrimary(isDark),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Commencez à discuter avec vos contacts',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: ThemeColors.textSecondary(isDark),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const UsersListScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.person_add_outlined, size: 20),
                    label: Text(
                      'Trouver des contacts',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BrandColors.bluePrimary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Liste des conversations
        return Column(
          children: [
            // Header stylisé
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [DarkColors.surface, DarkColors.surfaceLight]
                      : [Colors.white, AppColors.slate50],
                ),
                border: Border(
                  bottom: BorderSide(
                    color: isDark ? AppColors.slate700 : AppColors.slate200,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  // Icône animée
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? [BrandColors.blueRoyal, BrandColors.bluePrimary]
                            : [BrandColors.bluePrimary, BrandColors.blueRoyal],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: BrandColors.bluePrimary.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.chat_bubble_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Messages',
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: ThemeColors.textPrimary(isDark),
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${conversations.length} conversation${conversations.length > 1 ? 's' : ''}',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: ThemeColors.textSecondary(isDark),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Badge nombre avec effet
                ],
              ),
            ),
            // Liste des conversations
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(top: 16, bottom: 100),
                physics: const BouncingScrollPhysics(),
                itemCount: conversations.length,
                itemBuilder: (context, index) {
                  final conversation = conversations[index];
                  return _buildConversationTile(
                    context,
                    conversation,
                    user.uid,
                    index,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatusTab(UserModel user, bool isDark) {
    return StreamBuilder<List<StatusModel>>(
      stream: StatusService().getContactsStatuses(user.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 60, color: Colors.red.shade400),
                const SizedBox(height: 16),
                Text(
                  'Erreur de chargement',
                  style: GoogleFonts.poppins(
                    color: ThemeColors.textPrimary(isDark),
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    snapshot.error.toString(),
                    style: GoogleFonts.inter(
                      color: ThemeColors.textSecondary(isDark),
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final allStatuses = snapshot.data!;

        // Grouper les statuts par utilisateur
        final Map<String, List<StatusModel>> statusesByUser = {};
        for (var status in allStatuses) {
          if (!statusesByUser.containsKey(status.userId)) {
            statusesByUser[status.userId] = [];
          }
          statusesByUser[status.userId]!.add(status);
        }

        if (statusesByUser.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: isDark ? DarkColors.surface : AppColors.slate100,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Center(
                      child: Text(
                        '📝',
                        style: TextStyle(fontSize: 60),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Aucun statut',
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: ThemeColors.textPrimary(isDark),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Partagez ce que vous pensez',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: ThemeColors.textSecondary(isDark),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        // Séparer mes statuts des autres
        final myStatuses = statusesByUser[user.uid];
        final othersStatuses = Map.fromEntries(
          statusesByUser.entries.where((e) => e.key != user.uid),
        );

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Mon statut (si disponible)
            if (myStatuses != null)
              StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .snapshots(),
                builder: (context, userSnapshot) {
                  if (!userSnapshot.hasData) {
                    return const SizedBox.shrink();
                  }

                  final statusUser =
                      UserModel.fromFirestore(userSnapshot.data!);

                  return Column(
                    children: [
                      StatusCard(
                        statusUser: statusUser,
                        statuses: myStatuses,
                        isDark: isDark,
                        isCurrentUser: true,
                        currentUserId: user.uid,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => StatusViewScreen(
                                statuses: myStatuses,
                                initialIndex: 0,
                                user: statusUser,
                              ),
                            ),
                          );
                        },
                      ),
                      if (othersStatuses.isNotEmpty) const SizedBox(height: 24),
                    ],
                  );
                },
              ),

            // Section "Statuts récents"
            if (othersStatuses.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 12),
                child: Text(
                  'Statuts récents',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : AppColors.slate600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),

              // Statuts des autres
              ...othersStatuses.entries.map((entry) {
                final userId = entry.key;
                final userStatuses = entry.value;

                return StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(userId)
                      .snapshots(),
                  builder: (context, userSnapshot) {
                    if (!userSnapshot.hasData) {
                      return const SizedBox.shrink();
                    }

                    final statusUser =
                        UserModel.fromFirestore(userSnapshot.data!);

                    return StatusCard(
                      statusUser: statusUser,
                      statuses: userStatuses,
                      isDark: isDark,
                      isCurrentUser: false,
                      currentUserId: user.uid,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => StatusViewScreen(
                              statuses: userStatuses,
                              initialIndex: 0,
                              user: statusUser,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              }).toList(),
            ],
          ],
        );
      },
    );
  }

  Widget _buildConversationTile(
    BuildContext context,
    ConversationModel conversation,
    String currentUserId,
    int index,
  ) {
    final otherUserId = conversation.getOtherUserId(currentUserId);

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(otherUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final otherUser = UserModel.fromFirestore(snapshot.data!);
        final unreadCount = conversation.unreadCount[currentUserId] ?? 0;
        final isUnread = unreadCount > 0;

        final isDark = context.watch<ThemeProvider>().isDarkMode;

        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 300 + (index * 50)),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(0, 20 * (1 - value)),
              child: Opacity(
                opacity: value,
                child: child,
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
            decoration: BoxDecoration(
              gradient: isUnread
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [
                              DarkColors.surface,
                              DarkColors.surfaceLight.withOpacity(0.5)
                            ]
                          : [Colors.white, AppColors.slate50],
                    )
                  : null,
              color: isUnread
                  ? null
                  : (isDark ? DarkColors.surface : Colors.white),
              borderRadius: BorderRadius.circular(20),
              border: isUnread
                  ? Border.all(
                      color: isDark ? AppColors.slate600 : AppColors.slate400,
                      width: 2,
                    )
                  : null,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.3 : 0.08),
                  blurRadius: isUnread ? 16 : 12,
                  spreadRadius: isUnread ? 1 : 0,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                splashColor: BrandColors.blueElectric.withOpacity(0.1),
                highlightColor: BrandColors.blueElectric.withOpacity(0.05),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatScreen(
                        conversationId: conversation.id,
                        otherUser: otherUser,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      // Avatar cliquable avec popup
                      GestureDetector(
                        onTap: () => _showUserQuickView(context, otherUser),
                        child: UserAvatar(
                          user: otherUser,
                          size: 60,
                          showOnlineIndicator: true,
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Infos
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        otherUser.fullName,
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color:
                                              ThemeColors.textPrimary(isDark),
                                          letterSpacing: -0.2,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Text(
                                            '@${otherUser.username}',
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              color: ThemeColors.textSecondary(
                                                  isDark),
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          if (otherUser.isOnline) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF10B981)
                                                    .withOpacity(0.1),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Container(
                                                    width: 6,
                                                    height: 6,
                                                    decoration:
                                                        const BoxDecoration(
                                                      color: Color(0xFF10B981),
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'En ligne',
                                                    style: GoogleFonts.inter(
                                                      fontSize: 11,
                                                      color: const Color(
                                                          0xFF10B981),
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (conversation.lastMessageTime != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: BrandColors.blueRoyal,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      _formatTime(
                                          conversation.lastMessageTime!),
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                if (conversation.lastMessageSenderId ==
                                    currentUserId)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: Icon(
                                      Icons.done_all_rounded,
                                      size: 16,
                                      color: ThemeColors.textSecondary(isDark),
                                    ),
                                  ),
                                Expanded(
                                  child: Text(
                                    conversation.lastMessage ?? 'Aucun message',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      color: isUnread
                                          ? ThemeColors.textPrimary(isDark)
                                          : ThemeColors.textSecondary(isDark),
                                      fontWeight: isUnread
                                          ? FontWeight.w500
                                          : FontWeight.w400,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Badge non lus
                      if (isUnread)
                        Container(
                          margin: const EdgeInsets.only(left: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: BrandColors.blueRoyal,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$unreadCount',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showUserQuickView(BuildContext context, UserModel user) {
    final isDark = context.read<ThemeProvider>().isDarkMode;

    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? DarkColors.surface : Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Avatar grand
              UserAvatar(
                user: user,
                size: 100,
                showOnlineIndicator: true,
              ),
              const SizedBox(height: 20),
              // Nom complet
              Text(
                user.fullName,
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: ThemeColors.textPrimary(isDark),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              // Username
              Text(
                '@${user.username}',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: ThemeColors.textSecondary(isDark),
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              // Statut
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: user.isOnline ? Colors.green : AppColors.slate400,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    user.isOnline ? 'En ligne' : 'Hors ligne',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: user.isOnline
                          ? Colors.green.shade700
                          : AppColors.slate600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              if (user.bio != null && user.bio!.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? DarkColors.surfaceLight : AppColors.slate50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    user.bio!,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: ThemeColors.textSecondary(isDark),
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              // Boutons d'action
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      icon: Icon(Icons.close,
                          color: ThemeColors.textSecondary(isDark)),
                      label: Text(
                        'Fermer',
                        style: GoogleFonts.inter(
                            color: ThemeColors.textPrimary(isDark)),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: ThemeColors.border(isDark)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        Navigator.pop(context);
                        // Obtenir l'ID utilisateur actuel
                        final authProvider =
                            Provider.of<AuthProvider>(context, listen: false);
                        final currentUserId = authProvider.currentUser?.uid;
                        if (currentUserId == null) return;

                        // Créer ou récupérer la conversation
                        final conversationId =
                            await ChatService().getOrCreateConversation(
                          currentUserId,
                          user.uid,
                        );

                        // Ouvrir le chat
                        if (context.mounted) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChatScreen(
                                conversationId: conversationId,
                                otherUser: user,
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.chat_bubble, size: 18),
                      label: Text(
                        'Message',
                        style: GoogleFonts.inter(),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BrandColors.bluePrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (messageDate == today) {
      return DateFormat('HH:mm').format(dateTime);
    } else if (messageDate == today.subtract(const Duration(days: 1))) {
      return 'Hier';
    } else if (now.difference(dateTime).inDays < 7) {
      return DateFormat('E', 'fr_FR').format(dateTime);
    } else {
      return DateFormat('dd/MM').format(dateTime);
    }
  }
}
