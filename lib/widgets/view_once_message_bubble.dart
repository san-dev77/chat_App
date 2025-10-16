import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/view_once_message_model.dart';
import '../screens/view_once/view_once_viewer_screen.dart';
import '../utils/constants.dart';
import '../providers/connectivity_provider.dart';
import '../services/chat_service.dart';
import '../services/voice_conversation_service.dart';

class ViewOnceMessageBubble extends StatelessWidget {
  final ViewOnceMessageModel message;
  final String currentUserId;
  final String conversationId;
  final bool isVoiceConversation;
  final bool isDark;
  final bool isSelected;
  final VoidCallback? onLongPress;
  final VoidCallback? onTap;
  final String messageId; // ID du message normal (pour le pending check)

  const ViewOnceMessageBubble({
    super.key,
    required this.message,
    required this.currentUserId,
    required this.conversationId,
    required this.isVoiceConversation,
    required this.isDark,
    required this.messageId,
    this.isSelected = false,
    this.onLongPress,
    this.onTap,
  });

  bool get _isMe => message.senderId == currentUserId;
  bool get _canView =>
      message.isVisibleFor(currentUserId) && !message.deletedFromStorage;

  void _handleTap(BuildContext context) {
    // Si on est en mode sélection, utiliser le callback
    if (onTap != null) {
      onTap!();
      return;
    }

    // Sinon, ouvrir l'image si on peut la voir ET qu'elle n'est pas supprimée du Storage
    if (!_canView || message.deletedFromStorage) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ViewOnceViewerScreen(
          message: message,
          conversationId: conversationId,
          isVoiceConversation: isVoiceConversation,
        ),
      ),
    );
  }

  void _handleLongPress() {
    if (onLongPress != null) {
      HapticFeedback.mediumImpact();
      onLongPress!();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment:
            _isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Checkbox à gauche pour les messages reçus
          if (!_isMe && isSelected)
            Container(
              margin: const EdgeInsets.only(right: 8, bottom: 2),
              child: Checkbox(
                value: isSelected,
                onChanged: (_) => onTap?.call(),
                activeColor: BrandColors.blueElectric,
                shape: const CircleBorder(),
              ),
            ),

          // Message avec animation
          Flexible(
            child: AnimatedScale(
              scale: isSelected ? 0.95 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: GestureDetector(
                onTap: () => _handleTap(context),
                onLongPress: _handleLongPress,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: _isMe
                        ? LinearGradient(
                            colors: [
                              BrandColors.blueElectric,
                              BrandColors.blueRoyal,
                            ],
                          )
                        : null,
                    color: !_isMe
                        ? (isDark
                            ? DarkColors.surfaceLight
                            : AppColors.slate100)
                        : null,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? BrandColors.blueElectric
                          : (_isMe
                                  ? BrandColors.blueElectric
                                  : (isDark
                                      ? Colors.white
                                      : AppColors.slate300))
                              .withOpacity(0.3),
                      width: isSelected ? 3 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: BrandColors.blueElectric.withOpacity(0.3),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icône
                      Icon(
                        Icons.remove_red_eye_outlined,
                        color: _isMe
                            ? Colors.white.withOpacity(0.9)
                            : BrandColors.blueElectric,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      // Texte
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Photo',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: _isMe
                                    ? Colors.white
                                    : ThemeColors.textPrimary(isDark),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _canView
                                      ? 'Vue unique'
                                      : (message.viewedByReceiver
                                          ? 'Consulté'
                                          : 'Envoyé'),
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: _isMe
                                        ? Colors.white.withOpacity(0.85)
                                        : (isDark
                                            ? Colors.white70
                                            : AppColors.slate700),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                // Heure
                                Text(
                                  '• ${DateFormat('HH:mm').format(message.sentAt)}',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    color: _isMe
                                        ? Colors.white.withOpacity(0.75)
                                        : (isDark
                                            ? Colors.white60
                                            : AppColors.slate600),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Icônes de statut (si message envoyé par moi)
                      if (_isMe)
                        StreamBuilder<bool>(
                          stream: isVoiceConversation
                              ? VoiceConversationService()
                                  .isVoiceMessagePending(messageId)
                              : ChatService().isMessagePending(messageId),
                          builder: (context, pendingSnapshot) {
                            final isOnline =
                                context.watch<ConnectivityProvider>().isOnline;
                            final isPending = pendingSnapshot.data ?? false;

                            if (isPending || !isOnline) {
                              // En attente d'envoi
                              return Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: Colors.orange,
                              );
                            } else if (message.viewedByReceiver) {
                              // Vu par le destinataire
                              return Icon(
                                Icons.done_all_rounded,
                                size: 14,
                                color: BrandColors.blueElectric,
                              );
                            } else {
                              // Envoyé mais pas encore vu
                              return Icon(
                                Icons.done_rounded,
                                size: 14,
                                color: Colors.white.withOpacity(0.6),
                              );
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Checkbox à droite pour les messages envoyés
          if (_isMe && isSelected)
            Container(
              margin: const EdgeInsets.only(left: 8, bottom: 2),
              child: Checkbox(
                value: isSelected,
                onChanged: (_) => onTap?.call(),
                activeColor: BrandColors.blueElectric,
                shape: const CircleBorder(),
              ),
            ),
        ],
      ),
    );
  }
}
