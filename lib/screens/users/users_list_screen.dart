import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/chat_service.dart';
import '../../services/voice_conversation_service.dart';
import '../../utils/constants.dart';
import '../../widgets/user_avatar.dart';
import '../chat/chat_screen.dart';
import '../voice/voice_conversation_screen.dart';

class UsersListScreen extends StatefulWidget {
  final bool isVoiceChat;

  const UsersListScreen({super.key, this.isVoiceChat = false});

  @override
  State<UsersListScreen> createState() => _UsersListScreenState();
}

class _UsersListScreenState extends State<UsersListScreen> {
  final _searchController = TextEditingController();
  final _chatService = ChatService();
  final _voiceService = VoiceConversationService();
  String _searchQuery = '';
  bool _isLoading = false;
  bool _showAllUsers = false;
  List<Contact> _deviceContacts = [];
  bool _hasContactsPermission = false;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    final status = await Permission.contacts.request();
    if (status.isGranted) {
      setState(() => _hasContactsPermission = true);
      try {
        final contacts = await FlutterContacts.getContacts(
          withProperties: true,
          withPhoto: false,
        );
        setState(() => _deviceContacts = contacts);
        print('📱 ${contacts.length} contacts chargés');

        // Debug: afficher quelques numéros pour vérifier
        for (var i = 0; i < contacts.length && i < 3; i++) {
          final contact = contacts[i];
          print('Contact: ${contact.displayName}');
          for (var phone in contact.phones) {
            final cleaned = phone.number.replaceAll(RegExp(r'[^\d]'), '');
            print('  Numéro: ${phone.number} -> Nettoyé: $cleaned');
          }
        }
      } catch (e) {
        print('Erreur chargement contacts: $e');
      }
    } else {
      print('❌ Permission contacts refusée');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isInContacts(UserModel user) {
    if (!_hasContactsPermission || user.phoneNumber == null) {
      if (user.phoneNumber == null) {
        print('❌ ${user.username} n\'a pas de numéro de téléphone');
      }
      return false;
    }

    // Nettoyer le numéro de l'utilisateur (garder seulement les chiffres)
    final userPhone = user.phoneNumber!.replaceAll(RegExp(r'[^\d]'), '');

    // Si le numéro est trop court, on ne peut pas faire de comparaison fiable
    if (userPhone.length < 8) {
      print('❌ Numéro de ${user.username} trop court: $userPhone');
      return false;
    }

    print(
        '🔍 Recherche de ${user.username} (${user.phoneNumber}) -> $userPhone');

    for (var contact in _deviceContacts) {
      for (var phone in contact.phones) {
        // Nettoyer le numéro du contact (garder seulement les chiffres)
        final contactPhone = phone.number.replaceAll(RegExp(r'[^\d]'), '');

        // Ignorer les numéros trop courts
        if (contactPhone.length < 8) continue;

        // Extraire les 8 derniers chiffres pour comparer (plus fiable)
        final userLast8 = userPhone.length >= 8
            ? userPhone.substring(userPhone.length - 8)
            : userPhone;
        final contactLast8 = contactPhone.length >= 8
            ? contactPhone.substring(contactPhone.length - 8)
            : contactPhone;

        // Vérifier si les 8 derniers chiffres correspondent
        if (userLast8 == contactLast8) {
          print('✅ MATCH trouvé! ${user.username} = ${contact.displayName}');
          print('   User: $userPhone (last8: $userLast8)');
          print('   Contact: $contactPhone (last8: $contactLast8)');
          return true;
        }

        // Vérification alternative : si l'un contient l'autre
        if (contactPhone.contains(userPhone) ||
            userPhone.contains(contactPhone)) {
          print(
              '✅ MATCH trouvé (contains)! ${user.username} = ${contact.displayName}');
          return true;
        }
      }
    }
    print('❌ Aucun match pour ${user.username}');
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.read<AuthProvider>().currentUser;
    final isDark = context.watch<ThemeProvider>().isDarkMode;

    return Scaffold(
      backgroundColor: ThemeColors.background(isDark),
      appBar: AppBar(
        backgroundColor: isDark ? DarkColors.surface : Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: ThemeColors.textPrimary(isDark)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: BrandColors.blueElectric.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(4),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: Image.asset(
                  'assets/logo.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Linkt',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: ThemeColors.textPrimary(isDark),
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  widget.isVoiceChat
                      ? (_showAllUsers ? 'Nouveau vocal' : 'Contacts vocaux')
                      : (_showAllUsers ? 'Découvrir' : 'Mes contacts'),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: ThemeColors.textSecondary(isDark),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Barre de recherche
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [
                        DarkColors.surface,
                        DarkColors.surface.withBlue(30),
                      ]
                    : [
                        Colors.white,
                        BrandColors.blueElectric.withOpacity(0.02),
                      ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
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
                      ? Colors.black.withOpacity(0.3)
                      : AppColors.slate900.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                // Champ de recherche
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: isDark
                            ? Colors.black.withOpacity(0.4)
                            : AppColors.slate900.withOpacity(0.08),
                        blurRadius: 15,
                        spreadRadius: 1,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) =>
                        setState(() => _searchQuery = value.toLowerCase()),
                    cursorColor: BrandColors.blueElectric,
                    style: GoogleFonts.inter(
                      color: isDark ? Colors.white : AppColors.slate900,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Rechercher un utilisateur...',
                      hintStyle: GoogleFonts.inter(
                        color: isDark
                            ? Colors.white.withOpacity(0.4)
                            : AppColors.slate500,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                      prefixIcon: Container(
                        margin: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              BrandColors.blueElectric,
                              BrandColors.blueRoyal,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.search_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white.withOpacity(0.1)
                                      : AppColors.slate200,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.clear,
                                  color: isDark
                                      ? Colors.white70
                                      : AppColors.slate700,
                                  size: 18,
                                ),
                              ),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor:
                          isDark ? DarkColors.surfaceLight : Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(
                          color: isDark
                              ? Colors.white.withOpacity(0.12)
                              : AppColors.slate300,
                          width: 2,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(
                          color: isDark
                              ? Colors.white.withOpacity(0.12)
                              : AppColors.slate300,
                          width: 2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(
                          color: BrandColors.blueElectric,
                          width: 2.5,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 16,
                      ),
                    ),
                  ),
                ),
                if (_hasContactsPermission) ...[
                  const SizedBox(height: 16),
                  // Toggle Contacts / Découvrir amélioré
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [
                                DarkColors.surfaceLight,
                                DarkColors.surfaceLight.withBlue(20),
                              ]
                            : [
                                AppColors.slate100,
                                AppColors.slate50,
                              ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withOpacity(0.12)
                            : AppColors.slate300,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isDark
                              ? Colors.black.withOpacity(0.3)
                              : AppColors.slate900.withOpacity(0.06),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _showAllUsers = false),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                gradient: !_showAllUsers
                                    ? LinearGradient(
                                        colors: [
                                          BrandColors.blueElectric,
                                          BrandColors.blueRoyal,
                                        ],
                                      )
                                    : null,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: !_showAllUsers
                                    ? [
                                        BoxShadow(
                                          color: BrandColors.blueElectric
                                              .withOpacity(0.4),
                                          blurRadius: 12,
                                          spreadRadius: 1,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.contacts_rounded,
                                    size: 20,
                                    color: !_showAllUsers
                                        ? Colors.white
                                        : (isDark
                                            ? Colors.white60
                                            : AppColors.slate600),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Mes contacts',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: !_showAllUsers
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                      color: !_showAllUsers
                                          ? Colors.white
                                          : (isDark
                                              ? Colors.white60
                                              : AppColors.slate600),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _showAllUsers = true),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                gradient: _showAllUsers
                                    ? LinearGradient(
                                        colors: [
                                          BrandColors.blueElectric,
                                          BrandColors.blueRoyal,
                                        ],
                                      )
                                    : null,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: _showAllUsers
                                    ? [
                                        BoxShadow(
                                          color: BrandColors.blueElectric
                                              .withOpacity(0.4),
                                          blurRadius: 12,
                                          spreadRadius: 1,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.explore_rounded,
                                    size: 20,
                                    color: _showAllUsers
                                        ? Colors.white
                                        : (isDark
                                            ? Colors.white60
                                            : AppColors.slate600),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Découvrir',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: _showAllUsers
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                      color: _showAllUsers
                                          ? Colors.white
                                          : (isDark
                                              ? Colors.white60
                                              : AppColors.slate600),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Liste des utilisateurs
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .orderBy('username')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline,
                            size: 64, color: ThemeColors.textSecondary(isDark)),
                        const SizedBox(height: 16),
                        Text(
                          'Erreur de chargement',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: ThemeColors.textPrimary(isDark),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var users = snapshot.data!.docs
                    .map((doc) => UserModel.fromFirestore(doc))
                    .where((user) => user.uid != currentUser?.uid)
                    .toList();

                // Filtrer par recherche
                if (_searchQuery.isNotEmpty) {
                  users = users
                      .where((user) =>
                          user.username.toLowerCase().contains(_searchQuery) ||
                          user.fullName.toLowerCase().contains(_searchQuery) ||
                          user.email.toLowerCase().contains(_searchQuery))
                      .toList();
                }

                // Filtrer selon l'onglet sélectionné
                if (!_showAllUsers && _hasContactsPermission) {
                  users = users.where((user) => _isInContacts(user)).toList();
                }

                if (users.isEmpty) {
                  return Center(
                    child: TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 600),
                      tween: Tween(begin: 0.0, end: 1.0),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) {
                        return Transform.scale(
                          scale: 0.8 + (0.2 * value),
                          child: Opacity(
                            opacity: value,
                            child: child,
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(40),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Icône animée
                            Container(
                              width: 140,
                              height: 140,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: isDark
                                      ? [
                                          DarkColors.surfaceLight,
                                          DarkColors.surfaceLight.withBlue(40),
                                        ]
                                      : [
                                          AppColors.slate100,
                                          BrandColors.blueElectric
                                              .withOpacity(0.1),
                                        ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(70),
                                border: Border.all(
                                  color: isDark
                                      ? Colors.white.withOpacity(0.1)
                                      : AppColors.slate200,
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: isDark
                                        ? Colors.black.withOpacity(0.4)
                                        : AppColors.slate900.withOpacity(0.08),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  _searchQuery.isNotEmpty
                                      ? '🔍'
                                      : (_showAllUsers ? '🌍' : '👥'),
                                  style: const TextStyle(fontSize: 64),
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),
                            // Titre
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'Aucun résultat'
                                  : (_showAllUsers
                                      ? 'Aucun utilisateur'
                                      : 'Aucun contact'),
                              style: GoogleFonts.poppins(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color:
                                    isDark ? Colors.white : AppColors.slate900,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Description
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? DarkColors.surfaceLight
                                    : AppColors.slate100,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isDark
                                      ? Colors.white.withOpacity(0.08)
                                      : AppColors.slate200,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                _searchQuery.isNotEmpty
                                    ? 'Essayez un autre nom ou @username'
                                    : (_showAllUsers
                                        ? 'Les nouveaux utilisateurs apparaîtront ici'
                                        : 'Invitez vos contacts à rejoindre l\'app'),
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: isDark
                                      ? Colors.white.withOpacity(0.7)
                                      : AppColors.slate700,
                                  height: 1.5,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                  itemCount: users.length,
                  physics: const BouncingScrollPhysics(),
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final isContact = _isInContacts(user);
                    return _buildUserCard(user, isDark, isContact);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openChat(UserModel otherUser) async {
    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser == null) return;

    setState(() => _isLoading = true);

    try {
      if (widget.isVoiceChat) {
        // Créer ou récupérer une conversation vocale
        final conversationId = await _voiceService.getOrCreateVoiceConversation(
          user1Id: currentUser.uid,
          user2Id: otherUser.uid,
        );

        if (mounted) {
          setState(() => _isLoading = false);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => VoiceConversationScreen(
                conversationId: conversationId,
                otherUser: otherUser,
              ),
            ),
          );
        }
      } else {
        // Créer ou récupérer une conversation texte
        final conversationId = await _chatService.getOrCreateConversation(
          currentUser.uid,
          otherUser.uid,
        );

        if (mounted) {
          setState(() => _isLoading = false);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(
                conversationId: conversationId,
                otherUser: otherUser,
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erreur: ${e.toString()}',
              style: GoogleFonts.inter(),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildUserCard(UserModel user, bool isDark, bool isContact) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 300),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.scale(
          scale: 0.9 + (0.1 * value),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          gradient: isContact
              ? LinearGradient(
                  colors: [
                    isDark ? DarkColors.surface : Colors.white,
                    isDark
                        ? DarkColors.surface.withBlue(40)
                        : BrandColors.blueElectric.withOpacity(0.03),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color:
              !isContact ? (isDark ? DarkColors.surface : Colors.white) : null,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isContact
                ? BrandColors.blueElectric
                : (isDark
                    ? Colors.white.withOpacity(0.08)
                    : AppColors.slate200),
            width: isContact ? 2.5 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: isContact
                  ? BrandColors.blueElectric.withOpacity(0.2)
                  : (isDark
                      ? Colors.black.withOpacity(0.4)
                      : AppColors.slate900.withOpacity(0.06)),
              blurRadius: isContact ? 20 : 15,
              spreadRadius: isContact ? 2 : 0,
              offset: const Offset(0, 6),
            ),
            if (isContact)
              BoxShadow(
                color: BrandColors.blueElectric.withOpacity(0.1),
                blurRadius: 40,
                spreadRadius: 5,
                offset: const Offset(0, 10),
              ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            splashColor: BrandColors.blueElectric.withOpacity(0.1),
            highlightColor: BrandColors.blueElectric.withOpacity(0.05),
            onTap: _isLoading ? null : () => _openChat(user),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  // Avatar avec effet 3D
                  Hero(
                    tag: 'user_avatar_${user.uid}',
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: isContact
                                ? BrandColors.blueElectric.withOpacity(0.3)
                                : (isDark
                                    ? Colors.black.withOpacity(0.4)
                                    : AppColors.slate900.withOpacity(0.15)),
                            blurRadius: 12,
                            spreadRadius: 1,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: UserAvatar(
                        user: user,
                        size: 64,
                        showOnlineIndicator: false,
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  // Informations
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Nom + Badge Contact
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                user.fullName,
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.slate900,
                                  letterSpacing: -0.3,
                                  height: 1.2,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isContact) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      BrandColors.blueElectric,
                                      BrandColors.blueRoyal,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: BrandColors.blueElectric
                                          .withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.verified,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Contact',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        // Username
                        Text(
                          '@${user.username}',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: BrandColors.blueElectric.withOpacity(0.8),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        // Bio ou Email
                        if (user.bio != null && user.bio!.isNotEmpty)
                          Text(
                            user.bio!,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? Colors.white.withOpacity(0.75)
                                  : AppColors.slate700,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          )
                        else
                          Row(
                            children: [
                              Icon(
                                Icons.email_outlined,
                                size: 14,
                                color: isDark
                                    ? Colors.white.withOpacity(0.5)
                                    : AppColors.slate500,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  user.email,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? Colors.white.withOpacity(0.6)
                                        : AppColors.slate600,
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
                  const SizedBox(width: 14),
                  // Bouton message avec animation
                  TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 400),
                    tween: Tween(begin: 0.0, end: 1.0),
                    curve: Curves.elasticOut,
                    builder: (context, scale, child) {
                      return Transform.scale(
                        scale: scale,
                        child: child,
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            BrandColors.blueElectric,
                            BrandColors.blueRoyal,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: BrandColors.blueElectric.withOpacity(0.4),
                            blurRadius: 12,
                            spreadRadius: 1,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: _isLoading ? null : () => _openChat(user),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Icon(
                              widget.isVoiceChat
                                  ? Icons.mic_rounded
                                  : Icons.chat_bubble_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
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
  }
}
