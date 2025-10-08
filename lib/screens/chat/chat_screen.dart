import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../models/user_model.dart';
import '../../models/message_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/chat_service.dart';
import '../../utils/constants.dart';
import '../../widgets/emoji_message_picker.dart';
import '../../widgets/chat_background_selector.dart';
import '../../widgets/voice_message_recorder.dart';
import '../../widgets/voice_message_player.dart';
import '../../widgets/reaction_selector.dart';
import '../../widgets/reaction_display.dart';
import '../../utils/chat_background_patterns.dart';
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
  final Set<String> _selectedMessages = {};
  bool _isSelectionMode = false;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _markAsRead();
    _messageController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final hasText = _messageController.text.trim().isNotEmpty;
    if (hasText != _hasText) {
      setState(() {
        _hasText = hasText;
      });
    }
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

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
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

  void _showVoiceRecorder() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => VoiceMessageRecorder(
        onVoiceMessageRecorded: (text, duration) async {
          if (text.isNotEmpty) {
            final currentUser = context.read<AuthProvider>().currentUser;
            if (currentUser != null) {
              await _chatService.sendMessage(
                conversationId: widget.conversationId,
                senderId: currentUser.uid,
                text: text,
                type: 'voice',
                duration: duration,
              );
              _scrollToBottom();
            }
          }
        },
      ),
    );
  }

  void _toggleMessageSelection(String messageId) {
    setState(() {
      if (_selectedMessages.contains(messageId)) {
        _selectedMessages.remove(messageId);
        if (_selectedMessages.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedMessages.add(messageId);
        _isSelectionMode = true;
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _selectedMessages.clear();
      _isSelectionMode = false;
    });
  }

  void _copySelectedMessages(List<MessageModel> allMessages) {
    final selectedTexts = allMessages
        .where((msg) => _selectedMessages.contains(msg.id))
        .map((msg) => msg.text)
        .join('\n');

    if (selectedTexts.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: selectedTexts));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_selectedMessages.length} message${_selectedMessages.length > 1 ? 's' : ''} copié${_selectedMessages.length > 1 ? 's' : ''}',
            style: GoogleFonts.inter(color: Colors.white),
          ),
          backgroundColor: AppColors.slate800,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
      _exitSelectionMode();
    }
  }

  void _deleteSelectedMessages() {
    showDialog(
      context: context,
      builder: (context) {
        final isDark = context.watch<ThemeProvider>().isDarkMode;
        return AlertDialog(
          backgroundColor: isDark ? DarkColors.surface : Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Supprimer les messages',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              color: ThemeColors.textPrimary(isDark),
            ),
          ),
          content: Text(
            'Voulez-vous supprimer ${_selectedMessages.length} message${_selectedMessages.length > 1 ? 's' : ''} ?',
            style: GoogleFonts.inter(color: ThemeColors.textSecondary(isDark)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Annuler',
                style: GoogleFonts.inter(
                  color: ThemeColors.textSecondary(isDark),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                // Supprimer les messages de Firestore
                for (String messageId in _selectedMessages) {
                  await FirebaseFirestore.instance
                      .collection('messages')
                      .doc(messageId)
                      .delete();
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Messages supprimés',
                      style: GoogleFonts.inter(color: Colors.white),
                    ),
                    backgroundColor: Colors.red.shade700,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    margin: const EdgeInsets.all(16),
                    duration: const Duration(seconds: 2),
                  ),
                );
                _exitSelectionMode();
              },
              child: Text(
                'Supprimer',
                style: GoogleFonts.inter(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Color _getChatBackgroundColor(String background, bool isDark) {
    switch (background) {
      case 'dark':
        return const Color(0xFF000000);
      case 'slate':
        return isDark ? AppColors.slate900 : AppColors.slate100;
      case 'blue':
        return isDark ? const Color(0xFF0C4A6E) : const Color(0xFFE0F2FE);
      case 'purple':
        return isDark ? const Color(0xFF581C87) : const Color(0xFFF3E8FF);
      case 'green':
        return isDark ? const Color(0xFF14532D) : const Color(0xFFDCFCE7);
      case 'rose':
        return isDark ? const Color(0xFF881337) : const Color(0xFFFFE4E6);
      case 'amber':
        return isDark ? const Color(0xFF78350F) : const Color(0xFFFEF3C7);
      default: // 'default'
        return isDark ? const Color(0xFF0A0F1A) : const Color(0xFFECE5DD);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.read<AuthProvider>().currentUser;
    final isDark = context.watch<ThemeProvider>().isDarkMode;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .snapshots(),
      builder: (context, userSnapshot) {
        String userBgColor = 'default';
        String userBgPattern = 'none';
        if (userSnapshot.hasData && userSnapshot.data!.data() != null) {
          final data = userSnapshot.data!.data() as Map<String, dynamic>;
          userBgColor = data['chatBackground'] ?? 'default';
          userBgPattern = data['chatBackgroundPattern'] ?? 'none';
          print('Fond actuel: couleur=$userBgColor, motif=$userBgPattern');
        }

        return WillPopScope(
          onWillPop: () async {
            if (_isSelectionMode) {
              _exitSelectionMode();
              return false;
            }
            return true;
          },
          child: Scaffold(
            backgroundColor: _getChatBackgroundColor(userBgColor, isDark),
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(70),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [DarkColors.surface, DarkColors.background]
                        : [Colors.white, AppColors.slate50],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: SafeArea(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: _isSelectionMode
                        ? Row(
                            children: [
                              IconButton(
                                icon: Icon(Icons.close,
                                    color: ThemeColors.textPrimary(isDark)),
                                onPressed: _exitSelectionMode,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${_selectedMessages.length}',
                                style: GoogleFonts.poppins(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: ThemeColors.textPrimary(isDark),
                                ),
                              ),
                              const Spacer(),
                              StreamBuilder<List<MessageModel>>(
                                stream: _chatService
                                    .getMessages(widget.conversationId),
                                builder: (context, msgSnapshot) {
                                  return IconButton(
                                    icon: Icon(Icons.copy,
                                        color: ThemeColors.textPrimary(isDark)),
                                    onPressed: msgSnapshot.hasData
                                        ? () => _copySelectedMessages(
                                            msgSnapshot.data!)
                                        : null,
                                  );
                                },
                              ),
                              IconButton(
                                icon:
                                    const Icon(Icons.delete, color: Colors.red),
                                onPressed: _deleteSelectedMessages,
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              IconButton(
                                icon: Icon(Icons.arrow_back_ios,
                                    color: ThemeColors.textPrimary(isDark),
                                    size: 20),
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
                                        builder: (context) => UserProfileView(
                                            userId: widget.otherUser.uid),
                                      ),
                                    );
                                  },
                                  child: Row(
                                    children: [
                                      // Avatar avec effet de brillance
                                      Container(
                                        width: 50,
                                        height: 50,
                                        padding: const EdgeInsets.all(2.5),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              _hexToColor(
                                                  widget.otherUser.bannerColor),
                                              _hexToColor(widget
                                                      .otherUser.bannerColor)
                                                  .withOpacity(0.8),
                                            ],
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(25),
                                          boxShadow: [
                                            BoxShadow(
                                              color: isDark
                                                  ? Colors.black
                                                      .withOpacity(0.4)
                                                  : _hexToColor(widget.otherUser
                                                          .bannerColor)
                                                      .withOpacity(0.3),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(22.5),
                                          ),
                                          child: Center(
                                            child: Text(
                                              widget.otherUser.emojiAvatar,
                                              style:
                                                  const TextStyle(fontSize: 26),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              widget.otherUser.fullName,
                                              style: GoogleFonts.poppins(
                                                fontSize: 17,
                                                fontWeight: FontWeight.bold,
                                                color: ThemeColors.textPrimary(
                                                    isDark),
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
                                                  return const SizedBox
                                                      .shrink();
                                                }
                                                final user =
                                                    UserModel.fromFirestore(
                                                        snapshot.data!);

                                                String statusText;
                                                Color statusColor;

                                                if (user.isOnline) {
                                                  statusText = 'En ligne';
                                                  statusColor =
                                                      Colors.green.shade700;
                                                } else if (user.lastSeen !=
                                                    null) {
                                                  final now = DateTime.now();
                                                  final difference =
                                                      now.difference(
                                                          user.lastSeen!);

                                                  if (difference.inMinutes <
                                                      1) {
                                                    statusText =
                                                        'Vu(e) à l\'instant';
                                                  } else if (difference
                                                          .inMinutes <
                                                      60) {
                                                    statusText =
                                                        'Vu(e) il y a ${difference.inMinutes}min';
                                                  } else if (difference
                                                          .inHours <
                                                      24) {
                                                    statusText =
                                                        'Vu(e) à ${DateFormat('HH:mm').format(user.lastSeen!)}';
                                                  } else if (difference.inDays <
                                                      7) {
                                                    statusText =
                                                        'Vu(e) il y a ${difference.inDays}j';
                                                  } else {
                                                    statusText =
                                                        'Vu(e) le ${DateFormat('dd/MM').format(user.lastSeen!)}';
                                                  }
                                                  statusColor =
                                                      ThemeColors.textSecondary(
                                                          isDark);
                                                } else {
                                                  statusText = 'Hors ligne';
                                                  statusColor =
                                                      ThemeColors.textSecondary(
                                                          isDark);
                                                }

                                                return Row(
                                                  children: [
                                                    if (user.isOnline) ...[
                                                      Container(
                                                        width: 8,
                                                        height: 8,
                                                        decoration:
                                                            const BoxDecoration(
                                                          color: Colors.green,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                    ],
                                                    Flexible(
                                                      child: Text(
                                                        statusText,
                                                        style:
                                                            GoogleFonts.inter(
                                                          fontSize: 12,
                                                          color: statusColor,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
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
                              // Actions - Menu avec options
                              PopupMenuButton<String>(
                                icon: Icon(Icons.more_vert,
                                    color: ThemeColors.textSecondary(isDark)),
                                color:
                                    isDark ? DarkColors.surface : Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                onSelected: (value) {
                                  switch (value) {
                                    case 'profile':
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => UserProfileView(
                                              userId: widget.otherUser.uid),
                                        ),
                                      );
                                      break;
                                    case 'clear':
                                      _showClearChatDialog(context);
                                      break;
                                    case 'mute':
                                      _showSnackBar(
                                          context, 'Notifications désactivées');
                                      break;
                                    case 'background':
                                      _showBackgroundSelector(context);
                                      break;
                                    case 'report':
                                      _showSnackBar(
                                          context, 'Signalement envoyé');
                                      break;
                                  }
                                },
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    value: 'profile',
                                    child: Row(
                                      children: [
                                        Icon(Icons.person_outline,
                                            size: 20,
                                            color: ThemeColors.textSecondary(
                                                isDark)),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Voir le profil',
                                          style: GoogleFonts.inter(
                                            color:
                                                ThemeColors.textPrimary(isDark),
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'background',
                                    child: Row(
                                      children: [
                                        Icon(Icons.palette_outlined,
                                            size: 20,
                                            color: ThemeColors.textSecondary(
                                                isDark)),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Personnaliser fond',
                                          style: GoogleFonts.inter(
                                            color:
                                                ThemeColors.textPrimary(isDark),
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'mute',
                                    child: Row(
                                      children: [
                                        Icon(Icons.notifications_off_outlined,
                                            size: 20,
                                            color: ThemeColors.textSecondary(
                                                isDark)),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Désactiver notifications',
                                          style: GoogleFonts.inter(
                                            color:
                                                ThemeColors.textPrimary(isDark),
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'clear',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete_outline,
                                            size: 20,
                                            color: Colors.orange.shade700),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Effacer la conversation',
                                          style: GoogleFonts.inter(
                                            color: Colors.orange.shade700,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'report',
                                    child: Row(
                                      children: [
                                        const Icon(Icons.flag_outlined,
                                            size: 20, color: Colors.red),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Signaler',
                                          style: GoogleFonts.inter(
                                            color: Colors.red,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
            body: Column(
              children: [
                // Messages avec fond personnalisé
                Expanded(
                  child: Stack(
                    children: [
                      // Motif de fond (si sélectionné)
                      if (userBgPattern != 'none')
                        Positioned.fill(
                          child: CustomPaint(
                            painter:
                                getChatBackgroundPainter(userBgPattern, isDark),
                          ),
                        ),
                      // Messages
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
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 40),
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
                            return const Center(
                                child: CircularProgressIndicator());
                          }

                          final messages = snapshot.data!;

                          // Mettre à jour la fonction de copie avec les messages actuels
                          if (_isSelectionMode) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              // On stocke les messages pour la copie
                            });
                          }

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
                              final isMe = message.senderId == currentUser.uid;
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
                                    _buildMessageBubble(message, isMe, isDark),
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

                // Input avec design premium
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? [
                              DarkColors.surface,
                              DarkColors.background.withOpacity(0.95),
                            ]
                          : [
                              Colors.white,
                              AppColors.slate50.withOpacity(0.8),
                            ],
                    ),
                    border: Border(
                      top: BorderSide(
                        color: isDark
                            ? Colors.white.withOpacity(0.05)
                            : AppColors.slate200,
                        width: 1,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(isDark ? 0.4 : 0.08),
                        blurRadius: 20,
                        offset: const Offset(0, -4),
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Bouton emoji ultra-stylisé
                        Container(
                          margin: const EdgeInsets.only(right: 12, bottom: 2),
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: isDark
                                  ? [
                                      DarkColors.surfaceLight,
                                      DarkColors.border,
                                    ]
                                  : [
                                      AppColors.slate100,
                                      AppColors.slate200.withOpacity(0.8),
                                    ],
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withOpacity(0.1)
                                  : Colors.black.withOpacity(0.05),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    (isDark ? Colors.black : AppColors.slate400)
                                        .withOpacity(isDark ? 0.4 : 0.2),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _showEmojiPicker,
                              borderRadius: BorderRadius.circular(24),
                              child: const Center(
                                child: Text(
                                  '😊',
                                  style: TextStyle(fontSize: 26),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Champ de texte ultra-moderne
                        Expanded(
                          child: Container(
                            constraints: const BoxConstraints(maxHeight: 120),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark
                                    ? [
                                        DarkColors.surfaceLight
                                            .withOpacity(0.6),
                                        DarkColors.surfaceLight
                                            .withOpacity(0.4),
                                      ]
                                    : [
                                        Colors.white,
                                        AppColors.slate50,
                                      ],
                              ),
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withOpacity(0.1)
                                    : AppColors.slate300,
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: (isDark
                                          ? Colors.black
                                          : AppColors.slate300)
                                      .withOpacity(isDark ? 0.3 : 0.15),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: TextField(
                              controller: _messageController,
                              maxLines: null,
                              textCapitalization: TextCapitalization.sentences,
                              style: GoogleFonts.inter(
                                color: ThemeColors.textPrimary(isDark),
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Écrivez votre message...',
                                hintStyle: GoogleFonts.inter(
                                  color: ThemeColors.textSecondary(isDark),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                ),
                                filled: false,
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                  vertical: 14,
                                ),
                              ),
                              onSubmitted: (_) => _sendMessage(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Bouton dynamique : vocal si vide, send si texte
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          transitionBuilder: (child, animation) {
                            return ScaleTransition(
                              scale: animation,
                              child: child,
                            );
                          },
                          child: _hasText
                              ? Container(
                                  key: const ValueKey('send'),
                                  margin: const EdgeInsets.only(bottom: 2),
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        AppColors.slate900,
                                        AppColors.slate700,
                                      ],
                                    ),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.15),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            AppColors.slate900.withOpacity(0.5),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                      BoxShadow(
                                        color:
                                            AppColors.slate700.withOpacity(0.3),
                                        blurRadius: 20,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: _sendMessage,
                                      borderRadius: BorderRadius.circular(24),
                                      child: const Center(
                                        child: Icon(
                                          Icons.send_rounded,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : Container(
                                  key: const ValueKey('voice'),
                                  margin: const EdgeInsets.only(bottom: 2),
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Colors.red.shade400,
                                        Colors.red.shade600,
                                      ],
                                    ),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.2),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.red.withOpacity(0.4),
                                        blurRadius: 12,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: _showVoiceRecorder,
                                      borderRadius: BorderRadius.circular(24),
                                      child: const Center(
                                        child: Icon(
                                          Icons.mic,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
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

  Widget _buildMessageBubble(MessageModel message, bool isMe, bool isDark) {
    final currentUser = context.read<AuthProvider>().currentUser!;
    final isSelected = _selectedMessages.contains(message.id);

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
              // Checkbox de sélection (à gauche pour messages reçus)
              if (!isMe && _isSelectionMode)
                Container(
                  margin: const EdgeInsets.only(right: 8, bottom: 2),
                  child: Checkbox(
                    value: isSelected,
                    onChanged: (_) => _toggleMessageSelection(message.id),
                    activeColor: AppColors.slate700,
                    shape: const CircleBorder(),
                  ),
                ),
              if (!isMe && !_isSelectionMode)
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
                child: GestureDetector(
                  onLongPress: () => _toggleMessageSelection(message.id),
                  onTap: _isSelectionMode
                      ? () => _toggleMessageSelection(message.id)
                      : null,
                  onDoubleTap: !isMe
                      ? () {
                          if (!_isSelectionMode) {
                            _toggleReaction(message.id, '❤️', currentUser.uid);
                          }
                        }
                      : null,
                  child: Opacity(
                    opacity: isSelected ? 0.7 : 1.0,
                    child: Stack(
                      children: [
                        message.type == 'voice'
                            ? VoiceMessagePlayer(
                                text: message.text,
                                duration: message.duration ?? 0,
                                isMe: isMe,
                                isDark: isDark,
                              )
                            : _isOnlyEmoji(message.text)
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
                                              colors: isDark
                                                  ? [
                                                      AppColors.slate600,
                                                      AppColors.slate700,
                                                    ]
                                                  : [
                                                      AppColors.slate900,
                                                      AppColors.slate800,
                                                    ],
                                            )
                                          : null,
                                      color: isMe
                                          ? null
                                          : (isDark
                                              ? AppColors.slate800
                                              : Colors.white),
                                      borderRadius: BorderRadius.only(
                                        topLeft: const Radius.circular(20),
                                        topRight: const Radius.circular(20),
                                        bottomLeft:
                                            Radius.circular(isMe ? 20 : 4),
                                        bottomRight:
                                            Radius.circular(isMe ? 4 : 20),
                                      ),
                                      border: isSelected
                                          ? Border.all(
                                              color: AppColors.slate700,
                                              width: 3,
                                            )
                                          : (!isMe
                                              ? Border.all(
                                                  color: isDark
                                                      ? AppColors.slate700
                                                      : AppColors.slate200,
                                                  width: 1.5)
                                              : (isDark
                                                  ? Border.all(
                                                      color: AppColors.slate500
                                                          .withOpacity(0.4),
                                                      width: 1.5)
                                                  : null)),
                                      boxShadow: [
                                        BoxShadow(
                                          color: isMe
                                              ? (isDark
                                                  ? Colors.black
                                                      .withOpacity(0.3)
                                                  : AppColors.slate900
                                                      .withOpacity(0.2))
                                              : Colors.black.withOpacity(
                                                  isDark ? 0.15 : 0.06),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      message.text,
                                      style: GoogleFonts.inter(
                                        color: isMe
                                            ? Colors.white
                                            : ThemeColors.textPrimary(isDark),
                                        fontSize: 15,
                                        height: 1.5,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ),
                        // Indicateur de sélection
                        if (isSelected)
                          Positioned(
                            top: 8,
                            right: isMe ? 8 : null,
                            left: !isMe ? 8 : null,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.slate700,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.3),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              // Avatar de l'utilisateur actuel pour ses propres messages
              if (isMe && !_isSelectionMode)
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(currentUser.uid)
                      .snapshots(),
                  builder: (context, userSnapshot) {
                    if (!userSnapshot.hasData) {
                      return const SizedBox(width: 36, height: 36);
                    }
                    final userData =
                        UserModel.fromFirestore(userSnapshot.data!);

                    return Container(
                      width: 36,
                      height: 36,
                      margin: const EdgeInsets.only(left: 8, bottom: 2),
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            _hexToColor(userData.bannerColor),
                            _hexToColor(userData.bannerColor).withOpacity(0.8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: isDark
                                ? Colors.black.withOpacity(0.5)
                                : _hexToColor(userData.bannerColor)
                                    .withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                        border: isDark
                            ? Border.all(
                                color: Colors.white.withOpacity(0.2),
                                width: 1.5,
                              )
                            : null,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child: Text(
                            userData.emojiAvatar,
                            style: const TextStyle(fontSize: 18),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              // Checkbox de sélection (à droite pour mes messages)
              if (isMe && _isSelectionMode)
                Container(
                  margin: const EdgeInsets.only(left: 8, bottom: 2),
                  child: Checkbox(
                    value: isSelected,
                    onChanged: (_) => _toggleMessageSelection(message.id),
                    activeColor: AppColors.slate700,
                    shape: const CircleBorder(),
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
                if (!_isSelectionMode && !isMe) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _showReactionSelector(message.id),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: (isDark
                                ? DarkColors.surfaceLight
                                : AppColors.slate100)
                            .withOpacity(0.8),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: ThemeColors.border(isDark),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Icons.add_reaction_outlined,
                        size: 14,
                        color: ThemeColors.textSecondary(isDark),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Afficher les réactions
          if (message.reactions.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(
                top: 8,
                left: isMe ? 0 : 40,
                right: isMe ? 44 : 0,
              ),
              child: ReactionDisplay(
                reactions: message.reactions,
                currentUserId: currentUser.uid,
                isDark: isDark,
                onReactionTap: (emoji) =>
                    _toggleReaction(message.id, emoji, currentUser.uid),
              ),
            ),
        ],
      ),
    );
  }

  void _showReactionSelector(String messageId) async {
    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser == null) return;

    // Afficher en overlay au-dessus du message
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          // Fond transparent cliquable pour fermer
          GestureDetector(
            onTap: () => overlayEntry.remove(),
            child: Container(
              color: Colors.transparent,
            ),
          ),
          // Sélecteur de réaction au centre
          Center(
            child: ReactionSelector(
              onReactionSelected: (emoji) async {
                overlayEntry.remove();
                await Future.delayed(const Duration(milliseconds: 100));
                _toggleReaction(messageId, emoji, currentUser.uid);
              },
            ),
          ),
        ],
      ),
    );

    overlay.insert(overlayEntry);
  }

  Future<void> _toggleReaction(
      String messageId, String emoji, String userId) async {
    print('_toggleReaction appelée: emoji=$emoji, messageId=$messageId');
    try {
      await _chatService.toggleReaction(
        messageId: messageId,
        userId: userId,
        emoji: emoji,
      );
      print('Toggle reaction terminé');
    } catch (e) {
      print('Erreur toggle reaction: $e');
    }
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(color: Colors.white),
        ),
        backgroundColor: AppColors.slate800,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showBackgroundSelector(BuildContext context) {
    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser == null) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ChatBackgroundSelector(
        currentBackground: currentUser.chatBackground,
        currentPattern: currentUser.chatBackgroundPattern,
        onBackgroundSelected: (background, pattern) async {
          try {
            print('Sauvegarde: couleur=$background, motif=$pattern');
            await FirebaseFirestore.instance
                .collection('users')
                .doc(currentUser.uid)
                .update({
              'chatBackground': background,
              'chatBackgroundPattern': pattern,
            });

            if (context.mounted) {
              _showSnackBar(context, 'Fond: $background, Motif: $pattern');
            }
          } catch (e) {
            print('Erreur sauvegarde: $e');
            if (context.mounted) {
              _showSnackBar(context, 'Erreur: $e');
            }
          }
        },
      ),
    );
  }

  void _showClearChatDialog(BuildContext context) {
    final isDark = context.read<ThemeProvider>().isDarkMode;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? DarkColors.surface : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Effacer la conversation',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: ThemeColors.textPrimary(isDark),
          ),
        ),
        content: Text(
          'Voulez-vous vraiment effacer tous les messages de cette conversation ? Cette action est irréversible.',
          style: GoogleFonts.inter(
            color: ThemeColors.textSecondary(isDark),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Annuler',
              style: GoogleFonts.inter(
                color: ThemeColors.textSecondary(isDark),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showSnackBar(context, 'Conversation effacée');
              // TODO: Implémenter la suppression des messages
            },
            child: Text(
              'Effacer',
              style: GoogleFonts.inter(
                color: Colors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
