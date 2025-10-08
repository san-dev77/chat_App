import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../models/user_model.dart';
import '../../models/message_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/chat_service.dart';
import '../../utils/constants.dart';
import '../../widgets/emoji_message_picker.dart';
import '../profile/user_profile_view.dart';

class ChatScreen extends StatefulWidget {
  final String conversationId;
  final UserModel otherUser;

  const ChatScreen({
    super.key,
    required this.conversationId,
    required this.otherUser,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _chatService = ChatService();

  @override
  void initState() {
    super.initState();
    _markAsRead();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _markAsRead() {
    final currentUserId = context.read<AuthProvider>().currentUser?.uid;
    if (currentUserId != null) {
      _chatService.markAsRead(widget.conversationId, currentUserId);
    }
  }

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser == null) return;

    final text = _messageController.text.trim();
    _messageController.clear();

    try {
      await _chatService.sendMessage(
        conversationId: widget.conversationId,
        senderId: currentUser.uid,
        text: text,
      );
    } catch (e) {
      print('Erreur envoi: $e');
    }
  }

  void _showEmojiPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => EmojiMessagePicker(
        onEmojiSelected: (emoji) {
          _messageController.text += emoji;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.read<AuthProvider>().currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFECE5DD), // Couleur beige comme WhatsApp
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back_ios,
                        color: AppColors.slate900, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 4),
                  // Avatar et infos cliquables pour voir le profil
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                UserProfileView(userId: widget.otherUser.uid),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          // Avatar avec effet de brillance
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  _hexToColor(widget.otherUser.bannerColor),
                                  _hexToColor(widget.otherUser.bannerColor)
                                      .withOpacity(0.8),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      _hexToColor(widget.otherUser.bannerColor)
                                          .withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                widget.otherUser.emojiAvatar,
                                style: const TextStyle(fontSize: 24),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  widget.otherUser.username,
                                  style: GoogleFonts.poppins(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.slate900,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                StreamBuilder<DocumentSnapshot>(
                                  stream: FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(widget.otherUser.uid)
                                      .snapshots(),
                                  builder: (context, snapshot) {
                                    if (!snapshot.hasData) {
                                      return const SizedBox.shrink();
                                    }
                                    final user =
                                        UserModel.fromFirestore(snapshot.data!);

                                    String statusText;
                                    Color statusColor;

                                    if (user.isOnline) {
                                      statusText = 'En ligne';
                                      statusColor = Colors.green.shade700;
                                    } else if (user.lastSeen != null) {
                                      final now = DateTime.now();
                                      final difference =
                                          now.difference(user.lastSeen!);

                                      if (difference.inMinutes < 1) {
                                        statusText = 'Vu(e) à l\'instant';
                                      } else if (difference.inMinutes < 60) {
                                        statusText =
                                            'Vu(e) il y a ${difference.inMinutes}min';
                                      } else if (difference.inHours < 24) {
                                        statusText =
                                            'Vu(e) à ${DateFormat('HH:mm').format(user.lastSeen!)}';
                                      } else if (difference.inDays < 7) {
                                        statusText =
                                            'Vu(e) il y a ${difference.inDays}j';
                                      } else {
                                        statusText =
                                            'Vu(e) le ${DateFormat('dd/MM').format(user.lastSeen!)}';
                                      }
                                      statusColor = AppColors.slate500;
                                    } else {
                                      statusText = 'Hors ligne';
                                      statusColor = AppColors.slate500;
                                    }

                                    return Row(
                                      children: [
                                        if (user.isOnline) ...[
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(
                                              color: Colors.green,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                        ],
                                        Flexible(
                                          child: Text(
                                            statusText,
                                            style: GoogleFonts.inter(
                                              fontSize: 12,
                                              color: statusColor,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Actions
                  IconButton(
                    icon: Icon(Icons.more_vert, color: AppColors.slate600),
                    onPressed: () {
                      // TODO: Options du chat
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Messages avec fond à motifs
          Expanded(
            child: Stack(
              children: [
                // Fond avec motifs
                Positioned.fill(
                  child: CustomPaint(
                    painter: _ChatBackgroundPainter(),
                  ),
                ),
                // Messages par-dessus
                StreamBuilder<List<MessageModel>>(
                  stream: _chatService.getMessages(widget.conversationId),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      print('Erreur chat: ${snapshot.error}');
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline,
                                size: 48, color: AppColors.slate400),
                            const SizedBox(height: 16),
                            Text(
                              'Erreur de chargement',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: AppColors.slate900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 40),
                              child: Text(
                                snapshot.error.toString(),
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: AppColors.slate600,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.slate900,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                'Retour',
                                style: GoogleFonts.inter(),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final messages = snapshot.data!;

                    if (messages.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: AppColors.slate100,
                                borderRadius: BorderRadius.circular(40),
                              ),
                              child: const Center(
                                child: Text(
                                  '👋',
                                  style: TextStyle(fontSize: 40),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Commencez la conversation',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: AppColors.slate900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Envoyez votre premier message',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: AppColors.slate600,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      controller: _scrollController,
                      reverse: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        final isMe = message.senderId == currentUser?.uid;
                        final showDate = index == messages.length - 1 ||
                            !_isSameDay(message.timestamp,
                                messages[index + 1].timestamp);

                        // Animation bounce in sur les nouveaux messages
                        return TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: const Duration(milliseconds: 500),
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
                          child: Column(
                            children: [
                              if (showDate)
                                _buildDateDivider(message.timestamp),
                              _buildMessageBubble(message, isMe),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),

          // Input stylisé
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Bouton emoji stylisé
                  Container(
                    margin: const EdgeInsets.only(right: 8, bottom: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.slate100,
                          AppColors.slate200,
                        ],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.slate300.withOpacity(0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: const Text(
                        '😊',
                        style: TextStyle(fontSize: 24),
                      ),
                      onPressed: _showEmojiPicker,
                      tooltip: 'Ajouter emoji',
                    ),
                  ),
                  // Champ de texte stylisé
                  Expanded(
                    child: Container(
                      constraints: const BoxConstraints(maxHeight: 120),
                      decoration: BoxDecoration(
                        color: AppColors.slate50,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppColors.slate200,
                          width: 1,
                        ),
                      ),
                      child: TextField(
                        controller: _messageController,
                        maxLines: null,
                        textCapitalization: TextCapitalization.sentences,
                        style: GoogleFonts.inter(
                          color: AppColors.slate900,
                          fontSize: 15,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Tapez un message...',
                          hintStyle: GoogleFonts.inter(
                            color: AppColors.slate400,
                            fontSize: 15,
                          ),
                          filled: false,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Bouton envoyer stylisé
                  Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.slate900,
                          AppColors.slate800,
                        ],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.slate900.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded,
                          color: Colors.white, size: 22),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  Widget _buildDateDivider(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(date.year, date.month, date.day);

    String dateText;
    if (messageDate == today) {
      dateText = "Aujourd'hui";
    } else if (messageDate == today.subtract(const Duration(days: 1))) {
      dateText = 'Hier';
    } else {
      dateText = DateFormat('dd MMM yyyy').format(date);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(child: Divider(color: AppColors.slate300)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              dateText,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.slate500,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(child: Divider(color: AppColors.slate300)),
        ],
      ),
    );
  }

  bool _isOnlyEmoji(String text) {
    // Vérifie si le texte ne contient que des emojis (pas de lettres ni chiffres)
    final emojiRegex = RegExp(r'^[\p{Emoji}\s]+$', unicode: true);
    return emojiRegex.hasMatch(text) && text.trim().length <= 10;
  }

  double _getEmojiFontSize(String text) {
    final emojiCount = text.trim().split(' ').where((s) => s.isNotEmpty).length;
    if (emojiCount == 1) return 80;
    if (emojiCount == 2) return 70;
    if (emojiCount <= 4) return 56;
    return 44;
  }

  Widget _buildMessageBubble(MessageModel message, bool isMe) {
    final currentUser = context.read<AuthProvider>().currentUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment:
            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment:
                isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isMe)
                Container(
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.only(right: 8, bottom: 2),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _hexToColor(widget.otherUser.bannerColor),
                        _hexToColor(widget.otherUser.bannerColor)
                            .withOpacity(0.8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      widget.otherUser.emojiAvatar,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              Flexible(
                child: _isOnlyEmoji(message.text)
                    ? Text(
                        message.text,
                        style: TextStyle(
                          fontSize: _getEmojiFontSize(message.text),
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: isMe
                              ? LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.slate900,
                                    AppColors.slate800,
                                  ],
                                )
                              : null,
                          color: isMe ? null : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(20),
                            topRight: const Radius.circular(20),
                            bottomLeft: Radius.circular(isMe ? 20 : 4),
                            bottomRight: Radius.circular(isMe ? 4 : 20),
                          ),
                          border: !isMe
                              ? Border.all(
                                  color: AppColors.slate200, width: 1.5)
                              : null,
                          boxShadow: [
                            BoxShadow(
                              color: isMe
                                  ? AppColors.slate900.withOpacity(0.2)
                                  : Colors.black.withOpacity(0.06),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          message.text,
                          style: GoogleFonts.inter(
                            color: isMe ? Colors.white : AppColors.slate900,
                            fontSize: 15,
                            height: 1.5,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
              ),
              // Avatar de l'utilisateur actuel pour ses propres messages
              if (isMe && currentUser != null)
                Container(
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.only(left: 8, bottom: 2),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _hexToColor(currentUser.bannerColor),
                        _hexToColor(currentUser.bannerColor).withOpacity(0.8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      currentUser.emojiAvatar,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
            ],
          ),
          // Heure et coche en dehors de la bulle
          Padding(
            padding: EdgeInsets.only(
              top: 4,
              left: isMe ? 0 : 40,
              right: isMe ? 8 : 0,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat('HH:mm').format(message.timestamp),
                  style: GoogleFonts.inter(
                    color: AppColors.slate500,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  Icon(
                    message.isRead
                        ? Icons.done_all_rounded
                        : Icons.done_rounded,
                    size: 16,
                    color: message.isRead
                        ? const Color(0xFF0EA5E9) // Bleu clair
                        : AppColors.slate400,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Painter pour le fond avec motifs
class _ChatBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Couleur pour les icônes
    final iconPaint = Paint()
      ..color = const Color(0xFFD9D2C6).withOpacity(0.4)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = const Color(0xFFD9D2C6).withOpacity(0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    const spacing = 70.0;
    const iconSize = 18.0;

    // Créer une mosaïque d'icônes de chat
    for (double y = 0; y < size.height + spacing; y += spacing) {
      for (double x = 0; x < size.width + spacing; x += spacing) {
        final offset = Offset(
          x + (y % (spacing * 2) == 0 ? spacing / 2 : 0),
          y,
        );

        // Dessiner des icônes de chat (bulles de message)
        _drawChatBubbleIcon(canvas, offset, iconSize, iconPaint, strokePaint);
      }
    }
  }

  void _drawChatBubbleIcon(
    Canvas canvas,
    Offset position,
    double size,
    Paint fillPaint,
    Paint strokePaint,
  ) {
    // Dessiner une bulle de message stylisée
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: position,
        width: size * 1.6,
        height: size,
      ),
      const Radius.circular(8),
    );

    canvas.drawRRect(rect, fillPaint);
    canvas.drawRRect(rect, strokePaint);

    // Ajouter une petite pointe à la bulle
    final trianglePath = Path();
    trianglePath.moveTo(position.dx - size * 0.5, position.dy + size * 0.3);
    trianglePath.lineTo(position.dx - size * 0.7, position.dy + size * 0.5);
    trianglePath.lineTo(position.dx - size * 0.5, position.dy + size * 0.5);
    trianglePath.close();

    canvas.drawPath(trianglePath, fillPaint);
    canvas.drawPath(trianglePath, strokePaint);

    // Ajouter quelques petits points dans la bulle (effet de texte)
    final dotPaint = Paint()
      ..color = const Color(0xFFD9D2C6).withOpacity(0.5)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
        Offset(position.dx - size * 0.3, position.dy), 1.5, dotPaint);
    canvas.drawCircle(Offset(position.dx, position.dy), 1.5, dotPaint);
    canvas.drawCircle(
        Offset(position.dx + size * 0.3, position.dy), 1.5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
