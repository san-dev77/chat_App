import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/constants.dart';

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

  @override
  Widget build(BuildContext context) {
    if (reactions.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: reactions.entries.map((entry) {
        final emoji = entry.key;
        final users = entry.value;
        final hasReacted = users.contains(currentUserId);

        return GestureDetector(
          onTap: () => onReactionTap?.call(emoji),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              gradient: hasReacted
                  ? LinearGradient(
                      colors: [
                        BrandColors.blueRoyal,
                        BrandColors.blueElectric,
                      ],
                    )
                  : null,
              color: hasReacted
                  ? null
                  : (isDark
                      ? DarkColors.surfaceLight.withOpacity(0.5)
                      : Colors.white),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: hasReacted
                    ? AppColors.slate500
                    : (isDark ? DarkColors.border : AppColors.slate300),
                width: hasReacted ? 2 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: (hasReacted
                          ? BrandColors.bluePrimary
                          : (isDark ? Colors.black : AppColors.slate400))
                      .withOpacity(hasReacted ? 0.3 : 0.1),
                  blurRadius: hasReacted ? 8 : 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  emoji,
                  style: const TextStyle(fontSize: 16),
                ),
                if (users.length > 1) ...[
                  const SizedBox(width: 4),
                  Text(
                    '${users.length}',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: hasReacted
                          ? Colors.white
                          : (isDark
                              ? DarkColors.textPrimary
                              : AppColors.slate700),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
