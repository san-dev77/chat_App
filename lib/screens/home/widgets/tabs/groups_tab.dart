import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../models/user_model.dart';
import '../../../../providers/theme_provider.dart';
import '../../../../providers/data_cache_provider.dart';
import '../../../../providers/connectivity_provider.dart';
import '../../../../utils/constants.dart';
import '../tiles/group_tile.dart';
import '../../../group/group_chat_screen.dart';

class GroupsTab extends StatelessWidget {
  final UserModel user;
  final Set<String> selectedItems;
  final Function(String, String) onToggleSelection;

  const GroupsTab({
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

    final groups = dataCache.groups;

    // Afficher le loader SEULEMENT au premier chargement (pas de données ET pas initialisé)
    if (!dataCache.isInitialized && groups.isEmpty) {
      return Center(
          child: CircularProgressIndicator(color: BrandColors.blueElectric));
    }

    if (!isOnline && groups.isEmpty) {
      return _buildOfflineView(isDark);
    }

    if (groups.isEmpty) {
      return _buildEmptyView(isDark);
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final group = groups[index];
        return GroupTile(
          group: group,
          currentUserId: user.uid,
          isSelected: selectedItems.contains(group.id),
          onLongPress: () => onToggleSelection(group.id, 'group'),
          onTap: () {
            if (selectedItems.isNotEmpty) {
              onToggleSelection(group.id, 'group');
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => GroupChatScreen(groupId: group.id),
                ),
              );
            }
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
          Icon(Icons.group_outlined,
              size: 80,
              color:
                  isDark ? Colors.white.withOpacity(0.3) : AppColors.slate300),
          const SizedBox(height: 16),
          Text('Aucun groupe',
              style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white70 : AppColors.slate600)),
          const SizedBox(height: 8),
          Text('Créez votre premier groupe',
              style: GoogleFonts.inter(
                  fontSize: 14,
                  color: isDark ? Colors.white54 : AppColors.slate500)),
        ],
      ),
    );
  }
}
