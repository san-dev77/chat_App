import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../models/user_model.dart';
import '../../utils/constants.dart';
import '../../widgets/emoji_selector.dart';
import '../../widgets/color_selector.dart';
import '../settings/settings_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'emojiAvatar': emoji});

      _showSuccessMessage('Avatar mis à jour !');
    }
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
            Text(message, style: GoogleFonts.inter()),
          ],
        ),
        backgroundColor: AppColors.slate900,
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
                    // Logo en haut
                    Positioned(
                      top: 60,
                      left: 16,
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text('💬',
                                style: TextStyle(fontSize: 20)),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ChatApp',
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? DarkColors.surface : Colors.white,
                                ),
                              ),
                              Text(
                                'Mon profil',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Colors.white.withOpacity(0.9),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Avatar sur la bannière
                    Positioned(
                      bottom: 30,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Stack(
                          children: [
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: isDark ? DarkColors.surface : Colors.white,
                                borderRadius: BorderRadius.circular(60),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.3),
                                  width: 4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.25),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  user.emojiAvatar,
                                  style: const TextStyle(fontSize: 56),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: GestureDetector(
                                onTap: _selectEmoji,
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: isDark ? DarkColors.surface : Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _hexToColor(user.bannerColor),
                                      width: 3,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.2),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    Icons.edit,
                                    color: _hexToColor(user.bannerColor),
                                    size: 16,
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
                const SizedBox(height: 16),
                // Nom complet modifiable
                if (!_isEditingFullName)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        user.fullName,
                        style: GoogleFonts.poppins(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: ThemeColors.textPrimary(isDark),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.edit_outlined,
                            color: ThemeColors.textSecondary(isDark), size: 18),
                        onPressed: () =>
                            setState(() => _isEditingFullName = true),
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
                const SizedBox(height: 6),
                // Nom d'utilisateur modifiable
                if (!_isEditingUsername)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '@${user.username}',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: ThemeColors.textSecondary(isDark),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.edit_outlined,
                            color: ThemeColors.textSecondary(isDark), size: 16),
                        onPressed: () =>
                            setState(() => _isEditingUsername = true),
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
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color:
                            user.isOnline ? Colors.green : AppColors.slate400,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      user.isOnline ? 'En ligne' : 'Hors ligne',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: ThemeColors.textSecondary(isDark),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Bio
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? DarkColors.surface : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.slate200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outline,
                                color: ThemeColors.textSecondary(isDark), size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Bio',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: ThemeColors.textSecondary(isDark),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const Spacer(),
                            if (!_isEditingBio)
                              IconButton(
                                icon: Icon(Icons.edit_outlined,
                                    color: ThemeColors.textSecondary(isDark), size: 20),
                                onPressed: () =>
                                    setState(() => _isEditingBio = true),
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
                                  ElevatedButton.icon(
                                    onPressed: _updateBio,
                                    icon: const Icon(Icons.check, size: 18),
                                    label: Text(
                                      'Enregistrer',
                                      style: GoogleFonts.inter(),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.slate900,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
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
                              color: user.bio?.isEmpty ?? true
                                  ? AppColors.slate400
                                  : AppColors.slate900,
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
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Informations',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: ThemeColors.textPrimary(isDark),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Email
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark ? DarkColors.surface : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.slate200),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.slate100,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.email_outlined,
                                  color: AppColors.slate700, size: 20),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Email',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: ThemeColors.textSecondary(isDark),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    user.email,
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      color: ThemeColors.textPrimary(isDark),
                                      fontWeight: FontWeight.w600,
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
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark ? DarkColors.surface : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.slate200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.slate100,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(Icons.phone_outlined,
                                      color: AppColors.slate700, size: 20),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    'Téléphone',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: ThemeColors.textSecondary(isDark),
                                    ),
                                  ),
                                ),
                                if (!_isEditingPhone)
                                  IconButton(
                                    icon: Icon(Icons.edit_outlined,
                                        color: ThemeColors.textSecondary(isDark), size: 20),
                                    onPressed: () =>
                                        setState(() => _isEditingPhone = true),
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
                                          color: ThemeColors.textPrimary(isDark),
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
                                      ElevatedButton.icon(
                                        onPressed: _updatePhone,
                                        icon: const Icon(Icons.check, size: 18),
                                        label: Text(
                                          'Enregistrer',
                                          style: GoogleFonts.inter(),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.slate900,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              )
                            else
                              Text(
                                user.phoneNumber?.isEmpty ?? true
                                    ? 'Aucun numéro de téléphone'
                                    : user.phoneNumber!,
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  color: user.phoneNumber?.isEmpty ?? true
                                      ? AppColors.slate400
                                      : AppColors.slate900,
                                  fontWeight: FontWeight.w600,
                                  fontStyle: user.phoneNumber?.isEmpty ?? true
                                      ? FontStyle.italic
                                      : FontStyle.normal,
                                ),
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Date d'inscription
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark ? DarkColors.surface : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.slate200),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.slate100,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.calendar_today_outlined,
                                  color: AppColors.slate700, size: 20),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Membre depuis',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: ThemeColors.textSecondary(isDark),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    DateFormat('dd/MM/yyyy')
                                        .format(user.createdAt),
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      color: ThemeColors.textPrimary(isDark),
                                      fontWeight: FontWeight.w600,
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
                                        color: ThemeColors.textSecondary(isDark),
                                      ),
                                    ),
                                  ),
                                  ElevatedButton(
                                    onPressed: () {
                                      authProvider.signOut();
                                      Navigator.pop(context);
                                      Navigator.pop(context);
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
                      const SizedBox(height: 40),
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
