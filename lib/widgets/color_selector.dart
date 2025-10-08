import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/constants.dart';

class ColorSelector extends StatelessWidget {
  final String currentColor;

  const ColorSelector({super.key, required this.currentColor});

  // Palette de couleurs stylées pour la bannière
  static const List<Map<String, String>> colors = [
    {'hex': '#334155', 'name': 'Slate'},
    {'hex': '#1e293b', 'name': 'Midnight'},
    {'hex': '#0f172a', 'name': 'Dark'},
    {'hex': '#7c3aed', 'name': 'Purple'},
    {'hex': '#9333ea', 'name': 'Violet'},
    {'hex': '#c026d3', 'name': 'Fuchsia'},
    {'hex': '#db2777', 'name': 'Pink'},
    {'hex': '#e11d48', 'name': 'Rose'},
    {'hex': '#dc2626', 'name': 'Red'},
    {'hex': '#ea580c', 'name': 'Orange'},
    {'hex': '#d97706', 'name': 'Amber'},
    {'hex': '#ca8a04', 'name': 'Yellow'},
    {'hex': '#65a30d', 'name': 'Lime'},
    {'hex': '#16a34a', 'name': 'Green'},
    {'hex': '#059669', 'name': 'Emerald'},
    {'hex': '#0d9488', 'name': 'Teal'},
    {'hex': '#0891b2', 'name': 'Cyan'},
    {'hex': '#0284c7', 'name': 'Sky'},
    {'hex': '#2563eb', 'name': 'Blue'},
    {'hex': '#4f46e5', 'name': 'Indigo'},
  ];

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.slate300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Text(
                  'Choisir une couleur',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.slate900,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.close, color: AppColors.slate600),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.85,
              ),
              itemCount: colors.length,
              itemBuilder: (context, index) {
                final colorData = colors[index];
                final hexColor = colorData['hex']!;
                final colorName = colorData['name']!;
                final isSelected = hexColor == currentColor;

                return GestureDetector(
                  onTap: () => Navigator.pop(context, hexColor),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: _hexToColor(hexColor),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.slate900
                                : Colors.transparent,
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _hexToColor(hexColor).withOpacity(0.3),
                              blurRadius: 8,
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
                      const SizedBox(height: 4),
                      Text(
                        colorName,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: AppColors.slate600,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
