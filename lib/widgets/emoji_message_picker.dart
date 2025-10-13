import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../utils/constants.dart';

class EmojiMessagePicker extends StatefulWidget {
  final Function(String) onEmojiSelected;

  const EmojiMessagePicker({super.key, required this.onEmojiSelected});

  @override
  State<EmojiMessagePicker> createState() => _EmojiMessagePickerState();
}

class _EmojiMessagePickerState extends State<EmojiMessagePicker>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> _selectedEmojis = [];

  // Emojis classiques pour les messages
  static const List<String> messageEmojis = [
    '😀',
    '😃',
    '😄',
    '😁',
    '😆',
    '😅',
    '🤣',
    '😂',
    '🙂',
    '🙃',
    '😉',
    '😊',
    '😇',
    '🥰',
    '😍',
    '🤩',
    '😘',
    '😗',
    '😚',
    '😙',
    '😋',
    '😛',
    '😜',
    '🤪',
    '😝',
    '🤑',
    '🤗',
    '🤭',
    '🤫',
    '🤔',
    '🤐',
    '🤨',
    '😐',
    '😑',
    '😶',
    '😏',
    '😒',
    '🙄',
    '😬',
    '🤥',
    '😌',
    '😔',
    '😪',
    '🤤',
    '😴',
    '😷',
    '🤒',
    '🤕',
    '🤢',
    '🤮',
    '🤧',
    '🥵',
    '🥶',
    '😵',
    '🤯',
    '🤠',
    '🥳',
    '😎',
    '🤓',
    '🧐',
    '😕',
    '😟',
    '🙁',
    '☹️',
    '😮',
    '😯',
    '😲',
    '😳',
    '🥺',
    '😦',
    '😧',
    '😨',
    '😰',
    '😥',
    '😢',
    '😭',
    '😱',
    '😖',
    '😣',
    '😞',
    '😓',
    '😩',
    '😫',
    '🥱',
    '😤',
    '😡',
    '😠',
    '🤬',
  ];

  // Stickers (emojis plus expressifs pour envoyer comme stickers)
  static const List<String> stickers = [
    '❤️',
    '💕',
    '💖',
    '💗',
    '💓',
    '💞',
    '💘',
    '💝',
    '👍',
    '👎',
    '👌',
    '✌️',
    '🤞',
    '🤟',
    '🤘',
    '🤙',
    '👏',
    '🙌',
    '👐',
    '🤲',
    '🤝',
    '🙏',
    '✍️',
    '💪',
    '🎉',
    '🎊',
    '🎈',
    '🎁',
    '🏆',
    '🥇',
    '🥈',
    '🥉',
    '⭐',
    '🌟',
    '✨',
    '💫',
    '🔥',
    '💥',
    '⚡',
    '💧',
    '🌈',
    '☀️',
    '🌙',
    '⭐',
    '🌺',
    '🌸',
    '🌼',
    '🌻',
    '🍕',
    '🍔',
    '🍟',
    '🌭',
    '🍿',
    '🧋',
    '☕',
    '🍰',
    '😈',
    '👻',
    '👽',
    '🤖',
    '💀',
    '☠️',
    '👾',
    '🎃',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _toggleEmoji(String emoji) {
    setState(() {
      if (_selectedEmojis.contains(emoji)) {
        _selectedEmojis.remove(emoji);
      } else {
        _selectedEmojis.add(emoji);
      }
    });
  }

  void _sendSelectedEmojis() {
    if (_selectedEmojis.isNotEmpty) {
      widget.onEmojiSelected(_selectedEmojis.join());
      Navigator.pop(context);
    }
  }

  void _clearSelection() {
    setState(() {
      _selectedEmojis.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;

    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: BoxDecoration(
        color: isDark ? DarkColors.surface : Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: ThemeColors.border(isDark),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // Header avec titre et actions
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text(
                  'Envoyer des emojis',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: ThemeColors.textPrimary(isDark),
                  ),
                ),
                const Spacer(),
                if (_selectedEmojis.isNotEmpty)
                  TextButton(
                    onPressed: _clearSelection,
                    child: Text(
                      'Effacer',
                      style: GoogleFonts.inter(
                        color: Colors.orange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                IconButton(
                  icon: Icon(Icons.close,
                      color: ThemeColors.textSecondary(isDark)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Affichage des emojis sélectionnés
          if (_selectedEmojis.isNotEmpty)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark
                    ? DarkColors.surfaceLight.withOpacity(0.5)
                    : AppColors.slate50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.slate700.withOpacity(0.3),
                  width: 2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Sélectionnés (${_selectedEmojis.length})',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: ThemeColors.textSecondary(isDark),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _selectedEmojis.map((emoji) {
                      return Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              BrandColors.blueRoyal,
                              BrandColors.blueElectric,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 24),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

          // Tabs
          TabBar(
            controller: _tabController,
            labelColor: ThemeColors.textPrimary(isDark),
            unselectedLabelColor: ThemeColors.textSecondary(isDark),
            indicatorColor: BrandColors.blueElectric,
            labelStyle: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
            tabs: const [
              Tab(text: '😊 Emojis'),
              Tab(text: '✨ Stickers'),
            ],
          ),

          // Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildEmojiGrid(messageEmojis, 28, isDark),
                _buildEmojiGrid(stickers, 32, isDark),
              ],
            ),
          ),

          // Bouton d'envoi
          if (_selectedEmojis.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              child: Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      BrandColors.bluePrimary,
                      BrandColors.blueRoyal,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: BrandColors.bluePrimary.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _sendSelectedEmojis,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Envoyer ${_selectedEmojis.length} emoji${_selectedEmojis.length > 1 ? 's' : ''}',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmojiGrid(List<String> emojis, double size, bool isDark) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 8,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: emojis.length,
      itemBuilder: (context, index) {
        final emoji = emojis[index];
        final isSelected = _selectedEmojis.contains(emoji);

        return GestureDetector(
          onTap: () => _toggleEmoji(emoji),
          child: Container(
            decoration: BoxDecoration(
              gradient: isSelected
                  ? LinearGradient(
                      colors: [
                        AppColors.slate700,
                        AppColors.slate600,
                      ],
                    )
                  : null,
              color: isSelected
                  ? null
                  : (isDark ? DarkColors.surfaceLight : AppColors.slate50),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? AppColors.slate500
                    : ThemeColors.border(isDark),
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: BrandColors.blueElectric.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: Text(
                emoji,
                style: TextStyle(fontSize: size),
              ),
            ),
          ),
        );
      },
    );
  }
}
