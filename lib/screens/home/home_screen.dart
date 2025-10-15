import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../models/user_model.dart';
import '../../models/conversation_model.dart';
import '../../models/status_model.dart';
import '../../models/group_model.dart';
import '../../models/voice_message_model.dart';
import '../../services/chat_service.dart';
import '../../services/status_service.dart';
import '../../services/voice_conversation_service.dart';
import '../../services/group_service.dart';
import '../../utils/constants.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/status_card.dart';
import '../../widgets/group_icon.dart';
import '../profile/profile_screen.dart';
import '../users/users_list_screen.dart';
import '../chat/chat_screen.dart';
import '../status/create_status_screen.dart';
import '../status/status_view_screen.dart';
import '../status/my_statuses_screen.dart';
import '../voice/voice_conversation_screen.dart';
import '../group/create_group_screen.dart';
import '../group/group_chat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Set<String> _selectedItems = {};
  bool _isSelectionMode = false;
  String _selectionType = ''; // 'conversation' ou 'group'

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    // Écouter les changements d'onglet pour mettre à jour les badges
    _tabController.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _toggleItemSelection(String itemId, String type) {
    setState(() {
      if (_selectedItems.contains(itemId)) {
        _selectedItems.remove(itemId);
        if (_selectedItems.isEmpty) {
          _isSelectionMode = false;
          _selectionType = '';
        }
      } else {
        _selectedItems.add(itemId);
        _isSelectionMode = true;
        _selectionType = type;
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _selectedItems.clear();
      _isSelectionMode = false;
      _selectionType = '';
    });
  }

  void _deleteSelectedItems(UserModel currentUser) {
    if (_selectedItems.isEmpty) return;

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final itemCount = _selectedItems.length;
    final itemIds = _selectedItems.toList();
    final selectionType = _selectionType;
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
              Expanded(
                child: Text(
                  'Confirmer',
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
            selectionType == 'conversation'
                ? 'Voulez-vous vraiment supprimer $itemCount conversation${itemCount > 1 ? 's' : ''} ? Tous les messages seront définitivement supprimés.'
                : selectionType == 'voice'
                    ? 'Voulez-vous vraiment supprimer $itemCount conversation${itemCount > 1 ? 's' : ''} vocale${itemCount > 1 ? 's' : ''} ? Tous les messages vocaux seront définitivement supprimés.'
                    : 'Voulez-vous vraiment supprimer/quitter $itemCount groupe${itemCount > 1 ? 's' : ''} ?',
            style: GoogleFonts.inter(
              color: ThemeColors.textSecondary(isDark),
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
                  color: ThemeColors.textSecondary(isDark),
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);

                await _performDeletion(currentUser, itemIds, selectionType,
                    scaffoldMessenger, itemCount);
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

  Future<void> _performDeletion(
    UserModel currentUser,
    List<String> itemIds,
    String selectionType,
    ScaffoldMessengerState scaffoldMessenger,
    int itemCount,
  ) async {
    try {
      if (selectionType == 'conversation') {
        // Supprimer les conversations
        for (final convId in itemIds) {
          await FirebaseFirestore.instance
              .collection('conversations')
              .doc(convId)
              .delete();

          // Supprimer aussi tous les messages
          final messages = await FirebaseFirestore.instance
              .collection('messages')
              .where('conversationId', isEqualTo: convId)
              .get();

          for (final msg in messages.docs) {
            await msg.reference.delete();
          }
        }
      } else if (selectionType == 'group') {
        // Pour les groupes, vérifier les permissions
        for (final groupId in itemIds) {
          final groupDoc = await FirebaseFirestore.instance
              .collection('groups')
              .doc(groupId)
              .get();

          if (groupDoc.exists) {
            final group = GroupModel.fromFirestore(groupDoc);

            if (group.creatorId == currentUser.uid) {
              // Créateur → Supprime le groupe
              await GroupService().deleteGroup(
                groupId: groupId,
                userId: currentUser.uid,
              );
            } else {
              // Membre → Quitte le groupe
              await GroupService().leaveGroup(
                groupId: groupId,
                userId: currentUser.uid,
              );
            }
          }
        }
      } else if (selectionType == 'voice') {
        // Supprimer les conversations vocales
        for (final convId in itemIds) {
          await FirebaseFirestore.instance
              .collection('voiceConversations')
              .doc(convId)
              .delete();

          // Supprimer aussi tous les messages vocaux et leurs fichiers audio
          final messages = await FirebaseFirestore.instance
              .collection('voiceMessages')
              .where('conversationId', isEqualTo: convId)
              .get();

          for (final msg in messages.docs) {
            final message = VoiceMessageModel.fromFirestore(msg);

            // Supprimer le fichier audio du Storage
            if (message.audioUrl.isNotEmpty) {
              try {
                await FirebaseStorage.instance
                    .refFromURL(message.audioUrl)
                    .delete();
              } catch (e) {
                print('❌ Erreur suppression audio: $e');
              }
            }

            // Supprimer le document
            await msg.reference.delete();
          }
        }
      }

      if (!mounted) return;

      _exitSelectionMode();

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  selectionType == 'conversation'
                      ? '$itemCount conversation${itemCount > 1 ? 's' : ''} supprimée${itemCount > 1 ? 's' : ''}'
                      : selectionType == 'voice'
                          ? '$itemCount conversation${itemCount > 1 ? 's' : ''} vocale${itemCount > 1 ? 's' : ''} supprimée${itemCount > 1 ? 's' : ''}'
                          : '$itemCount groupe${itemCount > 1 ? 's' : ''} supprimé${itemCount > 1 ? 's' : ''}',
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
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print('Erreur suppression: $e');
    }
  }

  Widget _buildTabWithBadge({
    required IconData icon,
    required String text,
    required UserModel user,
    required String type,
    required bool isDark,
  }) {
    return Tab(
      height: 65, // Augmenter la hauteur pour éviter le débordement
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20),
                const SizedBox(height: 6),
                Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
            // Badge de notification
            type == 'status'
                // Pour les statuts, on garde le StreamBuilder
                ? StreamBuilder<int>(
                    stream: _getStatusUnreadStream(user.uid),
                    builder: (context, snapshot) {
                      final count = snapshot.data ?? 0;

                      if (count == 0) return const SizedBox.shrink();
                      if (_tabController.index == 3)
                        return const SizedBox.shrink();

                      return Positioned(
                        right: -8,
                        top: -2,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.8, end: 1.2),
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeInOut,
                          builder: (context, scale, child) {
                            return Transform.scale(
                              scale: scale,
                              child: child,
                            );
                          },
                          onEnd: () {
                            if (context.mounted) {
                              Future.delayed(const Duration(milliseconds: 100),
                                  () {
                                if (context.mounted) {
                                  (context as Element).markNeedsBuild();
                                }
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  BrandColors.blueElectric,
                                  BrandColors.blueRoyal,
                                ],
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      BrandColors.blueElectric.withOpacity(0.6),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 18,
                              minHeight: 18,
                            ),
                            child: Center(
                              child: Text(
                                count > 99 ? '99+' : '$count',
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  height: 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  )
                // Pour messages, groups, voice, on utilise directement le cache
                : Builder(
                    builder: (context) {
                      final dataCache = context.watch<DataCacheProvider>();
                      final count = _getUnreadCount(type, dataCache);

                      // Ne pas afficher si pas de nouveauté
                      if (count == 0) return const SizedBox.shrink();

                      // Cacher le badge si on est sur l'onglet actif
                      final tabIndex = type == 'messages'
                          ? 0
                          : type == 'groups'
                              ? 1
                              : type == 'voice'
                                  ? 2
                                  : 3;
                      if (_tabController.index == tabIndex) {
                        return const SizedBox.shrink();
                      }

                      return Positioned(
                        right: -8,
                        top: -2,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.8, end: 1.2),
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeInOut,
                          builder: (context, scale, child) {
                            return Transform.scale(
                              scale: scale,
                              child: child,
                            );
                          },
                          onEnd: () {
                            // Répéter l'animation indéfiniment
                            if (context.mounted) {
                              Future.delayed(const Duration(milliseconds: 100),
                                  () {
                                if (context.mounted) {
                                  (context as Element).markNeedsBuild();
                                }
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  BrandColors.blueElectric,
                                  BrandColors.blueRoyal,
                                ],
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      BrandColors.blueElectric.withOpacity(0.6),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 18,
                              minHeight: 18,
                            ),
                            child: Center(
                              child: Text(
                                count > 99 ? '99+' : '$count',
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  height: 1,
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
    );
  }

  /// Badge de connexion dans l'AppBar
  Widget _buildConnectionBadge(bool isDark) {
    final isOnline = context.watch<ConnectivityProvider>().isOnline;
    final dataCache = context.watch<DataCacheProvider>();

    return GestureDetector(
      onTap: () => _showConnectionStatus(isDark, isOnline, dataCache),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isOnline
              ? Colors.green.withOpacity(0.15)
              : Colors.orange.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isOnline
                ? Colors.green.withOpacity(0.3)
                : Colors.orange.withOpacity(0.3),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isOnline ? Colors.green : Colors.orange,
                boxShadow: [
                  BoxShadow(
                    color: (isOnline ? Colors.green : Colors.orange)
                        .withOpacity(0.5),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              isOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
              size: 16,
              color: isOnline ? Colors.green : Colors.orange,
            ),
          ],
        ),
      ),
    );
  }

  /// Dialogue d'état de connexion
  void _showConnectionStatus(
      bool isDark, bool isOnline, DataCacheProvider cache) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: isDark ? DarkColors.surface : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icône principale
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: isOnline
                          ? [Colors.green, Colors.green.shade700]
                          : [Colors.orange, Colors.orange.shade700],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (isOnline ? Colors.green : Colors.orange)
                            .withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Icon(
                    isOnline
                        ? Icons.cloud_done_rounded
                        : Icons.cloud_off_rounded,
                    size: 40,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 20),

                // Titre
                Text(
                  isOnline ? 'Connecté' : 'Hors ligne',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: ThemeColors.textPrimary(isDark),
                  ),
                ),
                const SizedBox(height: 12),

                // Description
                Text(
                  isOnline ? 'Vous êtes en ligne' : 'Mode hors ligne activé',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: ThemeColors.textSecondary(isDark),
                  ),
                ),
                const SizedBox(height: 24),

                // Détails
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? DarkColors.surfaceLight : AppColors.slate50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStatusRow(
                        icon: Icons.signal_wifi_4_bar_rounded,
                        label: 'Connexion réseau',
                        value: isOnline ? 'Active' : 'Inactive',
                        isActive: isOnline,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 12),
                      _buildStatusRow(
                        icon: Icons.storage_rounded,
                        label: 'Cache local',
                        value: cache.isInitialized
                            ? 'Activé et valide'
                            : 'Initialisation...',
                        isActive: cache.isInitialized,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 12),
                      _buildStatusRow(
                        icon: Icons.chat_bubble_rounded,
                        label: 'Conversations',
                        value: '${cache.conversations.length} en cache',
                        isActive: true,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 12),
                      _buildStatusRow(
                        icon: Icons.group_rounded,
                        label: 'Groupes',
                        value: '${cache.groups.length} en cache',
                        isActive: true,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 12),
                      _buildStatusRow(
                        icon: Icons.mic_rounded,
                        label: 'Vocaux',
                        value: '${cache.voiceConversations.length} en cache',
                        isActive: true,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Message d'info
                if (!isOnline)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.orange.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: Colors.orange.shade700,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Les messages seront envoyés automatiquement lorsque la connexion sera rétablie',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Colors.orange.shade700,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (!isOnline) const SizedBox(height: 20),

                // Bouton fermer
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BrandColors.bluePrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Compris',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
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

  /// Ligne de statut dans le dialogue
  Widget _buildStatusRow({
    required IconData icon,
    required String label,
    required String value,
    required bool isActive,
    required bool isDark,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: isActive
              ? BrandColors.blueElectric
              : ThemeColors.textSecondary(isDark),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: ThemeColors.textSecondary(isDark),
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isActive
                ? (isDark ? Colors.green.shade300 : Colors.green.shade700)
                : ThemeColors.textSecondary(isDark),
          ),
        ),
      ],
    );
  }

  /// Utilise le cache pour compter les non-lus - PAS de stream séparé
  int _getUnreadCount(String type, DataCacheProvider cache) {
    switch (type) {
      case 'messages':
        return cache.getUnreadMessagesCount();

      case 'groups':
        return cache.getUnreadGroupsCount();

      case 'voice':
        return cache.getUnreadVoiceCount();

      default:
        return 0;
    }
  }

  /// Pour les statuts, on garde un stream car il y a une logique complexe
  Stream<int> _getStatusUnreadStream(String userId) {
    return FirebaseFirestore.instance
        .collection('statuses')
        .where('expiresAt', isGreaterThan: Timestamp.now())
        .snapshots()
        .asyncMap((snapshot) async {
      int newStatusCount = 0;

      // Récupérer les contacts de l'utilisateur
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (!userDoc.exists) return 0;

      final userData = userDoc.data() as Map<String, dynamic>;
      final contacts = List<String>.from(userData['contacts'] ?? []);

      for (var doc in snapshot.docs) {
        final status = StatusModel.fromFirestore(doc);
        // Compter seulement les statuts des contacts qui n'ont pas été vus
        if (status.userId != userId &&
            contacts.contains(status.userId) &&
            !status.hasBeenViewedBy(userId)) {
          newStatusCount++;
        }
      }

      return newStatusCount;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final currentUserId = authProvider.currentUser?.uid;
    final dataCache = context.watch<DataCacheProvider>();

    if (currentUserId == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // Initialiser le cache UNE SEULE FOIS
    if (!dataCache.isInitialized) {
      dataCache.init(currentUserId);
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = UserModel.fromFirestore(snapshot.data!);

        return _buildHomeContent(context, user, authProvider);
      },
    );
  }

  Widget _buildHomeContent(
      BuildContext context, UserModel user, AuthProvider authProvider) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;

    final isOnline = context.watch<ConnectivityProvider>().isOnline;

    return WillPopScope(
      onWillPop: () async {
        if (_isSelectionMode) {
          _exitSelectionMode();
          return false;
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: ThemeColors.background(isDark),
        body: _buildMainContent(user, isDark),
      ),
    );
  }

  Widget _buildMainContent(UserModel user, bool isDark) {
    return Scaffold(
      backgroundColor: ThemeColors.background(isDark),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: isDark ? DarkColors.surface : Colors.white,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 70,
        leading: _isSelectionMode
            ? IconButton(
                icon: Icon(Icons.close, color: ThemeColors.textPrimary(isDark)),
                onPressed: _exitSelectionMode,
              )
            : null,
        title: _isSelectionMode
            ? Text(
                '${_selectedItems.length}',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: ThemeColors.textPrimary(isDark),
                ),
              )
            : Row(
                children: [
                  // Logo de l'app
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: BrandColors.blueElectric.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/logo.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Titre simple
                  Text(
                    'ChatApp',
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: ThemeColors.textPrimary(isDark),
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
        actions: _isSelectionMode
            ? [
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => _deleteSelectedItems(user),
                ),
              ]
            : [
                // Badge de connexion
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: _buildConnectionBadge(isDark),
                ),
                // Avatar cliquable
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ProfileScreen(),
                        ),
                      );
                    },
                    child: UserAvatar(
                      user: user,
                      size: 46,
                      showOnlineIndicator: false,
                      enableTap: false,
                    ),
                  ),
                ),
              ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: BrandColors.blueElectric,
          indicatorWeight: 3,
          labelColor: isDark ? Colors.white : BrandColors.bluePrimary,
          unselectedLabelColor: ThemeColors.textSecondary(isDark),
          labelStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
          tabs: [
            _buildTabWithBadge(
              icon: Icons.chat_bubble_rounded,
              text: 'Messages',
              user: user,
              type: 'messages',
              isDark: isDark,
            ),
            _buildTabWithBadge(
              icon: Icons.group_rounded,
              text: 'Groupes',
              user: user,
              type: 'groups',
              isDark: isDark,
            ),
            _buildTabWithBadge(
              icon: Icons.mic_rounded,
              text: 'Vocaux',
              user: user,
              type: 'voice',
              isDark: isDark,
            ),
            _buildTabWithBadge(
              icon: Icons.circle_outlined,
              text: 'Statuts',
              user: user,
              type: 'status',
              isDark: isDark,
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Onglet Messages
          _buildMessagesTab(user, isDark),
          // Onglet Groupes
          _buildGroupsTab(user, isDark),
          // Onglet Messages Vocaux
          _buildVoiceMessagesTab(user, isDark),
          // Onglet Statuts
          _buildStatusTab(user, isDark),
        ],
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (context, child) {
          final currentIndex = _tabController.index;
          final isMessagesTab = currentIndex == 0;
          final isGroupsTab = currentIndex == 1;
          final isVoiceTab = currentIndex == 2;

          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.95, end: 1.0),
            duration: const Duration(milliseconds: 1200),
            curve: Curves.easeInOut,
            builder: (context, scale, child) {
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: BrandColors.mainGradient,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: BrandColors.blueElectric.withOpacity(0.4),
                        blurRadius: 24,
                        spreadRadius: 2,
                        offset: const Offset(0, 8),
                      ),
                      BoxShadow(
                        color: BrandColors.bluePrimary.withOpacity(0.3),
                        blurRadius: 40,
                        spreadRadius: 5,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        if (isMessagesTab) {
                          // Menu pour messages: Nouveau chat ou Nouveau groupe
                          showModalBottomSheet(
                            context: context,
                            backgroundColor: Colors.transparent,
                            builder: (context) => _buildNewMessageMenu(isDark),
                          );
                        } else if (isGroupsTab) {
                          // Créer un nouveau groupe
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const CreateGroupScreen(),
                            ),
                          );
                        } else if (isVoiceTab) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const UsersListScreen(isVoiceChat: true),
                            ),
                          );
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const CreateStatusScreen(),
                            ),
                          );
                        }
                      },
                      child: Center(
                        child: Icon(
                          isMessagesTab
                              ? Icons.add_comment_rounded
                              : isGroupsTab
                                  ? Icons.group_add_rounded
                                  : isVoiceTab
                                      ? Icons.mic_rounded
                                      : Icons.add_circle_outline,
                          size: 28,
                          color: Colors.white,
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
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildMessagesTab(UserModel user, bool isDark) {
    final dataCache = context.watch<DataCacheProvider>();

    // Utiliser le cache - PAS de StreamBuilder ici
    final conversations = dataCache.conversations;
    final groups = dataCache.groups;

    // Créer une liste combinée avec un indicateur de type
    final List<Map<String, dynamic>> allItems = [];

    // Ajouter les groupes
    for (final group in groups) {
      allItems.add({
        'type': 'group',
        'data': group,
        'time': group.lastMessageTime ?? DateTime(1970),
      });
    }

    // Ajouter les conversations
    for (final conv in conversations) {
      allItems.add({
        'type': 'conversation',
        'data': conv,
        'time': conv.lastMessageTime ?? DateTime(1970),
      });
    }

    // Trier par date (les plus récents en premier)
    allItems.sort(
        (a, b) => (b['time'] as DateTime).compareTo(a['time'] as DateTime));

    final hasItems = allItems.isNotEmpty;

    if (!hasItems) {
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
                  child: Text(
                    '💬',
                    style: TextStyle(fontSize: 60),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Aucune conversation',
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: ThemeColors.textPrimary(isDark),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Commencez à discuter avec vos contacts',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: ThemeColors.textSecondary(isDark),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const UsersListScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.person_add_outlined, size: 20),
                label: Text(
                  'Trouver des contacts',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: BrandColors.bluePrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Liste des conversations et groupes triés par date
    return ListView.builder(
      padding: const EdgeInsets.only(top: 16, bottom: 100),
      physics: const BouncingScrollPhysics(),
      itemCount: allItems.length,
      itemBuilder: (context, index) {
        final item = allItems[index];

        if (item['type'] == 'group') {
          return _buildGroupTile(
              context, item['data'] as GroupModel, user.uid, isDark);
        } else {
          return _buildConversationTile(
            context,
            item['data'] as ConversationModel,
            user.uid,
            index,
          );
        }
      },
    );
  }

  Widget _buildGroupsTab(UserModel user, bool isDark) {
    final dataCache = context.watch<DataCacheProvider>();

    // Utiliser le cache - PAS de StreamBuilder
    final groups = dataCache.groups;

    if (groups.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.group_outlined,
              size: 80,
              color:
                  isDark ? Colors.white.withOpacity(0.3) : AppColors.slate300,
            ),
            const SizedBox(height: 16),
            Text(
              'Aucun groupe',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : AppColors.slate600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Créez votre premier groupe',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: isDark ? Colors.white54 : AppColors.slate500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final group = groups[index];
        return _buildGroupTile(context, group, user.uid, isDark);
      },
    );
  }

  Widget _buildVoiceMessagesTab(UserModel user, bool isDark) {
    final dataCache = context.watch<DataCacheProvider>();

    // Utiliser le cache - PAS de StreamBuilder
    final conversations = dataCache.voiceConversations;

    if (conversations.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.mic_none_rounded,
              size: 80,
              color:
                  isDark ? Colors.white.withOpacity(0.3) : AppColors.slate300,
            ),
            const SizedBox(height: 16),
            Text(
              'Aucune conversation vocale',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : AppColors.slate600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Les vocaux s\'effacent après 10min',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: isDark ? Colors.white54 : AppColors.slate500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: conversations.length,
      itemBuilder: (context, index) {
        final conversation = conversations[index];
        final otherUserId = conversation.getOtherUserId(user.uid);
        final unreadCount = conversation.unreadCount[user.uid] ?? 0;

        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(otherUserId)
              .snapshots(),
          builder: (context, userSnapshot) {
            if (!userSnapshot.hasData) {
              return const SizedBox.shrink();
            }

            final otherUser = UserModel.fromFirestore(userSnapshot.data!);
            final isSelected = _selectedItems.contains(conversation.id);

            return Opacity(
              opacity: isSelected ? 0.7 : 1.0,
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [DarkColors.surfaceLight, DarkColors.surface]
                        : [Colors.white, AppColors.slate50],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? BrandColors.blueElectric
                        : unreadCount > 0
                            ? BrandColors.blueElectric.withOpacity(0.5)
                            : (isDark
                                ? Colors.white.withOpacity(0.1)
                                : AppColors.slate200),
                    width: isSelected ? 3 : (unreadCount > 0 ? 2 : 1),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (unreadCount > 0
                              ? BrandColors.blueElectric
                              : Colors.black)
                          .withOpacity(isDark ? 0.3 : 0.08),
                      blurRadius: unreadCount > 0 ? 12 : 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      if (_isSelectionMode) {
                        _toggleItemSelection(conversation.id, 'voice');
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
                    onLongPress: () {
                      HapticFeedback.mediumImpact();
                      setState(() {
                        _isSelectionMode = true;
                        _selectionType = 'voice';
                        _selectedItems.add(conversation.id);
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Stack(
                            children: [
                              UserAvatar(user: otherUser, size: 56),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: BrandColors.blueElectric,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isDark
                                          ? DarkColors.surface
                                          : Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.mic_rounded,
                                    size: 12,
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
                                Text(
                                  otherUser.fullName,
                                  style: GoogleFonts.inter(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? Colors.white
                                        : AppColors.slate900,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    if (conversation.lastMessageId != null)
                                      StreamBuilder<bool>(
                                        stream: VoiceConversationService()
                                            .isVoiceMessagePending(
                                                conversation.lastMessageId!),
                                        builder: (context, pendingSnapshot) {
                                          final isPending =
                                              pendingSnapshot.data ?? false;
                                          if (!isPending)
                                            return const SizedBox.shrink();

                                          return Padding(
                                            padding:
                                                const EdgeInsets.only(right: 6),
                                            child: Icon(
                                              Icons.schedule_rounded,
                                              size: 14,
                                              color: Colors.orange,
                                            ),
                                          );
                                        },
                                      ),
                                    Expanded(
                                      child: Text(
                                        conversation.lastMessage?.isEmpty ==
                                                true
                                            ? 'Commencer un chat vocal'
                                            : (conversation.lastMessage ??
                                                '🎤 Message vocal'),
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          color: conversation
                                                      .lastMessage?.isEmpty ==
                                                  true
                                              ? (isDark
                                                  ? Colors.white54
                                                  : AppColors.slate500)
                                              : (isDark
                                                  ? Colors.white70
                                                  : AppColors.slate600),
                                          fontWeight: unreadCount > 0
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          fontStyle: conversation
                                                      .lastMessage?.isEmpty ==
                                                  true
                                              ? FontStyle.italic
                                              : FontStyle.normal,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.orange.withOpacity(0.3),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.access_time_rounded,
                                      size: 12,
                                      color: Colors.orange,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '10min',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.orange,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (unreadCount > 0) ...[
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        BrandColors.blueElectric,
                                        BrandColors.blueRoyal,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '$unreadCount',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ],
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

  Widget _buildStatusTab(UserModel user, bool isDark) {
    final isOnline = context.watch<ConnectivityProvider>().isOnline;

    return StreamBuilder<List<StatusModel>>(
      stream: StatusService().getContactsStatuses(user.uid).timeout(
            const Duration(seconds: 10),
            onTimeout: (sink) => sink.add([]),
          ),
      builder: (context, snapshot) {
        // Si pas de connexion et pas de données en cache
        if (!isOnline && !snapshot.hasData) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.cloud_off,
                  size: 80,
                  color: isDark
                      ? Colors.white.withOpacity(0.3)
                      : AppColors.slate300,
                ),
                const SizedBox(height: 16),
                Text(
                  'Mode hors ligne',
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : AppColors.slate600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Aucune donnée en cache.\nConnectez-vous pour voir les statuts.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: isDark ? Colors.white54 : AppColors.slate500,
                  ),
                ),
              ],
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 60, color: Colors.red.shade400),
                const SizedBox(height: 16),
                Text(
                  'Erreur de chargement',
                  style: GoogleFonts.poppins(
                    color: ThemeColors.textPrimary(isDark),
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    snapshot.error.toString(),
                    style: GoogleFonts.inter(
                      color: ThemeColors.textSecondary(isDark),
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final allStatuses = snapshot.data!;

        // Grouper les statuts par utilisateur
        final Map<String, List<StatusModel>> statusesByUser = {};
        for (var status in allStatuses) {
          if (!statusesByUser.containsKey(status.userId)) {
            statusesByUser[status.userId] = [];
          }
          statusesByUser[status.userId]!.add(status);
        }

        if (statusesByUser.isEmpty) {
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
                      child: Text(
                        '📝',
                        style: TextStyle(fontSize: 60),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Aucun statut',
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: ThemeColors.textPrimary(isDark),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Partagez ce que vous pensez',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: ThemeColors.textSecondary(isDark),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        // Séparer mes statuts des autres
        final myStatuses = statusesByUser[user.uid];
        final othersStatuses = Map.fromEntries(
          statusesByUser.entries.where((e) => e.key != user.uid),
        );

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Mon statut (si disponible)
            if (myStatuses != null)
              StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .snapshots(),
                builder: (context, userSnapshot) {
                  if (!userSnapshot.hasData) {
                    return const SizedBox.shrink();
                  }

                  final statusUser =
                      UserModel.fromFirestore(userSnapshot.data!);

                  return Column(
                    children: [
                      StatusCard(
                        statusUser: statusUser,
                        statuses: myStatuses,
                        isDark: isDark,
                        isCurrentUser: true,
                        currentUserId: user.uid,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => StatusViewScreen(
                                statuses: myStatuses,
                                initialIndex: 0,
                                user: statusUser,
                              ),
                            ),
                          );
                        },
                        onLongPress: () {
                          HapticFeedback.mediumImpact();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const MyStatusesScreen(),
                            ),
                          );
                        },
                      ),
                      if (othersStatuses.isNotEmpty) const SizedBox(height: 24),
                    ],
                  );
                },
              ),

            // Section "Statuts récents"
            if (othersStatuses.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 12),
                child: Text(
                  'Statuts récents',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : AppColors.slate600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),

              // Statuts des autres
              ...othersStatuses.entries.map((entry) {
                final userId = entry.key;
                final userStatuses = entry.value;

                return StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(userId)
                      .snapshots(),
                  builder: (context, userSnapshot) {
                    if (!userSnapshot.hasData) {
                      return const SizedBox.shrink();
                    }

                    final statusUser =
                        UserModel.fromFirestore(userSnapshot.data!);

                    return StatusCard(
                      statusUser: statusUser,
                      statuses: userStatuses,
                      isDark: isDark,
                      isCurrentUser: false,
                      currentUserId: user.uid,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => StatusViewScreen(
                              statuses: userStatuses,
                              initialIndex: 0,
                              user: statusUser,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              }).toList(),
            ],
          ],
        );
      },
    );
  }

  Widget _buildGroupTile(
    BuildContext context,
    GroupModel group,
    String currentUserId,
    bool isDark,
  ) {
    final unreadCount = group.unreadCount[currentUserId] ?? 0;

    return Opacity(
      opacity: _selectedItems.contains(group.id) ? 0.7 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [DarkColors.surfaceLight, DarkColors.surface]
                : [Colors.white, AppColors.slate50],
          ),
          borderRadius: BorderRadius.circular(20),
          border: _selectedItems.contains(group.id)
              ? Border.all(
                  color: BrandColors.blueElectric,
                  width: 3,
                )
              : Border.all(
                  color: unreadCount > 0
                      ? BrandColors.blueElectric.withOpacity(0.5)
                      : (isDark
                          ? Colors.white.withOpacity(0.1)
                          : AppColors.slate200),
                  width: unreadCount > 0 ? 2 : 1,
                ),
          boxShadow: [
            BoxShadow(
              color: (unreadCount > 0 ? BrandColors.blueElectric : Colors.black)
                  .withOpacity(isDark ? 0.3 : 0.08),
              blurRadius: unreadCount > 0 ? 12 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              if (_isSelectionMode) {
                _toggleItemSelection(group.id, 'group');
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => GroupChatScreen(groupId: group.id),
                  ),
                );
              }
            },
            onLongPress: () {
              HapticFeedback.mediumImpact();
              _toggleItemSelection(group.id, 'group');
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Icône du groupe
                  GroupIcon(
                    imageUrl: group.groupIcon,
                    size: 56,
                    groupName: group.name,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.name,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : AppColors.slate900,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (group.lastMessage.isNotEmpty &&
                                group.lastMessageId != null)
                              StreamBuilder<bool>(
                                stream: GroupService().isGroupMessagePending(
                                    group.lastMessageId!),
                                builder: (context, pendingSnapshot) {
                                  final isPending =
                                      pendingSnapshot.data ?? false;
                                  if (!isPending)
                                    return const SizedBox.shrink();

                                  return Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: Icon(
                                      Icons.schedule_rounded,
                                      size: 14,
                                      color: Colors.orange,
                                    ),
                                  );
                                },
                              ),
                            Expanded(
                              child: Text(
                                group.lastMessage.isNotEmpty
                                    ? group.lastMessage
                                    : '${group.memberCount} membres',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  color: isDark
                                      ? Colors.white70
                                      : AppColors.slate600,
                                  fontWeight: unreadCount > 0
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (group.lastMessageTime != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: BrandColors.blueRoyal,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _formatTime(group.lastMessageTime!),
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      if (unreadCount > 0) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                BrandColors.blueElectric,
                                BrandColors.blueRoyal,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$unreadCount',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConversationTile(
    BuildContext context,
    ConversationModel conversation,
    String currentUserId,
    int index,
  ) {
    final otherUserId = conversation.getOtherUserId(currentUserId);

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(otherUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final otherUser = UserModel.fromFirestore(snapshot.data!);
        final unreadCount = conversation.unreadCount[currentUserId] ?? 0;
        final isUnread = unreadCount > 0;

        final isDark = context.watch<ThemeProvider>().isDarkMode;

        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 300 + (index * 50)),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(0, 20 * (1 - value)),
              child: Opacity(
                opacity: value,
                child: child,
              ),
            );
          },
          child: Opacity(
            opacity: _selectedItems.contains(conversation.id) ? 0.7 : 1.0,
            child: Container(
              margin: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
              decoration: BoxDecoration(
                gradient: isUnread
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? [
                                DarkColors.surface,
                                DarkColors.surfaceLight.withOpacity(0.5)
                              ]
                            : [Colors.white, AppColors.slate50],
                      )
                    : null,
                color: isUnread
                    ? null
                    : (isDark ? DarkColors.surface : Colors.white),
                borderRadius: BorderRadius.circular(20),
                border: _selectedItems.contains(conversation.id)
                    ? Border.all(
                        color: BrandColors.blueElectric,
                        width: 3,
                      )
                    : (isUnread
                        ? Border.all(
                            color: isDark
                                ? AppColors.slate600
                                : AppColors.slate400,
                            width: 2,
                          )
                        : null),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(isDark ? 0.3 : 0.08),
                    blurRadius: isUnread ? 16 : 12,
                    spreadRadius: isUnread ? 1 : 0,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  splashColor: BrandColors.blueElectric.withOpacity(0.1),
                  highlightColor: BrandColors.blueElectric.withOpacity(0.05),
                  onTap: () {
                    if (_isSelectionMode) {
                      _toggleItemSelection(conversation.id, 'conversation');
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
                  onLongPress: () {
                    HapticFeedback.mediumImpact();
                    _toggleItemSelection(conversation.id, 'conversation');
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        // Avatar cliquable avec popup
                        GestureDetector(
                          onTap: () => _showUserQuickView(context, otherUser),
                          child: UserAvatar(
                            user: otherUser,
                            size: 60,
                            showOnlineIndicator: true,
                            enableTap: false,
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Infos
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          otherUser.fullName,
                                          style: GoogleFonts.poppins(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color:
                                                ThemeColors.textPrimary(isDark),
                                            letterSpacing: -0.2,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Row(
                                          children: [
                                            Text(
                                              '@${otherUser.username}',
                                              style: GoogleFonts.inter(
                                                fontSize: 13,
                                                color:
                                                    ThemeColors.textSecondary(
                                                        isDark),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            if (otherUser.isOnline) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF10B981)
                                                      .withOpacity(0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Container(
                                                      width: 6,
                                                      height: 6,
                                                      decoration:
                                                          const BoxDecoration(
                                                        color:
                                                            Color(0xFF10B981),
                                                        shape: BoxShape.circle,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      'En ligne',
                                                      style: GoogleFonts.inter(
                                                        fontSize: 11,
                                                        color: const Color(
                                                            0xFF10B981),
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (conversation.lastMessageTime != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: BrandColors.blueRoyal,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        _formatTime(
                                            conversation.lastMessageTime!),
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  if (conversation.lastMessageSenderId ==
                                          currentUserId &&
                                      conversation.lastMessageId != null)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: StreamBuilder<bool>(
                                        stream: ChatService().isMessagePending(
                                            conversation.lastMessageId!),
                                        builder: (context, pendingSnapshot) {
                                          final isPending =
                                              pendingSnapshot.data ?? false;

                                          return Icon(
                                            isPending
                                                ? Icons.schedule_rounded
                                                : Icons.done_all_rounded,
                                            size: 16,
                                            color: isPending
                                                ? Colors.orange
                                                : ThemeColors.textSecondary(
                                                    isDark),
                                          );
                                        },
                                      ),
                                    ),
                                  Expanded(
                                    child: Text(
                                      conversation.lastMessage ??
                                          'Aucun message',
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        color: isUnread
                                            ? ThemeColors.textPrimary(isDark)
                                            : ThemeColors.textSecondary(isDark),
                                        fontWeight: isUnread
                                            ? FontWeight.w500
                                            : FontWeight.w400,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Badge non lus
                        if (isUnread)
                          Container(
                            margin: const EdgeInsets.only(left: 12),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: BrandColors.blueRoyal,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$unreadCount',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showUserQuickView(BuildContext context, UserModel user) {
    final isDark = context.read<ThemeProvider>().isDarkMode;

    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? DarkColors.surface : Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Avatar grand
              UserAvatar(
                user: user,
                size: 100,
                showOnlineIndicator: true,
              ),
              const SizedBox(height: 20),
              // Nom complet
              Text(
                user.fullName,
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: ThemeColors.textPrimary(isDark),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              // Username
              Text(
                '@${user.username}',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: ThemeColors.textSecondary(isDark),
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              // Statut
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: user.isOnline ? Colors.green : AppColors.slate400,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    user.isOnline ? 'En ligne' : 'Hors ligne',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: user.isOnline
                          ? Colors.green.shade700
                          : AppColors.slate600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              if (user.bio != null && user.bio!.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? DarkColors.surfaceLight : AppColors.slate50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    user.bio!,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: ThemeColors.textSecondary(isDark),
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              // Boutons d'action
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      icon: Icon(Icons.close,
                          color: ThemeColors.textSecondary(isDark)),
                      label: Text(
                        'Fermer',
                        style: GoogleFonts.inter(
                            color: ThemeColors.textPrimary(isDark)),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: ThemeColors.border(isDark)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        Navigator.pop(context);
                        // Obtenir l'ID utilisateur actuel
                        final authProvider =
                            Provider.of<AuthProvider>(context, listen: false);
                        final currentUserId = authProvider.currentUser?.uid;
                        if (currentUserId == null) return;

                        // Créer ou récupérer la conversation
                        final conversationId =
                            await ChatService().getOrCreateConversation(
                          currentUserId,
                          user.uid,
                        );

                        // Ouvrir le chat
                        if (context.mounted) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChatScreen(
                                conversationId: conversationId,
                                otherUser: user,
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.chat_bubble, size: 18),
                      label: Text(
                        'Message',
                        style: GoogleFonts.inter(),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BrandColors.bluePrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (messageDate == today) {
      return DateFormat('HH:mm').format(dateTime);
    } else if (messageDate == today.subtract(const Duration(days: 1))) {
      return 'Hier';
    } else if (now.difference(dateTime).inDays < 7) {
      return DateFormat('E', 'fr_FR').format(dateTime);
    } else {
      return DateFormat('dd/MM').format(dateTime);
    }
  }

  Widget _buildNewMessageMenu(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [DarkColors.surface, DarkColors.background]
              : [Colors.white, AppColors.slate50],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Barre indicatrice
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color:
                    isDark ? Colors.white.withOpacity(0.3) : AppColors.slate300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),

            // Titre
            Text(
              'Nouvelle discussion',
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : AppColors.slate900,
              ),
            ),
            const SizedBox(height: 24),

            // Bouton Nouveau chat
            _buildMenuOption(
              icon: Icons.person_add_rounded,
              title: 'Nouveau chat',
              subtitle: 'Discuter avec un contact',
              gradient: const LinearGradient(
                colors: [BrandColors.bluePrimary, BrandColors.blueElectric],
              ),
              isDark: isDark,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const UsersListScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),

            // Bouton Nouveau groupe
            _buildMenuOption(
              icon: Icons.group_add_rounded,
              title: 'Nouveau groupe',
              subtitle: 'Créer un groupe de discussion',
              gradient: const LinearGradient(
                colors: [BrandColors.blueElectric, BrandColors.blueRoyal],
              ),
              isDark: isDark,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CreateGroupScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Gradient gradient,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [DarkColors.surfaceLight, DarkColors.surface]
              : [Colors.white, AppColors.slate50],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.1) : AppColors.slate200,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.3)
                : AppColors.slate900.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: BrandColors.blueElectric.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    icon,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : AppColors.slate900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: isDark ? Colors.white70 : AppColors.slate600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 18,
                  color: isDark ? Colors.white54 : AppColors.slate400,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
