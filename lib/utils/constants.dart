import 'package:flutter/material.dart';

// Palette de couleurs principale - Bleus
class BrandColors {
  static const blueElectric = Color(0xFF2c75ff); // Bleu électrique
  static const blueRoyal = Color(0xFF318ce7); // Bleu roi
  static const bluePrimary = Color(0xFF005b8f); // Bleu primaire

  // Gradient principal (3 couleurs combinées)
  static const mainGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [blueElectric, blueRoyal, bluePrimary],
  );

  // Gradient alternatif (inversé)
  static const altGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [bluePrimary, blueRoyal, blueElectric],
  );

  // Gradient horizontal
  static const horizontalGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [blueElectric, blueRoyal, bluePrimary],
  );
}

// Palette de couleurs Slate (Light Mode)
class AppColors {
  static const slate50 = Color(0xFFF8FAFC);
  static const slate100 = Color(0xFFF1F5F9);
  static const slate200 = Color(0xFFE2E8F0);
  static const slate300 = Color(0xFFCBD5E1);
  static const slate400 = Color(0xFF94A3B8);
  static const slate500 = Color(0xFF64748B);
  static const slate600 = Color(0xFF475569);
  static const slate700 = Color(0xFF334155);
  static const slate800 = Color(0xFF1E293B);
  static const slate900 = Color(0xFF0F172A);
  static const slate950 = Color(0xFF020617);
}

// Couleurs Dark Mode
class DarkColors {
  static const background = Color(0xFF0F172A); // slate-900
  static const surface = Color(0xFF1E293B); // slate-800
  static const surfaceLight = Color(0xFF334155); // slate-700
  static const textPrimary = Color(0xFFF1F5F9); // slate-100
  static const textSecondary = Color(0xFF94A3B8); // slate-400
  static const border = Color(0xFF334155); // slate-700
  static const borderLight = Color(0xFF475569); // slate-600
}

// Helper pour obtenir les couleurs selon le thème
class ThemeColors {
  static Color background(bool isDark) =>
      isDark ? DarkColors.background : AppColors.slate50;

  static Color surface(bool isDark) =>
      isDark ? DarkColors.surface : Colors.white;

  static Color textPrimary(bool isDark) =>
      isDark ? DarkColors.textPrimary : AppColors.slate900;

  static Color textSecondary(bool isDark) =>
      isDark ? const Color.fromARGB(255, 233, 237, 244) : AppColors.slate400;

  static Color border(bool isDark) =>
      isDark ? DarkColors.border : AppColors.slate200;

  static Color accent(bool isDark) =>
      isDark ? AppColors.slate700 : AppColors.slate900;
}

// Liste d'emojis stylés pour les avatars
class EmojiAvatars {
  static const List<String> emojis = [
    // Joyeux & Positifs
    '😊',
    '😎',
    '🤩',
    '😇',
    '🥳',
    '🤗',
    '🙃',
    '😏',
    '🤠',
    '🥰',
    '😍',
    '🤓',
    '🧐',
    '😌',

    // Dark & Emo
    '😈',
    '👿',
    '💀',
    '☠️',
    '👻',
    '🖤',
    '🗿',
    '🌑',
    '⚰️',
    '🕷️',
    '🦇',
    '🐈‍⬛',
    '🥀',
    '🔪',
    '⛓️',

    // Triste & Mélancolique
    '😢',
    '😭',
    '😔',
    '😞',
    '😓',
    '😿',
    '💔',
    '🥺',
    '😪',
    '😩',
    '😫',
    '🌧️',
    '☁️',
    '🍂',

    // Cool & Mystérieux
    '🕶️',
    '🎭',
    '🔮',
    '🌙',
    '⭐',
    '✨',
    '🌟',
    '💫',
    '🌈',

    // Art & Créatif
    '🎨',
    '🎪',
    '🎯',
    '🎮',
    '🎸',
    '🎹',
    '🎺',
    '🎻',
    '🎬',
    '📱',
    '💻',

    // Puissance & Énergie
    '⚡',
    '🔥',
    '💎',
    '👑',
    '⚔️',
    '🗡️',

    // Animaux
    '🦄',
    '🦋',
    '🐉',
    '🦊',
    '🐺',
    '🦁',
    '🐯',
    '🐼',
    '🐨',
    '🦘',
    '🦒',
    '🦚',
    '🦜',
    '🦩',
    '🐍',
    '🦂',
    '🕊️',
    '🦅',
  ];
}
