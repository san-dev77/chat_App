import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../models/user_model.dart';
import '../../../../models/status_model.dart';
import '../../../../services/status_service.dart';
import '../../../../providers/theme_provider.dart';
import '../../../../providers/connectivity_provider.dart';
import '../../../../utils/constants.dart';
import '../../../../widgets/status_card.dart';
import '../../../status/status_view_screen.dart';
import '../../../status/my_statuses_screen.dart';

class StatusTab extends StatelessWidget {
  final UserModel user;

  const StatusTab({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final isOnline = context.watch<ConnectivityProvider>().isOnline;

    return StreamBuilder<List<StatusModel>>(
      stream: StatusService().getContactsStatuses(user.uid),
      builder: (context, snapshot) {
        if (!isOnline && !snapshot.hasData) {
          return _buildOfflineView(isDark);
        }

        if (snapshot.hasError) {
          return _buildErrorView(isDark, snapshot.error.toString());
        }

        // Afficher le loader SEULEMENT au premier chargement (pas de données du tout)
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Center(
              child:
                  CircularProgressIndicator(color: BrandColors.blueElectric));
        }

        final allStatuses = snapshot.data ?? [];
        final Map<String, List<StatusModel>> statusesByUser = {};

        for (var status in allStatuses) {
          statusesByUser.putIfAbsent(status.userId, () => []).add(status);
        }

        if (statusesByUser.isEmpty) {
          return _buildEmptyView(isDark);
        }

        final myStatuses = statusesByUser[user.uid];
        final othersStatuses = Map.fromEntries(
          statusesByUser.entries.where((e) => e.key != user.uid),
        );

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (myStatuses != null)
              StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .snapshots(),
                builder: (context, userSnapshot) {
                  if (!userSnapshot.hasData) return const SizedBox.shrink();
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
                                      )));
                        },
                        onLongPress: () {
                          HapticFeedback.mediumImpact();
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) =>
                                      const MyStatusesScreen()));
                        },
                      ),
                      if (othersStatuses.isNotEmpty) const SizedBox(height: 24),
                    ],
                  );
                },
              ),
            if (othersStatuses.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 12),
                child: Text('Statuts récents',
                    style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white70 : AppColors.slate600,
                        letterSpacing: 0.5)),
              ),
              ...othersStatuses.entries.map((entry) {
                return StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(entry.key)
                      .snapshots(),
                  builder: (context, userSnapshot) {
                    if (!userSnapshot.hasData) return const SizedBox.shrink();
                    final statusUser =
                        UserModel.fromFirestore(userSnapshot.data!);

                    return StatusCard(
                      statusUser: statusUser,
                      statuses: entry.value,
                      isDark: isDark,
                      isCurrentUser: false,
                      currentUserId: user.uid,
                      onTap: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => StatusViewScreen(
                                      statuses: entry.value,
                                      initialIndex: 0,
                                      user: statusUser,
                                    )));
                      },
                    );
                  },
                );
              }),
            ],
          ],
        );
      },
    );
  }

  Widget _buildOfflineView(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off,
              size: 80,
              color:
                  isDark ? Colors.white.withOpacity(0.3) : AppColors.slate300),
          const SizedBox(height: 16),
          Text('Mode hors ligne',
              style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white70 : AppColors.slate600)),
          const SizedBox(height: 8),
          Text('Aucune donnée en cache.\nConnectez-vous pour voir les statuts.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  fontSize: 14,
                  color: isDark ? Colors.white54 : AppColors.slate500)),
        ],
      ),
    );
  }

  Widget _buildErrorView(bool isDark, String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 60, color: Colors.red.shade400),
          const SizedBox(height: 16),
          Text('Erreur de chargement',
              style: GoogleFonts.poppins(
                  color: ThemeColors.textPrimary(isDark),
                  fontSize: 18,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(error,
                style: GoogleFonts.inter(
                    color: ThemeColors.textSecondary(isDark), fontSize: 13),
                textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView(bool isDark) {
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
                  child: Text('📝', style: TextStyle(fontSize: 60))),
            ),
            const SizedBox(height: 32),
            Text('Aucun statut',
                style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: ThemeColors.textPrimary(isDark))),
            const SizedBox(height: 12),
            Text('Partagez ce que vous pensez',
                style: GoogleFonts.inter(
                    fontSize: 14, color: ThemeColors.textSecondary(isDark)),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
