import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../utils/constants.dart';

class ChatBackgroundSelector extends StatefulWidget {
  final String currentBackground;
  final String currentPattern;
  final Function(String color, String pattern) onBackgroundSelected;

  const ChatBackgroundSelector({
    super.key,
    required this.currentBackground,
    required this.currentPattern,
    required this.onBackgroundSelected,
  });

  @override
  State<ChatBackgroundSelector> createState() => _ChatBackgroundSelectorState();
}

class _ChatBackgroundSelectorState extends State<ChatBackgroundSelector>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedColor = '';
  String _selectedPattern = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _selectedColor = widget.currentBackground;
    _selectedPattern = widget.currentPattern;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  final backgrounds = [
    {
      'id': 'default',
      'name': 'Classique',
      'color': Color(0xFFECE5DD),
      'darkColor': Color(0xFF0A0F1A)
    },
    {
      'id': 'dark',
      'name': 'Noir',
      'color': Color(0xFF000000),
      'darkColor': Color(0xFF000000)
    },
    {
      'id': 'slate',
      'name': 'Ardoise',
      'color': Color(0xFFF1F5F9),
      'darkColor': Color(0xFF0F172A)
    },
    {
      'id': 'blue',
      'name': 'Océan',
      'color': Color(0xFFDFF6FF),
      'darkColor': Color(0xFF0C4A6E)
    },
    {
      'id': 'indigo',
      'name': 'Indigo',
      'color': Color(0xFFE0E7FF),
      'darkColor': Color(0xFF312E81)
    },
    {
      'id': 'purple',
      'name': 'Violet',
      'color': Color(0xFFF3E8FF),
      'darkColor': Color(0xFF581C87)
    },
    {
      'id': 'pink',
      'name': 'Rose',
      'color': Color(0xFFFCE7F3),
      'darkColor': Color(0xFF831843)
    },
    {
      'id': 'red',
      'name': 'Rouge',
      'color': Color(0xFFFEE2E2),
      'darkColor': Color(0xFF7F1D1D)
    },
    {
      'id': 'orange',
      'name': 'Orange',
      'color': Color(0xFFFFEDD5),
      'darkColor': Color(0xFF7C2D12)
    },
    {
      'id': 'amber',
      'name': 'Ambre',
      'color': Color(0xFFFEF3C7),
      'darkColor': Color(0xFF78350F)
    },
    {
      'id': 'yellow',
      'name': 'Jaune',
      'color': Color(0xFFFEF9C3),
      'darkColor': Color(0xFF713F12)
    },
    {
      'id': 'lime',
      'name': 'Citron',
      'color': Color(0xFFECFCCB),
      'darkColor': Color(0xFF3F6212)
    },
    {
      'id': 'green',
      'name': 'Vert',
      'color': Color(0xFFDCFCE7),
      'darkColor': Color(0xFF14532D)
    },
    {
      'id': 'emerald',
      'name': 'Émeraude',
      'color': Color(0xFFD1FAE5),
      'darkColor': Color(0xFF064E3B)
    },
    {
      'id': 'teal',
      'name': 'Sarcelle',
      'color': Color(0xFFCCFBF1),
      'darkColor': Color(0xFF115E59)
    },
    {
      'id': 'cyan',
      'name': 'Cyan',
      'color': Color(0xFFCFFAFE),
      'darkColor': Color(0xFF164E63)
    },
  ];

  final patterns = [
    {'id': 'none', 'name': 'Uni', 'icon': Icons.texture_outlined},
    {'id': 'dots', 'name': 'Points', 'icon': Icons.grain},
    {'id': 'lines', 'name': 'Lignes', 'icon': Icons.grid_4x4},
    {'id': 'waves', 'name': 'Vagues', 'icon': Icons.waves},
    {'id': 'circles', 'name': 'Cercles', 'icon': Icons.circle_outlined},
    {'id': 'geometric', 'name': 'Géo', 'icon': Icons.change_history},
    {'id': 'bubbles', 'name': 'Bulles', 'icon': Icons.chat_bubble_outline},
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: isDark ? DarkColors.surface : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: ThemeColors.border(isDark),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [BrandColors.blueRoyal, BrandColors.blueElectric],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.palette_outlined,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Personnaliser le fond',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: ThemeColors.textPrimary(isDark),
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close,
                      color: ThemeColors.textSecondary(isDark)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Tabs
          TabBar(
            controller: _tabController,
            labelColor: ThemeColors.textPrimary(isDark),
            unselectedLabelColor: ThemeColors.textSecondary(isDark),
            indicatorColor: BrandColors.blueElectric,
            labelStyle: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
            tabs: const [
              Tab(text: '🎨 Couleur'),
              Tab(text: '✨ Motif'),
            ],
          ),

          // Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildColorGrid(isDark),
                _buildPatternGrid(isDark),
              ],
            ),
          ),

          // Bouton appliquer
          SafeArea(
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? Colors.white.withOpacity(0.15)
                        : Colors.grey.withOpacity(0.2),
                    width: 1,
                  ),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Container(
                width: double.infinity,
                height: 54,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color.fromARGB(255, 11, 160, 247),
                      BrandColors.blueRoyal
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.slate900.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: () {
                    widget.onBackgroundSelected(
                        _selectedColor, _selectedPattern);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Appliquer',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColorGrid(bool isDark) {
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.75,
      ),
      itemCount: backgrounds.length,
      itemBuilder: (context, index) {
        final bg = backgrounds[index];
        final isSelected = _selectedColor == bg['id'];
        final bgColor =
            isDark ? bg['darkColor'] as Color : bg['color'] as Color;

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedColor = bg['id'] as String;
            });
          },
          child: Column(
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? BrandColors.blueElectric
                        : ThemeColors.border(isDark),
                    width: isSelected ? 3 : 1.5,
                  ),
                  boxShadow: [
                    if (isSelected)
                      BoxShadow(
                        color: AppColors.slate700.withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                  ],
                ),
                child: isSelected
                    ? Center(
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.slate900,
                                AppColors.slate700,
                              ],
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 6),
              Text(
                bg['name'] as String,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? ThemeColors.textPrimary(isDark)
                      : ThemeColors.textSecondary(isDark),
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPatternGrid(bool isDark) {
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 1.0,
      ),
      itemCount: patterns.length,
      itemBuilder: (context, index) {
        final pattern = patterns[index];
        final isSelected = _selectedPattern == pattern['id'];

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedPattern = pattern['id'] as String;
            });
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: isSelected
                  ? LinearGradient(
                      colors: [
                        AppColors.slate900,
                        AppColors.slate700,
                      ],
                    )
                  : null,
              color: isSelected
                  ? null
                  : (isDark ? DarkColors.surfaceLight : AppColors.slate100),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected
                    ? AppColors.slate600
                    : ThemeColors.border(isDark),
                width: isSelected ? 2.5 : 1.5,
              ),
              boxShadow: [
                if (isSelected)
                  BoxShadow(
                    color: AppColors.slate900.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
              ],
            ),
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        pattern['icon'] as IconData,
                        size: 32,
                        color: isSelected
                            ? Colors.white
                            : ThemeColors.textSecondary(isDark),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        pattern['name'] as String,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : ThemeColors.textPrimary(isDark),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.3),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 10,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
