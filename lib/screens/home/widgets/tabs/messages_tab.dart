import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../models/user_model.dart';
import '../../../../providers/theme_provider.dart';
import '../../../../providers/data_cache_provider.dart';
import '../../../../providers/connectivity_provider.dart';
import '../../../../utils/constants.dart';
import '../tiles/conversation_tile.dart';
import '../../../chat/chat_screen.dart';
import '../../../users/users_list_screen.dart';

class MessagesTab extends StatelessWidget {
  final UserModel user;
  final Set<String> selectedItems;
  final Function(String, String) onToggleSelection;

  const MessagesTab({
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

    final conversations = dataCache.conversations;

    // Afficher le loader SEULEMENT au premier chargement (pas de données ET pas initialisé)
    if (!dataCache.isInitialized && conversations.isEmpty) {
      return Center(
          child: CircularProgressIndicator(color: BrandColors.blueElectric));
    }

    if (!isOnline && conversations.isEmpty) {
      return _buildOfflineView(isDark);
    }

    if (conversations.isEmpty) {
      return _buildEmptyView(isDark, context);
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      physics: const BouncingScrollPhysics(),
      itemCount: conversations.length,
      itemBuilder: (context, index) {
        final conversation = conversations[index];
        final otherUserId = conversation.getOtherUserId(user.uid);

        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(otherUserId)
              .snapshots(),
          builder: (context, userSnapshot) {
            if (!userSnapshot.hasData) return const SizedBox.shrink();

            final otherUser = UserModel.fromFirestore(userSnapshot.data!);

            return ConversationTile(
              conversation: conversation,
              otherUser: otherUser,
              currentUserId: user.uid,
              isSelected: selectedItems.contains(conversation.id),
              onLongPress: () =>
                  onToggleSelection(conversation.id, 'conversation'),
              onTap: () {
                if (selectedItems.isNotEmpty) {
                  onToggleSelection(conversation.id, 'conversation');
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatScreen(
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

  Widget _buildEmptyView(bool isDark, BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: isDark ? DarkColors.surface : AppColors.slate100,
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Center(
                  child: Text('💬', style: TextStyle(fontSize: 60))),
            ),
            const SizedBox(height: 32),
            Text('Aucune conversation',
                style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: ThemeColors.textPrimary(isDark))),
            const SizedBox(height: 12),
            Text('Commencez à discuter avec vos contacts',
                style: GoogleFonts.inter(
                    fontSize: 14, color: ThemeColors.textSecondary(isDark)),
                textAlign: TextAlign.center),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const UsersListScreen()));
              },
              icon: const Icon(Icons.person_add_outlined, size: 20),
              label: Text('Trouver des contacts',
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600, fontSize: 15)),
              style: ElevatedButton.styleFrom(
                backgroundColor: BrandColors.bluePrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
