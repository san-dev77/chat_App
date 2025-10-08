import 'package:flutter/material.dart';
import 'dart:math' as math;

// Motif de points
class DotPatternPainter extends CustomPainter {
  final bool isDark;

  DotPatternPainter(this.isDark);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withOpacity(0.04)
      ..style = PaintingStyle.fill;

    const spacing = 30.0;
    const radius = 2.5;

    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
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
    final paint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withOpacity(0.03)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    const spacing = 40.0;

    // Lignes verticales
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    // Lignes horizontales
    for (double y = 0; y < size.height; y += spacing) {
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
      ..color = (isDark ? Colors.white : Colors.black).withOpacity(0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    const waveHeight = 15.0;
    const waveLength = 60.0;
    const numberOfWaves = 8;

    for (int i = 0; i < numberOfWaves; i++) {
      final path = Path();
      final yOffset = i * 50.0;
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
      ..color = (isDark ? Colors.white : Colors.black).withOpacity(0.02)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withOpacity(0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    const spacing = 80.0;
    const radius = 25.0;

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
    final paint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withOpacity(0.03)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    const spacing = 60.0;
    const triangleSize = 30.0;

    for (double x = 0; x < size.width + spacing; x += spacing) {
      for (double y = 0; y < size.height + spacing; y += spacing) {
        final path = Path();
        path.moveTo(x, y - triangleSize / 2);
        path.lineTo(x - triangleSize / 2, y + triangleSize / 2);
        path.lineTo(x + triangleSize / 2, y + triangleSize / 2);
        path.close();
        canvas.drawPath(path, paint);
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
      ..color = (isDark ? Colors.white : Colors.black).withOpacity(0.02)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withOpacity(0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    const spacing = 100.0;

    for (double x = 0; x < size.width + spacing; x += spacing) {
      for (double y = 0; y < size.height + spacing; y += spacing) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x, y),
            width: 40,
            height: 25,
          ),
          const Radius.circular(12),
        );
        canvas.drawRRect(rect, fillPaint);
        canvas.drawRRect(rect, strokePaint);

        // Petite pointe
        final trianglePath = Path();
        trianglePath.moveTo(x - 15, y + 10);
        trianglePath.lineTo(x - 20, y + 15);
        trianglePath.lineTo(x - 15, y + 12.5);
        trianglePath.close();
        canvas.drawPath(trianglePath, fillPaint);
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
