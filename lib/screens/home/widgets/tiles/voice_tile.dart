import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../models/conversation_model.dart';
import '../../../../models/user_model.dart';
import '../../../../models/voice_message_model.dart';
import '../../../../providers/theme_provider.dart';
import '../../../../services/voice_conversation_service.dart';
import '../../../../utils/constants.dart';
import '../../../../widgets/user_avatar.dart';

class VoiceTile extends StatelessWidget {
  final ConversationModel conversation;
  final UserModel otherUser;
  final String currentUserId;
  final bool isSelected;
  final VoidCallback onLongPress;
  final VoidCallback onTap;

  const VoiceTile({
    super.key,
    required this.conversation,
    required this.otherUser,
    required this.currentUserId,
    required this.isSelected,
    required this.onLongPress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final unreadCount = conversation.unreadCount[currentUserId] ?? 0;

    return StreamBuilder<int>(
      stream: VoiceConversationService()
          .getVoiceMessageCountStream(conversation.id, userId: currentUserId),
      builder: (context, messageCountSnapshot) {
        final messageCount = messageCountSnapshot.data ?? 0;
        final hasMessages = messageCount > 0;

        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 1.0, end: isSelected ? 0.96 : 1.0),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          builder: (context, scale, child) {
            return Transform.scale(
              scale: scale,
              child: Container(
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [DarkColors.surfaceLight, DarkColors.surface]
                        : [Colors.white, AppColors.slate50],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: isSelected
                      ? Border.all(color: BrandColors.blueElectric, width: 3)
                      : Border.all(
                          color: isDark
                              ? Colors.white.withOpacity(0.08)
                              : AppColors.slate200,
                          width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: isSelected
                          ? BrandColors.blueElectric.withOpacity(0.25)
                          : Colors.black.withOpacity(0.06),
                      blurRadius: isSelected ? 16 : 12,
                      offset: const Offset(0, 4),
                      spreadRadius: isSelected ? 2 : 0,
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    onLongPress: onLongPress,
                    borderRadius: BorderRadius.circular(22),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Stack(
                            children: [
                              UserAvatar(user: otherUser, size: 56),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    gradient: BrandColors.mainGradient,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 2.5),
                                    boxShadow: [
                                      BoxShadow(
                                        color: BrandColors.blueElectric
                                            .withOpacity(0.4),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.mic,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        otherUser.fullName,
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              ThemeColors.textPrimary(isDark),
                                          letterSpacing: -0.2,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (conversation.lastMessageTime != null)
                                      Text(
                                        DateFormat('HH:mm').format(
                                            conversation.lastMessageTime!),
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color:
                                              ThemeColors.textSecondary(isDark),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                // Récupérer le dernier message visible en temps réel
                                StreamBuilder<QuerySnapshot>(
                                  stream: FirebaseFirestore.instance
                                      .collection('voiceMessages')
                                      .where('conversationId',
                                          isEqualTo: conversation.id)
                                      .snapshots(),
                                  builder: (context, messagesSnapshot) {
                                    String lastMessageText = '';
                                    String? lastMessageId;
                                    bool hasVisibleMessages = false;

                                    if (messagesSnapshot.hasData &&
                                        messagesSnapshot
                                            .data!.docs.isNotEmpty) {
                                      // Filtrer les messages non supprimés et non masqués
                                      final visibleMessages = messagesSnapshot
                                          .data!.docs
                                          .map((doc) =>
                                              VoiceMessageModel.fromFirestore(
                                                  doc))
                                          .where((msg) =>
                                              !msg.isDeleted &&
                                              !msg.hiddenBy
                                                  .contains(currentUserId))
                                          .toList()
                                        ..sort((a, b) => b.timestamp.compareTo(
                                            a.timestamp)); // Tri décroissant

                                      if (visibleMessages.isNotEmpty) {
                                        final lastMsg = visibleMessages.first;
                                        lastMessageText =
                                            lastMsg.type == 'viewOnce'
                                                ? '🔒 Photo en vue unique'
                                                : 'Message vocal';
                                        lastMessageId = lastMsg.id;
                                        hasVisibleMessages = true;
                                      } else {
                                        lastMessageText =
                                            'Commencer un chat vocal';
                                        hasVisibleMessages = false;
                                      }
                                    } else {
                                      // Fallback sur la conversation si pas de données du stream
                                      if (hasMessages &&
                                          conversation.lastMessage != null &&
                                          conversation
                                              .lastMessage!.isNotEmpty) {
                                        lastMessageText =
                                            conversation.lastMessage!;
                                        lastMessageId =
                                            conversation.lastMessageId;
                                        hasVisibleMessages = true;
                                      } else {
                                        lastMessageText =
                                            'Commencer un chat vocal';
                                        hasVisibleMessages = false;
                                      }
                                    }

                                    return Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            lastMessageText,
                                            style: GoogleFonts.inter(
                                              fontSize: 14,
                                              height: 1.3,
                                              color: hasVisibleMessages
                                                  ? (unreadCount > 0
                                                      ? ThemeColors.textPrimary(
                                                          isDark)
                                                      : ThemeColors
                                                          .textSecondary(
                                                              isDark))
                                                  : (isDark
                                                      ? const Color.fromARGB(
                                                          255, 255, 255, 255)
                                                      : const Color.fromARGB(
                                                          255, 104, 145, 202)),
                                              fontWeight: unreadCount > 0
                                                  ? FontWeight.w600
                                                  : FontWeight.normal,
                                              fontStyle: hasVisibleMessages
                                                  ? FontStyle.normal
                                                  : FontStyle.italic,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (lastMessageId != null &&
                                            hasVisibleMessages)
                                          StreamBuilder<bool>(
                                            stream: VoiceConversationService()
                                                .isVoiceMessagePending(
                                                    lastMessageId),
                                            builder: (context, snapshot) {
                                              final isPending =
                                                  snapshot.data ?? false;
                                              if (isPending) {
                                                return const Padding(
                                                  padding:
                                                      EdgeInsets.only(left: 6),
                                                  child: Icon(
                                                    Icons.schedule_rounded,
                                                    size: 16,
                                                    color: Colors.orange,
                                                  ),
                                                );
                                              }
                                              return const SizedBox.shrink();
                                            },
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          if (unreadCount > 0)
                            Container(
                              margin: const EdgeInsets.only(left: 12),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                gradient: BrandColors.mainGradient,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: BrandColors.blueElectric
                                        .withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                '$unreadCount',
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
