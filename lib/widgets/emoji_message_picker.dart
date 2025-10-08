import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.5,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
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
              color: AppColors.slate300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 8),
          // Tabs
          TabBar(
            controller: _tabController,
            labelColor: AppColors.slate900,
            unselectedLabelColor: AppColors.slate500,
            indicatorColor: AppColors.slate900,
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
                _buildEmojiGrid(messageEmojis, 28),
                _buildEmojiGrid(stickers, 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmojiGrid(List<String> emojis, double size) {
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
        return GestureDetector(
          onTap: () {
            widget.onEmojiSelected(emoji);
            Navigator.pop(context);
          },
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.slate50,
              borderRadius: BorderRadius.circular(12),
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
