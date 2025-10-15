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
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? DarkColors.surface : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: BrandColors.blueElectric.withOpacity(0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.6 : 0.2),
                blurRadius: 30,
                spreadRadius: 2,
                offset: const Offset(0, 10),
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
      curve: Curves.elasticOut,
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
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: GestureDetector(
          onTap: () {
            widget.onReactionSelected(emoji);
          },
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  BrandColors.blueElectric.withOpacity(0.1),
                  BrandColors.blueRoyal.withOpacity(0.1),
                ],
              ),
              shape: BoxShape.circle,
              border: Border.all(
                color: BrandColors.blueElectric.withOpacity(0.4),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: BrandColors.blueElectric.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                emoji,
                style: const TextStyle(fontSize: 26),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
