import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/constants.dart';
import '../models/user_model.dart';

class ReactionDisplay extends StatelessWidget {
  final Map<String, List<String>> reactions;
  final String currentUserId;
  final bool isDark;
  final Function(String emoji)? onReactionTap;

  const ReactionDisplay({
    super.key,
    required this.reactions,
    required this.currentUserId,
    required this.isDark,
    this.onReactionTap,
  });

  String? _getReactionText(List<String> users) {
    if (users.isEmpty) return null;

    if (users.contains(currentUserId)) {
      if (users.length == 1) {
        return 'Vous';
      } else if (users.length == 2) {
        return 'Vous et 1 autre';
      } else {
        return 'Vous et ${users.length - 1}';
      }
    } else {
      if (users.length == 1) {
        return null; // On affichera le nom via StreamBuilder
      } else {
        return '${users.length}';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (reactions.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: reactions.entries.map((entry) {
        final emoji = entry.key;
        final users = entry.value;
        final hasReacted = users.contains(currentUserId);
        final reactionText = _getReactionText(users);

        return GestureDetector(
          onTap: () => onReactionTap?.call(emoji),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              gradient: hasReacted
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        BrandColors.blueElectric,
                        BrandColors.blueRoyal,
                      ],
                    )
                  : null,
              color: hasReacted
                  ? null
                  : (isDark ? DarkColors.surfaceLight : Colors.white),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: hasReacted
                    ? BrandColors.blueElectric
                    : (isDark
                        ? Colors.white.withOpacity(0.2)
                        : AppColors.slate300),
                width: hasReacted ? 2 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: hasReacted
                      ? BrandColors.blueElectric.withOpacity(0.4)
                      : (isDark
                          ? Colors.black.withOpacity(0.3)
                          : AppColors.slate900.withOpacity(0.1)),
                  blurRadius: hasReacted ? 10 : 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  emoji,
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(width: 6),
                // Afficher le texte de réaction
                if (reactionText != null && reactionText.isNotEmpty)
                  Text(
                    reactionText,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: hasReacted
                          ? Colors.white
                          : (isDark ? Colors.white : AppColors.slate800),
                    ),
                  )
                else if (users.length == 1 && !users.contains(currentUserId))
                  // Afficher le nom du seul utilisateur qui a réagi
                  StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(users.first)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return Text(
                          '...',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: isDark ? Colors.white70 : AppColors.slate600,
                          ),
                        );
                      }
                      final user = UserModel.fromFirestore(snapshot.data!);
                      return Text(
                        user.username,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : AppColors.slate800,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
