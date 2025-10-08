import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../utils/constants.dart';

class ChatBackgroundSelector extends StatelessWidget {
  final String currentBackground;
  final Function(String) onBackgroundSelected;

  const ChatBackgroundSelector({
    super.key,
    required this.currentBackground,
    required this.onBackgroundSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;

    final backgrounds = [
      {
        'id': 'default',
        'name': 'Classique',
        'color': const Color(0xFFECE5DD),
        'darkColor': const Color(0xFF0A0F1A),
      },
      {
        'id': 'dark',
        'name': 'Noir',
        'color': const Color(0xFF000000),
        'darkColor': const Color(0xFF000000),
      },
      {
        'id': 'slate',
        'name': 'Ardoise',
        'color': AppColors.slate100,
        'darkColor': AppColors.slate900,
      },
      {
        'id': 'blue',
        'name': 'Océan',
        'color': const Color(0xFFE0F2FE),
        'darkColor': const Color(0xFF0C4A6E),
      },
      {
        'id': 'purple',
        'name': 'Violet',
        'color': const Color(0xFFF3E8FF),
        'darkColor': const Color(0xFF581C87),
      },
      {
        'id': 'green',
        'name': 'Nature',
        'color': const Color(0xFFDCFCE7),
        'darkColor': const Color(0xFF14532D),
      },
      {
        'id': 'rose',
        'name': 'Rose',
        'color': const Color(0xFFFFE4E6),
        'darkColor': const Color(0xFF881337),
      },
      {
        'id': 'amber',
        'name': 'Ambre',
        'color': const Color(0xFFFEF3C7),
        'darkColor': const Color(0xFF78350F),
      },
    ];

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? DarkColors.surface : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.slate700, AppColors.slate600],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.palette_outlined,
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
                      'Personnaliser le fond',
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: ThemeColors.textPrimary(isDark),
                      ),
                    ),
                    Text(
                      'Choisissez votre style préféré',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: ThemeColors.textSecondary(isDark),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.8,
            ),
            itemCount: backgrounds.length,
            itemBuilder: (context, index) {
              final bg = backgrounds[index];
              final isSelected = currentBackground == bg['id'];
              final bgColor =
                  isDark ? bg['darkColor'] as Color : bg['color'] as Color;

              return GestureDetector(
                onTap: () {
                  onBackgroundSelected(bg['id'] as String);
                  Navigator.pop(context);
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.slate700
                              : ThemeColors.border(isDark),
                          width: isSelected ? 3 : 1.5,
                        ),
                        boxShadow: [
                          if (isSelected)
                            BoxShadow(
                              color: AppColors.slate700.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                        ],
                      ),
                      child: isSelected
                          ? const Center(
                              child: Icon(
                                Icons.check_circle,
                                color: Colors.white,
                                size: 28,
                                shadows: [
                                  Shadow(
                                    color: Colors.black45,
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      bg['name'] as String,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected
                            ? ThemeColors.textPrimary(isDark)
                            : ThemeColors.textSecondary(isDark),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
