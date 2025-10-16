import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../models/user_model.dart';
import '../../utils/constants.dart';
import '../auth/signin_screen.dart';
import '../settings/settings_screen.dart';
import 'widgets/profile_header.dart';
import 'widgets/editable_info_card.dart';
import '../../services/block_service.dart';
import 'package:intl/intl.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _blockService = BlockService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final user = UserModel.fromFirestore(snapshot.data!);
        final isDark = context.watch<ThemeProvider>().isDarkMode;

        return Scaffold(
          backgroundColor: ThemeColors.background(isDark),
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverAppBar(
                  expandedHeight: 280,
                  pinned: true,
                  backgroundColor: isDark ? DarkColors.surface : Colors.white,
                  leading: IconButton(
                    icon: Icon(Icons.arrow_back,
                        color: innerBoxIsScrolled
                            ? ThemeColors.textPrimary(isDark)
                            : Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  title: innerBoxIsScrolled
                      ? Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.asset('assets/logo.png',
                                    fit: BoxFit.cover),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Profil',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: ThemeColors.textPrimary(isDark),
                              ),
                            ),
                          ],
                        )
                      : null,
                  flexibleSpace: FlexibleSpaceBar(
                    background: ProfileHeader(user: user),
                  ),
                ),
                SliverPersistentHeader(
                  delegate: _SliverAppBarDelegate(
                    TabBar(
                      controller: _tabController,
                      indicatorColor: BrandColors.blueElectric,
                      indicatorWeight: 3,
                      labelColor:
                          isDark ? Colors.white : BrandColors.bluePrimary,
                      unselectedLabelColor: ThemeColors.textSecondary(isDark),
                      labelStyle: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      tabs: const [
                        Tab(icon: Icon(Icons.person), text: 'Infos'),
                        Tab(icon: Icon(Icons.tune), text: 'Config'),
                        Tab(icon: Icon(Icons.block), text: 'Bloqués'),
                      ],
                    ),
                  ),
                  pinned: true,
                ),
              ];
            },
            body: TabBarView(
              controller: _tabController,
              children: [
                _buildInfoTab(user, isDark),
                _buildConfigTab(user, isDark, authProvider),
                _buildBlockedTab(user.uid, isDark),
              ],
            ),
          ),
        );
      },
    );
  }

  // Onglet Infos
  Widget _buildInfoTab(UserModel user, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Nom et Username
          Text(
            user.fullName,
            style: GoogleFonts.poppins(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : AppColors.slate900,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            '@${user.username}',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white70 : AppColors.slate600,
            ),
          ),
          const SizedBox(height: 16),

          // Statut
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: user.isOnline
                  ? (isDark
                      ? Colors.green.shade900.withOpacity(0.3)
                      : Colors.green.shade50)
                  : (isDark
                      ? Colors.white.withOpacity(0.05)
                      : AppColors.slate100),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: user.isOnline
                    ? (isDark ? Colors.green.shade700 : Colors.green.shade300)
                    : (isDark
                        ? Colors.white.withOpacity(0.1)
                        : AppColors.slate300),
                width: 2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: user.isOnline
                        ? (isDark
                            ? Colors.green.shade400
                            : Colors.green.shade600)
                        : (isDark ? Colors.white38 : AppColors.slate400),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  user.isOnline ? 'En ligne' : 'Hors ligne',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: user.isOnline
                        ? (isDark
                            ? Colors.green.shade300
                            : Colors.green.shade700)
                        : (isDark ? Colors.white60 : AppColors.slate600),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Bio
          if (user.bio != null && user.bio!.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: isDark ? DarkColors.surfaceLight : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withOpacity(0.1)
                      : AppColors.slate200,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.description_outlined,
                          color: BrandColors.blueElectric, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Bio',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : AppColors.slate900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user.bio!,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      height: 1.6,
                      color: isDark ? Colors.white70 : AppColors.slate700,
                    ),
                  ),
                ],
              ),
            ),

          // Email
          EditableInfoCard(
            icon: Icons.email_outlined,
            iconColor: BrandColors.blueRoyal,
            label: 'EMAIL',
            value: user.email,
            isEditable: false,
          ),

          const SizedBox(height: 12),

          // Téléphone
          EditableInfoCard(
            icon: Icons.phone_outlined,
            iconColor: BrandColors.bluePrimary,
            label: 'TÉLÉPHONE',
            value: user.phoneNumber?.isNotEmpty ?? false
                ? '${user.countryCode ?? ''} ${user.phoneNumber!}'
                : 'Non renseigné',
          ),

          const SizedBox(height: 12),

          // Date d'inscription
          EditableInfoCard(
            icon: Icons.calendar_today_outlined,
            iconColor: BrandColors.blueElectric,
            label: 'MEMBRE DEPUIS',
            value: DateFormat('dd/MM/yyyy').format(user.createdAt),
            isEditable: false,
          ),

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  // Onglet Configuration
  Widget _buildConfigTab(
      UserModel user, bool isDark, AuthProvider authProvider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Bouton Paramètres
          _buildConfigButton(
            context,
            icon: Icons.settings_outlined,
            title: 'Paramètres',
            subtitle: 'Thème, notifications, etc.',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
            isDark: isDark,
          ),

          const SizedBox(height: 16),

          // Bouton Déconnexion
          SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton.icon(
              onPressed: () => _showLogoutDialog(context, authProvider, isDark),
              icon: const Icon(Icons.logout, size: 24),
              label: Text(
                'Se déconnecter',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Onglet Bloqués
  Widget _buildBlockedTab(String userId, bool isDark) {
    return StreamBuilder<List<UserModel>>(
      stream: _blockService.getBlockedUsers(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(color: BrandColors.blueElectric),
          );
        }

        final blockedUsers = snapshot.data ?? [];

        if (blockedUsers.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.block_rounded, size: 80, color: AppColors.slate300),
                const SizedBox(height: 24),
                Text(
                  'Aucun utilisateur bloqué',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : AppColors.slate600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Les personnes bloquées\napparaîtront ici',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.slate500,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: blockedUsers.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final blockedUser = blockedUsers[index];
            return _buildBlockedUserCard(blockedUser, userId, isDark);
          },
        );
      },
    );
  }

  Widget _buildBlockedUserCard(
      UserModel blockedUser, String userId, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? DarkColors.surface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.1) : AppColors.slate200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 28,
          backgroundColor: BrandColors.blueElectric.withOpacity(0.1),
          child: Text(blockedUser.emojiAvatar,
              style: const TextStyle(fontSize: 28)),
        ),
        title: Text(
          blockedUser.fullName,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: isDark ? Colors.white : AppColors.slate900,
          ),
        ),
        subtitle: Text(
          '@${blockedUser.username}',
          style: GoogleFonts.inter(fontSize: 14, color: AppColors.slate500),
        ),
        trailing: IconButton(
          icon: Icon(Icons.remove_circle_outline_rounded,
              color: BrandColors.blueElectric),
          onPressed: () => _unblockUser(blockedUser),
          tooltip: 'Débloquer',
        ),
      ),
    );
  }

  Widget _buildConfigButton(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? DarkColors.surfaceLight : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark ? Colors.white.withOpacity(0.1) : AppColors.slate200,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BrandColors.blueElectric.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: BrandColors.blueElectric, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: isDark ? Colors.white60 : AppColors.slate600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.slate400),
          ],
        ),
      ),
    );
  }

  Future<void> _unblockUser(UserModel user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isDark = context.watch<ThemeProvider>().isDarkMode;
        return AlertDialog(
          backgroundColor: isDark ? DarkColors.surface : Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Débloquer ${user.fullName}',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
          content: Text(
            'Cette personne pourra à nouveau vous envoyer des messages.',
            style: GoogleFonts.inter(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Annuler', style: GoogleFonts.inter()),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: BrandColors.blueElectric,
              ),
              child: Text('Débloquer',
                  style: GoogleFonts.inter(color: Colors.white)),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      final currentUser = context.read<AuthProvider>().currentUser;
      if (currentUser == null) return;

      await _blockService.unblockUser(currentUser.uid, user.uid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${user.fullName} a été débloqué',
                style: GoogleFonts.inter()),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  void _showLogoutDialog(
      BuildContext context, AuthProvider authProvider, bool isDark) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? DarkColors.surface : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Déconnexion',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: Text(
          'Voulez-vous vraiment vous déconnecter ?',
          style: GoogleFonts.inter(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler', style: GoogleFonts.inter()),
          ),
          ElevatedButton(
            onPressed: () async {
              final dataCache = context.read<DataCacheProvider>();
              dataCache.clearCache();
              await authProvider.signOut();
              if (!mounted) return;
              Navigator.pop(context);
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const SignInScreen()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Déconnexion',
                style: GoogleFonts.inter(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar);

  final TabBar _tabBar;

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    return Container(
      color: isDark ? DarkColors.surface : Colors.white,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
