import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final authProvider = context.watch<AuthProvider>();
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? DarkColors.background : AppColors.slate50,
      appBar: AppBar(
        backgroundColor: isDark ? DarkColors.surface : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: isDark ? DarkColors.textPrimary : AppColors.slate900),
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
                  'ChatApp',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? DarkColors.textPrimary : AppColors.slate900,
                  ),
                ),
                Text(
                  'Paramètres',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color:
                        isDark ? DarkColors.textSecondary : AppColors.slate500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Section Apparence
          Text(
            'Apparence',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDark ? DarkColors.textPrimary : AppColors.slate900,
            ),
          ),
          const SizedBox(height: 16),

          // Toggle Dark Mode
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? DarkColors.surface : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? DarkColors.border : AppColors.slate200,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [
                              const Color(0xFFFFD700),
                              const Color(0xFFFFA500),
                            ]
                          : [
                              BrandColors.blueElectric,
                              BrandColors.bluePrimary,
                            ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isDark ? 'Mode sombre' : 'Mode clair',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? DarkColors.textPrimary
                              : AppColors.slate900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isDark
                            ? 'Confort visuel pour la nuit'
                            : 'Lumineux et clair',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: isDark
                              ? DarkColors.textSecondary
                              : AppColors.slate600,
                        ),
                      ),
                    ],
                  ),
                ),
                // Switch stylisé
                Switch(
                  value: isDark,
                  onChanged: (value) => themeProvider.toggleTheme(),
                  activeColor: const Color(0xFFFFD700),
                  activeTrackColor: const Color(0xFFFFA500).withOpacity(0.5),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Section Compte
          Text(
            'Compte',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDark ? DarkColors.textPrimary : AppColors.slate900,
            ),
          ),
          const SizedBox(height: 16),

          // Bouton déconnexion
          Container(
            decoration: BoxDecoration(
              color: isDark ? DarkColors.surface : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? DarkColors.border : AppColors.slate200,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor:
                          isDark ? DarkColors.surface : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      title: Text(
                        'Déconnexion',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? DarkColors.textPrimary
                              : AppColors.slate900,
                        ),
                      ),
                      content: Text(
                        'Voulez-vous vraiment vous déconnecter ?',
                        style: GoogleFonts.inter(
                          color: isDark
                              ? DarkColors.textSecondary
                              : AppColors.slate700,
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(
                            'Annuler',
                            style: GoogleFonts.inter(
                              color: isDark
                                  ? DarkColors.textSecondary
                                  : AppColors.slate600,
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
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.logout,
                          color: Colors.red,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Se déconnecter',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.red,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Quitter votre compte',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: isDark
                                    ? DarkColors.textSecondary
                                    : AppColors.slate600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios,
                          color: Colors.red, size: 18),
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
}
