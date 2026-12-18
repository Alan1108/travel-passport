import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/tokens.dart';

/// Green self-healing cutting mat: grid, numbered rulers, grain and
/// dappled leaf shadows. Reusable behind any screen.
class MatBackground extends StatelessWidget {
  final Widget? child;
  final bool leafShadows;
  const MatBackground({super.key, this.child, this.leafShadows = true});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const RepaintBoundary(
          child: CustomPaint(painter: _MatPainter(), isComplex: true),
        ),
        ?child,
        if (leafShadows) const IgnorePointer(child: LeafShadowOverlay()),
      ],
    );
  }
}

/// Soft dark leaf shadows, like sunlight through foliage. Place on top of
/// content with IgnorePointer.
class LeafShadowOverlay extends StatelessWidget {
  final double opacity;
  const LeafShadowOverlay({super.key, this.opacity = 1});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _LeafPainter(opacity),
        isComplex: true,
        size: Size.infinite,
      ),
    );
  }
}

const double _cell = 26;
const double _ruler = 20;

class _MatPainter extends CustomPainter {
  const _MatPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.2, -0.3),
          radius: 1.2,
          colors: [AppColors.mat, Color(0xFF2E8A5D), AppColors.matDeep],
          stops: [0, 0.55, 1],
        ).createShader(rect),
    );

    // Grain
    final rnd = math.Random(7);
    final grain = Paint();
    final n = (size.width * size.height / 38).round();
    for (var i = 0; i < n; i++) {
      grain.color = (i.isEven ? Colors.white : Colors.black)
          .withValues(alpha: 0.025 + rnd.nextDouble() * 0.03);
      canvas.drawRect(
          Rect.fromLTWH(rnd.nextDouble() * size.width,
              rnd.nextDouble() * size.height, 1.2, 1.2),
          grain);
    }

    // Grid
    final minor = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 0.8;
    final major = Paint()
      ..color = Colors.white.withValues(alpha: 0.34)
      ..strokeWidth = 1.2;
    var i = 0;
    for (var x = _ruler; x < size.width; x += _cell, i++) {
      canvas.drawLine(Offset(x, _ruler), Offset(x, size.height),
          i % 5 == 0 ? major : minor);
    }
    i = 0;
    for (var y = _ruler; y < size.height; y += _cell, i++) {
      canvas.drawLine(Offset(_ruler, y), Offset(size.width, y),
          i % 5 == 0 ? major : minor);
    }

    // Rulers
    final band = Paint()..color = AppColors.matDeep.withValues(alpha: 0.55);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, _ruler), band);
    canvas.drawRect(Rect.fromLTWH(0, 0, _ruler, size.height), band);
    final tick = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 1;
    final style = TextStyle(
      color: Colors.white.withValues(alpha: 0.8),
      fontSize: 8,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    i = 0;
    for (var x = _ruler; x < size.width; x += _cell, i++) {
      final long = i % 5 == 0;
      canvas.drawLine(Offset(x, _ruler), Offset(x, _ruler - (long ? 9 : 5)), tick);
      if (long) _text(canvas, '${i * 2}', Offset(x + 2, 2), style);
    }
    i = 0;
    for (var y = _ruler; y < size.height; y += _cell, i++) {
      final long = i % 5 == 0;
      canvas.drawLine(Offset(_ruler, y), Offset(_ruler - (long ? 9 : 5), y), tick);
      if (long && i > 0) {
        canvas.save();
        canvas.translate(2, y + 2);
        canvas.rotate(0);
        _text(canvas, '${i * 2}', Offset.zero, style);
        canvas.restore();
      }
    }
  }

  void _text(Canvas c, String s, Offset o, TextStyle st) {
    final tp = TextPainter(
        text: TextSpan(text: s, style: st), textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(c, o);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _LeafPainter extends CustomPainter {
  final double opacity;
  const _LeafPainter(this.opacity);

  void _leaf(Canvas c, Offset at, double angle, double len, Paint p) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(angle);
    final w = len * 0.34;
    final path = Path()
      ..moveTo(0, 0)
      ..cubicTo(w * 1.3, -len * 0.25, w, -len * 0.8, 0, -len)
      ..cubicTo(-w, -len * 0.8, -w * 1.3, -len * 0.25, 0, 0)
      ..close();
    c.drawPath(path, p);
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rnd = math.Random(23);
    final s = math.min(size.width, size.height);
    final p = Paint()
      ..color = const Color(0xFF0B2A1C).withValues(alpha: 0.30 * opacity)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.022);
    final stem = Paint()
      ..color = const Color(0xFF0B2A1C).withValues(alpha: 0.26 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.012
      ..strokeCap = StrokeCap.round
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.018);

    // Branches enter from the top-right and bottom-left corners.
    final origins = <(Offset, double)>[
      (Offset(size.width * 1.05, -size.height * 0.02), 2.3),
      (Offset(size.width * 0.72, -size.height * 0.05), 2.7),
      (Offset(-size.width * 0.05, size.height * 1.02), -0.8),
      (Offset(size.width * 0.25, size.height * 1.06), -0.3),
    ];
    for (final (o, dir) in origins) {
      var pos = o;
      var a = dir;
      final steps = 7;
      final stepLen = s * 0.17;
      for (var i = 0; i < steps; i++) {
        final np = pos + Offset(math.cos(a), math.sin(a)) * stepLen;
        canvas.drawLine(pos, np, stem);
        final leafLen = s * (0.14 + rnd.nextDouble() * 0.08);
        for (final side in [-1, 1]) {
          if (rnd.nextDouble() < 0.78) {
            // leaf geometry points along -y, so rotate by heading + 90deg
            _leaf(canvas, np,
                a + math.pi / 2 + side * (0.7 + rnd.nextDouble() * 0.7),
                leafLen, p);
          }
        }
        pos = np;
        a += (rnd.nextDouble() - 0.5) * 0.35;
      }
      _leaf(canvas, pos, a + math.pi / 2, s * 0.18, p);
    }
  }

  @override
  bool shouldRepaint(covariant _LeafPainter old) => old.opacity != opacity;
}
