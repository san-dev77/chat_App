import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../utils/constants.dart';

class ReactionSelector extends StatefulWidget {
  final Function(String emoji) onReactionSelected;

  const ReactionSelector({
    super.key,
    required this.onReactionSelected,
  });

  @override
  State<ReactionSelector> createState() => _ReactionSelectorState();
}

class _ReactionSelectorState extends State<ReactionSelector>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  static const List<String> quickReactions = [
    '❤️',
    '😂',
    '😮',
    '😢',
    '🔥',
    '👍',
    '👎',
    '🎉',
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );
    _scaleAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [
                      DarkColors.surface,
                      DarkColors.surfaceLight,
                    ]
                  : [
                      Colors.white,
                      AppColors.slate50,
                    ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color:
                  isDark ? Colors.white.withOpacity(0.15) : AppColors.slate300,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.5 : 0.15),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Première ligne (4 emojis)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: quickReactions
                    .take(4)
                    .toList()
                    .asMap()
                    .entries
                    .map((entry) {
                  return _buildReactionButton(entry.value, entry.key, isDark);
                }).toList(),
              ),
              const SizedBox(height: 8),
              // Deuxième ligne (4 emojis)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: quickReactions
                    .skip(4)
                    .take(4)
                    .toList()
                    .asMap()
                    .entries
                    .map((entry) {
                  return _buildReactionButton(
                      entry.value, entry.key + 4, isDark);
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReactionButton(String emoji, int index, bool isDark) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 150 + (index * 40)),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Opacity(
            opacity: value.clamp(0.0, 1.0),
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: GestureDetector(
          onTap: () {
            widget.onReactionSelected(emoji);
          },
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        DarkColors.surfaceLight.withOpacity(0.5),
                        DarkColors.border.withOpacity(0.5),
                      ]
                    : [
                        AppColors.slate50,
                        AppColors.slate100,
                      ],
              ),
              shape: BoxShape.circle,
              border: Border.all(
                color:
                    isDark ? Colors.white.withOpacity(0.1) : AppColors.slate200,
                width: 1.5,
              ),
            ),
            child: Center(
              child: Text(
                emoji,
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
