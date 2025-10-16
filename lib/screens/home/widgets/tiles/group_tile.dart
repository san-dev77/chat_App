import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../models/group_model.dart';
import '../../../../providers/theme_provider.dart';
import '../../../../services/group_service.dart';
import '../../../../utils/constants.dart';
import '../../../../widgets/group_icon.dart';

class GroupTile extends StatelessWidget {
  final GroupModel group;
  final String currentUserId;
  final bool isSelected;
  final VoidCallback onLongPress;
  final VoidCallback onTap;

  const GroupTile({
    super.key,
    required this.group,
    required this.currentUserId,
    required this.isSelected,
    required this.onLongPress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final unreadCount = group.unreadCount[currentUserId] ?? 0;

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
                      GroupIcon(
                        imageUrl: group.groupIcon,
                        groupName: group.name,
                        size: 56,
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
                                    group.name,
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: ThemeColors.textPrimary(isDark),
                                      letterSpacing: -0.2,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (group.lastMessageTime != null)
                                  Text(
                                    DateFormat('HH:mm')
                                        .format(group.lastMessageTime!),
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: ThemeColors.textSecondary(isDark),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            // Récupérer le dernier message visible en temps réel
                            StreamBuilder<QuerySnapshot>(
                              stream: FirebaseFirestore.instance
                                  .collection('groupMessages')
                                  .where('groupId', isEqualTo: group.id)
                                  .snapshots(),
                              builder: (context, messagesSnapshot) {
                                String lastMessageText = '';
                                String? lastMessageId;

                                if (messagesSnapshot.hasData &&
                                    messagesSnapshot.data!.docs.isNotEmpty) {
                                  // Filtrer les messages non supprimés et non masqués
                                  print(
                                      '🔍 GroupTile ${group.id} - Total messages: ${messagesSnapshot.data!.docs.length}');

                                  final visibleMessages =
                                      messagesSnapshot.data!.docs.where((doc) {
                                    final data =
                                        doc.data() as Map<String, dynamic>;
                                    final deletedBy = data['deletedBy']
                                        as String?; // C'est un String, pas une List
                                    final hiddenBy = (data['hiddenBy'] as List?)
                                            ?.cast<String>() ??
                                        [];
                                    print(
                                        '   Msg ${doc.id.substring(0, 8)}: deletedBy=$deletedBy, hiddenBy=$hiddenBy');
                                    final isVisible = (deletedBy == null) &&
                                        !hiddenBy.contains(currentUserId);
                                    if (!isVisible) print('   ❌ Filtré');
                                    return isVisible;
                                  }).toList()
                                        ..sort((a, b) {
                                          final dataA =
                                              a.data() as Map<String, dynamic>;
                                          final dataB =
                                              b.data() as Map<String, dynamic>;
                                          final timestampA =
                                              (dataA['timestamp'] as Timestamp?)
                                                      ?.toDate() ??
                                                  DateTime.now();
                                          final timestampB =
                                              (dataB['timestamp'] as Timestamp?)
                                                      ?.toDate() ??
                                                  DateTime.now();
                                          return timestampB.compareTo(
                                              timestampA); // Tri décroissant
                                        });

                                  if (visibleMessages.isNotEmpty) {
                                    final lastMsgData = visibleMessages.first
                                        .data() as Map<String, dynamic>;
                                    final messageType =
                                        lastMsgData['type'] ?? 'text';
                                    lastMessageText = messageType == 'viewOnce'
                                        ? '🔒 Photo en vue unique'
                                        : (lastMsgData['text'] ?? '');
                                    lastMessageId = visibleMessages.first.id;
                                  } else {
                                    lastMessageText = 'Aucun message';
                                  }
                                } else {
                                  // Fallback sur le groupe si pas de données du stream
                                  lastMessageText = group.lastMessage.isNotEmpty
                                      ? group.lastMessage
                                      : 'Aucun message';
                                  lastMessageId = group.lastMessageId;
                                }

                                return Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        lastMessageText,
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          height: 1.3,
                                          color: unreadCount > 0
                                              ? ThemeColors.textPrimary(isDark)
                                              : ThemeColors.textSecondary(
                                                  isDark),
                                          fontWeight: unreadCount > 0
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                          fontStyle:
                                              lastMessageText == 'Aucun message'
                                                  ? FontStyle.italic
                                                  : FontStyle.normal,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (lastMessageId != null)
                                      StreamBuilder<bool>(
                                        stream: GroupService()
                                            .isGroupMessagePending(
                                                lastMessageId),
                                        builder: (context, snapshot) {
                                          final isPending =
                                              snapshot.data ?? false;
                                          if (isPending) {
                                            return const Padding(
                                              padding: EdgeInsets.only(left: 6),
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
                                color:
                                    BrandColors.blueElectric.withOpacity(0.3),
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
  }
}
