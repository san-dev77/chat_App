import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../models/user_model.dart';
import '../../models/message_model.dart';
import '../../models/view_once_message_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/chat_service.dart';
import '../../services/view_once_service.dart';
import '../../services/block_service.dart';
import '../../utils/constants.dart';
import '../../widgets/emoji_message_picker.dart';
import '../../widgets/chat_background_selector.dart';
import '../../widgets/reaction_selector.dart';
import '../../widgets/reaction_display.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/linkable_text.dart';
import '../../widgets/view_once_message_bubble.dart';
import '../../utils/chat_background_patterns.dart';
import '../profile/user_profile_view.dart';
import '../view_once/image_preview_screen.dart';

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
  final _viewOnceService = ViewOnceService();
  final _imagePicker = ImagePicker();
  final Set<String> _selectedMessages = {};
  bool _isSelectionMode = false;
  bool _hasText = false;
  OverlayEntry? _activeReactionOverlay;
  MessageModel? _replyingToMessage;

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
    _activeReactionOverlay?.remove();
    _activeReactionOverlay = null;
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
    final replyTo = _replyingToMessage;

    _messageController.clear();
    setState(() {
      _replyingToMessage = null;
    });

    try {
      await _chatService.sendMessage(
        conversationId: widget.conversationId,
        senderId: currentUser.uid,
        text: text,
        replyToId: replyTo?.id,
        replyToText: replyTo?.text,
        replyToSenderId: replyTo?.senderId,
      );
    } catch (e) {
      print('Erreur envoi: $e');
    }
  }

  Future<void> _sendViewOnceImage() async {
    try {
      // Capturer les valeurs AVANT toute opération async
      final authProvider = context.read<AuthProvider>();
      final currentUserId = authProvider.currentUser?.uid;

      if (currentUserId == null) return;

      // 1. Choisir une image
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (pickedFile == null) return;
      if (!mounted) return;

      final imageFile = File(pickedFile.path);
      final conversationId = widget.conversationId;
      final otherUserId = widget.otherUser.uid;

      // 2. Ouvrir l'écran de prévisualisation/recadrage
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ImagePreviewScreen(
            imageFile: imageFile,
            onSend: (File finalImage) async {
              Navigator.pop(context); // Fermer la prévisualisation

              // 3. Envoyer l'image (le message s'affichera automatiquement dans le chat via le stream)
              try {
                await _viewOnceService.sendViewOnceImage(
                  conversationId: conversationId,
                  senderId: currentUserId,
                  receiverId: otherUserId,
                  imageFile: finalImage,
                  isVoiceConversation: false,
                );
              } catch (e) {
                print('Erreur envoi vue unique: $e');
              }
            },
          ),
        ),
      );
    } catch (e) {
      print('Erreur _sendViewOnceImage: $e');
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
          backgroundColor: BrandColors.blueRoyal,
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

  void _deleteSelectedMessages() async {
    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser == null) return;

    final messageCount = _selectedMessages.length;
    final messageIds = _selectedMessages.toList();
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final isDark = context.read<ThemeProvider>().isDarkMode;

    // Vérifier si tous les messages sélectionnés sont envoyés par l'utilisateur actuel
    bool canDeleteForEveryone = true;
    try {
      for (final messageId in messageIds) {
        final doc = await FirebaseFirestore.instance
            .collection('messages')
            .doc(messageId)
            .get();
        if (doc.exists) {
          final msg = MessageModel.fromFirestore(doc);
          if (msg.senderId != currentUser.uid) {
            canDeleteForEveryone = false;
            break;
          }
        }
      }
    } catch (e) {
      print('Erreur vérification messages: $e');
      canDeleteForEveryone = false;
    }

    bool deleteForEveryone = false;

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: isDark ? DarkColors.surface : Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  Icon(Icons.delete_outline, color: Colors.orange, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Supprimer',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        color: ThemeColors.textPrimary(isDark),
                        fontSize: 18,
                      ),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Supprimer $messageCount message${messageCount > 1 ? 's' : ''} ?',
                    style: GoogleFonts.inter(
                      color: ThemeColors.textPrimary(isDark),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Option 1: Supprimer pour moi
                  GestureDetector(
                    onTap: () => setState(() => deleteForEveryone = false),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: !deleteForEveryone
                            ? (isDark
                                ? BrandColors.blueElectric.withOpacity(0.2)
                                : AppColors.slate100)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: !deleteForEveryone
                              ? BrandColors.blueElectric
                              : (isDark
                                  ? AppColors.slate700
                                  : AppColors.slate300),
                          width: !deleteForEveryone ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            !deleteForEveryone
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: !deleteForEveryone
                                ? BrandColors.blueElectric
                                : ThemeColors.textSecondary(isDark),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Supprimer pour moi',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: ThemeColors.textPrimary(isDark),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (canDeleteForEveryone) ...[
                    const SizedBox(width: 10),

                    // Option 2: Supprimer pour tout le monde (seulement si tous les messages sont de moi)
                    GestureDetector(
                      onTap: () => setState(() => deleteForEveryone = true),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: deleteForEveryone
                              ? Colors.red.withOpacity(0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: deleteForEveryone
                                ? Colors.red
                                : (isDark
                                    ? AppColors.slate700
                                    : AppColors.slate300),
                            width: deleteForEveryone ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              deleteForEveryone
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              color: deleteForEveryone
                                  ? Colors.red
                                  : ThemeColors.textSecondary(isDark),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Supprimer pour tout le monde',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: deleteForEveryone
                                      ? Colors.red
                                      : ThemeColors.textPrimary(isDark),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                  ),
                  child: Text(
                    'Annuler',
                    style: GoogleFonts.inter(
                      color: ThemeColors.textSecondary(isDark),
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(dialogContext);

                    if (deleteForEveryone) {
                      // Supprimer pour tout le monde
                      await _chatService.deleteMessages(
                        messageIds: messageIds,
                        userId: currentUser.uid,
                      );
                    } else {
                      // Masquer pour moi uniquement
                      await _hideMessages(messageIds, currentUser.uid);
                    }

                    if (!mounted) return;
                    _exitSelectionMode();

                    scaffoldMessenger.showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            const Icon(Icons.check_circle, color: Colors.white),
                            const SizedBox(width: 12),
                            Text(
                              '$messageCount message${messageCount > 1 ? 's' : ''} ${deleteForEveryone ? 'supprimé' : 'masqué'}${messageCount > 1 ? 's' : ''}',
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        backgroundColor: Colors.green,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        margin: const EdgeInsets.all(16),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Supprimer',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _hideMessages(List<String> messageIds, String userId) async {
    try {
      for (final messageId in messageIds) {
        await FirebaseFirestore.instance
            .collection('messages')
            .doc(messageId)
            .update({
          'hiddenBy': FieldValue.arrayUnion([userId]),
        });
      }
    } catch (e) {
      print('Erreur masquage messages: $e');
    }
  }

  Color _getChatBackgroundColor(String background, bool isDark) {
    switch (background) {
      case 'dark':
        return const Color(0xFF000000);
      case 'slate':
        return isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
      case 'blue':
        return isDark ? const Color(0xFF1E3A8A) : const Color(0xFFDBEAFE);
      case 'indigo':
        return isDark ? const Color(0xFF312E81) : const Color(0xFFE0E7FF);
      case 'purple':
        return isDark ? const Color(0xFF6B21A8) : const Color(0xFFF3E8FF);
      case 'pink':
        return isDark ? const Color(0xFF831843) : const Color(0xFFFCE7F3);
      case 'red':
        return isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFEE2E2);
      case 'green':
        return isDark ? const Color(0xFF166534) : const Color(0xFFD1FAE5);
      case 'teal':
        return isDark ? const Color(0xFF115E59) : const Color(0xFFCCFBF1);
      case 'cyan':
        return isDark ? const Color(0xFF155E75) : const Color(0xFFCFFAFE);
      case 'rose':
        return isDark ? const Color(0xFF9F1239) : const Color(0xFFFFE4E9);
      case 'amber':
        return isDark ? const Color(0xFF92400E) : const Color(0xFFFEF3C7);
      case 'orange':
        return isDark ? const Color(0xFF9A3412) : const Color(0xFFFFEDD5);
      case 'yellow':
        return isDark ? const Color(0xFF854D0E) : const Color(0xFFFEF9C3);
      case 'lime':
        return isDark ? const Color(0xFF3F6212) : const Color(0xFFECFCCB);
      default: // 'default'
        return isDark ? const Color(0xFF0F172A) : const Color(0xFFECE5DD);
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
            // Fermer l'overlay de réaction si actif
            if (_activeReactionOverlay != null) {
              _activeReactionOverlay?.remove();
              _activeReactionOverlay = null;
              return false;
            }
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
                        ? [
                            DarkColors.surface,
                            DarkColors.surface.withBlue(25),
                          ]
                        : [
                            Colors.white,
                            BrandColors.blueElectric.withOpacity(0.03),
                          ],
                  ),
                  border: Border(
                    bottom: BorderSide(
                      color: isDark
                          ? Colors.white.withOpacity(0.08)
                          : AppColors.slate200,
                      width: 1.5,
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isDark
                          ? Colors.black.withOpacity(0.4)
                          : AppColors.slate900.withOpacity(0.06),
                      blurRadius: 15,
                      spreadRadius: 1,
                      offset: const Offset(0, 3),
                    ),
                    BoxShadow(
                      color: Colors.black.withOpacity(isDark ? 0.2 : 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 1),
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
                                  // Vérifier si un seul message est sélectionné et qu'il est de l'autre utilisateur
                                  final canReact = _selectedMessages.length ==
                                          1 &&
                                      msgSnapshot.hasData &&
                                      msgSnapshot.data!.any((msg) =>
                                          _selectedMessages.contains(msg.id) &&
                                          msg.senderId != currentUser.uid);

                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Bouton réaction rapide (uniquement si 1 message de l'autre user)
                                      if (canReact)
                                        IconButton(
                                          icon: Icon(
                                              Icons.add_reaction_outlined,
                                              color: BrandColors.blueElectric),
                                          onPressed: () {
                                            final selectedId =
                                                _selectedMessages.first;
                                            _showReactionSelector(selectedId);
                                          },
                                        ),
                                      IconButton(
                                        icon: Icon(Icons.copy,
                                            color: ThemeColors.textPrimary(
                                                isDark)),
                                        onPressed: msgSnapshot.hasData
                                            ? () => _copySelectedMessages(
                                                msgSnapshot.data!)
                                            : null,
                                      ),
                                    ],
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
                              // Avatar cliquable pour voir l'image
                              Container(
                                width: 50,
                                height: 50,
                                padding: const EdgeInsets.all(2.5),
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
                                  borderRadius: BorderRadius.circular(25),
                                  boxShadow: [
                                    BoxShadow(
                                      color: isDark
                                          ? Colors.black.withOpacity(0.4)
                                          : _hexToColor(
                                                  widget.otherUser.bannerColor)
                                              .withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: UserAvatar(
                                  user: widget.otherUser,
                                  size: 45,
                                  showOnlineIndicator: false,
                                  enableTap: true,
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Nom et infos cliquables pour voir le profil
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
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        widget.otherUser.fullName,
                                        style: GoogleFonts.poppins(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                          color:
                                              ThemeColors.textPrimary(isDark),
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
                                          final user = UserModel.fromFirestore(
                                              snapshot.data!);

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
                                            } else if (difference.inMinutes <
                                                60) {
                                              statusText =
                                                  'Vu(e) il y a ${difference.inMinutes}min';
                                            } else if (difference.inHours <
                                                24) {
                                              statusText =
                                                  'Vu(e) à ${DateFormat('HH:mm').format(user.lastSeen!)}';
                                            } else if (difference.inDays < 7) {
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
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          );
                                        },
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
                                    case 'mute':
                                      _showSnackBar(
                                          context, 'Notifications désactivées');
                                      break;
                                    case 'background':
                                      _showBackgroundSelector(context);
                                      break;
                                    case 'block':
                                      _blockUser(context);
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
                                    value: 'block',
                                    child: Row(
                                      children: [
                                        const Icon(Icons.block,
                                            size: 20, color: Colors.orange),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Bloquer',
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
                        stream: _chatService.getMessages(widget.conversationId,
                            userId: currentUser.uid),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            print('Erreur chat: ${snapshot.error}');
                            return Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.error_outline,
                                      size: 48,
                                      color: ThemeColors.textSecondary(isDark)),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Erreur de chargement',
                                    style: GoogleFonts.poppins(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: ThemeColors.textPrimary(isDark),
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
                                        color:
                                            ThemeColors.textSecondary(isDark),
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton(
                                    onPressed: () => Navigator.pop(context),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: BrandColors.bluePrimary,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      'Retour',
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.w600,
                                      ),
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
                                    width: 100,
                                    height: 100,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: isDark
                                            ? [
                                                DarkColors.surface,
                                                DarkColors.surfaceLight
                                              ]
                                            : [
                                                AppColors.slate100,
                                                AppColors.slate200
                                              ],
                                      ),
                                      borderRadius: BorderRadius.circular(50),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black
                                              .withOpacity(isDark ? 0.3 : 0.1),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: const Center(
                                      child: Text(
                                        '👋',
                                        style: TextStyle(fontSize: 50),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Text(
                                    'Commencez la conversation',
                                    style: GoogleFonts.poppins(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: ThemeColors.textPrimary(isDark),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 48),
                                    child: Text(
                                      'Envoyez votre premier message à ${widget.otherUser.fullName}',
                                      style: GoogleFonts.inter(
                                        fontSize: 15,
                                        color:
                                            ThemeColors.textSecondary(isDark),
                                        height: 1.5,
                                      ),
                                      textAlign: TextAlign.center,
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
                                    _buildSwipeableMessage(
                                        message, isMe, isDark),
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

                // Input style WhatsApp
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? [
                              DarkColors.surface,
                              DarkColors.surface.withBlue(20),
                            ]
                          : [
                              Colors.white,
                              AppColors.slate50,
                            ],
                    ),
                    border: Border(
                      top: BorderSide(
                        color: isDark
                            ? Colors.white.withOpacity(0.08)
                            : AppColors.slate200,
                        width: 1.5,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isDark
                            ? Colors.black.withOpacity(0.3)
                            : AppColors.slate900.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Prévisualisation de réponse
                      if (_replyingToMessage != null)
                        _buildReplyPreview(isDark),

                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        child: SafeArea(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              // Champ de texte avec emoji intégré
                              Expanded(
                                child: Container(
                                  constraints:
                                      const BoxConstraints(maxHeight: 100),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: isDark
                                          ? [
                                              DarkColors.surfaceLight,
                                              DarkColors.surfaceLight
                                                  .withBlue(15),
                                            ]
                                          : [
                                              Colors.white,
                                              AppColors.slate50,
                                            ],
                                    ),
                                    borderRadius: BorderRadius.circular(26),
                                    border: Border.all(
                                      color: isDark
                                          ? Colors.white.withOpacity(0.12)
                                          : AppColors.slate300,
                                      width: 1.8,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: isDark
                                            ? Colors.black.withOpacity(0.3)
                                            : AppColors.slate900
                                                .withOpacity(0.06),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      // Emoji intégré
                                      IconButton(
                                        onPressed: _showEmojiPicker,
                                        icon: const Text(
                                          '😊',
                                          style: TextStyle(fontSize: 24),
                                        ),
                                        padding: const EdgeInsets.all(8),
                                      ),
                                      // TextField
                                      Expanded(
                                        child: TextField(
                                          controller: _messageController,
                                          maxLines: null,
                                          textCapitalization:
                                              TextCapitalization.sentences,
                                          cursorColor: BrandColors.blueElectric,
                                          style: GoogleFonts.inter(
                                            color:
                                                ThemeColors.textPrimary(isDark),
                                            fontSize: 15,
                                          ),
                                          decoration: InputDecoration(
                                            hintText: 'Message',
                                            hintStyle: GoogleFonts.inter(
                                              color: ThemeColors.textSecondary(
                                                  isDark),
                                              fontSize: 15,
                                            ),
                                            border: InputBorder.none,
                                            contentPadding:
                                                const EdgeInsets.only(
                                              left: 0,
                                              right: 12,
                                              top: 12,
                                              bottom: 12,
                                            ),
                                          ),
                                          onSubmitted: (_) => _sendMessage(),
                                        ),
                                      ),
                                      // Bouton trombone (vue unique)
                                      IconButton(
                                        icon: const Icon(
                                            Icons.attach_file_rounded),
                                        onPressed: _sendViewOnceImage,
                                        color: isDark
                                            ? Colors.white70
                                            : AppColors.slate600,
                                        tooltip:
                                            'Envoyer une photo en vue unique',
                                        iconSize: 22,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              // Bouton send amélioré
                              TweenAnimationBuilder<double>(
                                duration: const Duration(milliseconds: 300),
                                tween: Tween(
                                    begin: 0.0, end: _hasText ? 1.0 : 0.0),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, child) {
                                  return Transform.scale(
                                    scale: 0.9 + (0.1 * value),
                                    child: Container(
                                      width: 50,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        gradient: _hasText
                                            ? LinearGradient(
                                                colors: [
                                                  BrandColors.blueElectric,
                                                  BrandColors.blueRoyal,
                                                ],
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                              )
                                            : null,
                                        color: !_hasText
                                            ? (isDark
                                                ? AppColors.slate700
                                                : AppColors.slate300)
                                            : null,
                                        shape: BoxShape.circle,
                                        boxShadow: _hasText
                                            ? [
                                                BoxShadow(
                                                  color: BrandColors
                                                      .blueElectric
                                                      .withOpacity(0.5),
                                                  blurRadius: 12,
                                                  spreadRadius: 1,
                                                  offset: const Offset(0, 3),
                                                ),
                                                BoxShadow(
                                                  color: BrandColors.blueRoyal
                                                      .withOpacity(0.3),
                                                  blurRadius: 20,
                                                  spreadRadius: 2,
                                                  offset: const Offset(0, 6),
                                                ),
                                              ]
                                            : [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withOpacity(0.1),
                                                  blurRadius: 4,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ],
                                      ),
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          onTap: _hasText ? _sendMessage : null,
                                          borderRadius:
                                              BorderRadius.circular(25),
                                          child: Center(
                                            child: Icon(
                                              Icons.send_rounded,
                                              color: _hasText
                                                  ? Colors.white
                                                  : (isDark
                                                      ? Colors.white54
                                                      : AppColors.slate500),
                                              size: 22,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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
                color: AppColors.slate100,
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
    if (emojiCount == 1) return 48;
    if (emojiCount == 2) return 42;
    if (emojiCount <= 4) return 36;
    return 30;
  }

  Widget _buildQuotedMessage(String replyToId, String quotedText,
      String quotedSenderId, bool isMe, bool isDark) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('messages')
          .doc(replyToId)
          .snapshots(),
      builder: (context, messageSnapshot) {
        // Vérifier si le message original existe et s'il est supprimé
        bool isOriginalDeleted = false;
        final currentUserId = context.read<AuthProvider>().currentUser!.uid;

        if (messageSnapshot.hasData && messageSnapshot.data!.exists) {
          final originalMsg = MessageModel.fromFirestore(messageSnapshot.data!);
          // Vérifier si supprimé pour tout le monde OU masqué pour l'utilisateur actuel
          isOriginalDeleted =
              originalMsg.isDeleted || originalMsg.isHiddenFor(currentUserId);
        } else {
          // Si le message n'existe plus
          isOriginalDeleted = true;
        }

        final displayText = isOriginalDeleted ? 'Message supprimé' : quotedText;

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isMe
                ? Colors.white.withOpacity(0.15)
                : (isDark
                    ? Colors.white.withOpacity(0.05)
                    : AppColors.slate200.withOpacity(0.5)),
            borderRadius: BorderRadius.circular(10),
            border: Border(
              left: BorderSide(
                color: isMe ? Colors.white : BrandColors.blueElectric,
                width: 4,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(quotedSenderId)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return Text(
                      '...',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isMe
                            ? Colors.white.withOpacity(0.9)
                            : BrandColors.blueElectric,
                      ),
                    );
                  }
                  final user = UserModel.fromFirestore(snapshot.data!);
                  final currentUserId =
                      context.read<AuthProvider>().currentUser!.uid;
                  return Text(
                    quotedSenderId == currentUserId ? 'Vous' : user.username,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isMe
                          ? Colors.white.withOpacity(0.9)
                          : BrandColors.blueElectric,
                    ),
                  );
                },
              ),
              const SizedBox(height: 4),
              Text(
                displayText.length > 150
                    ? '${displayText.substring(0, 150)}...'
                    : displayText,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: isMe
                      ? Colors.white.withOpacity(0.9)
                      : (isDark
                          ? Colors.white.withOpacity(0.8)
                          : AppColors.slate800),
                  height: 1.3,
                  fontStyle:
                      isOriginalDeleted ? FontStyle.italic : FontStyle.normal,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReplyPreview(bool isDark) {
    if (_replyingToMessage == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      decoration: BoxDecoration(
        color: isDark ? DarkColors.surfaceLight : AppColors.slate100,
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(
            color: BrandColors.blueElectric,
            width: 3,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(_replyingToMessage!.senderId)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return Text(
                        'Réponse à...',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: BrandColors.blueElectric,
                        ),
                      );
                    }
                    final user = UserModel.fromFirestore(snapshot.data!);
                    return Text(
                      _replyingToMessage!.senderId ==
                              context.read<AuthProvider>().currentUser!.uid
                          ? 'Vous'
                          : user.username,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: BrandColors.blueElectric,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 6),
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('messages')
                      .doc(_replyingToMessage!.id)
                      .snapshots(),
                  builder: (context, messageSnapshot) {
                    // Vérifier si le message original est supprimé
                    String displayText = _replyingToMessage!.text;
                    bool isDeleted = false;
                    final currentUserId =
                        context.read<AuthProvider>().currentUser!.uid;

                    if (messageSnapshot.hasData &&
                        messageSnapshot.data!.exists) {
                      final originalMsg =
                          MessageModel.fromFirestore(messageSnapshot.data!);
                      if (originalMsg.isDeleted ||
                          originalMsg.isHiddenFor(currentUserId)) {
                        displayText = 'Message supprimé';
                        isDeleted = true;
                      }
                    } else {
                      displayText = 'Message supprimé';
                      isDeleted = true;
                    }

                    return Text(
                      displayText.length > 120
                          ? '${displayText.substring(0, 120)}...'
                          : displayText,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: isDark
                            ? Colors.white.withOpacity(0.8)
                            : AppColors.slate800,
                        height: 1.3,
                        fontStyle:
                            isDeleted ? FontStyle.italic : FontStyle.normal,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(
              Icons.close,
              size: 20,
              color: isDark ? Colors.white70 : AppColors.slate600,
            ),
            onPressed: () {
              setState(() {
                _replyingToMessage = null;
              });
            },
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildSwipeableMessage(MessageModel message, bool isMe, bool isDark) {
    final currentUser = context.read<AuthProvider>().currentUser!;

    // Si c'est un message vue unique, afficher le widget spécial
    if (message.type == 'viewOnce') {
      print(
          '🔍 Message vue unique détecté: ${message.id}, viewOnceId: ${message.viewOnceMessageId}');
      final viewOnceMessageId = message.viewOnceMessageId;

      if (viewOnceMessageId == null) {
        print('⚠️ viewOnceMessageId est null');
        return const SizedBox.shrink();
      }

      return StreamBuilder<ViewOnceMessageModel?>(
        stream: _viewOnceService
            .getViewOnceMessages(
          conversationId: widget.conversationId,
          isVoiceConversation: false,
        )
            .map((list) {
          print('📋 Liste viewOnce reçue: ${list.length} éléments');
          try {
            final found = list.firstWhere((m) => m.id == viewOnceMessageId);
            print('✅ Message viewOnce trouvé: ${found.id}');
            return found;
          } catch (e) {
            print('❌ Message viewOnce non trouvé dans la liste');
            return null;
          }
        }),
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data == null) {
            print('⏳ En attente des données viewOnce...');
            return const SizedBox.shrink();
          }

          print('🎨 Affichage du widget ViewOnceMessageBubble');
          final viewOnceMsg = snapshot.data!;
          final msgId = message.id; // ID du message normal, pas du viewOnce

          return ViewOnceMessageBubble(
            message: viewOnceMsg,
            currentUserId: currentUser.uid,
            conversationId: widget.conversationId,
            isVoiceConversation: false,
            isDark: isDark,
            messageId: msgId,
            isSelected: _selectedMessages.contains(msgId),
            onLongPress: () {
              setState(() {
                _isSelectionMode = true;
                _selectedMessages.add(msgId);
              });
            },
            onTap:
                _isSelectionMode ? () => _toggleMessageSelection(msgId) : null,
          );
        },
      );
    }

    // Pour les messages normaux, le comportement swipe habituel
    double _dragOffset = 0;

    return StatefulBuilder(
      builder: (context, setLocalState) {
        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            // Limiter le glissement à 80px max
            if (details.delta.dx > 0 && _dragOffset < 80) {
              setLocalState(() {
                _dragOffset += details.delta.dx;
                if (_dragOffset > 80) _dragOffset = 80;
              });
            }
          },
          onHorizontalDragEnd: (details) {
            // Si glissé suffisamment (> 40px), activer la réponse
            if (_dragOffset > 40) {
              setState(() {
                _replyingToMessage = message;
              });
              // Feedback haptique
              HapticFeedback.mediumImpact();
            }
            // Réinitialiser l'offset
            setLocalState(() {
              _dragOffset = 0;
            });
          },
          child: Stack(
            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
            children: [
              // Icône de réponse qui apparaît lors du swipe
              if (_dragOffset > 0)
                Positioned(
                  left: isMe ? null : _dragOffset - 40,
                  right: isMe ? _dragOffset - 40 : null,
                  child: AnimatedOpacity(
                    opacity: (_dragOffset / 80).clamp(0.0, 1.0),
                    duration: const Duration(milliseconds: 100),
                    child: Icon(
                      Icons.reply_rounded,
                      color: BrandColors.blueElectric.withOpacity(0.8),
                      size: 28,
                    ),
                  ),
                ),
              // Message qui glisse
              Transform.translate(
                offset: Offset(_dragOffset, 0),
                child: _buildMessageBubble(message, isMe, isDark),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessageBubble(MessageModel message, bool isMe, bool isDark) {
    final currentUser = context.read<AuthProvider>().currentUser!;
    final isSelected = _selectedMessages.contains(message.id);

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .snapshots(),
      builder: (context, userSnapshot) {
        // Couleur par défaut si pas encore chargé
        Color userBannerColor = _hexToColor('#334155');

        if (userSnapshot.hasData) {
          final userData = UserModel.fromFirestore(userSnapshot.data!);
          userBannerColor = _hexToColor(userData.bannerColor);
        }

        return _buildMessageBubbleContent(
          message,
          isMe,
          isDark,
          isSelected,
          userBannerColor,
        );
      },
    );
  }

  Widget _buildMessageBubbleContent(
    MessageModel message,
    bool isMe,
    bool isDark,
    bool isSelected,
    Color userBannerColor,
  ) {
    final currentUser = context.read<AuthProvider>().currentUser!;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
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
                    activeColor: BrandColors.blueElectric,
                    shape: const CircleBorder(),
                  ),
                ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.7,
                ),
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
                        _isOnlyEmoji(message.text) && !message.isDeleted
                            ? Container(
                                padding: const EdgeInsets.all(8),
                                child: Text(
                                  message.text,
                                  style: TextStyle(
                                    fontSize: _getEmojiFontSize(message.text),
                                  ),
                                ),
                              )
                            : Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: isMe
                                        ? [
                                            BrandColors.blueElectric,
                                            BrandColors.blueRoyal,
                                          ]
                                        : (isDark
                                            ? [
                                                DarkColors.surfaceLight,
                                                DarkColors.surfaceLight
                                                    .withBlue(20),
                                              ]
                                            : [
                                                const Color(0xFFFAFAFA),
                                                const Color(0xFFF1F5F9),
                                              ]),
                                  ),
                                  borderRadius: BorderRadius.only(
                                    topLeft: const Radius.circular(24),
                                    topRight: const Radius.circular(24),
                                    bottomLeft: Radius.circular(isMe ? 24 : 8),
                                    bottomRight: Radius.circular(isMe ? 8 : 24),
                                  ),
                                  border: isSelected
                                      ? Border.all(
                                          color: BrandColors.blueElectric,
                                          width: 3,
                                        )
                                      : Border.all(
                                          color: isMe
                                              ? Colors.white.withOpacity(0.25)
                                              : (isDark
                                                  ? Colors.white
                                                      .withOpacity(0.12)
                                                  : AppColors.slate300),
                                          width: 1.5,
                                        ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: isMe
                                          ? BrandColors.blueElectric
                                              .withOpacity(0.35)
                                          : (isDark
                                              ? Colors.black.withOpacity(0.4)
                                              : AppColors.slate900
                                                  .withOpacity(0.1)),
                                      blurRadius: isMe ? 16 : 12,
                                      spreadRadius: isMe ? 1 : 0,
                                      offset: const Offset(0, 5),
                                    ),
                                    BoxShadow(
                                      color: isMe
                                          ? BrandColors.blueRoyal
                                              .withOpacity(0.2)
                                          : (isDark
                                              ? Colors.black.withOpacity(0.2)
                                              : AppColors.slate900
                                                  .withOpacity(0.05)),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Afficher la réponse citée si présente
                                    if (message.replyToId != null &&
                                        !message.isDeleted)
                                      _buildQuotedMessage(
                                        message.replyToId!,
                                        message.replyToText ?? '',
                                        message.replyToSenderId ?? '',
                                        isMe,
                                        isDark,
                                      ),
                                    // Message supprimé
                                    if (message.isDeleted)
                                      StreamBuilder<DocumentSnapshot>(
                                        stream: FirebaseFirestore.instance
                                            .collection('users')
                                            .doc(message.deletedBy)
                                            .snapshots(),
                                        builder: (context, snapshot) {
                                          String deleterName = 'Quelqu\'un';
                                          if (snapshot.hasData) {
                                            final deleter =
                                                UserModel.fromFirestore(
                                                    snapshot.data!);
                                            deleterName = message.deletedBy ==
                                                    currentUser.uid
                                                ? 'Vous'
                                                : deleter.username;
                                          }
                                          return Row(
                                            children: [
                                              Icon(
                                                Icons.block,
                                                size: 16,
                                                color: isMe
                                                    ? Colors.white70
                                                    : (isDark
                                                        ? Colors.white54
                                                        : AppColors.slate500),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  'Ce message a été supprimé par $deleterName',
                                                  style: GoogleFonts.inter(
                                                    color: isMe
                                                        ? Colors.white70
                                                        : (isDark
                                                            ? Colors.white54
                                                            : AppColors
                                                                .slate500),
                                                    fontSize: 14,
                                                    fontStyle: FontStyle.italic,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      )
                                    // Message normal
                                    else ...[
                                      LinkableText(
                                        text: message.text,
                                        style: GoogleFonts.inter(
                                          color: isMe
                                              ? Colors.white
                                              : (isDark
                                                  ? Colors.white
                                                      .withOpacity(0.95)
                                                  : const Color(
                                                      0xFF0F172A)), // Slate 900 très foncé
                                          fontSize: 15,
                                          height: 1.4,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: 0.0,
                                        ),
                                        isDark: isDark,
                                        isMe: isMe,
                                      ),
                                      // Aperçu du lien si le message ne contient qu'un lien
                                      if (LinkableText.isOnlyUrl(message.text))
                                        LinkPreviewCard(
                                          url: LinkableText.extractUrl(
                                              message.text)!,
                                          isDark: isDark,
                                          isMe: isMe,
                                        ),
                                    ],
                                  ],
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
                                color: BrandColors.blueElectric,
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
              // Checkbox de sélection (à droite pour mes messages)
              if (isMe && _isSelectionMode)
                Container(
                  margin: const EdgeInsets.only(left: 8, bottom: 2),
                  child: Checkbox(
                    value: isSelected,
                    onChanged: (_) => _toggleMessageSelection(message.id),
                    activeColor: BrandColors.blueElectric,
                    shape: const CircleBorder(),
                  ),
                ),
            ],
          ),
          // Heure et coche en dehors de la bulle
          // Heure/Checkmarks et Bouton Réagir sur la même ligne
          Padding(
            padding: EdgeInsets.only(
              top: 6,
              left: isMe ? 0 : 8,
              right: isMe ? 8 : 0,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Heure et checkmarks
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (isDark ? Colors.white : AppColors.slate900)
                        .withOpacity(isDark ? 0.12 : 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DateFormat('HH:mm').format(message.timestamp),
                        style: GoogleFonts.inter(
                          color: isDark ? Colors.white : AppColors.slate700,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (isMe) ...[
                        const SizedBox(width: 6),
                        StreamBuilder<bool>(
                          stream: _chatService.isMessagePending(message.id),
                          builder: (context, pendingSnapshot) {
                            final isPending = pendingSnapshot.data ?? false;

                            return Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: message.isRead && !isPending
                                    ? BrandColors.blueElectric.withOpacity(0.2)
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isPending
                                    ? Icons
                                        .schedule_rounded // Horloge pour en attente
                                    : message.isRead
                                        ? Icons
                                            .done_all_rounded // Double check si lu
                                        : Icons
                                            .done_rounded, // Simple check si envoyé
                                size: 14,
                                color: isPending
                                    ? Colors.orange // Orange pour en attente
                                    : message.isRead
                                        ? BrandColors.blueElectric
                                        : (isDark
                                            ? Colors.white70
                                            : AppColors.slate600),
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                // Afficher les réactions (sauf si supprimé)
                if (!message.isDeleted && message.reactions.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  ReactionDisplay(
                    reactions: message.reactions,
                    currentUserId: currentUser.uid,
                    isDark: isDark,
                    onReactionTap: (emoji) =>
                        _toggleReaction(message.id, emoji, currentUser.uid),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showReactionSelector(String messageId) async {
    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser == null) return;

    // Fermer l'overlay existant si présent
    _activeReactionOverlay?.remove();

    // Afficher en overlay au-dessus du message
    final overlay = Overlay.of(context);

    _activeReactionOverlay = OverlayEntry(
      builder: (context) => Stack(
        children: [
          // Fond semi-transparent cliquable pour fermer
          GestureDetector(
            onTap: () {
              _activeReactionOverlay?.remove();
              _activeReactionOverlay = null;
            },
            child: Container(
              color: Colors.black.withOpacity(0.3),
            ),
          ),
          // Sélecteur de réaction au centre
          Center(
            child: ReactionSelector(
              onReactionSelected: (emoji) async {
                _activeReactionOverlay?.remove();
                _activeReactionOverlay = null;
                await Future.delayed(const Duration(milliseconds: 100));
                _toggleReaction(messageId, emoji, currentUser.uid);
              },
            ),
          ),
        ],
      ),
    );

    overlay.insert(_activeReactionOverlay!);
  }

  Future<void> _toggleReaction(
      String messageId, String emoji, String userId) async {
    print('_toggleReaction appelée: emoji=$emoji, messageId=$messageId');
    try {
      // Vérifier si on ajoute ou retire la réaction
      final messageDoc = await FirebaseFirestore.instance
          .collection('messages')
          .doc(messageId)
          .get();

      if (messageDoc.exists) {
        final data = messageDoc.data() as Map<String, dynamic>;
        final reactions = data['reactions'] as Map<String, dynamic>? ?? {};
        final userList = List<String>.from(reactions[emoji] ?? []);
        final isAdding = !userList.contains(userId);

        await _chatService.toggleReaction(
          messageId: messageId,
          userId: userId,
          emoji: emoji,
        );

        // Afficher le feedback
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    emoji,
                    style: const TextStyle(fontSize: 20),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      isAdding
                          ? 'Vous avez réagi avec $emoji'
                          : 'Réaction retirée',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              backgroundColor: BrandColors.blueRoyal,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              margin: const EdgeInsets.all(16),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }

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
        backgroundColor: BrandColors.blueRoyal,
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

  // Bloquer l'utilisateur
  Future<void> _blockUser(BuildContext context) async {
    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser == null) return;

    final isDark = context.read<ThemeProvider>().isDarkMode;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? DarkColors.surface : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.block, color: Colors.orange, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Bloquer ${widget.otherUser.fullName}',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  color: ThemeColors.textPrimary(isDark),
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Cette personne ne pourra plus vous envoyer de messages ni voir vos statuts.',
          style: GoogleFonts.inter(
            color: ThemeColors.textSecondary(isDark),
            fontSize: 15,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Annuler',
              style: GoogleFonts.inter(
                color: ThemeColors.textSecondary(isDark),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Bloquer',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await BlockService().blockUser(currentUser.uid, widget.otherUser.uid);

        if (mounted) {
          Navigator.pop(context); // Retour à HomeScreen
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  Text(
                    '${widget.otherUser.fullName} a été bloqué',
                    style: GoogleFonts.inter(),
                  ),
                ],
              ),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } catch (e) {
        print('Erreur blocage: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Erreur lors du blocage',
                style: GoogleFonts.inter(),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
}
