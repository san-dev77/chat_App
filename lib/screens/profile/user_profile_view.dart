import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/user_model.dart';
import '../../providers/theme_provider.dart';
import '../../utils/constants.dart';

class UserProfileView extends StatelessWidget {
  final String userId;

  const UserProfileView({super.key, required this.userId});

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = UserModel.fromFirestore(snapshot.data!);

        return Scaffold(
          backgroundColor: ThemeColors.background(isDark),
          body: CustomScrollView(
            slivers: [
              // AppBar avec bannière et avatar intégré
              SliverAppBar(
                expandedHeight: 320,
                pinned: true,
                backgroundColor: _hexToColor(user.bannerColor),
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          _hexToColor(user.bannerColor),
                          _hexToColor(user.bannerColor).withOpacity(0.8),
                        ],
                      ),
                    ),
                    child: Stack(
                      children: [
                        // Pattern de fond
                        Positioned.fill(
                          child: Opacity(
                            opacity: 0.1,
                            child: CustomPaint(
                              painter: _DotPatternPainter(),
                            ),
                          ),
                        ),
                        // Logo en haut
                        Positioned(
                          top: 60,
                          left: 16,
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text('💬',
                                    style: TextStyle(fontSize: 20)),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'ChatApp',
                                    style: GoogleFonts.poppins(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    'Profil',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: Colors.white.withOpacity(0.9),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Avatar sur la bannière
                        Positioned(
                          bottom: 30,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(60),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.3),
                                  width: 4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.25),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  user.emojiAvatar,
                                  style: const TextStyle(fontSize: 56),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Contenu
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    // Nom complet
                    Text(
                      user.fullName,
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: ThemeColors.textPrimary(isDark),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    // Nom d'utilisateur
                    Text(
                      '@${user.username}',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        color: ThemeColors.textSecondary(isDark),
                        fontWeight: FontWeight.w500,
                      ),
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
                            color: user.isOnline
                                ? Colors.green
                                : AppColors.slate400,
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
                                : ThemeColors.textSecondary(isDark),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Bio
                    if (user.bio != null && user.bio!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: ThemeColors.surface(isDark),
                            borderRadius: BorderRadius.circular(16),
                            border:
                                Border.all(color: ThemeColors.border(isDark)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.info_outline,
                                      color: ThemeColors.textSecondary(isDark),
                                      size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Bio',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: ThemeColors.textSecondary(isDark),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                user.bio!,
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  color: ThemeColors.textPrimary(isDark),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    const SizedBox(height: 24),

                    // Informations
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Informations',
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: ThemeColors.textPrimary(isDark),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Email
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: ThemeColors.surface(isDark),
                              borderRadius: BorderRadius.circular(16),
                              border:
                                  Border.all(color: ThemeColors.border(isDark)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? DarkColors.surfaceLight
                                        : AppColors.slate100,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(Icons.email_outlined,
                                      color: ThemeColors.textSecondary(isDark),
                                      size: 20),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Email',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color:
                                              ThemeColors.textSecondary(isDark),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        user.email,
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          color:
                                              ThemeColors.textPrimary(isDark),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Téléphone (si renseigné)
                          if (user.phoneNumber != null &&
                              user.phoneNumber!.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: ThemeColors.surface(isDark),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: ThemeColors.border(isDark)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? DarkColors.surfaceLight
                                          : AppColors.slate100,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(Icons.phone_outlined,
                                        color:
                                            ThemeColors.textSecondary(isDark),
                                        size: 20),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Téléphone',
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: ThemeColors.textSecondary(
                                                isDark),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          user.phoneNumber!,
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            color:
                                                ThemeColors.textPrimary(isDark),
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          if (user.phoneNumber != null &&
                              user.phoneNumber!.isNotEmpty)
                            const SizedBox(height: 12),

                          // Date d'inscription
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: ThemeColors.surface(isDark),
                              borderRadius: BorderRadius.circular(16),
                              border:
                                  Border.all(color: ThemeColors.border(isDark)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? DarkColors.surfaceLight
                                        : AppColors.slate100,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(Icons.calendar_today_outlined,
                                      color: ThemeColors.textSecondary(isDark),
                                      size: 20),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Membre depuis',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color:
                                              ThemeColors.textSecondary(isDark),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        DateFormat('dd/MM/yyyy')
                                            .format(user.createdAt),
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          color:
                                              ThemeColors.textPrimary(isDark),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Pattern de points pour la bannière
class _DotPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    const spacing = 20.0;
    const radius = 2.0;

    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
