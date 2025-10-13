import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/status_service.dart';
import '../../utils/constants.dart';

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
  void dispose() {
    _textController.dispose();
    super.dispose();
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
    if (_textController.text.trim().isEmpty) return;

    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser == null) return;

    setState(() => _isPosting = true);

    try {
      await _statusService.createStatus(
        userId: currentUser.uid,
        text: _textController.text.trim(),
        backgroundColor: _selectedColor,
      );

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
          if (_textController.text.trim().isNotEmpty)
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
              child: Stack(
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
