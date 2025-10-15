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
                  widget.isVoiceChat ? 'VoiceChat' : 'ChatApp',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: ThemeColors.textPrimary(isDark),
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
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? DarkColors.surface : Colors.white,
              border: Border(
                bottom: BorderSide(color: ThemeColors.border(isDark)),
              ),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (value) =>
                      setState(() => _searchQuery = value.toLowerCase()),
                  cursorColor: BrandColors.blueElectric,
                  style: GoogleFonts.inter(
                    color: isDark ? Colors.white : AppColors.slate900,
                    fontSize: 15,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Rechercher un utilisateur...',
                    hintStyle: GoogleFonts.inter(
                      color: isDark ? Colors.white54 : AppColors.slate500,
                      fontSize: 15,
                    ),
                    prefixIcon: Icon(
                      Icons.search,
                      color: isDark ? Colors.white70 : AppColors.slate600,
                      size: 22,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.clear,
                              color:
                                  isDark ? Colors.white70 : AppColors.slate600,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: isDark ? DarkColors.surfaceLight : Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: isDark
                            ? Colors.white.withOpacity(0.1)
                            : AppColors.slate300,
                        width: 1.5,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: isDark
                            ? Colors.white.withOpacity(0.1)
                            : AppColors.slate300,
                        width: 1.5,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: BrandColors.blueElectric,
                        width: 2,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
                if (_hasContactsPermission) ...[
                  const SizedBox(height: 12),
                  // Toggle Contacts / Découvrir
                  Container(
                    decoration: BoxDecoration(
                      color:
                          isDark ? DarkColors.surfaceLight : AppColors.slate100,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withOpacity(0.1)
                            : AppColors.slate200,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _showAllUsers = false),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: !_showAllUsers
                                    ? BrandColors.blueElectric
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.contacts_outlined,
                                    size: 18,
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
                                          ? FontWeight.w600
                                          : FontWeight.w500,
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
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: _showAllUsers
                                    ? BrandColors.blueElectric
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.explore_outlined,
                                    size: 18,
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
                                          ? FontWeight.w600
                                          : FontWeight.w500,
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
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            color: isDark
                                ? DarkColors.surfaceLight
                                : AppColors.slate100,
                            borderRadius: BorderRadius.circular(50),
                          ),
                          child: Center(
                            child: Text(
                              _showAllUsers ? '🌍' : '👥',
                              style: const TextStyle(fontSize: 48),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'Aucun résultat'
                              : (_showAllUsers
                                  ? 'Aucun utilisateur'
                                  : 'Aucun contact'),
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: ThemeColors.textPrimary(isDark),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'Essayez un autre nom'
                              : (_showAllUsers
                                  ? 'Les utilisateurs apparaîtront ici'
                                  : 'Invitez vos contacts à rejoindre'),
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: ThemeColors.textSecondary(isDark),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: users.length,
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
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? DarkColors.surface : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: isContact
            ? Border.all(
                color: BrandColors.blueElectric,
                width: 2,
              )
            : Border.all(
                color: isDark
                    ? Colors.white.withOpacity(0.05)
                    : AppColors.slate200,
                width: 1,
              ),
        boxShadow: [
          BoxShadow(
            color: isContact
                ? BrandColors.blueElectric.withOpacity(0.1)
                : (isDark
                    ? Colors.black.withOpacity(0.3)
                    : AppColors.slate900.withOpacity(0.08)),
            blurRadius: isContact ? 16 : 12,
            spreadRadius: isContact ? 1 : 0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _isLoading ? null : () => _openChat(user),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Avatar avec bannière en fond
                UserAvatar(
                  user: user,
                  size: 60,
                  showOnlineIndicator: true,
                ),
                const SizedBox(width: 16),
                // Informations
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        user.fullName,
                                        style: GoogleFonts.poppins(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? Colors.white
                                              : AppColors.slate900,
                                          letterSpacing: -0.3,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (isContact)
                                      Container(
                                        margin: const EdgeInsets.only(left: 8),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: BrandColors.blueElectric
                                              .withOpacity(0.15),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.contacts,
                                              size: 13,
                                              color: BrandColors.blueElectric,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Contact',
                                              style: GoogleFonts.inter(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: BrandColors.blueElectric,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                                Text(
                                  '@${user.username}',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? Colors.white70
                                        : AppColors.slate600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          if (user.isOnline)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.green.shade200,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade600,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'En ligne',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.green.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (user.bio != null && user.bio!.isNotEmpty)
                        Text(
                          user.bio!,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            height: 1.3,
                            color: isDark ? Colors.white70 : AppColors.slate700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        )
                      else
                        Text(
                          user.email,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: isDark ? Colors.white60 : AppColors.slate600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Bouton message
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: BrandColors.bluePrimary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.chat_bubble_outline,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
