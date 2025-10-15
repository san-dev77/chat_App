import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/user_model.dart';
import '../models/status_model.dart';
import '../utils/constants.dart';
import 'user_avatar.dart';

class StatusCard extends StatelessWidget {
  final UserModel statusUser;
  final List<StatusModel> statuses;
  final bool isDark;
  final bool isCurrentUser;
  final String currentUserId;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const StatusCard({
    super.key,
    required this.statusUser,
    required this.statuses,
    required this.isDark,
    required this.isCurrentUser,
    required this.currentUserId,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    if (statuses.isEmpty) {
      return const SizedBox.shrink();
    }

    final hasUnviewed = statuses.any((s) => !s.hasBeenViewedBy(currentUserId));
    final latestStatus = statuses.first;

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? DarkColors.surface : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: hasUnviewed
              ? Border.all(
                  color: BrandColors.blueElectric,
                  width: 2.5,
                )
              : Border.all(
                  color: isDark
                      ? Colors.white.withOpacity(0.05)
                      : AppColors.slate200,
                  width: 1,
                ),
          boxShadow: [
            BoxShadow(
              color: hasUnviewed
                  ? BrandColors.blueElectric.withOpacity(0.15)
                  : (isDark
                      ? Colors.black.withOpacity(0.3)
                      : AppColors.slate900.withOpacity(0.08)),
              blurRadius: hasUnviewed ? 20 : 15,
              spreadRadius: hasUnviewed ? 1 : 0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Avatar avec bordure animée si non vu
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                gradient: hasUnviewed
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          BrandColors.blueElectric,
                          BrandColors.blueRoyal,
                        ],
                      )
                    : null,
                color: hasUnviewed ? null : Colors.transparent,
                borderRadius: BorderRadius.circular(22),
              ),
              child: UserAvatar(
                user: statusUser,
                size: 64,
                showOnlineIndicator: false,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nom + Badge count
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                isCurrentUser
                                    ? 'Mon statut'
                                    : statusUser.fullName,
                                style: GoogleFonts.poppins(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.slate900,
                                  letterSpacing: -0.3,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (latestStatus.isImageStatus) ...[
                              const SizedBox(width: 6),
                              Icon(
                                Icons.image,
                                size: 16,
                                color: BrandColors.blueRoyal,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: hasUnviewed
                              ? const LinearGradient(
                                  colors: [
                                    BrandColors.blueElectric,
                                    BrandColors.blueRoyal,
                                  ],
                                )
                              : null,
                          color: hasUnviewed
                              ? null
                              : (isDark
                                  ? DarkColors.surfaceLight
                                  : AppColors.slate100),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${statuses.length}',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: hasUnviewed
                                ? Colors.white
                                : (isDark ? Colors.white : AppColors.slate700),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Heure à gauche, stats à droite
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Heure
                      Text(
                        _getStatusTime(latestStatus.createdAt),
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.white60 : AppColors.slate600,
                        ),
                      ),
                      // Stats (seulement pour mes statuts)
                      if (isCurrentUser)
                        Row(
                          children: [
                            Icon(
                              Icons.visibility,
                              size: 16,
                              color: BrandColors.blueElectric,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${latestStatus.viewCount}',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: BrandColors.blueElectric,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Icon(
                              Icons.favorite,
                              size: 16,
                              color: BrandColors.blueRoyal,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${latestStatus.likeCount}',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: BrandColors.blueRoyal,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getStatusTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'À l\'instant';
    } else if (difference.inMinutes < 60) {
      return 'Il y a ${difference.inMinutes}min';
    } else if (difference.inHours < 24) {
      return 'Il y a ${difference.inHours}h';
    } else {
      return 'Il y a ${difference.inDays}j';
    }
  }
}
