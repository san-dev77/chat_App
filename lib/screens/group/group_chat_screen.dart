import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../models/group_model.dart';
import '../../models/group_message_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/group_service.dart';
import '../../utils/constants.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/reaction_display.dart';
import '../../widgets/group_icon.dart';
import '../../widgets/linkable_text.dart';
import '../../utils/chat_background_patterns.dart';
import '../group/group_details_screen.dart';

class GroupChatScreen extends StatefulWidget {
  final String groupId;

  const GroupChatScreen({
    super.key,
    required this.groupId,
  });

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _groupService = GroupService();
  final _hasTextNotifier = ValueNotifier<bool>(false);
  GroupMessageModel? _replyingToMessage;
  OverlayEntry? _activeReactionOverlay;
  final Set<String> _selectedMessages = {};
  bool _isSelectionMode = false;

  @override
  void initState() {
    super.initState();
    _markAsRead();
    _messageController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final hasText = _messageController.text.trim().isNotEmpty;
    if (hasText != _hasTextNotifier.value) {
      _hasTextNotifier.value = hasText;
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _hasTextNotifier.dispose();
    _activeReactionOverlay?.remove();
    super.dispose();
  }

  Future<void> _markAsRead() async {
    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser != null) {
      await _groupService.markMessagesAsRead(
        groupId: widget.groupId,
        userId: currentUser.uid,
      );
    }
  }

  Color _getChatBackgroundColor(String background, bool isDark) {
    switch (background) {
      case 'dark':
        return const Color(0xFF000000);
      case 'light':
        return const Color(0xFFFFFFFF);
      case 'slate':
        return isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
      case 'blue':
        return isDark ? const Color(0xFF1E3A8A) : const Color(0xFFDEEBFF);
      case 'green':
        return isDark ? const Color(0xFF065F46) : const Color(0xFFD1FAE5);
      case 'purple':
        return isDark ? const Color(0xFF581C87) : const Color(0xFFF3E8FF);
      case 'default':
      default:
        return isDark ? DarkColors.background : const Color(0xFFF8FAFC);
    }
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
            .collection('groupMessages')
            .doc(messageId)
            .get();
        if (doc.exists) {
          final data = doc.data() as Map<String, dynamic>;
          if (data['senderId'] != currentUser.uid) {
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

                    // Option 2: Supprimer pour tout le monde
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
                      color: isDark ? Colors.white70 : AppColors.slate600,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(dialogContext);

                    try {
                      if (deleteForEveryone) {
                        // Supprimer pour tout le monde
                        await _groupService.deleteMessages(
                          messageIds: messageIds,
                          userId: currentUser.uid,
                        );
                      } else {
                        // Supprimer pour moi seulement (masquer)
                        for (final messageId in messageIds) {
                          await FirebaseFirestore.instance
                              .collection('groupMessages')
                              .doc(messageId)
                              .update({
                            'hiddenBy':
                                FieldValue.arrayUnion([currentUser.uid]),
                          });
                        }
                      }

                      if (!mounted) return;

                      _exitSelectionMode();

                      scaffoldMessenger.showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(Icons.check_circle,
                                  color: Colors.white),
                              const SizedBox(width: 12),
                              Text(
                                deleteForEveryone
                                    ? '$messageCount message${messageCount > 1 ? 's' : ''} supprimé${messageCount > 1 ? 's' : ''}'
                                    : '$messageCount message${messageCount > 1 ? 's' : ''} masqué${messageCount > 1 ? 's' : ''}',
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          backgroundColor: BrandColors.blueRoyal,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          margin: const EdgeInsets.all(16),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    } catch (e) {
                      print('Erreur suppression: $e');
                    }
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
      await _groupService.sendGroupMessage(
        groupId: widget.groupId,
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

  @override
  Widget build(BuildContext context) {
    final currentUser = context.read<AuthProvider>().currentUser;
    final isDark = context.read<ThemeProvider>().isDarkMode;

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
        // Valeurs par défaut
        String userBgColor = 'default';
        String userBgPattern = 'none';

        if (userSnapshot.hasData && userSnapshot.data!.data() != null) {
          final data = userSnapshot.data!.data() as Map<String, dynamic>;
          userBgColor = data['chatBackground'] ?? 'default';
          userBgPattern = data['chatBackgroundPattern'] ?? 'none';
        }

        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('groups')
              .doc(widget.groupId)
              .snapshots(),
          builder: (context, groupSnapshot) {
            // Afficher le loader SEULEMENT au premier chargement
            if (groupSnapshot.connectionState == ConnectionState.waiting &&
                !groupSnapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (!groupSnapshot.hasData || groupSnapshot.data?.data() == null) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final group = GroupModel.fromFirestore(groupSnapshot.data!);

            return WillPopScope(
              onWillPop: () async {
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 8),
                        child: _isSelectionMode
                            ? Row(
                                children: [
                                  IconButton(
                                    icon: Icon(Icons.close,
                                        color: isDark
                                            ? Colors.white
                                            : AppColors.slate900),
                                    onPressed: _exitSelectionMode,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${_selectedMessages.length}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? Colors.white
                                          : AppColors.slate900,
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    icon: Icon(Icons.delete_outline,
                                        color: Colors.red),
                                    onPressed: _deleteSelectedMessages,
                                  ),
                                ],
                              )
                            : Row(
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      Icons.arrow_back,
                                      color: isDark
                                          ? Colors.white
                                          : AppColors.slate900,
                                    ),
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                  ),
                                  const SizedBox(width: 8),
                                  // Icône du groupe
                                  GroupIcon(
                                    imageUrl: group.groupIcon,
                                    size: 44,
                                    groupName: group.name,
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
                                          group.name,
                                          style: GoogleFonts.inter(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: isDark
                                                ? Colors.white
                                                : AppColors.slate900,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          '${group.memberCount} membres',
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: BrandColors.blueElectric,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.info_outline,
                                      color: isDark
                                          ? Colors.white
                                          : AppColors.slate900,
                                    ),
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              GroupDetailsScreen(
                                            groupId: widget.groupId,
                                          ),
                                        ),
                                      );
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
                    // Liste des messages (avec pending et background)
                    Expanded(
                      child: Stack(
                        children: [
                          // Motif de fond
                          if (userBgPattern != 'none')
                            Positioned.fill(
                              child: CustomPaint(
                                painter: getChatBackgroundPainter(
                                    userBgPattern, isDark),
                              ),
                            ),
                          // Messages
                          StreamBuilder<List<GroupMessageModel>>(
                            stream: _groupService.getGroupMessages(
                                widget.groupId,
                                userId: currentUser.uid),
                            builder: (context, snapshot) {
                              // Afficher le loader SEULEMENT au premier chargement (pas de données du tout)
                              if (snapshot.connectionState ==
                                      ConnectionState.waiting &&
                                  !snapshot.hasData) {
                                return const Center(
                                    child: CircularProgressIndicator());
                              }

                              final messages = snapshot.data ?? [];

                              if (messages.isEmpty) {
                                return Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.forum_outlined,
                                        size: 80,
                                        color: isDark
                                            ? Colors.white.withOpacity(0.3)
                                            : AppColors.slate300,
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'Aucun message',
                                        style: GoogleFonts.inter(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? Colors.white70
                                              : AppColors.slate600,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Commencez la conversation',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          color: isDark
                                              ? Colors.white54
                                              : AppColors.slate500,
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
                                  final isMe =
                                      message.senderId == currentUser.uid;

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
                                    child: _buildGroupMessageBubble(
                                        message, isMe, isDark),
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // Input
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
                                  // Champ de texte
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
                                          IconButton(
                                            onPressed: () {},
                                            icon: const Text(
                                              '😊',
                                              style: TextStyle(fontSize: 24),
                                            ),
                                            padding: const EdgeInsets.all(8),
                                          ),
                                          Expanded(
                                            child: TextField(
                                              controller: _messageController,
                                              maxLines: null,
                                              textCapitalization:
                                                  TextCapitalization.sentences,
                                              cursorColor:
                                                  BrandColors.blueElectric,
                                              style: GoogleFonts.inter(
                                                color: isDark
                                                    ? Colors.white
                                                    : AppColors.slate900,
                                                fontSize: 15,
                                              ),
                                              decoration: InputDecoration(
                                                hintText: 'Message...',
                                                hintStyle: GoogleFonts.inter(
                                                  color: isDark
                                                      ? Colors.white54
                                                      : AppColors.slate500,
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
                                              onSubmitted: (_) =>
                                                  _sendMessage(),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  // Bouton send amélioré
                                  ValueListenableBuilder<bool>(
                                    valueListenable: _hasTextNotifier,
                                    builder: (context, hasText, child) {
                                      return TweenAnimationBuilder<double>(
                                        duration:
                                            const Duration(milliseconds: 300),
                                        tween: Tween(
                                            begin: 0.0,
                                            end: hasText ? 1.0 : 0.0),
                                        curve: Curves.easeOutCubic,
                                        builder: (context, value, _) {
                                          return Transform.scale(
                                            scale: 0.9 + (0.1 * value),
                                            child: Container(
                                              width: 50,
                                              height: 50,
                                              decoration: BoxDecoration(
                                                gradient: hasText
                                                    ? LinearGradient(
                                                        colors: [
                                                          BrandColors
                                                              .blueElectric,
                                                          BrandColors.blueRoyal,
                                                        ],
                                                        begin:
                                                            Alignment.topLeft,
                                                        end: Alignment
                                                            .bottomRight,
                                                      )
                                                    : null,
                                                color: !hasText
                                                    ? (isDark
                                                        ? AppColors.slate700
                                                        : AppColors.slate300)
                                                    : null,
                                                shape: BoxShape.circle,
                                                boxShadow: hasText
                                                    ? [
                                                        BoxShadow(
                                                          color: BrandColors
                                                              .blueElectric
                                                              .withOpacity(0.5),
                                                          blurRadius: 12,
                                                          spreadRadius: 1,
                                                          offset: const Offset(
                                                              0, 3),
                                                        ),
                                                        BoxShadow(
                                                          color: BrandColors
                                                              .blueRoyal
                                                              .withOpacity(0.3),
                                                          blurRadius: 20,
                                                          spreadRadius: 2,
                                                          offset: const Offset(
                                                              0, 6),
                                                        ),
                                                      ]
                                                    : [
                                                        BoxShadow(
                                                          color: Colors.black
                                                              .withOpacity(0.1),
                                                          blurRadius: 4,
                                                          offset: const Offset(
                                                              0, 2),
                                                        ),
                                                      ],
                                              ),
                                              child: Material(
                                                color: Colors.transparent,
                                                child: InkWell(
                                                  onTap: hasText
                                                      ? _sendMessage
                                                      : null,
                                                  borderRadius:
                                                      BorderRadius.circular(25),
                                                  child: Center(
                                                    child: Icon(
                                                      Icons.send_rounded,
                                                      color: hasText
                                                          ? Colors.white
                                                          : (isDark
                                                              ? Colors.white54
                                                              : AppColors
                                                                  .slate500),
                                                      size: 22,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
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
                      .collection('groupMessages')
                      .doc(_replyingToMessage!.id)
                      .snapshots(),
                  builder: (context, messageSnapshot) {
                    // Vérifier si le message original est supprimé
                    String displayText = _replyingToMessage!.text;
                    bool isDeleted = false;

                    if (messageSnapshot.hasData &&
                        messageSnapshot.data!.exists) {
                      final data =
                          messageSnapshot.data!.data() as Map<String, dynamic>?;
                      if (data?['deletedBy'] != null) {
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

  Widget _buildGroupMessageBubble(
      GroupMessageModel message, bool isMe, bool isDark) {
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar pour messages reçus
                if (!isMe)
                  Padding(
                    padding: const EdgeInsets.only(right: 8, top: 4),
                    child: StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('users')
                          .doc(message.senderId)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.slate300,
                              shape: BoxShape.circle,
                            ),
                          );
                        }
                        final sender = UserModel.fromFirestore(snapshot.data!);
                        return UserAvatar(
                          user: sender,
                          size: 36,
                          showOnlineIndicator: false,
                        );
                      },
                    ),
                  ),
                Flexible(
                  child: Column(
                    crossAxisAlignment: isMe
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Nom de l'expéditeur (seulement pour les autres)
                      if (!isMe)
                        Padding(
                          padding: const EdgeInsets.only(left: 8, bottom: 4),
                          child: StreamBuilder<DocumentSnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('users')
                                .doc(message.senderId)
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) {
                                return const SizedBox.shrink();
                              }
                              final sender =
                                  UserModel.fromFirestore(snapshot.data!);
                              return Text(
                                sender.username,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: BrandColors.blueElectric,
                                ),
                              );
                            },
                          ),
                        ),
                      // Message
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.7,
                        ),
                        child: GestureDetector(
                          onLongPress: () {
                            HapticFeedback.mediumImpact();
                            _toggleMessageSelection(message.id);
                          },
                          onTap: _isSelectionMode
                              ? () => _toggleMessageSelection(message.id)
                              : null,
                          child: Opacity(
                            opacity: _selectedMessages.contains(message.id)
                                ? 0.7
                                : 1.0,
                            child: Stack(
                              children: [
                                Container(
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
                                      topLeft: const Radius.circular(22),
                                      topRight: const Radius.circular(22),
                                      bottomLeft:
                                          Radius.circular(isMe ? 22 : 6),
                                      bottomRight:
                                          Radius.circular(isMe ? 6 : 22),
                                    ),
                                    border: Border.all(
                                      color: isMe
                                          ? Colors.white.withOpacity(0.25)
                                          : (isDark
                                              ? Colors.white.withOpacity(0.12)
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Message cité si présent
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
                                            String deleterName = 'Un membre';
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
                                                      fontStyle:
                                                          FontStyle.italic,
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
                                        if (LinkableText.isOnlyUrl(
                                            message.text))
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
                                if (_selectedMessages.contains(message.id))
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
                                            color:
                                                Colors.black.withOpacity(0.3),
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
                    ],
                  ),
                ),
              ]),
          // Heure
          Padding(
            padding: EdgeInsets.only(
              top: 6,
              left: isMe ? 0 : 44,
              right: isMe ? 8 : 0,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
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
                        Text(
                          '${message.readCount}/${(_getGroupMemberCount(widget.groupId) - 1)}',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: isDark ? Colors.white70 : AppColors.slate600,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Indicateur de pending
                        StreamBuilder<bool>(
                          stream:
                              _groupService.isGroupMessagePending(message.id),
                          builder: (context, pendingSnapshot) {
                            final isPending = pendingSnapshot.data ?? false;

                            return Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: isPending
                                    ? Colors.orange.withOpacity(0.2)
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isPending
                                    ? Icons.schedule_rounded
                                    : Icons.done_rounded,
                                size: 12,
                                color: isPending
                                    ? Colors.orange
                                    : BrandColors.blueElectric,
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                // Réactions (seulement si le message n'est pas supprimé)
                if (!message.isDeleted && message.reactions.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  ReactionDisplay(
                    reactions: message.reactions,
                    currentUserId: currentUser.uid,
                    isDark: isDark,
                    onReactionTap: (emoji) => _groupService.toggleReaction(
                      messageId: message.id,
                      userId: currentUser.uid,
                      emoji: emoji,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuotedMessage(String replyToId, String quotedText,
      String quotedSenderId, bool isMe, bool isDark) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('groupMessages')
          .doc(replyToId)
          .snapshots(),
      builder: (context, messageSnapshot) {
        // Vérifier si le message original existe et s'il est supprimé
        bool isOriginalDeleted = false;

        if (messageSnapshot.hasData && messageSnapshot.data!.exists) {
          final data = messageSnapshot.data!.data() as Map<String, dynamic>?;
          // Vérifier si supprimé pour tout le monde
          isOriginalDeleted = data?['deletedBy'] != null;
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

  int _getGroupMemberCount(String groupId) {
    // Cette méthode sera appelée de manière synchrone via un FutureBuilder si nécessaire
    return 1; // Valeur par défaut, sera mise à jour par le StreamBuilder parent
  }
}
