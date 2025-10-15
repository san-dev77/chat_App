import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/status_service.dart';
import '../../utils/constants.dart';
import '../../widgets/image_crop_screen.dart';

class CreateStatusScreen extends StatefulWidget {
  const CreateStatusScreen({super.key});

  @override
  State<CreateStatusScreen> createState() => _CreateStatusScreenState();
}

class _CreateStatusScreenState extends State<CreateStatusScreen> {
  final _textController = TextEditingController();
  final _statusService = StatusService();
  String _selectedColor = '#334155';
  bool _isPosting = false;
  String _statusType = 'text'; // 'text' ou 'image'
  Uint8List? _selectedImageData;
  int _imageCountToday = 0;

  final List<Map<String, dynamic>> _backgroundColors = [
    {'color': '#334155', 'name': 'Slate'},
    {'color': '#1E40AF', 'name': 'Bleu'},
    {'color': '#7C3AED', 'name': 'Violet'},
    {'color': '#DB2777', 'name': 'Rose'},
    {'color': '#DC2626', 'name': 'Rouge'},
    {'color': '#EA580C', 'name': 'Orange'},
    {'color': '#CA8A04', 'name': 'Jaune'},
    {'color': '#16A34A', 'name': 'Vert'},
    {'color': '#0891B2', 'name': 'Cyan'},
    {'color': '#000000', 'name': 'Noir'},
    {'color': '#FFFFFF', 'name': 'Blanc'},
    {'color': '#F97316', 'name': 'Corail'},
  ];

  @override
  void initState() {
    super.initState();
    _loadImageCount();
  }

  Future<void> _loadImageCount() async {
    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser != null) {
      final count =
          await _statusService.getImageStatusCountToday(currentUser.uid);
      setState(() => _imageCountToday = count);
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_imageCountToday >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Limite atteinte : 3 images par jour maximum',
            style: GoogleFonts.inter(color: Colors.white),
          ),
          backgroundColor: Colors.orange.shade700,
        ),
      );
      return;
    }

    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null && mounted) {
      final croppedData = await Navigator.push<Uint8List>(
        context,
        MaterialPageRoute(
          builder: (context) =>
              ImageCropScreen(imageFile: File(pickedFile.path)),
        ),
      );

      if (croppedData != null) {
        setState(() {
          _selectedImageData = croppedData;
          _statusType = 'image';
        });
      }
    }
  }

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }

  double _getFontSize() {
    final textLength = _textController.text.length;
    if (textLength == 0) return 36;
    if (textLength <= 30) return 36;
    if (textLength <= 60) return 32;
    if (textLength <= 100) return 28;
    if (textLength <= 150) return 24;
    if (textLength <= 200) return 20;
    return 18;
  }

  bool _isLightColor(Color color) {
    final luminance = color.computeLuminance();
    return luminance > 0.5;
  }

  Future<void> _postStatus() async {
    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser == null) return;

    // Vérifier qu'il y a du contenu
    if (_statusType == 'text' && _textController.text.trim().isEmpty) return;
    if (_statusType == 'image' && _selectedImageData == null) return;

    setState(() => _isPosting = true);

    try {
      if (_statusType == 'image') {
        // Upload de l'image
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final ref = FirebaseStorage.instance
            .ref()
            .child('status_images')
            .child('${currentUser.uid}_$timestamp.jpg');

        await ref.putData(_selectedImageData!);
        final imageUrl = await ref.getDownloadURL();

        // Créer le statut image
        final error = await _statusService.createImageStatus(
          userId: currentUser.uid,
          imageUrl: imageUrl,
          caption: _textController.text.trim().isEmpty
              ? null
              : _textController.text.trim(),
        );

        if (error != null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text(error, style: GoogleFonts.inter(color: Colors.white)),
              backgroundColor: Colors.orange.shade700,
            ),
          );
          setState(() => _isPosting = false);
          return;
        }
      } else {
        // Créer le statut texte
        await _statusService.createStatus(
          userId: currentUser.uid,
          text: _textController.text.trim(),
          backgroundColor: _selectedColor,
        );
      }

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPosting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final selectedBgColor = _hexToColor(_selectedColor);
    final textColor =
        _isLightColor(selectedBgColor) ? Colors.black : Colors.white;

    return Scaffold(
      backgroundColor: ThemeColors.background(isDark),
      appBar: AppBar(
        backgroundColor: isDark ? DarkColors.surface : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: ThemeColors.textPrimary(isDark)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Créer un statut',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: ThemeColors.textPrimary(isDark),
          ),
        ),
        actions: [
          // Compteur d'images
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _imageCountToday >= 3
                    ? Colors.red.shade50
                    : BrandColors.blueElectric.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.image,
                    size: 16,
                    color: _imageCountToday >= 3
                        ? Colors.red.shade700
                        : BrandColors.blueElectric,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${3 - _imageCountToday}/3',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _imageCountToday >= 3
                          ? Colors.red.shade700
                          : BrandColors.blueElectric,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_textController.text.trim().isNotEmpty ||
              _selectedImageData != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                onPressed: _isPosting ? null : _postStatus,
                child: _isPosting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        'Publier',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: BrandColors.blueElectric,
                        ),
                      ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Aperçu du statut
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: selectedBgColor,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: _statusType == 'image' && _selectedImageData != null
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.memory(
                            _selectedImageData!,
                            fit: BoxFit.cover,
                          ),
                        ),
                        // Zone de texte pour caption
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  Colors.black.withOpacity(0.7),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                            padding: const EdgeInsets.all(24),
                            child: TextField(
                              controller: _textController,
                              maxLines: 3,
                              maxLength: 100,
                              textAlign: TextAlign.center,
                              cursorColor: Colors.white,
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Ajouter une légende (optionnel)...',
                                hintStyle: GoogleFonts.poppins(
                                  color: Colors.white70,
                                  fontSize: 16,
                                ),
                                border: InputBorder.none,
                                counterStyle:
                                    const TextStyle(color: Colors.white70),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ),
                        // Bouton supprimer
                        Positioned(
                          top: 12,
                          right: 12,
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedImageData = null;
                                _statusType = 'text';
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.5),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Stack(
                      children: [
                        // Texte du statut
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: TextField(
                              controller: _textController,
                              maxLines: null,
                              textAlign: TextAlign.center,
                              maxLength: 300,
                              cursorColor: textColor,
                              style: GoogleFonts.poppins(
                                color: textColor,
                                fontSize: _getFontSize(),
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Tapez votre statut...',
                                hintStyle: GoogleFonts.poppins(
                                  color: textColor.withOpacity(0.5),
                                  fontSize: _getFontSize(),
                                  fontWeight: FontWeight.w600,
                                ),
                                border: InputBorder.none,
                                counterText: '',
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ),
                        // Compteur de caractères
                        Positioned(
                          bottom: 16,
                          right: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: textColor.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${_textController.text.length}/300',
                              style: GoogleFonts.inter(
                                color: textColor.withOpacity(0.8),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),

          // Sélecteur de couleur
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? DarkColors.surface : Colors.white,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Bouton ajouter image
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _imageCountToday >= 3 ? null : _pickImage,
                        icon: Icon(
                          Icons.add_photo_alternate,
                          color: _imageCountToday >= 3
                              ? AppColors.slate400
                              : BrandColors.blueElectric,
                        ),
                        label: Text(
                          'Ajouter une image',
                          style: GoogleFonts.inter(
                            color: _imageCountToday >= 3
                                ? AppColors.slate400
                                : BrandColors.blueElectric,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: _imageCountToday >= 3
                                ? AppColors.slate300
                                : BrandColors.blueElectric,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Couleur de fond',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: ThemeColors.textPrimary(isDark),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 60,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _backgroundColors.length,
                    itemBuilder: (context, index) {
                      final colorData = _backgroundColors[index];
                      final color = colorData['color'] as String;
                      final isSelected = _selectedColor == color;

                      return GestureDetector(
                        onTap: () => setState(() => _selectedColor = color),
                        child: Container(
                          width: 60,
                          height: 60,
                          margin: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(
                            color: _hexToColor(color),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? (isDark
                                      ? Colors.white
                                      : BrandColors.blueElectric)
                                  : Colors.transparent,
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _hexToColor(color).withOpacity(0.4),
                                blurRadius: isSelected ? 12 : 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 28,
                                )
                              : null,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
