import 'package:flutter/material.dart';
import 'dart:math' as math;

// Motif de points
class DotPatternPainter extends CustomPainter {
  final bool isDark;

  DotPatternPainter(this.isDark);

  @override
  void paint(Canvas canvas, Size size) {
    // Peinture avec glow
    final glowPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black)
          .withOpacity(isDark ? 0.08 : 0.05)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    final paint = Paint()
      ..color = (isDark ? Colors.white : Colors.black)
          .withOpacity(isDark ? 0.18 : 0.12)
      ..style = PaintingStyle.fill;

    const spacing = 30.0;
    const radius = 3.5;

    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        // Glow
        canvas.drawCircle(Offset(x, y), radius + 2, glowPaint);
        // Point principal
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(DotPatternPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

// Motif de lignes
class LinePatternPainter extends CustomPainter {
  final bool isDark;

  LinePatternPainter(this.isDark);

  @override
  void paint(Canvas canvas, Size size) {
    final glowPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black)
          .withOpacity(isDark ? 0.06 : 0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

    final paint = Paint()
      ..color = (isDark ? Colors.white : Colors.black)
          .withOpacity(isDark ? 0.15 : 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    const spacing = 40.0;

    // Lignes verticales
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), glowPaint);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    // Lignes horizontales
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), glowPaint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(LinePatternPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

// Motif de vagues
class WavePatternPainter extends CustomPainter {
  final bool isDark;

  WavePatternPainter(this.isDark);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? Colors.white : Colors.black)
          .withOpacity(isDark ? 0.15 : 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    const waveHeight = 18.0;
    const waveLength = 50.0;
    const waveSpacing = 40.0;

    // Calculer le nombre de vagues nécessaire pour couvrir toute la hauteur
    final numberOfWaves = (size.height / waveSpacing).ceil() + 2;

    for (int i = 0; i < numberOfWaves; i++) {
      final path = Path();
      final yOffset = i * waveSpacing;
      path.moveTo(0, yOffset);

      for (double x = 0; x <= size.width; x += 5) {
        final y =
            yOffset + math.sin((x / waveLength) * 2 * math.pi) * waveHeight;
        path.lineTo(x, y);
      }

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(WavePatternPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

// Motif de cercles
class CirclePatternPainter extends CustomPainter {
  final bool isDark;

  CirclePatternPainter(this.isDark);

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black)
          .withOpacity(isDark ? 0.05 : 0.04)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black)
          .withOpacity(isDark ? 0.12 : 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    const spacing = 70.0;
    const radius = 28.0;

    for (double x = 0; x < size.width + spacing; x += spacing) {
      for (double y = 0; y < size.height + spacing; y += spacing) {
        final offset = Offset(
          x + (y % (spacing * 2) == 0 ? spacing / 2 : 0),
          y,
        );
        canvas.drawCircle(offset, radius, fillPaint);
        canvas.drawCircle(offset, radius, strokePaint);
      }
    }
  }

  @override
  bool shouldRepaint(CirclePatternPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

// Motif géométrique (triangles)
class GeometricPatternPainter extends CustomPainter {
  final bool isDark;

  GeometricPatternPainter(this.isDark);

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black)
          .withOpacity(isDark ? 0.04 : 0.03)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black)
          .withOpacity(isDark ? 0.12 : 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    const spacing = 55.0;
    const triangleSize = 32.0;

    for (double x = 0; x < size.width + spacing; x += spacing) {
      for (double y = 0; y < size.height + spacing; y += spacing) {
        final path = Path();
        path.moveTo(x, y - triangleSize / 2);
        path.lineTo(x - triangleSize / 2, y + triangleSize / 2);
        path.lineTo(x + triangleSize / 2, y + triangleSize / 2);
        path.close();
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
      }
    }
  }

  @override
  bool shouldRepaint(GeometricPatternPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

// Motif de bulles de chat
class BubblePatternPainter extends CustomPainter {
  final bool isDark;

  BubblePatternPainter(this.isDark);

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black)
          .withOpacity(isDark ? 0.05 : 0.04)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black)
          .withOpacity(isDark ? 0.12 : 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    const spacing = 90.0;

    for (double x = 0; x < size.width + spacing; x += spacing) {
      for (double y = 0; y < size.height + spacing; y += spacing) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x, y),
            width: 45,
            height: 28,
          ),
          const Radius.circular(14),
        );
        canvas.drawRRect(rect, fillPaint);
        canvas.drawRRect(rect, strokePaint);

        // Petite pointe (queue du message)
        final trianglePath = Path();
        trianglePath.moveTo(x - 17, y + 11);
        trianglePath.lineTo(x - 24, y + 16);
        trianglePath.lineTo(x - 17, y + 14);
        trianglePath.close();
        canvas.drawPath(trianglePath, fillPaint);
        canvas.drawPath(trianglePath, strokePaint);
      }
    }
  }

  @override
  bool shouldRepaint(BubblePatternPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

// Fonction helper pour obtenir le bon painter selon le pattern
CustomPainter? getChatBackgroundPainter(String pattern, bool isDark) {
  switch (pattern) {
    case 'dots':
      return DotPatternPainter(isDark);
    case 'lines':
      return LinePatternPainter(isDark);
    case 'waves':
      return WavePatternPainter(isDark);
    case 'circles':
      return CirclePatternPainter(isDark);
    case 'geometric':
      return GeometricPatternPainter(isDark);
    case 'bubbles':
      return BubblePatternPainter(isDark);
    case 'none':
    default:
      return null;
  }
}
