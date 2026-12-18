import 'dart:math' as math;
import 'package:flutter/material.dart';

// Procedural painters for the walnut desk and night flight table themes.
// Every painter is deterministic (seeded) and has shouldRepaint == false, so
// wrapped in a RepaintBoundary it is rasterised once and then only composited.

Paint _blurPaint(Color c, double sigma) => Paint()
  ..color = c
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);

double _gauss(double x, double s) => math.exp(-(x * x) / (2 * s * s));

// ---------------------------------------------------------------- WALNUT

class WalnutPainter extends CustomPainter {
  const WalnutPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    final rnd = math.Random(41);

    canvas.drawRect(rect, Paint()..color = const Color(0xFF3F2415));

    // Planks, each with its own tone, fibres and (sometimes) a knot.
    final plankCount = math.max(2, (w / 140).round());
    final plankW = w / plankCount;
    final knots = <_Knot>[];
    for (var p = 0; p < plankCount; p++) {
      if (rnd.nextDouble() < 0.75) {
        knots.add(_Knot(
          p * plankW + plankW * (0.25 + rnd.nextDouble() * 0.5),
          h * (0.12 + rnd.nextDouble() * 0.76),
          plankW * (0.10 + rnd.nextDouble() * 0.07),
        ));
      }
    }
    for (var p = 0; p < plankCount; p++) {
      final x0 = p * plankW, x1 = x0 + plankW;
      final tone = (rnd.nextDouble() - 0.5) * 0.9;
      final base = Color.lerp(
          const Color(0xFF4A2B18), const Color(0xFF5E3A22), 0.5 + tone * 0.5)!;
      canvas.drawRect(
        Rect.fromLTRB(x0, 0, x1, h),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color.lerp(base, Colors.black, 0.18)!,
              base,
              Color.lerp(base, Colors.black, 0.10)!,
            ],
          ).createShader(Rect.fromLTRB(x0, 0, x1, h)),
      );

      canvas.save();
      canvas.clipRect(Rect.fromLTRB(x0, 0, x1, h));
      final fibres = (plankW / 1.7).round();
      for (var f = 0; f < fibres; f++) {
        final fx = x0 + rnd.nextDouble() * plankW;
        final freq = 0.0035 + rnd.nextDouble() * 0.006;
        final phase = rnd.nextDouble() * 6.28;
        final amp = 0.8 + rnd.nextDouble() * 3.2;
        final dark = rnd.nextDouble() < 0.62;
        final path = Path();
        for (var y = -8.0; y <= h + 8; y += 14) {
          var x = fx + math.sin(y * freq + phase) * amp;
          for (final k in knots) {
            final d = x - k.x;
            x += d / (d.abs() + k.r * 0.28) *
                k.r * 1.25 *
                _gauss(y - k.y, k.r * 1.9) *
                _gauss(d, k.r * 2.1);
          }
          y == -8.0 ? path.moveTo(x, y) : path.lineTo(x, y);
        }
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.5 + rnd.nextDouble() * 1.4
            ..color = (dark ? const Color(0xFF1A0C05) : const Color(0xFFA8744A))
                .withValues(
                    alpha: dark
                        ? 0.05 + rnd.nextDouble() * 0.20
                        : 0.03 + rnd.nextDouble() * 0.09),
        );
      }
      // Long soft cathedral streaks.
      for (var s = 0; s < 3; s++) {
        final sx = x0 + plankW * (0.15 + rnd.nextDouble() * 0.7);
        canvas.drawLine(
            Offset(sx, 0),
            Offset(sx + (rnd.nextDouble() - 0.5) * 30, h),
            _blurPaint(
                (rnd.nextBool() ? const Color(0xFF8A5A36) : Colors.black)
                    .withValues(alpha: 0.07),
                6)
              ..strokeWidth = 8 + rnd.nextDouble() * 14);
      }
      canvas.restore();

      // Plank seam.
      if (p > 0) {
        canvas.drawLine(Offset(x0, 0), Offset(x0, h),
            Paint()..color = const Color(0xFF0E0603).withValues(alpha: 0.7)..strokeWidth = 1.6);
        canvas.drawLine(Offset(x0 + 1.6, 0), Offset(x0 + 1.6, h),
            Paint()..color = const Color(0xFFC8905A).withValues(alpha: 0.10)..strokeWidth = 0.8);
      }
    }

    for (final k in knots) {
      _drawKnot(canvas, k);
    }

    // Satin sheen from the window corner.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFFFD9A8).withValues(alpha: 0.18),
            const Color(0xFFFFD9A8).withValues(alpha: 0.04),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.18),
          ],
          stops: const [0, 0.3, 0.6, 1],
        ).createShader(rect),
    );

    _props(canvas, size);

    // Vignette
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.15, -0.2),
          radius: 1.05,
          colors: [
            Colors.transparent,
            const Color(0xFF120804).withValues(alpha: 0.35),
            const Color(0xFF080402).withValues(alpha: 0.78),
          ],
          stops: const [0.45, 0.8, 1],
        ).createShader(rect),
    );
  }

  void _drawKnot(Canvas c, _Knot k) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFF1A0C05).withValues(alpha: 0.28);
    for (var i = 5; i >= 1; i--) {
      final rr = k.r * (0.45 + i * 0.28);
      ring.strokeWidth = 0.8 + i * 0.12;
      c.drawOval(
          Rect.fromCenter(center: Offset(k.x, k.y), width: rr * 1.5, height: rr * 2.5),
          ring);
    }
    c.drawOval(
        Rect.fromCenter(center: Offset(k.x, k.y), width: k.r * 0.95, height: k.r * 1.5),
        _blurPaint(const Color(0xFF140903).withValues(alpha: 0.85), k.r * 0.12));
    c.drawOval(
        Rect.fromCenter(
            center: Offset(k.x - k.r * 0.12, k.y - k.r * 0.2),
            width: k.r * 0.3,
            height: k.r * 0.5),
        _blurPaint(const Color(0xFFB07A4C).withValues(alpha: 0.25), 2));
  }

  // ---- props at the edges --------------------------------------------

  void _shadowPath(Canvas c, Path p, double s, {double alpha = 0.5}) {
    c.drawPath(p.shift(Offset(s * 0.012, s * 0.02)),
        _blurPaint(Colors.black.withValues(alpha: alpha), s * 0.012));
  }

  void _props(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final s = math.min(w, h * 0.6);

    // Coffee ring, bottom right.
    canvas.save();
    canvas.translate(w * 0.80, h * 0.935);
    final ringR = s * 0.115;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.010
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(colors: [
        const Color(0xFF1A0B04).withValues(alpha: 0.5),
        const Color(0xFF1A0B04).withValues(alpha: 0.12),
        const Color(0xFF1A0B04).withValues(alpha: 0.42),
        const Color(0xFF1A0B04).withValues(alpha: 0.06),
        const Color(0xFF1A0B04).withValues(alpha: 0.5),
      ]).createShader(Rect.fromCircle(center: Offset.zero, radius: ringR));
    canvas.drawArc(Rect.fromCircle(center: Offset.zero, radius: ringR),
        0.3, 5.7, false, ring);
    canvas.drawCircle(
        Offset.zero,
        ringR * 0.97,
        _blurPaint(const Color(0xFF1A0B04).withValues(alpha: 0.10), 2));
    canvas.restore();

    // Ink pad, top right.
    canvas.save();
    canvas.translate(w * 0.93, h * 0.045);
    canvas.rotate(0.22);
    final pad = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: s * 0.36, height: s * 0.24),
        Radius.circular(s * 0.03));
    _shadowPath(canvas, Path()..addRRect(pad), s, alpha: 0.6);
    canvas.drawRRect(
        pad,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF34343A), Color(0xFF16161A)],
          ).createShader(pad.outerRect));
    canvas.drawRRect(
        pad.deflate(s * 0.012),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.12));
    final inkWell = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: s * 0.27, height: s * 0.15),
        Radius.circular(s * 0.02));
    canvas.drawRRect(
        inkWell,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFF3A3F8F), Color(0xFF1B1F52)],
          ).createShader(inkWell.outerRect));
    canvas.drawRRect(
        inkWell.deflate(s * 0.02),
        Paint()..color = Colors.white.withValues(alpha: 0.07));
    canvas.restore();

    // Brass compass, bottom left.
    final cc = Offset(w * 0.03, h * 0.955);
    final cr = s * 0.26;
    canvas.drawCircle(cc + Offset(cr * 0.06, cr * 0.1), cr,
        _blurPaint(Colors.black.withValues(alpha: 0.6), cr * 0.08));
    canvas.drawCircle(
        cc,
        cr,
        Paint()
          ..shader = const SweepGradient(colors: [
            Color(0xFFE9C77A),
            Color(0xFF8B6420),
            Color(0xFFF2D791),
            Color(0xFF7A5518),
            Color(0xFFE9C77A),
          ]).createShader(Rect.fromCircle(center: cc, radius: cr)));
    canvas.drawCircle(cc, cr * 0.86, Paint()..color = const Color(0xFFF1E7CE));
    canvas.drawCircle(
        cc,
        cr * 0.86,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = cr * 0.03
          ..color = const Color(0xFF5A3F12));
    final tick = Paint()
      ..strokeWidth = 1
      ..color = const Color(0xFF3A2A12).withValues(alpha: 0.85);
    for (var i = 0; i < 36; i++) {
      final a = i * math.pi / 18;
      final len = i % 9 == 0 ? 0.16 : (i % 3 == 0 ? 0.1 : 0.06);
      canvas.drawLine(
          cc + Offset(math.cos(a), math.sin(a)) * cr * 0.84,
          cc + Offset(math.cos(a), math.sin(a)) * cr * (0.84 - len),
          tick);
    }
    canvas.save();
    canvas.translate(cc.dx, cc.dy);
    canvas.rotate(-0.55);
    final needleN = Path()
      ..moveTo(0, -cr * 0.62)
      ..lineTo(cr * 0.07, 0)
      ..lineTo(-cr * 0.07, 0)
      ..close();
    final needleS = Path()
      ..moveTo(0, cr * 0.62)
      ..lineTo(cr * 0.07, 0)
      ..lineTo(-cr * 0.07, 0)
      ..close();
    canvas.drawPath(needleN, Paint()..color = const Color(0xFFB02A2A));
    canvas.drawPath(needleS, Paint()..color = const Color(0xFF2A2A30));
    canvas.drawCircle(Offset.zero, cr * 0.06, Paint()..color = const Color(0xFFD9B060));
    canvas.restore();
    // Glass glint
    canvas.drawArc(Rect.fromCircle(center: cc, radius: cr * 0.74), 3.4, 1.0, false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = cr * 0.05
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.35));

    // Pencil along the right edge.
    canvas.save();
    canvas.translate(w * 0.965, h * 0.74);
    canvas.rotate(1.42);
    final pl = s * 0.62, pw = s * 0.032;
    final body = Rect.fromLTWH(-pl / 2, -pw / 2, pl * 0.78, pw);
    _shadowPath(canvas, Path()..addRect(body.inflate(1)), s, alpha: 0.5);
    canvas.drawRect(
        body,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF2C94C), Color(0xFFE0A21F), Color(0xFFB57A10)],
          ).createShader(body));
    final tipX = body.right;
    final wood = Path()
      ..moveTo(tipX, -pw / 2)
      ..lineTo(tipX + pl * 0.14, 0)
      ..lineTo(tipX, pw / 2)
      ..close();
    canvas.drawPath(wood, Paint()..color = const Color(0xFFE8C8A0));
    canvas.drawPath(
        Path()
          ..moveTo(tipX + pl * 0.09, -pw * 0.17)
          ..lineTo(tipX + pl * 0.14, 0)
          ..lineTo(tipX + pl * 0.09, pw * 0.17)
          ..close(),
        Paint()..color = const Color(0xFF2A2A2E));
    canvas.drawRect(Rect.fromLTWH(body.left, -pw / 2, pl * 0.07, pw),
        Paint()..color = const Color(0xFFC9CDD3));
    canvas.drawRect(Rect.fromLTWH(body.left + pl * 0.07, -pw / 2, pl * 0.05, pw),
        Paint()..color = const Color(0xFFC0494A));
    canvas.restore();

    // Paper clips, top left.
    _clip(canvas, Offset(w * 0.07, h * 0.035), s * 0.075, 0.5);
    _clip(canvas, Offset(w * 0.2, h * 0.012), s * 0.065, -0.3);
  }

  void _clip(Canvas canvas, Offset at, double len, double angle) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(angle);
    final wd = len * 0.42;
    final r = wd / 2;
    final path = Path()
      ..moveTo(-wd * 0.3, len * 0.55)
      ..lineTo(-wd * 0.3, -len * 0.25)
      ..arcToPoint(Offset(wd * 0.5, -len * 0.25),
          radius: Radius.circular(wd * 0.4), clockwise: true)
      ..lineTo(wd * 0.5, len * 0.4)
      ..arcToPoint(Offset(-r, len * 0.4),
          radius: Radius.circular(r * 1.0), clockwise: true)
      ..lineTo(-r, -len * 0.45)
      ..arcToPoint(Offset(r * 1.1, -len * 0.45),
          radius: Radius.circular(r * 1.1), clockwise: true)
      ..lineTo(r * 1.1, len * 0.25);
    canvas.drawPath(
        path.shift(Offset(len * 0.05, len * 0.08)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = len * 0.07
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, len * 0.05)
          ..color = Colors.black.withValues(alpha: 0.55));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = len * 0.07
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFFC9CED6));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _Knot {
  final double x, y, r;
  const _Knot(this.x, this.y, this.r);
}

/// Venetian-blind window light for the walnut desk. Painted once on an
/// oversized layer; the caller drifts it with a Transform.
class BlindLightPainter extends CustomPainter {
  const BlindLightPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final diag = size.longestSide;
    // Light direction (down-right) and its perpendicular.
    const d = Offset(0.62, 0.785);
    const n = Offset(0.785, -0.62);
    final bandW = diag * 0.075, pitch = diag * 0.135;
    final origin = Offset(size.width * 0.2, size.height * 0.1);
    final fade = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFFFFE2B0).withValues(alpha: 0.22),
          const Color(0xFFFFE2B0).withValues(alpha: 0.09),
          const Color(0xFFFFE2B0).withValues(alpha: 0.0),
        ],
        stops: const [0, 0.5, 0.95],
      ).createShader(Offset.zero & size)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, diag * 0.004);
    final len = diag * 1.4;
    for (var i = -8; i <= 8; i++) {
      final c = origin + n * (i * pitch);
      final a = c - d * (len * 0.3);
      final b = c + d * len;
      final hw = n * (bandW / 2);
      canvas.drawPath(
          Path()
            ..moveTo(a.dx - hw.dx, a.dy - hw.dy)
            ..lineTo(a.dx + hw.dx, a.dy + hw.dy)
            ..lineTo(b.dx + hw.dx, b.dy + hw.dy)
            ..lineTo(b.dx - hw.dx, b.dy - hw.dy)
            ..close(),
          fade);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ----------------------------------------------------------------- NIGHT

class NightPainter extends CustomPainter {
  const NightPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    final rnd = math.Random(11);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A0F2E), Color(0xFF131C4D), Color(0xFF080B22)],
          stops: [0, 0.5, 1],
        ).createShader(rect),
    );
    // Soft lift behind the book so a navy cover keeps its edge.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.05),
          radius: 0.6,
          colors: [
            const Color(0xFF2A3A90).withValues(alpha: 0.16),
            Colors.transparent,
          ],
        ).createShader(rect),
    );

    // Fine starfield.
    final n = (w * h / 650).round();
    final star = Paint();
    for (var i = 0; i < n; i++) {
      final x = rnd.nextDouble() * w, y = rnd.nextDouble() * h;
      final big = rnd.nextDouble() < 0.06;
      final r = big ? 0.9 + rnd.nextDouble() * 0.7 : 0.3 + rnd.nextDouble() * 0.5;
      final tint = rnd.nextDouble();
      star.color = (tint < 0.2
              ? const Color(0xFFBFD0FF)
              : (tint > 0.85 ? const Color(0xFFFFE9C4) : Colors.white))
          .withValues(alpha: big ? 0.9 : 0.25 + rnd.nextDouble() * 0.55);
      canvas.drawCircle(Offset(x, y), r, star);
      if (big) {
        canvas.drawCircle(Offset(x, y), r * 3,
            _blurPaint(const Color(0xFFBFD0FF).withValues(alpha: 0.25), r * 2));
      }
    }

    // Faint constellation lines.
    final groups = <List<Offset>>[
      [Offset(.62, .06), Offset(.70, .09), Offset(.76, .08), Offset(.82, .12), Offset(.80, .17), Offset(.72, .16), Offset(.70, .09)],
      [Offset(.10, .40), Offset(.17, .44), Offset(.14, .50), Offset(.21, .55), Offset(.12, .60)],
      [Offset(.52, .90), Offset(.58, .94), Offset(.64, .90), Offset(.70, .95), Offset(.76, .91)],
    ];
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = const Color(0xFFA9BBFF).withValues(alpha: 0.16);
    for (final g in groups) {
      final pts = [for (final p in g) Offset(p.dx * w, p.dy * h)];
      canvas.drawPath(Path()..addPolygon(pts, false), line);
      for (final p in pts.toSet()) {
        canvas.drawCircle(p, 1.5, Paint()..color = Colors.white.withValues(alpha: 0.9));
        canvas.drawCircle(p, 5,
            _blurPaint(const Color(0xFFBFD0FF).withValues(alpha: 0.35), 3));
      }
    }

    _boardingPass(canvas, size);

    // Cabin-window vignette and rim.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.05),
          radius: 1.08,
          colors: [
            Colors.transparent,
            const Color(0xFF02030C).withValues(alpha: 0.35),
            const Color(0xFF010208).withValues(alpha: 0.85),
          ],
          stops: const [0.5, 0.82, 1],
        ).createShader(rect),
    );
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(5), Radius.circular(w * 0.12)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xFFBFD0FF).withValues(alpha: 0.07));
  }

  void _boardingPass(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final s = math.min(w, h * 0.6);
    canvas.save();
    canvas.translate(w * 0.9, h * 0.985);
    canvas.rotate(-0.2);
    final pw = s * 0.5, ph = s * 0.2;
    final rect = Rect.fromCenter(center: Offset.zero, width: pw, height: ph);
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(s * 0.015)));
    // Perforation notches along the stub divider.
    final stubX = rect.left + pw * 0.72;
    final notch = Path()
      ..addOval(Rect.fromCircle(center: Offset(stubX, rect.top), radius: s * 0.015))
      ..addOval(Rect.fromCircle(center: Offset(stubX, rect.bottom), radius: s * 0.015));
    final shape = Path.combine(PathOperation.difference, path, notch);
    canvas.drawPath(shape.shift(Offset(s * 0.01, s * 0.02)),
        _blurPaint(Colors.black.withValues(alpha: 0.6), s * 0.015));
    canvas.drawPath(shape, Paint()..color = const Color(0xFFE9E2CF));
    canvas.drawRect(
        Rect.fromLTRB(rect.left, rect.top, rect.left + pw * 0.72, rect.top + ph * 0.24),
        Paint()..color = const Color(0xFF1E2447));
    final dash = Paint()
      ..strokeWidth = 1
      ..color = const Color(0xFF1E2447).withValues(alpha: 0.4);
    for (var y = rect.top + s * 0.03; y < rect.bottom - s * 0.02; y += s * 0.02) {
      canvas.drawLine(Offset(stubX, y), Offset(stubX, y + s * 0.01), dash);
    }
    void txt(String t, Offset o, double fs, Color c, {bool bold = false}) {
      final tp = TextPainter(
          text: TextSpan(
              text: t,
              style: TextStyle(
                  color: c,
                  fontSize: fs,
                  letterSpacing: fs * 0.12,
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, o);
    }

    final dark = const Color(0xFF1E2447);
    txt('BOARDING PASS', Offset(rect.left + s * 0.025, rect.top + ph * 0.05), s * 0.028,
        const Color(0xFFE9E2CF), bold: true);
    txt('FROM', Offset(rect.left + s * 0.025, rect.top + ph * 0.36), s * 0.02,
        dark.withValues(alpha: 0.6));
    txt('HOME  >  ANYWHERE', Offset(rect.left + s * 0.025, rect.top + ph * 0.5), s * 0.034,
        dark, bold: true);
    txt('GATE 14   SEAT 7A', Offset(rect.left + s * 0.025, rect.top + ph * 0.78), s * 0.024,
        dark.withValues(alpha: 0.8));
    final bar = Paint()..color = dark.withValues(alpha: 0.85);
    final br = math.Random(5);
    var bx = stubX + s * 0.03;
    while (bx < rect.right - s * 0.03) {
      final bw = 0.6 + br.nextDouble() * 1.8;
      canvas.drawRect(
          Rect.fromLTWH(bx, rect.top + ph * 0.2, bw, ph * 0.6), bar);
      bx += bw + 0.8 + br.nextDouble() * 1.6;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Big soft aurora ribbons. Painted once, drifted by the caller.
class AuroraPainter extends CustomPainter {
  const AuroraPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    void blob(Offset c, double rx, double ry, double rot, Color col) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(rot);
      canvas.scale(1, ry / rx);
      canvas.drawCircle(
          Offset.zero,
          rx,
          Paint()
            ..shader = RadialGradient(
              colors: [col, col.withValues(alpha: 0)],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: rx)));
      canvas.restore();
    }

    final w = size.width, h = size.height;
    blob(Offset(w * 0.30, h * 0.08), w * 0.75, w * 0.2, -0.25,
        const Color(0xFF2CE0B5).withValues(alpha: 0.17));
    blob(Offset(w * 0.85, h * 0.2), w * 0.6, w * 0.18, 0.5,
        const Color(0xFF7B5CFF).withValues(alpha: 0.22));
    blob(Offset(w * 0.40, h * 0.95), w * 0.8, w * 0.2, 0.2,
        const Color(0xFF3A7BFF).withValues(alpha: 0.16));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// A scatter of brighter stars used for the twinkle layers.
class TwinklePainter extends CustomPainter {
  final int seed;
  const TwinklePainter(this.seed);

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    final n = (size.width * size.height / 7000).round();
    for (var i = 0; i < n; i++) {
      final p = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      final r = 0.7 + rnd.nextDouble() * 0.9;
      canvas.drawCircle(p, r, Paint()..color = Colors.white.withValues(alpha: 0.95));
      canvas.drawCircle(p, r * 3.2,
          _blurPaint(const Color(0xFFBFD0FF).withValues(alpha: 0.4), r * 1.6));
    }
  }

  @override
  bool shouldRepaint(covariant TwinklePainter old) => old.seed != seed;
}

/// Soft cloud shadows sliding past the window.
class CloudShadowPainter extends CustomPainter {
  const CloudShadowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rnd = math.Random(3);
    final w = size.width, h = size.height;
    for (var i = 0; i < 7; i++) {
      final c = Offset(rnd.nextDouble() * w, rnd.nextDouble() * h);
      final rx = w * (0.25 + rnd.nextDouble() * 0.3);
      final ry = rx * (0.35 + rnd.nextDouble() * 0.25);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(1, ry / rx);
      canvas.drawCircle(
          Offset.zero,
          rx,
          Paint()
            ..shader = RadialGradient(colors: [
              const Color(0xFF02030C).withValues(alpha: 0.2),
              Colors.transparent,
            ]).createShader(Rect.fromCircle(center: Offset.zero, radius: rx)));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
