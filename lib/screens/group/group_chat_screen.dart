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

  void _deleteSelectedMessages() {
    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser == null) return;

    final messageCount = _selectedMessages.length;
    final messageIds = _selectedMessages.toList();
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final isDark = context.read<ThemeProvider>().isDarkMode;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? DarkColors.surface : Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
              const SizedBox(width: 12),
              Text(
                'Confirmer',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.slate900,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          content: Text(
            'Voulez-vous vraiment supprimer $messageCount message${messageCount > 1 ? 's' : ''} ? Cette action est irréversible.',
            style: GoogleFonts.inter(
              color: isDark ? Colors.white70 : AppColors.slate600,
              fontSize: 15,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: TextButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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
                  await _groupService.deleteMessages(
                    messageIds: messageIds,
                    userId: currentUser.uid,
                  );

                  if (!mounted) return;

                  _exitSelectionMode();

                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.white),
                          const SizedBox(width: 12),
                          Text(
                            '$messageCount message${messageCount > 1 ? 's' : ''} supprimé${messageCount > 1 ? 's' : ''}',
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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
          .collection('groups')
          .doc(widget.groupId)
          .snapshots(),
      builder: (context, groupSnapshot) {
        if (!groupSnapshot.hasData) {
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
            backgroundColor: isDark ? DarkColors.background : AppColors.slate50,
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
                                onPressed: () => Navigator.of(context).pop(),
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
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
                                      builder: (context) => GroupDetailsScreen(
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
                // Liste des messages
                Expanded(
                  child: StreamBuilder<List<GroupMessageModel>>(
                    stream: _groupService.getGroupMessages(widget.groupId),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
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

                      final messages = snapshot.data!;

                      return ListView.builder(
                        controller: _scrollController,
                        reverse: true,
                        padding: const EdgeInsets.all(16),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          final isMe = message.senderId == currentUser.uid;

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
                            child:
                                _buildGroupMessageBubble(message, isMe, isDark),
                          );
                        },
                      );
                    },
                  ),
                ),

                // Input
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? DarkColors.surface : Colors.white,
                    border: Border(
                      top: BorderSide(
                        color: isDark ? AppColors.slate800 : AppColors.slate200,
                        width: 1,
                      ),
                    ),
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
                                    color: isDark
                                        ? DarkColors.surfaceLight
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color: isDark
                                          ? Colors.white.withOpacity(0.1)
                                          : AppColors.slate300,
                                      width: 1.5,
                                    ),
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
                                          cursorColor: BrandColors.blueElectric,
                                          style: GoogleFonts.inter(
                                            color: isDark
                                                ? Colors.white
                                                : AppColors.slate900,
                                            fontSize: 15,
                                          ),
                                          decoration: InputDecoration(
                                            hintText: 'Message',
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
                                          onSubmitted: (_) => _sendMessage(),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Bouton send
                              ValueListenableBuilder<bool>(
                                valueListenable: _hasTextNotifier,
                                builder: (context, hasText, child) {
                                  return Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      gradient: hasText
                                          ? BrandColors.mainGradient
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
                                                color: BrandColors.blueElectric
                                                    .withOpacity(0.4),
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                            ]
                                          : [],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: hasText ? _sendMessage : null,
                                        borderRadius: BorderRadius.circular(23),
                                        child: const Center(
                                          child: Icon(
                                            Icons.send_rounded,
                                            color: Colors.white,
                                            size: 20,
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
                Text(
                  _replyingToMessage!.text.length > 120
                      ? '${_replyingToMessage!.text.substring(0, 120)}...'
                      : _replyingToMessage!.text,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: isDark
                        ? Colors.white.withOpacity(0.8)
                        : AppColors.slate800,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
      padding: const EdgeInsets.only(bottom: 16),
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
                  crossAxisAlignment:
                      isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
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
                    GestureDetector(
                      onLongPress: () {
                        HapticFeedback.mediumImpact();
                        _toggleMessageSelection(message.id);
                      },
                      onTap: _isSelectionMode
                          ? () => _toggleMessageSelection(message.id)
                          : null,
                      child: Opacity(
                        opacity:
                            _selectedMessages.contains(message.id) ? 0.7 : 1.0,
                        child: Stack(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 14),
                              decoration: BoxDecoration(
                                gradient: isMe
                                    ? LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          BrandColors.bluePrimary,
                                          BrandColors.blueRoyal,
                                        ],
                                      )
                                    : null,
                                color: isMe
                                    ? null
                                    : (isDark
                                        ? DarkColors.surfaceLight
                                        : Colors.white),
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(22),
                                  topRight: const Radius.circular(22),
                                  bottomLeft: Radius.circular(isMe ? 22 : 6),
                                  bottomRight: Radius.circular(isMe ? 6 : 22),
                                ),
                                border: !isMe
                                    ? Border.all(
                                        color: isDark
                                            ? Colors.white.withOpacity(0.1)
                                            : AppColors.slate300,
                                        width: 1.5,
                                      )
                                    : null,
                                boxShadow: [
                                  BoxShadow(
                                    color: isMe
                                        ? BrandColors.bluePrimary
                                            .withOpacity(0.4)
                                        : (isDark
                                            ? Colors.black.withOpacity(0.3)
                                            : AppColors.slate900
                                                .withOpacity(0.12)),
                                    blurRadius: isMe ? 12 : 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Message cité si présent
                                  if (message.replyToId != null &&
                                      !message.isDeleted)
                                    _buildQuotedMessage(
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
                                                          : AppColors.slate500),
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
                                                : AppColors.slate900),
                                        fontSize: 15.5,
                                        height: 1.5,
                                        fontWeight: FontWeight.w400,
                                        letterSpacing: 0.1,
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
                  ],
                ),
              ),
            ],
          ),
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

  Widget _buildQuotedMessage(
      String quotedText, String quotedSenderId, bool isMe, bool isDark) {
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
            quotedText.length > 150
                ? '${quotedText.substring(0, 150)}...'
                : quotedText,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: isMe
                  ? Colors.white.withOpacity(0.9)
                  : (isDark
                      ? Colors.white.withOpacity(0.8)
                      : AppColors.slate800),
              height: 1.3,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  int _getGroupMemberCount(String groupId) {
    // Cette méthode sera appelée de manière synchrone via un FutureBuilder si nécessaire
    return 1; // Valeur par défaut, sera mise à jour par le StreamBuilder parent
  }
}
