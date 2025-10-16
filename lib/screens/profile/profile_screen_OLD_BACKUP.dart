import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../models/user_model.dart';
import '../../utils/constants.dart';
import '../../widgets/emoji_selector.dart';
import '../../widgets/color_selector.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/image_crop_screen.dart';
import '../settings/settings_screen.dart';
import '../auth/signin_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _fullNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _bioController = TextEditingController();
  bool _isEditingFullName = false;
  bool _isEditingUsername = false;
  bool _isEditingPhone = false;
  bool _isEditingBio = false;
  String? _phoneNumber;
  String? _countryCode;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().currentUser;
    _fullNameController.text = user?.fullName ?? '';
    _usernameController.text = user?.username ?? '';
    _phoneController.text = user?.phoneNumber ?? '';
    _bioController.text = user?.bio ?? '';
    _countryCode = user?.countryCode;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }

  void _selectEmoji() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    final emoji = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => EmojiSelector(currentEmoji: user.emojiAvatar),
    );

    if (emoji != null && mounted) {
      // Supprimer l'ancienne photo si elle existe
      if (user.photoUrl != null) {
        await _deleteOldProfileImage(user.uid);
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'emojiAvatar': emoji, 'photoUrl': null});

      _showSuccessMessage('Avatar mis à jour !');
    }
  }

  Future<void> _changeProfilePhoto() async {
    final user = context.read<AuthProvider>().currentUser;
    final isDark = context.read<ThemeProvider>().isDarkMode;
    if (user == null) return;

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
                title: Text('Supprimer la photo',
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

    if (action == null) return;

    if (action == 'emoji') {
      _selectEmoji();
      return;
    }

    if (action == 'delete') {
      await _deleteOldProfileImage(user.uid);
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'photoUrl': null});
      _showSuccessMessage('Photo supprimée');
      return;
    }

    final picker = ImagePicker();
    final source =
        action == 'camera' ? ImageSource.camera : ImageSource.gallery;
    final pickedFile = await picker.pickImage(source: source);

    if (pickedFile != null && mounted) {
      // Ouvrir l'écran de recadrage
      final croppedData = await Navigator.push<Uint8List>(
        context,
        MaterialPageRoute(
          builder: (context) =>
              ImageCropScreen(imageFile: File(pickedFile.path)),
        ),
      );

      if (croppedData != null) {
        await _deleteOldProfileImage(user.uid);

        final ref = FirebaseStorage.instance
            .ref()
            .child('profile_images')
            .child('${user.uid}.jpg');

        await ref.putData(croppedData);
        final photoUrl = await ref.getDownloadURL();

        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({'photoUrl': photoUrl});

        _showSuccessMessage('Photo mise à jour !');
      }
    }
  }

  Future<void> _deleteOldProfileImage(String userId) async {
    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child('profile_images')
          .child('$userId.jpg');
      await ref.delete();
    } catch (e) {
      // Ignoré si pas d'image
    }
  }

  void _showFullScreenImage(BuildContext context, UserModel user) {
    if (user.photoUrl == null || user.photoUrl!.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              Center(
                child: Hero(
                  tag: 'profile_${user.uid}',
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 4.0,
                    child: Image.network(
                      user.photoUrl!,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close,
                            color: Colors.white, size: 28),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Text(
                        user.fullName,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _selectBannerColor() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    final color = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ColorSelector(currentColor: user.bannerColor),
    );

    if (color != null && mounted) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'bannerColor': color});

      _showSuccessMessage('Bannière mise à jour !');
    }
  }

  Future<void> _updateFullName() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    final newFullName = _fullNameController.text.trim();
    if (newFullName.isEmpty || newFullName.length < 2) {
      _showErrorMessage('Le nom doit contenir au moins 2 caractères');
      return;
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .update({'fullName': newFullName});

    setState(() => _isEditingFullName = false);
    _showSuccessMessage('Nom complet mis à jour !');
  }

  Future<void> _updateUsername() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    final newUsername = _usernameController.text.trim();
    if (newUsername.isEmpty || newUsername.length < 3) {
      _showErrorMessage(
          'Le nom d\'utilisateur doit contenir au moins 3 caractères');
      return;
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .update({'username': newUsername});

    setState(() => _isEditingUsername = false);
    _showSuccessMessage('Nom d\'utilisateur mis à jour !');
  }

  Future<void> _updatePhone() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
      'phoneNumber': _phoneNumber,
      'countryCode': _countryCode,
    });

    setState(() => _isEditingPhone = false);
    _showSuccessMessage('Téléphone mis à jour !');
  }

  Future<void> _updateBio() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    final newBio = _bioController.text.trim();
    if (newBio.length > 150) {
      _showErrorMessage('La bio ne peut pas dépasser 150 caractères');
      return;
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .update({'bio': newBio.isEmpty ? null : newBio});

    setState(() => _isEditingBio = false);
    _showSuccessMessage('Bio mise à jour !');
  }

  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Text(message, style: GoogleFonts.inter(color: Colors.white)),
          ],
        ),
        backgroundColor: BrandColors.blueRoyal,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Text(message, style: GoogleFonts.inter()),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final currentUserId = authProvider.currentUser?.uid;

    if (currentUserId == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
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

        return _buildProfileContent(context, user, authProvider);
      },
    );
  }

  Widget _buildProfileContent(
      BuildContext context, UserModel user, AuthProvider authProvider) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;

    return Scaffold(
      backgroundColor: ThemeColors.background(isDark),
      body: CustomScrollView(
        slivers: [
          // AppBar avec bannière et avatar intégré
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            backgroundColor: _hexToColor(user.bannerColor),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset(
                      'assets/logo.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Profil',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            centerTitle: false,
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_outlined, color: Colors.white),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SettingsScreen(),
                    ),
                  );
                },
                tooltip: 'Paramètres',
              ),
              IconButton(
                icon: const Icon(Icons.palette_outlined, color: Colors.white),
                onPressed: _selectBannerColor,
                tooltip: 'Changer la couleur',
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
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
                    // Pattern de fond
                    Positioned.fill(
                      child: Opacity(
                        opacity: 0.1,
                        child: CustomPaint(
                          painter: _DotPatternPainter(),
                        ),
                      ),
                    ),
                    // Avatar sur la bannière
                    Positioned(
                      bottom: 20,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Stack(
                          children: [
                            GestureDetector(
                              onTap: () => _showFullScreenImage(context, user),
                              child: Hero(
                                tag: 'profile_${user.uid}',
                                child: Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.3),
                                        blurRadius: 25,
                                        spreadRadius: 3,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: UserAvatar(
                                    user: user,
                                    size: 190,
                                    showOnlineIndicator: false,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 5,
                              right: 5,
                              child: GestureDetector(
                                onTap: _changeProfilePhoto,
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    gradient: BrandColors.mainGradient,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: BrandColors.blueElectric
                                            .withOpacity(0.5),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                      BoxShadow(
                                        color: BrandColors.bluePrimary
                                            .withOpacity(0.3),
                                        blurRadius: 20,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt,
                                    color: Colors.white,
                                    size: 20,
                                  ),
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
            ),
          ),

          // Contenu
          SliverToBoxAdapter(
            child: Column(
              children: [
                const SizedBox(height: 32),
                // Nom complet modifiable
                if (!_isEditingFullName)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        user.fullName,
                        style: GoogleFonts.poppins(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : AppColors.slate900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => setState(() => _isEditingFullName = true),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withOpacity(0.1)
                                : AppColors.slate500,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.edit,
                            color: isDark ? Colors.white70 : AppColors.slate600,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _fullNameController,
                            textAlign: TextAlign.center,
                            cursorColor: BrandColors.blueElectric,
                            style: GoogleFonts.poppins(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: ThemeColors.textPrimary(isDark),
                            ),
                            decoration: InputDecoration(
                              hintText: 'Nom complet',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: ThemeColors.textPrimary(isDark),
                                  width: 2,
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.check, color: Colors.green),
                          onPressed: _updateFullName,
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.red),
                          onPressed: () {
                            setState(() {
                              _isEditingFullName = false;
                              _fullNameController.text = user.fullName;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                // Nom d'utilisateur modifiable
                if (!_isEditingUsername)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '@${user.username}',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.white60 : AppColors.slate600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () => setState(() => _isEditingUsername = true),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withOpacity(0.05)
                                : AppColors.slate50,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.edit,
                            color: isDark ? Colors.white38 : AppColors.slate500,
                            size: 14,
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _usernameController,
                            textAlign: TextAlign.center,
                            cursorColor: BrandColors.blueElectric,
                            style: GoogleFonts.poppins(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: ThemeColors.textPrimary(isDark),
                            ),
                            decoration: InputDecoration(
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: ThemeColors.textPrimary(isDark),
                                  width: 2,
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.check, color: Colors.green),
                          onPressed: _updateUsername,
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.red),
                          onPressed: () {
                            setState(() {
                              _isEditingUsername = false;
                              _usernameController.text = user.username;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: user.isOnline
                            ? (isDark
                                ? Colors.green.shade900.withOpacity(0.3)
                                : Colors.green.shade50)
                            : (isDark
                                ? Colors.white.withOpacity(0.05)
                                : AppColors.slate100),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: user.isOnline
                              ? (isDark
                                  ? Colors.green.shade700
                                  : Colors.green.shade200)
                              : (isDark
                                  ? Colors.white.withOpacity(0.1)
                                  : AppColors.slate200),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: user.isOnline
                                  ? (isDark
                                      ? Colors.green.shade400
                                      : Colors.green.shade600)
                                  : (isDark
                                      ? Colors.white38
                                      : AppColors.slate400),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            user.isOnline ? 'En ligne' : 'Hors ligne',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: user.isOnline
                                  ? (isDark
                                      ? Colors.green.shade300
                                      : Colors.green.shade700)
                                  : (isDark
                                      ? Colors.white60
                                      : AppColors.slate600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Bio
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? DarkColors.surfaceLight : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withOpacity(0.1)
                            : AppColors.slate200,
                      ),
                      boxShadow: isDark
                          ? []
                          : [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color:
                                    BrandColors.blueElectric.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.description_outlined,
                                color: BrandColors.blueElectric,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Bio',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                color:
                                    isDark ? Colors.white : AppColors.slate900,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            if (!_isEditingBio)
                              InkWell(
                                onTap: () =>
                                    setState(() => _isEditingBio = true),
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.white.withOpacity(0.05)
                                        : AppColors.slate50,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.edit,
                                    color: isDark
                                        ? Colors.white60
                                        : AppColors.slate600,
                                    size: 16,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_isEditingBio)
                          Column(
                            children: [
                              TextField(
                                controller: _bioController,
                                maxLines: 3,
                                maxLength: 150,
                                cursorColor: BrandColors.blueElectric,
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  color: ThemeColors.textPrimary(isDark),
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Ajoutez une bio...',
                                  hintStyle: GoogleFonts.inter(
                                    color: AppColors.slate400,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide:
                                        BorderSide(color: AppColors.slate300),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: ThemeColors.textPrimary(isDark),
                                      width: 2,
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.all(12),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () {
                                      setState(() {
                                        _isEditingBio = false;
                                        _bioController.text = user.bio ?? '';
                                      });
                                    },
                                    icon: const Icon(Icons.close,
                                        color: Colors.red, size: 18),
                                    label: Text(
                                      'Annuler',
                                      style:
                                          GoogleFonts.inter(color: Colors.red),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    decoration: BoxDecoration(
                                      gradient: BrandColors.horizontalGradient,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: [
                                        BoxShadow(
                                          color: BrandColors.blueElectric
                                              .withOpacity(0.3),
                                          blurRadius: 8,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(12),
                                        onTap: _updateBio,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.check,
                                                  size: 18,
                                                  color: Colors.white),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Enregistrer',
                                                style: GoogleFonts.inter(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          )
                        else
                          Text(
                            user.bio?.isEmpty ?? true
                                ? 'Aucune bio pour le moment...'
                                : user.bio!,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              height: 1.5,
                              color: user.bio?.isEmpty ?? true
                                  ? (isDark
                                      ? Colors.white38
                                      : AppColors.slate400)
                                  : (isDark
                                      ? Colors.white60
                                      : AppColors.slate700),
                              fontStyle: user.bio?.isEmpty ?? true
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Informations
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Informations',
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : AppColors.slate900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Email
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color:
                              isDark ? DarkColors.surfaceLight : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withOpacity(0.1)
                                : AppColors.slate200,
                          ),
                          boxShadow: isDark
                              ? []
                              : [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: BrandColors.blueRoyal.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.email_outlined,
                                color: BrandColors.blueRoyal,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Email',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? Colors.white54
                                          : AppColors.slate500,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    user.email,
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? Colors.white
                                          : AppColors.slate800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Téléphone modifiable
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color:
                              isDark ? DarkColors.surfaceLight : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withOpacity(0.1)
                                : AppColors.slate200,
                          ),
                          boxShadow: isDark
                              ? []
                              : [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: BrandColors.bluePrimary
                                        .withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.phone_outlined,
                                    color: BrandColors.bluePrimary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    'Téléphone',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? Colors.white
                                          : AppColors.slate900,
                                    ),
                                  ),
                                ),
                                if (!_isEditingPhone)
                                  InkWell(
                                    onTap: () =>
                                        setState(() => _isEditingPhone = true),
                                    borderRadius: BorderRadius.circular(20),
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? Colors.white.withOpacity(0.05)
                                            : AppColors.slate50,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.edit,
                                        color: isDark
                                            ? Colors.white60
                                            : AppColors.slate600,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (_isEditingPhone)
                              Column(
                                children: [
                                  IntlPhoneField(
                                    controller: _phoneController,
                                    decoration: InputDecoration(
                                      hintText: 'Numéro de téléphone',
                                      hintStyle: GoogleFonts.inter(
                                        color: AppColors.slate400,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                            color: AppColors.slate300),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color:
                                              ThemeColors.textPrimary(isDark),
                                          width: 2,
                                        ),
                                      ),
                                      contentPadding: const EdgeInsets.all(12),
                                    ),
                                    initialCountryCode:
                                        user.countryCode ?? 'FR',
                                    style: GoogleFonts.inter(
                                        color: AppColors.slate900),
                                    dropdownTextStyle: GoogleFonts.inter(
                                        color: AppColors.slate900),
                                    onChanged: (phone) {
                                      setState(() {
                                        _phoneNumber = phone.completeNumber;
                                        _countryCode = phone.countryCode;
                                      });
                                    },
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () {
                                          setState(() {
                                            _isEditingPhone = false;
                                            _phoneController.text =
                                                user.phoneNumber ?? '';
                                          });
                                        },
                                        icon: const Icon(Icons.close,
                                            color: Colors.red, size: 18),
                                        label: Text(
                                          'Annuler',
                                          style: GoogleFonts.inter(
                                              color: Colors.red),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        decoration: BoxDecoration(
                                          gradient:
                                              BrandColors.horizontalGradient,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          boxShadow: [
                                            BoxShadow(
                                              color: BrandColors.blueElectric
                                                  .withOpacity(0.3),
                                              blurRadius: 8,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            onTap: _updatePhone,
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 12,
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(Icons.check,
                                                      size: 18,
                                                      color: Colors.white),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    'Enregistrer',
                                                    style: GoogleFonts.inter(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              )
                            else
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.phoneNumber?.isEmpty ?? true
                                        ? 'Aucun numéro de téléphone'
                                        : '${user.countryCode ?? ''} ${user.phoneNumber!}',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: user.phoneNumber?.isEmpty ?? true
                                          ? (isDark
                                              ? Colors.white38
                                              : AppColors.slate400)
                                          : (isDark
                                              ? Colors.white
                                              : AppColors.slate800),
                                      fontStyle:
                                          user.phoneNumber?.isEmpty ?? true
                                              ? FontStyle.italic
                                              : FontStyle.normal,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Date d'inscription
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color:
                              isDark ? DarkColors.surfaceLight : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withOpacity(0.1)
                                : AppColors.slate200,
                          ),
                          boxShadow: isDark
                              ? []
                              : [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    BrandColors.blueElectric.withOpacity(0.2),
                                    BrandColors.bluePrimary.withOpacity(0.2),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.calendar_today_outlined,
                                color: BrandColors.blueRoyal,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Membre depuis',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? Colors.white54
                                          : AppColors.slate500,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    DateFormat('dd/MM/yyyy')
                                        .format(user.createdAt),
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? Colors.white
                                          : AppColors.slate800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Bouton de déconnexion
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                title: Text(
                                  'Déconnexion',
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                content: Text(
                                  'Voulez-vous vraiment vous déconnecter ?',
                                  style: GoogleFonts.inter(),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: Text(
                                      'Annuler',
                                      style: GoogleFonts.inter(
                                        color:
                                            ThemeColors.textSecondary(isDark),
                                      ),
                                    ),
                                  ),
                                  ElevatedButton(
                                    onPressed: () async {
                                      // Nettoyer le cache AVANT la déconnexion
                                      final dataCache =
                                          context.read<DataCacheProvider>();
                                      dataCache.clearCache();

                                      await authProvider.signOut();

                                      if (!mounted) return;

                                      // Fermer le dialog
                                      Navigator.pop(context);

                                      // Rediriger vers SignInScreen et supprimer toute la pile
                                      Navigator.of(context).pushAndRemoveUntil(
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const SignInScreen(),
                                        ),
                                        (route) => false,
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      'Déconnexion',
                                      style: GoogleFonts.inter(),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                          icon: const Icon(Icons.logout),
                          label: Text(
                            'Se déconnecter',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Pattern de points pour la bannière
class _DotPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    const spacing = 20.0;
    const radius = 2.0;

    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
