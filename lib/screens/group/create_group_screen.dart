import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/group_service.dart';
import '../../utils/constants.dart';
import '../../widgets/user_avatar.dart';
import '../group/group_chat_screen.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _groupNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _groupService = GroupService();
  final Set<String> _selectedMembers = {};
  bool _isCreating = false;

  @override
  void dispose() {
    _groupNameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _createGroup() async {
    if (_groupNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Veuillez entrer un nom de groupe',
            style: GoogleFonts.inter(color: Colors.white),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedMembers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Ajoutez au moins un membre',
            style: GoogleFonts.inter(color: Colors.white),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      final currentUser = context.read<AuthProvider>().currentUser!;

      final groupId = await _groupService.createGroup(
        name: _groupNameController.text.trim(),
        creatorId: currentUser.uid,
        memberIds: _selectedMembers.toList(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
      );

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => GroupChatScreen(
              groupId: groupId,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCreating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erreur: $e',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final currentUser = context.read<AuthProvider>().currentUser!;

    return Scaffold(
      backgroundColor: isDark ? DarkColors.background : AppColors.slate50,
      appBar: AppBar(
        backgroundColor: isDark ? DarkColors.surface : Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.close,
              color: isDark ? Colors.white : AppColors.slate900),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: BrandColors.mainGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.group_add,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Nouveau groupe',
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : AppColors.slate900,
              ),
            ),
          ],
        ),
        actions: [
          if (_selectedMembers.isNotEmpty &&
              _groupNameController.text.trim().isNotEmpty)
            TextButton(
              onPressed: _isCreating ? null : _createGroup,
              child: _isCreating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                            BrandColors.blueElectric),
                      ),
                    )
                  : Text(
                      'Créer',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: BrandColors.blueElectric,
                      ),
                    ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Section infos du groupe
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? DarkColors.surface : Colors.white,
              border: Border(
                bottom: BorderSide(
                  color: isDark ? AppColors.slate800 : AppColors.slate200,
                  width: 1,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nom du groupe
                TextField(
                  controller: _groupNameController,
                  cursorColor: BrandColors.blueElectric,
                  style: GoogleFonts.inter(
                    color: isDark ? Colors.white : AppColors.slate900,
                    fontSize: 16,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Nom du groupe',
                    hintStyle: GoogleFonts.inter(
                      color: isDark ? Colors.white54 : AppColors.slate500,
                    ),
                    prefixIcon: Icon(
                      Icons.group,
                      color: BrandColors.blueElectric,
                    ),
                    filled: true,
                    fillColor:
                        isDark ? DarkColors.surfaceLight : AppColors.slate50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: BrandColors.blueElectric,
                        width: 2,
                      ),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),

                // Description
                TextField(
                  controller: _descriptionController,
                  cursorColor: BrandColors.blueElectric,
                  style: GoogleFonts.inter(
                    color: isDark ? Colors.white : AppColors.slate900,
                    fontSize: 14,
                  ),
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'Description (optionnel)',
                    hintStyle: GoogleFonts.inter(
                      color: isDark ? Colors.white54 : AppColors.slate500,
                    ),
                    prefixIcon: Icon(
                      Icons.description_outlined,
                      color: isDark ? Colors.white70 : AppColors.slate600,
                    ),
                    filled: true,
                    fillColor:
                        isDark ? DarkColors.surfaceLight : AppColors.slate50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: BrandColors.blueElectric,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Section membres
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  Icons.people,
                  color: BrandColors.blueElectric,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Ajouter des membres (${_selectedMembers.length})',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
              ],
            ),
          ),

          // Liste des utilisateurs
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final users = snapshot.data!.docs
                    .map((doc) => UserModel.fromFirestore(doc))
                    .where((user) =>
                        user.uid !=
                        currentUser.uid) // Exclure l'utilisateur actuel
                    .toList();

                if (users.isEmpty) {
                  return Center(
                    child: Text(
                      'Aucun utilisateur disponible',
                      style: GoogleFonts.inter(
                        color: isDark ? Colors.white70 : AppColors.slate600,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final isSelected = _selectedMembers.contains(user.uid);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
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
                              : (isDark
                                  ? Colors.white.withOpacity(0.1)
                                  : AppColors.slate200),
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isSelected
                                ? BrandColors.blueElectric.withOpacity(0.2)
                                : (isDark
                                    ? Colors.black.withOpacity(0.2)
                                    : AppColors.slate900.withOpacity(0.05)),
                            blurRadius: isSelected ? 10 : 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                _selectedMembers.remove(user.uid);
                              } else {
                                _selectedMembers.add(user.uid);
                              }
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                UserAvatar(user: user, size: 48),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        user.fullName,
                                        style: GoogleFonts.inter(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? Colors.white
                                              : AppColors.slate900,
                                        ),
                                      ),
                                      Text(
                                        '@${user.username}',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          color: isDark
                                              ? Colors.white70
                                              : AppColors.slate600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    gradient: isSelected
                                        ? BrandColors.mainGradient
                                        : null,
                                    color: !isSelected
                                        ? (isDark
                                            ? Colors.white.withOpacity(0.1)
                                            : AppColors.slate200)
                                        : null,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.white
                                          : (isDark
                                              ? Colors.white.withOpacity(0.3)
                                              : AppColors.slate400),
                                      width: 2,
                                    ),
                                  ),
                                  child: isSelected
                                      ? const Icon(
                                          Icons.check,
                                          color: Colors.white,
                                          size: 16,
                                        )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
