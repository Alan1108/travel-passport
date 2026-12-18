import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/tokens.dart';

/// Shared typography for the paper pages.
class PaperType {
  static TextStyle label({
    double size = 11,
    Color color = AppColors.ink,
    FontWeight weight = FontWeight.w600,
    double spacing = 1.6,
  }) =>
      GoogleFonts.archivoNarrow(
        fontSize: size,
        color: color,
        fontWeight: weight,
        letterSpacing: spacing,
        height: 1.15,
      );

  static TextStyle body({
    double size = 15,
    Color color = AppColors.ink,
    FontWeight weight = FontWeight.w500,
  }) =>
      GoogleFonts.archivoNarrow(
          fontSize: size, color: color, fontWeight: weight, height: 1.3);

  static TextStyle typed({double size = 16, Color color = AppColors.ink}) =>
      GoogleFonts.specialElite(fontSize: size, color: color, height: 1.2);

  static TextStyle mono({double size = 14, Color color = AppColors.ink}) =>
      GoogleFonts.shareTechMono(
          fontSize: size, color: color, letterSpacing: 0.5, height: 1.1);
}

/// Cream paper with faint guilloche security lines.
class PaperPainter extends CustomPainter {
  final int seed;
  const PaperPainter({this.seed = 1});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.1),
          radius: 1.1,
          colors: [Color(0xFFF7F0DE), AppColors.paper, Color(0xFFE9DEC2)],
          stops: [0, 0.65, 1],
        ).createShader(rect),
    );
    final rnd = Random(seed);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = const Color(0xFF3F6B7A).withValues(alpha: 0.10);
    final warm = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = const Color(0xFFB07A4A).withValues(alpha: 0.09);

    // Interlaced sine bands.
    for (var b = 0; b < 3; b++) {
      final baseY = size.height * (0.25 + 0.25 * b);
      final amp = 14.0 + rnd.nextDouble() * 18;
      final freq = 2 + rnd.nextDouble() * 2.2;
      for (var k = 0; k < 14; k++) {
        final p = Path();
        for (double x = 0; x <= size.width; x += 4) {
          final t = x / size.width * pi * 2 * freq;
          final y = baseY + sin(t + k * 0.13 + b) * amp + k * 1.6;
          x == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
        }
        canvas.drawPath(p, b.isEven ? line : warm);
      }
    }

    // Rosette.
    final c = Offset(size.width * (0.3 + rnd.nextDouble() * 0.4),
        size.height * (0.45 + rnd.nextDouble() * 0.2));
    final r = size.shortestSide * 0.42;
    for (var i = 0; i < 36; i++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(i * pi / 18);
      canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 0.7),
          i.isEven ? line : warm);
      canvas.restore();
    }

    // Fine micro-print ruling at the margin.
    final micro = Paint()
      ..color = AppColors.ink.withValues(alpha: 0.05)
      ..strokeWidth = 0.5;
    for (double y = 6; y < size.height; y += 3) {
      canvas.drawLine(Offset(0, y), Offset(8, y), micro);
      canvas.drawLine(Offset(size.width - 8, y), Offset(size.width, y), micro);
    }

    // Fibres.
    final fibre = Paint()
      ..strokeWidth = 0.7
      ..color = const Color(0xFF8A6F3A).withValues(alpha: 0.07);
    for (var i = 0; i < 90; i++) {
      final o = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      final a = rnd.nextDouble() * pi;
      canvas.drawLine(o, o + Offset(cos(a), sin(a)) * (3 + rnd.nextDouble() * 6), fibre);
    }

    // Edge shading.
    canvas.drawRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..color = AppColors.paperEdge.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
  }

  @override
  bool shouldRepaint(PaperPainter old) => old.seed != seed;
}

/// A sheet of paper with an optional ruled header.
class PaperSheet extends StatelessWidget {
  final Widget child;
  final int seed;
  final BorderRadius radius;
  const PaperSheet({
    super.key,
    required this.child,
    this.seed = 1,
    this.radius = const BorderRadius.all(Radius.circular(6)),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: radius,
      child: CustomPaint(
        painter: PaperPainter(seed: seed),
        child: child,
      ),
    );
  }
}

/// "VISAS / VISADOS" style bilingual ruled header.
class PageHeader extends StatelessWidget {
  final String left;
  final String right;
  const PageHeader({super.key, this.left = 'VISAS', this.right = 'VISADOS'});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(left, style: PaperType.label(size: 13, spacing: 4, weight: FontWeight.w800)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text('/', style: PaperType.label(size: 13, color: AppColors.inkRed)),
            ),
            Text(right,
                style: PaperType.label(
                    size: 13, spacing: 4, weight: FontWeight.w500,
                    color: AppColors.ink.withValues(alpha: 0.7))),
          ],
        ),
        const SizedBox(height: 6),
        Container(height: 1.5, color: AppColors.ink.withValues(alpha: 0.55)),
        const SizedBox(height: 2),
        Container(height: 0.6, color: AppColors.ink.withValues(alpha: 0.4)),
      ],
    );
  }
}

/// Dashed rounded-rect outline.
class DashedRRectPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double dash;
  final double gap;
  final double strokeWidth;
  const DashedRRectPainter({
    this.color = AppColors.ink,
    this.radius = 14,
    this.dash = 9,
    this.gap = 6,
    this.strokeWidth = 1.6,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, Radius.circular(radius)));
    paintDashed(canvas, path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = color, dash, gap);
  }

  @override
  bool shouldRepaint(DashedRRectPainter old) =>
      old.color != color || old.radius != radius;
}

void paintDashed(Canvas canvas, Path path, Paint paint, double dash, double gap) {
  for (final m in path.computeMetrics()) {
    var d = 0.0;
    while (d < m.length) {
      canvas.drawPath(m.extractPath(d, min(d + dash, m.length)), paint);
      d += dash + gap;
    }
  }
}

/// Small helper: ui import keeps ImageFilter reachable for consumers.
ui.ImageFilter softBlur(double s) => ui.ImageFilter.blur(sigmaX: s, sigmaY: s);
