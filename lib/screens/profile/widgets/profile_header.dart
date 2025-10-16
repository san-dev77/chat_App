import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/theme_provider.dart';
import '../../../models/user_model.dart';
import '../../../utils/constants.dart';
import '../../../widgets/emoji_selector.dart';
import '../../../widgets/color_selector.dart';
import '../../../widgets/user_avatar.dart';
import '../../../widgets/image_crop_screen.dart';

class ProfileHeader extends StatelessWidget {
  final UserModel user;

  const ProfileHeader({super.key, required this.user});

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }

  Future<void> _changeProfilePhoto(BuildContext context) async {
    final authUser = context.read<AuthProvider>().currentUser;
    final isDark = context.read<ThemeProvider>().isDarkMode;
    if (authUser == null) return;

    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: isDark ? DarkColors.surface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text('Choisir une photo', style: GoogleFonts.inter()),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: Text('Prendre une photo', style: GoogleFonts.inter()),
              onTap: () => Navigator.pop(context, 'camera'),
            ),
            if (user.photoUrl != null)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: Text('Supprimer',
                    style: GoogleFonts.inter(color: Colors.red)),
                onTap: () => Navigator.pop(context, 'delete'),
              ),
            ListTile(
              leading: const Icon(Icons.emoji_emotions),
              title: Text('Utiliser un emoji', style: GoogleFonts.inter()),
              onTap: () => Navigator.pop(context, 'emoji'),
            ),
          ],
        ),
      ),
    );

    if (action == null || !context.mounted) return;

    if (action == 'emoji') {
      final emoji = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (context) => EmojiSelector(currentEmoji: user.emojiAvatar),
      );

      if (emoji != null && context.mounted) {
        if (user.photoUrl != null) {
          try {
            await FirebaseStorage.instance
                .ref('profile_images/${user.uid}.jpg')
                .delete();
          } catch (e) {}
        }
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({
          'emojiAvatar': emoji,
          'photoUrl': null,
        });
      }
      return;
    }

    if (action == 'delete') {
      try {
        await FirebaseStorage.instance
            .ref('profile_images/${user.uid}.jpg')
            .delete();
      } catch (e) {}
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'photoUrl': null});
      return;
    }

    final picker = ImagePicker();
    final source =
        action == 'camera' ? ImageSource.camera : ImageSource.gallery;
    final pickedFile = await picker.pickImage(source: source);

    if (pickedFile != null && context.mounted) {
      final croppedData = await Navigator.push<Uint8List>(
        context,
        MaterialPageRoute(
          builder: (context) =>
              ImageCropScreen(imageFile: File(pickedFile.path)),
        ),
      );

      if (croppedData != null) {
        try {
          await FirebaseStorage.instance
              .ref('profile_images/${user.uid}.jpg')
              .delete();
        } catch (e) {}

        final ref =
            FirebaseStorage.instance.ref('profile_images/${user.uid}.jpg');
        await ref.putData(croppedData);
        final photoUrl = await ref.getDownloadURL();

        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({'photoUrl': photoUrl});
      }
    }
  }

  Future<void> _selectBannerColor(BuildContext context) async {
    final color = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ColorSelector(currentColor: user.bannerColor),
    );

    if (color != null && context.mounted) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'bannerColor': color});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 280,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _hexToColor(user.bannerColor),
            _hexToColor(user.bannerColor).withOpacity(0.8),
          ],
        ),
      ),
      child: Stack(
        children: [
          // Pattern
          Positioned.fill(
            child: Opacity(
              opacity: 0.1,
              child: CustomPaint(painter: _DotPatternPainter()),
            ),
          ),

          // Bouton couleur bannière
          Positioned(
            top: 50,
            right: 16,
            child: IconButton(
              icon: const Icon(Icons.palette_outlined,
                  color: Colors.white, size: 28),
              onPressed: () => _selectBannerColor(context),
              tooltip: 'Changer la couleur',
            ),
          ),

          // Avatar
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Center(
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 25,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    child: UserAvatar(
                        user: user, size: 140, showOnlineIndicator: false),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: () => _changeProfilePhoto(context),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: BrandColors.mainGradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: BrandColors.blueElectric.withOpacity(0.5),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.camera_alt,
                            color: Colors.white, size: 18),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DotPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    for (double x = 0; x < size.width; x += 20) {
      for (double y = 0; y < size.height; y += 20) {
        canvas.drawCircle(Offset(x, y), 2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
