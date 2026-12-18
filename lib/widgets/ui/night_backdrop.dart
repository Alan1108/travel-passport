import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Night-flight backdrop: navy radial glow, blueprint grid with frame lines,
/// sparse stars with a subtle twinkle. One cached static painter (grid, glow,
/// stars) + one tiny twinkle layer (single opacity animation, no re-raster).
/// Put behind every screen:
///
///   Scaffold(body: NightBackdrop(child: SafeArea(child: ...)))
///   NightBackdrop(animate: false, child: ...)  // static (screenshots/tests)
class NightBackdrop extends StatefulWidget {
  final Widget? child;
  final bool animate;
  const NightBackdrop({super.key, this.child, this.animate = true});

  @override
  State<NightBackdrop> createState() => _NightBackdropState();
}

class _NightBackdropState extends State<NightBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 5));

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(NightBackdrop old) {
    super.didUpdateWidget(old);
    if (widget.animate && !_c.isAnimating) _c.repeat(reverse: true);
    if (!widget.animate && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      const RepaintBoundary(
          child: CustomPaint(painter: NightPainterV2(), isComplex: true)),
      IgnorePointer(
        child: RepaintBoundary(
          child: FadeTransition(
            opacity: Tween(begin: 0.2, end: 1.0)
                .chain(CurveTween(curve: Curves.easeInOut))
                .animate(_c),
            child: const CustomPaint(painter: NightTwinklePainter()),
          ),
        ),
      ),
      ?widget.child,
    ]);
  }
}

/// Static layer: glow gradient, grid, frame lines, stars.
class NightPainterV2 extends CustomPainter {
  const NightPainterV2();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final w = size.width, h = size.height;
    // Mock: radial-gradient(120% 80% at 50% 35%, #2A3A8C, #121a4d 45%, #070A1C)
    final cx = w * 0.5, cy = h * 0.35, rx = w * 1.2, ry = h * 0.8;
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(rx, ry);
    canvas.drawRect(
      Rect.fromLTRB(-cx / rx, -cy / ry, (w - cx) / rx, (h - cy) / ry),
      Paint()
        ..shader = const RadialGradient(
          radius: 1.0,
          colors: [AppColors.nightGlow, AppColors.nightMid, AppColors.nightDeep],
          stops: [0, 0.45, 1],
        ).createShader(const Rect.fromLTRB(-1, -1, 1, 1)),
    );
    canvas.restore();

    // Blueprint grid: minor 24px, major every 4th.
    const step = 24.0;
    final minor = Paint()
      ..color = const Color(0x0AFFFFFF)
      ..strokeWidth = 0.5;
    final major = Paint()
      ..color = const Color(0x14A9BBFF)
      ..strokeWidth = 0.7;
    var i = 0;
    for (double x = step / 2; x < w; x += step, i++) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), i % 4 == 0 ? major : minor);
    }
    i = 0;
    for (double y = step / 2; y < h; y += step, i++) {
      canvas.drawLine(Offset(0, y), Offset(w, y), i % 4 == 0 ? major : minor);
    }

    // Frame lines with corner ticks.
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x22A9BBFF);
    final fr = Rect.fromLTWH(10, 10, w - 20, h - 20);
    canvas.drawRect(fr, frame);
    final tick = Paint()
      ..strokeWidth = 1.4
      ..color = const Color(0x40BFD0FF);
    for (final c in [fr.topLeft, fr.topRight, fr.bottomLeft, fr.bottomRight]) {
      final sx = c.dx < w / 2 ? 1.0 : -1.0, sy = c.dy < h / 2 ? 1.0 : -1.0;
      canvas.drawLine(c, c + Offset(14 * sx, 0), tick);
      canvas.drawLine(c, c + Offset(0, 14 * sy), tick);
    }

    // Sparse stars (steady).
    final rnd = math.Random(23);
    final n = (w * h / 9000).round().clamp(18, 70);
    final star = Paint();
    for (var k = 0; k < n; k++) {
      final big = rnd.nextDouble() < 0.12;
      star.color = Colors.white
          .withValues(alpha: big ? 0.8 : 0.25 + rnd.nextDouble() * 0.4);
      canvas.drawCircle(Offset(rnd.nextDouble() * w, rnd.nextDouble() * h),
          big ? 1.1 : 0.5 + rnd.nextDouble() * 0.5, star);
    }
  }

  @override
  bool shouldRepaint(NightPainterV2 o) => false;
}

/// A second small set of stars that fades in/out.
class NightTwinklePainter extends CustomPainter {
  const NightTwinklePainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rnd = math.Random(77);
    final n = (size.width * size.height / 24000).round().clamp(6, 24);
    final p = Paint();
    for (var k = 0; k < n; k++) {
      final o = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      p.color = const Color(0xFFDCE4FF).withValues(alpha: 0.9);
      canvas.drawCircle(o, 0.9 + rnd.nextDouble() * 0.6, p);
      p.color = const Color(0x33BFD0FF);
      canvas.drawCircle(o, 3, p);
    }
  }

  @override
  bool shouldRepaint(NightTwinklePainter o) => false;
}
