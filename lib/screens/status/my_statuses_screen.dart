import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../models/status_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/status_service.dart';
import '../../utils/constants.dart';

class MyStatusesScreen extends StatefulWidget {
  const MyStatusesScreen({super.key});

  @override
  State<MyStatusesScreen> createState() => _MyStatusesScreenState();
}

class _MyStatusesScreenState extends State<MyStatusesScreen> {
  final _statusService = StatusService();

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }

  void _confirmDeleteStatus(StatusModel status, bool isDark) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? DarkColors.surface : Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
              const SizedBox(width: 12),
              Text(
                'Confirmer',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.slate900,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          content: Text(
            'Voulez-vous vraiment supprimer ce statut ?',
            style: GoogleFonts.inter(
              color: isDark ? Colors.white70 : AppColors.slate600,
              fontSize: 15,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: TextButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: Text(
                'Annuler',
                style: GoogleFonts.inter(
                  color: isDark ? Colors.white70 : AppColors.slate600,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);

                try {
                  await _statusService.deleteStatus(status.id);

                  if (!mounted) return;

                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.white),
                          const SizedBox(width: 12),
                          Text(
                            'Statut supprimé',
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      backgroundColor: BrandColors.blueRoyal,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      margin: const EdgeInsets.all(16),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                } catch (e) {
                  print('Erreur suppression statut: $e');
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Supprimer',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.read<AuthProvider>().currentUser!;
    final isDark = context.watch<ThemeProvider>().isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? DarkColors.background : AppColors.slate50,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: isDark ? DarkColors.surface : Colors.white,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isDark ? Colors.white : AppColors.slate900,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Mes statuts',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : AppColors.slate900,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('statuses')
            .where('userId', isEqualTo: currentUser.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.circle_outlined,
                    size: 80,
                    color: isDark
                        ? Colors.white.withOpacity(0.3)
                        : AppColors.slate300,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Aucun statut',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white70 : AppColors.slate600,
                    ),
                  ),
                ],
              ),
            );
          }

          final statuses = snapshot.data!.docs
              .map((doc) => StatusModel.fromFirestore(doc))
              .toList();

          // Trier côté client par date de création (plus récent en premier)
          statuses.sort((a, b) => b.createdAt.compareTo(a.createdAt));

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: statuses.length,
            itemBuilder: (context, index) {
              final status = statuses[index];
              return _buildStatusCard(status, currentUser, isDark);
            },
          );
        },
      ),
    );
  }

  Widget _buildStatusCard(
      StatusModel status, UserModel currentUser, bool isDark) {
    final timeAgo = _getTimeAgo(status.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: status.isImageStatus
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _hexToColor(status.backgroundColor).withOpacity(0.9),
                  _hexToColor(status.backgroundColor),
                ],
              ),
        color: status.isImageStatus
            ? (isDark ? DarkColors.surface : Colors.white)
            : null,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: status.isImageStatus
              ? (isDark ? Colors.white.withOpacity(0.1) : AppColors.slate200)
              : Colors.transparent,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête avec stats et bouton supprimer
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Stats
                Expanded(
                  child: Row(
                    children: [
                      // Vues
                      Row(
                        children: [
                          Icon(
                            Icons.visibility_outlined,
                            size: 18,
                            color: status.isImageStatus
                                ? BrandColors.blueElectric
                                : Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${status.viewCount}',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: status.isImageStatus
                                  ? (isDark ? Colors.white : AppColors.slate900)
                                  : Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      // Likes
                      Row(
                        children: [
                          Icon(
                            Icons.favorite,
                            size: 18,
                            color: status.isImageStatus
                                ? Colors.red.shade400
                                : Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${status.likeCount}',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: status.isImageStatus
                                  ? (isDark ? Colors.white : AppColors.slate900)
                                  : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Temps
                Text(
                  timeAgo,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: status.isImageStatus
                        ? (isDark ? Colors.white70 : AppColors.slate500)
                        : Colors.white70,
                  ),
                ),
                const SizedBox(width: 12),
                // Bouton supprimer
                Container(
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.red.withOpacity(0.3),
                      width: 1.5,
                    ),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _confirmDeleteStatus(status, isDark),
                    iconSize: 20,
                    padding: const EdgeInsets.all(8),
                  ),
                ),
              ],
            ),
          ),

          // Aperçu du statut
          if (status.isImageStatus)
            ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
              child: Image.network(
                status.imageUrl!,
                height: 250,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 250,
                    color: AppColors.slate200,
                    child: const Center(
                      child: Icon(Icons.error_outline, size: 50),
                    ),
                  );
                },
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Text(
                status.text,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  height: 1.4,
                ),
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'À l\'instant';
    } else if (difference.inHours < 1) {
      return 'Il y a ${difference.inMinutes}min';
    } else if (difference.inHours < 24) {
      return 'Il y a ${difference.inHours}h';
    } else {
      return DateFormat('dd/MM à HH:mm').format(dateTime);
    }
  }
}
