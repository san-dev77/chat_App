import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:crop_your_image/crop_your_image.dart';
import 'package:path_provider/path_provider.dart';
import '../../utils/constants.dart';

class ImagePreviewScreen extends StatefulWidget {
  final File imageFile;
  final Function(File) onSend;

  const ImagePreviewScreen({
    super.key,
    required this.imageFile,
    required this.onSend,
  });

  @override
  State<ImagePreviewScreen> createState() => _ImagePreviewScreenState();
}

class _ImagePreviewScreenState extends State<ImagePreviewScreen> {
  final _cropController = CropController();
  Uint8List? _imageData;
  bool _isCropping = false;
  bool _showCropMode = false;
  File? _croppedFile;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    final bytes = await widget.imageFile.readAsBytes();
    setState(() {
      _imageData = bytes;
    });
  }

  Future<void> _onCropped(Uint8List croppedData) async {
    try {
      // Sauvegarder l'image recadrée
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${tempDir.path}/cropped_$timestamp.jpg');
      await file.writeAsBytes(croppedData);

      setState(() {
        _croppedFile = file;
        _imageData = croppedData;
        _showCropMode = false;
        _isCropping = false;
      });
    } catch (e) {
      print('Erreur recadrage: $e');
      setState(() {
        _isCropping = false;
      });
    }
  }

  void _handleSend() {
    final fileToSend = _croppedFile ?? widget.imageFile;
    widget.onSend(fileToSend);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Vue unique',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          if (!_showCropMode)
            IconButton(
              icon: const Icon(Icons.crop, color: Colors.white),
              onPressed: () {
                setState(() {
                  _showCropMode = true;
                });
              },
              tooltip: 'Recadrer',
            ),
        ],
      ),
      body: _imageData == null
          ? const Center(
              child: CircularProgressIndicator(color: Colors.white),
            )
          : Column(
              children: [
                // Zone d'image
                Expanded(
                  child: Center(
                    child: _showCropMode
                        ? Crop(
                            controller: _cropController,
                            image: _imageData!,
                            onCropped: _onCropped,
                            aspectRatio: null, // Libre
                            initialSize: 0.8,
                            withCircleUi: false,
                            baseColor: Colors.black,
                            maskColor: Colors.black.withOpacity(0.5),
                            progressIndicator: const CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          )
                        : InteractiveViewer(
                            child: Image.memory(
                              _imageData!,
                              fit: BoxFit.contain,
                            ),
                          ),
                  ),
                ),

                // Barre d'outils
                if (_showCropMode)
                  Container(
                    color: Colors.black,
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildToolButton(
                          icon: Icons.close,
                          label: 'Annuler',
                          onPressed: () {
                            setState(() {
                              _showCropMode = false;
                            });
                          },
                        ),
                        _buildToolButton(
                          icon: Icons.check_circle,
                          label: 'Valider',
                          onPressed: _isCropping
                              ? null
                              : () {
                                  setState(() {
                                    _isCropping = true;
                                  });
                                  _cropController.crop();
                                },
                          isLoading: _isCropping,
                        ),
                      ],
                    ),
                  ),

                // Bannière vue unique
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        BrandColors.blueElectric.withOpacity(0.2),
                        BrandColors.blueRoyal.withOpacity(0.2),
                      ],
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.remove_red_eye_outlined,
                        color: Colors.white.withOpacity(0.9),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Photo en vue unique',
                        style: GoogleFonts.inter(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // Bouton envoyer
                if (!_showCropMode)
                  Container(
                    color: Colors.black,
                    padding: const EdgeInsets.all(16),
                    child: SafeArea(
                      top: false,
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _handleSend,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: BrandColors.bluePrimary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.send_rounded, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'Envoyer',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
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
    );
  }

  Widget _buildToolButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.1),
          ),
          child: IconButton(
            icon: isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(icon, color: Colors.white),
            onPressed: onPressed,
            iconSize: 28,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.inter(
            color: Colors.white.withOpacity(0.7),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
