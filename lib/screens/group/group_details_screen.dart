import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../../models/group_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/group_service.dart';
import '../../utils/constants.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/group_icon.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class GroupDetailsScreen extends StatefulWidget {
  final String groupId;

  const GroupDetailsScreen({
    super.key,
    required this.groupId,
  });

  @override
  State<GroupDetailsScreen> createState() => _GroupDetailsScreenState();
}

class _GroupDetailsScreenState extends State<GroupDetailsScreen> {
  final _groupService = GroupService();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _isEditingName = false;
  bool _isEditingDescription = false;
  bool _isUploadingIcon = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _showAddMemberDialog(GroupModel group, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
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
        child: Column(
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
            const SizedBox(height: 16),
            Text(
              'Ajouter des membres',
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : AppColors.slate900,
              ),
            ),
            const SizedBox(height: 16),
            // Liste des utilisateurs
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream:
                    FirebaseFirestore.instance.collection('users').snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final currentUserId =
                      context.read<AuthProvider>().currentUser!.uid;
                  final users = snapshot.data!.docs
                      .map((doc) => UserModel.fromFirestore(doc))
                      .where((user) =>
                          user.uid != currentUserId &&
                          !group.members.contains(user.uid))
                      .toList();

                  if (users.isEmpty) {
                    return Center(
                      child: Text(
                        'Tous vos contacts sont déjà membres',
                        style: GoogleFonts.inter(
                          color: isDark ? Colors.white70 : AppColors.slate600,
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      final user = users[index];
                      return ListTile(
                        leading: UserAvatar(user: user, size: 48),
                        title: Text(
                          user.fullName,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : AppColors.slate900,
                          ),
                        ),
                        subtitle: Text(
                          '@${user.username}',
                          style: GoogleFonts.inter(
                            color: isDark ? Colors.white70 : AppColors.slate600,
                          ),
                        ),
                        trailing: IconButton(
                          icon: Icon(
                            Icons.person_add_rounded,
                            color: BrandColors.blueElectric,
                          ),
                          onPressed: () async {
                            try {
                              await _groupService.addMember(
                                groupId: widget.groupId,
                                userId: currentUserId,
                                memberId: user.uid,
                              );
                              if (context.mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${user.fullName} ajouté au groupe',
                                      style: GoogleFonts.inter(
                                          color: Colors.white),
                                    ),
                                    backgroundColor: BrandColors.blueRoyal,
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Erreur: $e',
                                      style: GoogleFonts.inter(
                                          color: Colors.white),
                                    ),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _shareInviteLink(GroupModel group, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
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
                  color: isDark
                      ? Colors.white.withOpacity(0.3)
                      : AppColors.slate300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),

              // Titre
              Text(
                'Partager le groupe',
                style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
              ),
              const SizedBox(height: 8),

              // Aperçu du groupe
              Container(
                margin: const EdgeInsets.symmetric(vertical: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [DarkColors.surfaceLight, DarkColors.surface]
                        : [Colors.white, AppColors.slate50],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: BrandColors.blueElectric.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: Row(
                  children: [
                    GroupIcon(
                      imageUrl: group.groupIcon,
                      size: 56,
                      groupName: group.name,
                    ),
                    const SizedBox(width: 12),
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
                          ),
                          Text(
                            '${group.memberCount} membre${group.memberCount > 1 ? 's' : ''}',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: BrandColors.blueElectric,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Option Copier le lien
              _buildShareOption(
                icon: Icons.copy_rounded,
                title: 'Copier le lien',
                subtitle: 'Copiez le lien dans le presse-papiers',
                gradient: const LinearGradient(
                  colors: [BrandColors.bluePrimary, BrandColors.blueElectric],
                ),
                isDark: isDark,
                onTap: () {
                  final inviteLink =
                      'https://chatapp.com/group/${widget.groupId}';
                  Clipboard.setData(ClipboardData(text: inviteLink));
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.white),
                          const SizedBox(width: 12),
                          Text(
                            'Lien copié',
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      backgroundColor: BrandColors.blueRoyal,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      margin: const EdgeInsets.all(16),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),

              // Option Partager
              _buildShareOption(
                icon: Icons.share_rounded,
                title: 'Partager',
                subtitle: 'Partagez via vos applications',
                gradient: const LinearGradient(
                  colors: [BrandColors.blueElectric, BrandColors.blueRoyal],
                ),
                isDark: isDark,
                onTap: () {
                  final inviteLink =
                      'https://chatapp.com/group/${widget.groupId}';
                  final message = '''
👥 ${group.name}

${group.description ?? 'Rejoignez notre groupe de discussion!'}

📊 ${group.memberCount} membre${group.memberCount > 1 ? 's' : ''}

🔗 $inviteLink

Rejoignez-nous sur ChatApp!
''';

                  Share.share(message,
                      subject: '👥 Invitation - ${group.name}');
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShareOption({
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

  Future<void> _updateGroupName(String groupId, String newName) async {
    if (newName.trim().isEmpty) return;

    try {
      await _groupService.updateGroupInfo(
        groupId: groupId,
        userId: context.read<AuthProvider>().currentUser!.uid,
        name: newName,
      );
      setState(() {
        _isEditingName = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Nom du groupe modifié',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: BrandColors.blueRoyal,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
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

  Future<void> _updateGroupDescription(
      String groupId, String newDescription) async {
    try {
      await _groupService.updateGroupInfo(
        groupId: groupId,
        userId: context.read<AuthProvider>().currentUser!.uid,
        description: newDescription.trim().isEmpty ? null : newDescription,
      );
      setState(() {
        _isEditingDescription = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Description modifiée',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: BrandColors.blueRoyal,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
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

  Future<void> _changeGroupIcon() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image == null) return;

      setState(() {
        _isUploadingIcon = true;
      });

      final imageFile = File(image.path);
      final currentUser = context.read<AuthProvider>().currentUser!;

      // Upload de l'image
      final imageUrl = await _groupService.uploadGroupIcon(
        groupId: widget.groupId,
        imageFile: imageFile,
      );

      // Mettre à jour le groupe
      await _groupService.updateGroupInfo(
        groupId: widget.groupId,
        userId: currentUser.uid,
        groupIcon: imageUrl,
      );

      setState(() {
        _isUploadingIcon = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Icône du groupe modifiée',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: BrandColors.blueRoyal,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isUploadingIcon = false;
      });

      if (mounted) {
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

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('groups')
          .doc(widget.groupId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final group = GroupModel.fromFirestore(snapshot.data!);
        final isAdmin = group.isAdmin(currentUser.uid);
        final isCreator = group.creatorId == currentUser.uid;

        // Initialiser les contrôleurs
        if (_nameController.text.isEmpty) {
          _nameController.text = group.name;
        }
        if (_descriptionController.text.isEmpty && group.description != null) {
          _descriptionController.text = group.description!;
        }

        return Scaffold(
          backgroundColor: isDark ? DarkColors.background : AppColors.slate50,
          appBar: AppBar(
            backgroundColor: isDark ? DarkColors.surface : Colors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back,
                color: isDark ? Colors.white : AppColors.slate900,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'Détails du groupe',
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : AppColors.slate900,
              ),
            ),
          ),
          body: SingleChildScrollView(
            child: Column(
              children: [
                // En-tête du groupe
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [DarkColors.surface, DarkColors.background]
                          : [Colors.white, AppColors.slate50],
                    ),
                    border: Border(
                      bottom: BorderSide(
                        color: isDark ? AppColors.slate800 : AppColors.slate200,
                        width: 1,
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Icône du groupe
                      Stack(
                        children: [
                          GroupIcon(
                            imageUrl: group.groupIcon,
                            size: 100,
                            groupName: group.name,
                          ),
                          if (isAdmin)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: GestureDetector(
                                onTap:
                                    _isUploadingIcon ? null : _changeGroupIcon,
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    gradient: BrandColors.mainGradient,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isDark
                                          ? DarkColors.surface
                                          : Colors.white,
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
                                  child: _isUploadingIcon
                                      ? const Padding(
                                          padding: EdgeInsets.all(8.0),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                    Colors.white),
                                          ),
                                        )
                                      : const Icon(
                                          Icons.camera_alt,
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Nom du groupe (éditable par admins)
                      if (_isEditingName && isAdmin)
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _nameController,
                                autofocus: true,
                                cursorColor: BrandColors.blueElectric,
                                style: GoogleFonts.inter(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.slate900,
                                ),
                                textAlign: TextAlign.center,
                                decoration: InputDecoration(
                                  hintText: 'Nom du groupe',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: BrandColors.blueElectric,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              icon:
                                  const Icon(Icons.check, color: Colors.green),
                              onPressed: () => _updateGroupName(
                                  widget.groupId, _nameController.text),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () {
                                setState(() {
                                  _isEditingName = false;
                                  _nameController.text = group.name;
                                });
                              },
                            ),
                          ],
                        )
                      else
                        GestureDetector(
                          onTap: isAdmin
                              ? () {
                                  setState(() {
                                    _isEditingName = true;
                                  });
                                }
                              : null,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                group.name,
                                style: GoogleFonts.inter(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.slate900,
                                ),
                              ),
                              if (isAdmin) ...[
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.edit,
                                  size: 18,
                                  color: BrandColors.blueElectric,
                                ),
                              ],
                            ],
                          ),
                        ),
                      const SizedBox(height: 8),

                      // Description (éditable par admins)
                      if (_isEditingDescription && isAdmin)
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _descriptionController,
                                autofocus: true,
                                maxLines: 2,
                                cursorColor: BrandColors.blueElectric,
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  color: isDark
                                      ? Colors.white70
                                      : AppColors.slate600,
                                ),
                                textAlign: TextAlign.center,
                                decoration: InputDecoration(
                                  hintText: 'Description',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: BrandColors.blueElectric,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              icon:
                                  const Icon(Icons.check, color: Colors.green),
                              onPressed: () => _updateGroupDescription(
                                  widget.groupId, _descriptionController.text),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () {
                                setState(() {
                                  _isEditingDescription = false;
                                  _descriptionController.text =
                                      group.description ?? '';
                                });
                              },
                            ),
                          ],
                        )
                      else
                        GestureDetector(
                          onTap: isAdmin
                              ? () {
                                  setState(() {
                                    _isEditingDescription = true;
                                  });
                                }
                              : null,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  group.description ??
                                      'Ajouter une description',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: group.description == null
                                        ? (isDark
                                            ? Colors.white38
                                            : AppColors.slate400)
                                        : (isDark
                                            ? Colors.white70
                                            : AppColors.slate600),
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              if (isAdmin) ...[
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.edit,
                                  size: 16,
                                  color:
                                      BrandColors.blueElectric.withOpacity(0.7),
                                ),
                              ],
                            ],
                          ),
                        ),
                      const SizedBox(height: 12),

                      // Badge créé le
                      Text(
                        'Créé le ${DateFormat('dd/MM/yyyy').format(group.createdAt)}',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: isDark ? Colors.white54 : AppColors.slate500,
                        ),
                      ),
                    ],
                  ),
                ),

                // Actions rapides
                if (isAdmin)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildActionButton(
                            icon: Icons.person_add_rounded,
                            label: 'Ajouter',
                            gradient: const LinearGradient(
                              colors: [
                                BrandColors.blueElectric,
                                BrandColors.blueRoyal
                              ],
                            ),
                            onTap: () => _showAddMemberDialog(group, isDark),
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildActionButton(
                            icon: Icons.share_rounded,
                            label: 'Partager',
                            gradient: const LinearGradient(
                              colors: [
                                BrandColors.bluePrimary,
                                BrandColors.blueElectric
                              ],
                            ),
                            onTap: () => _shareInviteLink(group, isDark),
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Section membres
                Container(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  padding: const EdgeInsets.all(16),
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
                      color: isDark
                          ? Colors.white.withOpacity(0.1)
                          : AppColors.slate200,
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.people_rounded,
                            color: BrandColors.blueElectric,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Membres (${group.memberCount})',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : AppColors.slate900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Liste des membres
                      ...group.members.map((memberId) {
                        return StreamBuilder<DocumentSnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .doc(memberId)
                              .snapshots(),
                          builder: (context, userSnapshot) {
                            if (!userSnapshot.hasData) {
                              return const SizedBox.shrink();
                            }

                            final member =
                                UserModel.fromFirestore(userSnapshot.data!);
                            final isMemberAdmin = group.isAdmin(memberId);
                            final isMemberCreator = memberId == group.creatorId;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? DarkColors.background.withOpacity(0.5)
                                    : AppColors.slate50,
                                borderRadius: BorderRadius.circular(12),
                                border: isMemberAdmin
                                    ? Border.all(
                                        color: BrandColors.blueElectric
                                            .withOpacity(0.3),
                                        width: 1,
                                      )
                                    : null,
                              ),
                              child: Row(
                                children: [
                                  UserAvatar(user: member, size: 44),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              member.fullName,
                                              style: GoogleFonts.inter(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: isDark
                                                    ? Colors.white
                                                    : AppColors.slate900,
                                              ),
                                            ),
                                            if (isMemberCreator) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  gradient:
                                                      BrandColors.mainGradient,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  'CRÉATEUR',
                                                  style: GoogleFonts.inter(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w800,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ] else if (isMemberAdmin) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: BrandColors
                                                      .blueElectric
                                                      .withOpacity(0.15),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                  border: Border.all(
                                                    color: BrandColors
                                                        .blueElectric
                                                        .withOpacity(0.3),
                                                    width: 1,
                                                  ),
                                                ),
                                                child: Text(
                                                  'ADMIN',
                                                  style: GoogleFonts.inter(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w800,
                                                    color: BrandColors
                                                        .blueElectric,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        Text(
                                          '@${member.username}',
                                          style: GoogleFonts.inter(
                                            fontSize: 13,
                                            color: isDark
                                                ? Colors.white70
                                                : AppColors.slate600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Menu pour admin
                                  if (isAdmin &&
                                      memberId != currentUser.uid &&
                                      !isMemberCreator)
                                    PopupMenuButton(
                                      icon: Icon(
                                        Icons.more_vert,
                                        color: isDark
                                            ? Colors.white70
                                            : AppColors.slate600,
                                      ),
                                      itemBuilder: (context) => [
                                        PopupMenuItem(
                                          child: Text('Retirer du groupe'),
                                          onTap: () async {
                                            try {
                                              await _groupService.removeMember(
                                                groupId: widget.groupId,
                                                userId: currentUser.uid,
                                                memberId: memberId,
                                              );
                                            } catch (e) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                    content: Text('Erreur: $e'),
                                                    backgroundColor: Colors.red,
                                                  ),
                                                );
                                              }
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            );
                          },
                        );
                      }).toList(),
                    ],
                  ),
                ),

                // Actions
                const SizedBox(height: 16),
                if (!isCreator)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        // Confirmer avant de quitter
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text('Quitter le groupe?'),
                            content: Text(
                                'Vous pourrez rejoindre à nouveau via invitation.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: Text('Annuler'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(context, true),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                ),
                                child: Text('Quitter'),
                              ),
                            ],
                          ),
                        );

                        if (confirm == true) {
                          try {
                            await _groupService.leaveGroup(
                              groupId: widget.groupId,
                              userId: currentUser.uid,
                            );
                            if (context.mounted) {
                              Navigator.of(context)
                                  .popUntil((route) => route.isFirst);
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Erreur: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        }
                      },
                      icon: const Icon(Icons.exit_to_app),
                      label: Text('Quitter le groupe'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),

                if (isCreator)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        // Confirmer avant de supprimer
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text('Supprimer le groupe?'),
                            content: Text('Cette action est irréversible.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: Text('Annuler'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(context, true),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                ),
                                child: Text('Supprimer'),
                              ),
                            ],
                          ),
                        );

                        if (confirm == true) {
                          try {
                            await _groupService.deleteGroup(
                              groupId: widget.groupId,
                              userId: currentUser.uid,
                            );
                            if (context.mounted) {
                              Navigator.of(context)
                                  .popUntil((route) => route.isFirst);
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Erreur: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        }
                      },
                      icon: const Icon(Icons.delete_outline),
                      label: Text('Supprimer le groupe'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Gradient gradient,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: BrandColors.blueElectric.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: Colors.white,
                  size: 28,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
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
