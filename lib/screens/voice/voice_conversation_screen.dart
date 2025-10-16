import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../models/user_model.dart';
import '../../models/voice_message_model.dart';
import '../../models/view_once_message_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/voice_conversation_service.dart';
import '../../services/view_once_service.dart';
import '../../utils/constants.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/audio_recorder_widget.dart';
import '../../widgets/audio_player_widget.dart';
import '../../widgets/view_once_message_bubble.dart';
import '../../utils/chat_background_patterns.dart';
import '../view_once/image_preview_screen.dart';

class VoiceConversationScreen extends StatefulWidget {
  final String conversationId;
  final UserModel otherUser;

  const VoiceConversationScreen({
    super.key,
    required this.conversationId,
    required this.otherUser,
  });

  @override
  State<VoiceConversationScreen> createState() =>
      _VoiceConversationScreenState();
}

class _VoiceConversationScreenState extends State<VoiceConversationScreen> {
  final _voiceService = VoiceConversationService();
  final _viewOnceService = ViewOnceService();
  final _imagePicker = ImagePicker();
  final Set<String> _selectedMessages = {};
  bool _isSelectionMode = false;

  @override
  void initState() {
    super.initState();
    _markAsRead();
  }

  Future<void> _markAsRead() async {
    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser != null) {
      await _voiceService.markAsRead(
        conversationId: widget.conversationId,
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

  Future<void> _sendViewOnceImage() async {
    try {
      // Capturer les valeurs AVANT toute opération async
      final authProvider = context.read<AuthProvider>();
      final currentUserId = authProvider.currentUser?.uid;
      final scaffoldMessenger = ScaffoldMessenger.of(context);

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

              // 3. Afficher un loader
              scaffoldMessenger.showSnackBar(
                const SnackBar(
                  content: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 12),
                      Text('Envoi de la photo...'),
                    ],
                  ),
                  duration: Duration(seconds: 3),
                ),
              );

              // 4. Envoyer l'image
              try {
                await _viewOnceService.sendViewOnceImage(
                  conversationId: conversationId,
                  senderId: currentUserId,
                  receiverId: otherUserId,
                  imageFile: finalImage,
                  isVoiceConversation:
                      true, // TRUE pour les conversations vocales
                );

                scaffoldMessenger.hideCurrentSnackBar();
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.white),
                        SizedBox(width: 12),
                        Text('Photo envoyée'),
                      ],
                    ),
                    backgroundColor: Colors.green,
                    duration: Duration(seconds: 2),
                  ),
                );
              } catch (e) {
                scaffoldMessenger.hideCurrentSnackBar();
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text('Erreur : $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
          ),
        ),
      );
    } catch (e) {
      print('Erreur _sendViewOnceImage: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: Colors.red,
        ),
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
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _selectedMessages.clear();
      _isSelectionMode = false;
    });
  }

  Future<void> _deleteSelectedMessages() async {
    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser == null) return;

    final messageCount = _selectedMessages.length;
    final messageIds = _selectedMessages.toList();
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    bool? deleteForEveryone;

    final choice = await showDialog<bool?>(
      context: context,
      builder: (dialogContext) {
        final isDark = context.watch<ThemeProvider>().isDarkMode;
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
                    'Supprimer $messageCount message${messageCount > 1 ? 's' : ''} vocal${messageCount > 1 ? 'ux' : ''} ?',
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
                        color: deleteForEveryone == false
                            ? (isDark
                                ? BrandColors.blueElectric.withOpacity(0.2)
                                : AppColors.slate100)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: deleteForEveryone == false
                              ? BrandColors.blueElectric
                              : (isDark
                                  ? AppColors.slate700
                                  : AppColors.slate300),
                          width: deleteForEveryone == false ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            deleteForEveryone == false
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: deleteForEveryone == false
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
                  const SizedBox(height: 10),

                  // Option 2: Supprimer pour tout le monde
                  GestureDetector(
                    onTap: () => setState(() => deleteForEveryone = true),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: deleteForEveryone == true
                            ? Colors.red.withOpacity(0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: deleteForEveryone == true
                              ? Colors.red
                              : (isDark
                                  ? AppColors.slate700
                                  : AppColors.slate300),
                          width: deleteForEveryone == true ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            deleteForEveryone == true
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: deleteForEveryone == true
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
                                color: deleteForEveryone == true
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
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, null),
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
                  onPressed: () =>
                      Navigator.pop(dialogContext, deleteForEveryone),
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

    if (choice == null) return;
    if (!mounted) return;

    try {
      if (choice) {
        // Supprimer pour tout le monde
        await _voiceService.deleteMessages(
          messageIds: messageIds,
          userId: currentUser.uid,
        );
      } else {
        // Masquer pour moi uniquement
        await _hideVoiceMessages(messageIds, currentUser.uid);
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
                '$messageCount message${messageCount > 1 ? 's' : ''} ${choice ? 'supprimé' : 'masqué'}${messageCount > 1 ? 's' : ''}',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: const Text('❌ Erreur lors de la suppression'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _hideVoiceMessages(
      List<String> messageIds, String userId) async {
    try {
      for (final messageId in messageIds) {
        await FirebaseFirestore.instance
            .collection('voiceMessages')
            .doc(messageId)
            .update({
          'hiddenBy': FieldValue.arrayUnion([userId]),
        });
      }
    } catch (e) {
      print('Erreur masquage messages vocaux: $e');
    }
  }

  void _showVoiceRecorder() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => AudioRecorderWidget(
        maxDurationSeconds: VoiceConversationService.MAX_DURATION_SECONDS,
        onRecordingComplete: (audioFile, duration) async {
          await _sendVoiceMessage(audioFile, duration);
        },
      ),
    );
  }

  Future<void> _sendVoiceMessage(File audioFile, int duration) async {
    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser == null) return;

    try {
      final success = await _voiceService.sendVoiceMessage(
        conversationId: widget.conversationId,
        senderId: currentUser.uid,
        audioFile: audioFile,
        duration: duration,
      );

      if (!success && mounted) {
        _showLimitReachedDialog();
      }
    } catch (e) {
      print('Erreur envoi vocal: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erreur lors de l\'envoi',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showLimitReachedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: Colors.orange, size: 28),
            const SizedBox(width: 12),
            Text(
              'Limite atteinte',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ],
        ),
        content: Text(
          'Cette conversation a atteint la limite de ${VoiceConversationService.MAX_VOICE_MESSAGES} messages vocaux.\n\nSupprimez les anciens messages pour continuer.',
          style: GoogleFonts.inter(fontSize: 15, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Annuler',
              style: GoogleFonts.inter(
                color: AppColors.slate600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _showDeleteConfirmation();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Tout effacer',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Confirmer la suppression',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Êtes-vous sûr de vouloir supprimer tous les messages vocaux de cette conversation ?',
          style: GoogleFonts.inter(fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Annuler',
              style: GoogleFonts.inter(fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _deleteAllMessages();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Supprimer',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAllMessages() async {
    try {
      await _voiceService.deleteAllVoiceMessages(widget.conversationId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Tous les messages ont été supprimés',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: BrandColors.blueRoyal,
          ),
        );
      }
    } catch (e) {
      print('Erreur suppression: $e');
    }
  }

  Widget _buildDeletedMessage(
      VoiceMessageModel message, bool isMe, bool isDark) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(message.deletedBy)
          .get(),
      builder: (context, snapshot) {
        String deleterName = 'Utilisateur';
        if (snapshot.hasData && snapshot.data?.exists == true) {
          deleterName =
              (snapshot.data!.data() as Map<String, dynamic>)['fullName'] ??
                  'Utilisateur';
        }

        return Container(
          constraints: const BoxConstraints(maxWidth: 280),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark
                ? DarkColors.surfaceLight.withOpacity(0.5)
                : AppColors.slate100,
            border: Border.all(
              color:
                  isDark ? Colors.white.withOpacity(0.1) : AppColors.slate300,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.block,
                size: 18,
                color: isDark ? Colors.white54 : AppColors.slate500,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Message vocal supprimé par $deleterName',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: isDark ? Colors.white54 : AppColors.slate500,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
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
        // Valeurs par défaut
        String userBgColor = 'default';
        String userBgPattern = 'none';

        if (userSnapshot.hasData && userSnapshot.data!.data() != null) {
          final data = userSnapshot.data!.data() as Map<String, dynamic>;
          userBgColor = data['chatBackground'] ?? 'default';
          userBgPattern = data['chatBackgroundPattern'] ?? 'none';
        }

        return Scaffold(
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
                              icon: Icon(
                                Icons.close,
                                color:
                                    isDark ? Colors.white : AppColors.slate900,
                              ),
                              onPressed: _exitSelectionMode,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${_selectedMessages.length} sélectionné${_selectedMessages.length > 1 ? "s" : ""}',
                                style: GoogleFonts.inter(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.slate900,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.delete_rounded,
                                color: Colors.red,
                              ),
                              onPressed: _deleteSelectedMessages,
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            IconButton(
                              icon: Icon(
                                Icons.arrow_back,
                                color:
                                    isDark ? Colors.white : AppColors.slate900,
                              ),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            const SizedBox(width: 8),
                            UserAvatar(user: widget.otherUser, size: 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    widget.otherUser.fullName,
                                    style: GoogleFonts.inter(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? Colors.white
                                          : AppColors.slate900,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.mic_rounded,
                                        size: 12,
                                        color: BrandColors.blueElectric,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Messages vocaux',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: BrandColors.blueElectric,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // Bouton supprimer tout
                            IconButton(
                              icon: Icon(
                                Icons.delete_outline,
                                color: Colors.red.withOpacity(0.8),
                              ),
                              onPressed: _showDeleteConfirmation,
                              tooltip: 'Tout effacer',
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
          body: Column(
            children: [
              // Avertissement en haut
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  border: Border.all(
                    color: Colors.orange.withOpacity(0.3),
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.orange,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Max ${VoiceConversationService.MAX_VOICE_MESSAGES} vocaux • Suppression auto après 10min',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: isDark
                              ? Colors.orange.shade200
                              : Colors.orange.shade800,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Liste des messages (avec pending messages)
              Expanded(
                child: Stack(
                  children: [
                    // Motif de fond
                    if (userBgPattern != 'none')
                      Positioned.fill(
                        child: CustomPaint(
                          painter:
                              getChatBackgroundPainter(userBgPattern, isDark),
                        ),
                      ),
                    // Messages
                    StreamBuilder<List<VoiceMessageModel>>(
                      stream: _voiceService.getVoiceMessages(
                          widget.conversationId,
                          userId: currentUser.uid),
                      builder: (context, snapshot) {
                        // Afficher le loader SEULEMENT au premier chargement (pas de données du tout)
                        if (snapshot.connectionState ==
                                ConnectionState.waiting &&
                            !snapshot.hasData) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }

                        if (!snapshot.hasData || snapshot.data!.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.mic_none_rounded,
                                  size: 80,
                                  color: isDark
                                      ? Colors.white.withOpacity(0.3)
                                      : AppColors.slate300,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Aucun message vocal',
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
                                  'Appuyez sur le micro pour commencer',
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
                          reverse: true,
                          padding: const EdgeInsets.all(16),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final message = messages[index];
                            final isMe = message.senderId == currentUser.uid;

                            // Si c'est un message vue unique, afficher le widget spécial
                            if (message.type == 'viewOnce') {
                              final viewOnceMessageId =
                                  message.viewOnceMessageId;

                              if (viewOnceMessageId == null) {
                                return const SizedBox.shrink();
                              }

                              return StreamBuilder<ViewOnceMessageModel?>(
                                stream: _viewOnceService
                                    .getViewOnceMessages(
                                  conversationId: widget.conversationId,
                                  isVoiceConversation: true,
                                )
                                    .map((list) {
                                  try {
                                    return list.firstWhere(
                                        (m) => m.id == viewOnceMessageId);
                                  } catch (e) {
                                    return null;
                                  }
                                }),
                                builder: (context, snapshot) {
                                  if (!snapshot.hasData ||
                                      snapshot.data == null) {
                                    return const SizedBox.shrink();
                                  }

                                  final viewOnceMsg = snapshot.data!;
                                  final msgId =
                                      message.id; // ID du message normal

                                  return ViewOnceMessageBubble(
                                    message: viewOnceMsg,
                                    currentUserId: currentUser.uid,
                                    conversationId: widget.conversationId,
                                    isVoiceConversation: true,
                                    isDark: isDark,
                                    messageId: msgId,
                                    isSelected:
                                        _selectedMessages.contains(msgId),
                                    onLongPress: () {
                                      setState(() {
                                        _isSelectionMode = true;
                                        _selectedMessages.add(msgId);
                                      });
                                    },
                                    onTap: _isSelectionMode
                                        ? () => _toggleMessageSelection(msgId)
                                        : null,
                                  );
                                },
                              );
                            }

                            // Animation d'entrée pour les nouveaux messages vocaux normaux
                            return TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.0, end: 1.0),
                              duration: const Duration(milliseconds: 600),
                              curve: Curves.elasticOut,
                              builder: (context, value, child) {
                                return Transform.scale(
                                  scale: 0.8 + (value * 0.2),
                                  alignment: isMe
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                                  child: Opacity(
                                    opacity: value.clamp(0.0, 1.0),
                                    child: child,
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Row(
                                  mainAxisAlignment: isMe
                                      ? MainAxisAlignment.end
                                      : MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (!isMe)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(right: 8),
                                        child: UserAvatar(
                                          user: widget.otherUser,
                                          size: 32,
                                          showOnlineIndicator: false,
                                        ),
                                      ),
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment: isMe
                                            ? CrossAxisAlignment.end
                                            : CrossAxisAlignment.start,
                                        children: [
                                          GestureDetector(
                                            onLongPress: () {
                                              HapticFeedback.mediumImpact();
                                              setState(() {
                                                _isSelectionMode = true;
                                                _selectedMessages
                                                    .add(message.id);
                                              });
                                            },
                                            onTap: _isSelectionMode
                                                ? () => _toggleMessageSelection(
                                                    message.id)
                                                : null,
                                            child: Opacity(
                                              opacity: _selectedMessages
                                                      .contains(message.id)
                                                  ? 0.7
                                                  : 1.0,
                                              child: Stack(
                                                clipBehavior: Clip.none,
                                                children: [
                                                  Container(
                                                    decoration:
                                                        _selectedMessages
                                                                .contains(
                                                                    message.id)
                                                            ? BoxDecoration(
                                                                border:
                                                                    Border.all(
                                                                  color: BrandColors
                                                                      .blueElectric,
                                                                  width: 3,
                                                                ),
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            16),
                                                              )
                                                            : null,
                                                    child: message.isDeleted
                                                        ? _buildDeletedMessage(
                                                            message,
                                                            isMe,
                                                            isDark)
                                                        : AudioPlayerWidget(
                                                            messageId:
                                                                message.id,
                                                            audioUrl: message
                                                                .audioUrl,
                                                            duration: message
                                                                .duration,
                                                            isMe: isMe,
                                                            isDark: isDark,
                                                            isListened: message
                                                                .isListened,
                                                          ),
                                                  ),
                                                  // Badge "Nouveau" pour les messages non écoutés
                                                  if (!message.isListened &&
                                                      !isMe)
                                                    Positioned(
                                                      top: -8,
                                                      right: -8,
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 8,
                                                          vertical: 4,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          gradient:
                                                              const LinearGradient(
                                                            colors: [
                                                              BrandColors
                                                                  .blueElectric,
                                                              BrandColors
                                                                  .blueRoyal,
                                                            ],
                                                          ),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(12),
                                                          boxShadow: [
                                                            BoxShadow(
                                                              color: BrandColors
                                                                  .blueElectric
                                                                  .withOpacity(
                                                                      0.4),
                                                              blurRadius: 8,
                                                              offset:
                                                                  const Offset(
                                                                      0, 2),
                                                            ),
                                                          ],
                                                        ),
                                                        child: Text(
                                                          'NOUVEAU',
                                                          style:
                                                              GoogleFonts.inter(
                                                            fontSize: 9,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color: Colors.white,
                                                            letterSpacing: 0.5,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  // Checkmark de sélection
                                                  if (_selectedMessages
                                                      .contains(message.id))
                                                    Positioned(
                                                      top: 8,
                                                      right: 8,
                                                      child: Container(
                                                        width: 24,
                                                        height: 24,
                                                        decoration:
                                                            BoxDecoration(
                                                          color: BrandColors
                                                              .blueElectric,
                                                          shape:
                                                              BoxShape.circle,
                                                          border: Border.all(
                                                            color: Colors.white,
                                                            width: 2,
                                                          ),
                                                        ),
                                                        child: const Icon(
                                                          Icons.check,
                                                          color: Colors.white,
                                                          size: 16,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              // Badge heure
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: (isDark
                                                          ? Colors.white
                                                          : AppColors.slate900)
                                                      .withOpacity(
                                                          isDark ? 0.12 : 0.08),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  DateFormat('HH:mm').format(
                                                      message.timestamp),
                                                  style: GoogleFonts.inter(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: isDark
                                                        ? Colors.white
                                                        : AppColors.slate700,
                                                  ),
                                                ),
                                              ),
                                              // Indicateur de pending (seulement pour mes messages)
                                              if (isMe) ...[
                                                const SizedBox(width: 6),
                                                StreamBuilder<bool>(
                                                  stream: _voiceService
                                                      .isVoiceMessagePending(
                                                          message.id),
                                                  builder: (context,
                                                      pendingSnapshot) {
                                                    final isPending =
                                                        pendingSnapshot.data ??
                                                            false;
                                                    if (!isPending)
                                                      return const SizedBox
                                                          .shrink();

                                                    return Container(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              4),
                                                      decoration: BoxDecoration(
                                                        color: Colors.orange
                                                            .withOpacity(0.2),
                                                        shape: BoxShape.circle,
                                                      ),
                                                      child: const Icon(
                                                        Icons.schedule_rounded,
                                                        size: 14,
                                                        color: Colors.orange,
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ],
                                              const SizedBox(width: 6),
                                              // Badge expiration
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.orange
                                                      .withOpacity(0.15),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: Colors.orange
                                                        .withOpacity(0.4),
                                                    width: 1,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.timer_outlined,
                                                      size: 12,
                                                      color: Colors
                                                          .orange.shade700,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      _getExpiryTime(
                                                          message.expiresAt),
                                                      style: GoogleFonts.inter(
                                                        fontSize: 10,
                                                        color: Colors
                                                            .orange.shade700,
                                                        fontWeight:
                                                            FontWeight.w700,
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
                                  ],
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

              // Bouton micro
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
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
                child: SafeArea(
                  child: StreamBuilder<List<VoiceMessageModel>>(
                    stream: _voiceService.getVoiceMessages(
                        widget.conversationId,
                        userId: currentUser.uid),
                    builder: (context, snapshot) {
                      final count = snapshot.data?.length ?? 0;
                      final canRecord =
                          count < VoiceConversationService.MAX_VOICE_MESSAGES;

                      return Row(
                        children: [
                          // Compteur
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: count >=
                                      VoiceConversationService
                                          .MAX_VOICE_MESSAGES
                                  ? Colors.red.withOpacity(0.1)
                                  : BrandColors.blueElectric.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: count >=
                                        VoiceConversationService
                                            .MAX_VOICE_MESSAGES
                                    ? Colors.red.withOpacity(0.3)
                                    : BrandColors.blueElectric.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              '$count/${VoiceConversationService.MAX_VOICE_MESSAGES}',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: count >=
                                        VoiceConversationService
                                            .MAX_VOICE_MESSAGES
                                    ? Colors.red
                                    : BrandColors.blueElectric,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Bouton trombone (vue unique)
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isDark
                                    ? [
                                        AppColors.slate700,
                                        AppColors.slate600,
                                      ]
                                    : [
                                        AppColors.slate300,
                                        AppColors.slate200,
                                      ],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: isDark
                                      ? Colors.black.withOpacity(0.3)
                                      : AppColors.slate900.withOpacity(0.1),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _sendViewOnceImage,
                                borderRadius: BorderRadius.circular(18),
                                child: Icon(
                                  Icons.attach_file_rounded,
                                  color: isDark
                                      ? Colors.white70
                                      : AppColors.slate700,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Bouton micro
                          Expanded(
                            child: Container(
                              height: 56,
                              decoration: BoxDecoration(
                                gradient: canRecord
                                    ? LinearGradient(
                                        colors: [
                                          BrandColors.blueElectric,
                                          BrandColors.blueRoyal,
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      )
                                    : null,
                                color: !canRecord
                                    ? (isDark
                                        ? AppColors.slate600
                                        : AppColors.slate400)
                                    : null,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: canRecord
                                    ? [
                                        BoxShadow(
                                          color: BrandColors.blueElectric
                                              .withOpacity(0.5),
                                          blurRadius: 16,
                                          spreadRadius: 1,
                                          offset: const Offset(0, 4),
                                        ),
                                        BoxShadow(
                                          color: BrandColors.blueRoyal
                                              .withOpacity(0.3),
                                          blurRadius: 24,
                                          spreadRadius: 2,
                                          offset: const Offset(0, 8),
                                        ),
                                      ]
                                    : [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.1),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: canRecord ? _showVoiceRecorder : null,
                                  borderRadius: BorderRadius.circular(20),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 18),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          canRecord
                                              ? Icons.mic_rounded
                                              : Icons.block_rounded,
                                          color: Colors.white,
                                          size: 26,
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          canRecord
                                              ? 'Enregistrer (1min)'
                                              : 'Limite atteinte',
                                          style: GoogleFonts.inter(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _getExpiryTime(DateTime expiresAt) {
    final now = DateTime.now();
    final difference = expiresAt.difference(now);

    if (difference.isNegative) {
      return 'expiré';
    }

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}min';
    }

    final hours = difference.inHours;
    final minutes = difference.inMinutes % 60;
    return '${hours}h${minutes.toString().padLeft(2, '0')}';
  }
}
