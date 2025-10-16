import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../models/user_model.dart';
import '../../../../providers/theme_provider.dart';
import '../../../../providers/data_cache_provider.dart';
import '../../../../providers/connectivity_provider.dart';
import '../../../../utils/constants.dart';
import '../tiles/voice_tile.dart';
import '../../../voice/voice_conversation_screen.dart';

class VoiceTab extends StatelessWidget {
  final UserModel user;
  final Set<String> selectedItems;
  final Function(String, String) onToggleSelection;

  const VoiceTab({
    super.key,
    required this.user,
    required this.selectedItems,
    required this.onToggleSelection,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final dataCache = context.watch<DataCacheProvider>();
    final isOnline = context.watch<ConnectivityProvider>().isOnline;

    final voiceConversations = dataCache.voiceConversations;

    // Afficher le loader SEULEMENT au premier chargement (pas de données ET pas initialisé)
    if (!dataCache.isInitialized && voiceConversations.isEmpty) {
      return Center(
          child: CircularProgressIndicator(color: BrandColors.blueElectric));
    }

    if (!isOnline && voiceConversations.isEmpty) {
      return _buildOfflineView(isDark);
    }

    if (voiceConversations.isEmpty) {
      return _buildEmptyView(isDark);
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: voiceConversations.length,
      itemBuilder: (context, index) {
        final conversation = voiceConversations[index];
        final otherUserId = conversation.getOtherUserId(user.uid);

        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(otherUserId)
              .snapshots(),
          builder: (context, userSnapshot) {
            if (!userSnapshot.hasData) return const SizedBox.shrink();

            final otherUser = UserModel.fromFirestore(userSnapshot.data!);

            return VoiceTile(
              conversation: conversation,
              otherUser: otherUser,
              currentUserId: user.uid,
              isSelected: selectedItems.contains(conversation.id),
              onLongPress: () => onToggleSelection(conversation.id, 'voice'),
              onTap: () {
                if (selectedItems.isNotEmpty) {
                  onToggleSelection(conversation.id, 'voice');
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => VoiceConversationScreen(
                        conversationId: conversation.id,
                        otherUser: otherUser,
                      ),
                    ),
                  );
                }
              },
            );
          },
        );
      },
    );
  }

  Widget _buildOfflineView(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off,
              size: 80,
              color:
                  isDark ? Colors.white.withOpacity(0.3) : AppColors.slate300),
          const SizedBox(height: 16),
          Text('Mode hors ligne',
              style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white70 : AppColors.slate600)),
        ],
      ),
    );
  }

  Widget _buildEmptyView(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.mic_none_rounded,
              size: 80,
              color:
                  isDark ? Colors.white.withOpacity(0.3) : AppColors.slate300),
          const SizedBox(height: 16),
          Text('Aucun message vocal',
              style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white70 : AppColors.slate600)),
          const SizedBox(height: 8),
          Text('Commencez une conversation vocale',
              style: GoogleFonts.inter(
                  fontSize: 14,
                  color: isDark ? Colors.white54 : AppColors.slate500)),
        ],
      ),
    );
  }
}
