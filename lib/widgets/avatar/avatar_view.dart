import 'dart:math';

import 'package:flutter/material.dart';

import '../../models/avatar.dart';

/// Virtual canvas the portrait is drawn on (4:5, head and shoulders).
const double kAvatarW = 100;
const double kAvatarH = 125;

/// Head and shoulders in a passport-photo frame. Pure vector, resolution
/// independent. [size] is the width; height is 1.25 x width.
///
/// [passportPhoto] adds the printed look: halftone, grain, slight
/// desaturation, a thin ink border and a tiny ink stamp in the corner.
/// [focus] zooms to a region of the 100 x 125 portrait (used by the option
/// chips in the builder); it must have a 4:5 aspect.
class AvatarView extends StatelessWidget {
  final AvatarConfig config;
  final double size;
  final bool passportPhoto;
  final Rect? focus;

  const AvatarView({
    super.key,
    required this.config,
    this.size = 120,
    this.passportPhoto = true,
    this.focus,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Avatar portrait',
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size(size, size * kAvatarH / kAvatarW),
          painter: AvatarPainter(config, printed: passportPhoto, focus: focus),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

const _ink = Color(0xFF241B2B);
const _printInk = Color(0xFF1E2447);
const _stampInk = Color(0xFF55307E);

Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

class AvatarPainter extends CustomPainter {
  final AvatarConfig c;
  final bool printed;
  final Rect? focus;

  AvatarPainter(this.c, {this.printed = true, this.focus});

  // Palette resolved once per paint.
  late Color _skin, _skinShade, _hair, _hairShade, _cloth, _clothShade, _bg;
  late Color _lip;

  @override
  void paint(Canvas canvas, Size size) {
    _skin = AvatarOptions.skins[c.skin];
    _skinShade = _mix(_skin, const Color(0xFF6E2F26), 0.30);
    _hair = AvatarOptions.hairColors[c.hairColor];
    _hairShade = _mix(_hair, const Color(0xFF1A0F1E), 0.38);
    _cloth = AvatarOptions.clothingColors[c.clothingColor];
    _clothShade = _mix(_cloth, const Color(0xFF1A1030), 0.30);
    _bg = AvatarOptions.backgrounds[c.background];
    _lip = c.skin >= 5
        ? _mix(_skin, const Color(0xFFD27A78), 0.55)
        : _mix(_skinShade, const Color(0xFFB03C44), 0.55);

    final f = focus ?? const Rect.fromLTWH(0, 0, kAvatarW, kAvatarH);
    final s = size.width / f.width;
    final frame = Offset.zero & size;
    final r = printed ? size.width * 0.018 : size.width * 0.04;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(frame, Radius.circular(r)));

    if (printed) {
      // Slight desaturation, like ink on paper stock.
      const sat = 0.84;
      const lr = 0.2126, lg = 0.7152, lb = 0.0722;
      canvas.saveLayer(
        frame,
        Paint()
          ..colorFilter = const ColorFilter.matrix(<double>[
            (1 - sat) * lr + sat, (1 - sat) * lg, (1 - sat) * lb, 0, 0, //
            (1 - sat) * lr, (1 - sat) * lg + sat, (1 - sat) * lb, 0, 0,
            (1 - sat) * lr, (1 - sat) * lg, (1 - sat) * lb + sat, 0, 0,
            0, 0, 0, 1, 0,
          ]),
      );
    }

    canvas.save();
    canvas.scale(s);
    canvas.translate(-f.left, -f.top);
    _scene(canvas);
    canvas.restore();

    if (printed) {
      canvas.restore(); // desaturation layer
      _printOverlay(canvas, size);
    }
    canvas.restore();
  }

  // ------------------------------------------------------------ the scene

  void _scene(Canvas canvas) {
    _background(canvas);
    _hairBack(canvas);
    _bodyAndNeck(canvas);
    _ears(canvas);
    _head(canvas);
    _nose(canvas);
    _accessoryFace(canvas);
    _facialHair(canvas);
    _mouth(canvas);
    if (c.facialHair == 2 || c.facialHair == 4) _moustache(canvas);
    _brows(canvas);
    _eyes(canvas);
    _hairFront(canvas);
    _headwear(canvas);
    _glasses(canvas);
    _hairOverClothes(canvas);
    if (c.accessory == 4) _scarf(canvas);
  }

  // Shared paint helpers --------------------------------------------------

  Paint _fill(Color col) => Paint()..color = col;
  Paint _stroke(Color col, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = col;

  /// Flat shape with a "misregistered second plate": a darker copy of the
  /// shape peeks out at the lower right, like an off-register screen print.
  void _plated(Canvas canvas, Path p, Color col, Color shade,
      {Offset off = const Offset(1.3, 1.7)}) {
    canvas.drawPath(p.shift(off), _fill(shade));
    canvas.drawPath(p, _fill(col));
  }

  // Background -----------------------------------------------------------

  void _background(Canvas canvas) {
    const rect = Rect.fromLTWH(0, 0, kAvatarW, kAvatarH);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.1, -0.35),
          radius: 0.95,
          colors: [
            _mix(_bg, Colors.white, 0.38),
            _bg,
            _mix(_bg, const Color(0xFF3A3050), 0.16),
          ],
          stops: const [0, 0.6, 1],
        ).createShader(rect),
    );
    // Studio cast shadow of the head on the backdrop.
    canvas.drawOval(const Rect.fromLTWH(48, 34, 52, 66),
        _fill(_mix(_bg, const Color(0xFF3A3050), 0.22).withValues(alpha: 0.35)));
  }

  // Face ------------------------------------------------------------------

  Path _facePath() {
    switch (c.face) {
      case 1: // round
        return Path()
          ..moveTo(50, 30)
          ..cubicTo(68, 30, 77, 43, 77, 58)
          ..cubicTo(77, 75, 66, 87, 50, 87)
          ..cubicTo(34, 87, 23, 75, 23, 58)
          ..cubicTo(23, 43, 32, 30, 50, 30)
          ..close();
      case 2: // square jaw
        return Path()
          ..moveTo(50, 30)
          ..cubicTo(67, 30, 73, 40, 73, 54)
          ..lineTo(72.5, 70)
          ..cubicTo(72, 82, 67, 88.5, 58, 88.5)
          ..lineTo(42, 88.5)
          ..cubicTo(33, 88.5, 28, 82, 27.5, 70)
          ..lineTo(27, 54)
          ..cubicTo(27, 40, 33, 30, 50, 30)
          ..close();
      case 3: // long
        return Path()
          ..moveTo(50, 28)
          ..cubicTo(65, 28, 72, 40, 72, 55)
          ..cubicTo(72, 74, 62, 91, 50, 91)
          ..cubicTo(38, 91, 28, 74, 28, 55)
          ..cubicTo(28, 40, 35, 28, 50, 28)
          ..close();
      default: // oval
        return Path()
          ..moveTo(50, 30)
          ..cubicTo(68, 30, 74, 44, 73, 58)
          ..cubicTo(72, 74, 62, 88, 50, 88)
          ..cubicTo(38, 88, 28, 74, 27, 58)
          ..cubicTo(26, 44, 32, 30, 50, 30)
          ..close();
    }
  }

  void _ears(Canvas canvas) {
    final y = c.face == 3 ? 61.0 : 60.0;
    final xl = c.face == 1 ? 23.0 : 27.0;
    for (final side in [-1.0, 1.0]) {
      final cx = side < 0 ? xl + 0.6 : 100 - xl - 0.6;
      final e = Rect.fromCenter(center: Offset(cx, y), width: 8.2, height: 12.5);
      canvas.drawOval(e, _fill(_skin));
      canvas.drawOval(e.deflate(1.8).translate(side * 0.6, 0),
          _fill(_skinShade.withValues(alpha: 0.55)));
      if (c.accessory == 1) {
        canvas.drawCircle(Offset(cx, y + 7.8), 1.9, _fill(const Color(0xFFD9A441)));
        canvas.drawCircle(Offset(cx, y + 7.8), 1.9,
            _stroke(const Color(0xFF8A5E1E), 0.6));
      }
    }
  }

  void _head(Canvas canvas) {
    final p = _facePath();
    canvas.drawPath(p, _fill(_skinShade));
    canvas.save();
    canvas.clipPath(p);
    // Lit from the top left: the lit plate is nudged off-register.
    canvas.drawPath(p.shift(const Offset(-3.4, -2.4)), _fill(_skin));
    // Blush.
    final blush = _mix(_skin, const Color(0xFFD9506A), 0.5)
        .withValues(alpha: c.skin >= 6 ? 0.22 : 0.34);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(36, 68), width: 10, height: 6.2),
        _fill(blush));
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(64, 68), width: 10, height: 6.2),
        _fill(blush));
    canvas.restore();
    // Thin off-register contour, like a keyline on the second plate.
    canvas.drawPath(p.shift(const Offset(0.5, 0.4)),
        _stroke(_mix(_skinShade, _ink, 0.35).withValues(alpha: 0.55), 0.7));
  }

  // Neck, shoulders and clothes -------------------------------------------

  void _bodyAndNeck(Canvas canvas) {
    final body = Path()
      ..moveTo(4, 126)
      ..lineTo(4, 114)
      ..cubicTo(6, 101, 20, 96, 37, 93)
      ..lineTo(63, 93)
      ..cubicTo(80, 96, 94, 101, 96, 114)
      ..lineTo(96, 126)
      ..close();

    Path neck(double bottom, {bool vee = false}) {
      final p = Path()..moveTo(41, 72)..lineTo(41, bottom - 8);
      if (vee) {
        p.lineTo(50, bottom + 8);
        p.lineTo(59, bottom - 8);
      } else {
        p.cubicTo(41, bottom + 2, 59, bottom + 2, 59, bottom - 8);
      }
      p..lineTo(59, 72)..close();
      return p;
    }

    void drawNeck(Path np, {Color? neckShadow}) {
      canvas.drawPath(np, _fill(_skin));
      canvas.save();
      canvas.clipPath(np);
      // Shadow cast by the chin.
      canvas.drawOval(const Rect.fromLTWH(30, 80, 40, 16),
          _fill(_skinShade.withValues(alpha: 0.85)));
      canvas.restore();
    }

    switch (c.clothing) {
      case 1: // collar shirt
        _plated(canvas, body, _cloth, _clothShade, off: const Offset(0, 0));
        _bodyShade(canvas, body);
        final np = neck(94, vee: true);
        drawNeck(np);
        final collarCol = _mix(_cloth, Colors.white, 0.35);
        final left = Path()
          ..moveTo(39, 86)
          ..lineTo(51, 108)
          ..lineTo(41, 112)
          ..lineTo(29, 97)
          ..close();
        final right = Path()
          ..moveTo(61, 86)
          ..lineTo(49, 108)
          ..lineTo(59, 112)
          ..lineTo(71, 97)
          ..close();
        for (final p in [left, right]) {
          canvas.drawPath(p, _fill(collarCol));
          canvas.drawPath(p, _stroke(_clothShade, 0.9));
        }
        // Placket and buttons.
        canvas.drawLine(const Offset(50, 108), const Offset(50, 126),
            _stroke(_clothShade, 0.9));
        for (final y in [114.0, 121.0]) {
          canvas.drawCircle(Offset(50, y), 1.2, _fill(_mix(collarCol, Colors.white, 0.5)));
          canvas.drawCircle(Offset(50, y), 1.2, _stroke(_clothShade, 0.5));
        }
        break;
      case 2: // hoodie
        _plated(canvas, body, _cloth, _clothShade, off: const Offset(0, 0));
        _bodyShade(canvas, body);
        final hood = Path()
          ..moveTo(28, 100)
          ..cubicTo(26, 84, 36, 78, 50, 78)
          ..cubicTo(64, 78, 74, 84, 72, 100)
          ..cubicTo(66, 110, 34, 110, 28, 100)
          ..close();
        canvas.drawPath(hood, _fill(_clothShade));
        final np = neck(98);
        drawNeck(np);
        // Hood rim.
        canvas.drawPath(
            Path()
              ..moveTo(41, 90)
              ..cubicTo(41, 104, 59, 104, 59, 90),
            _stroke(_mix(_clothShade, Colors.black, 0.2), 1.6));
        // Drawstrings and pocket seam.
        for (final x in [45.0, 55.0]) {
          canvas.drawLine(Offset(x, 101), Offset(x + (x < 50 ? -0.8 : 0.8), 114),
              _stroke(_mix(_cloth, Colors.white, 0.65), 1.1));
          canvas.drawCircle(Offset(x + (x < 50 ? -0.8 : 0.8), 114.5), 1.1,
              _fill(_mix(_cloth, Colors.white, 0.65)));
        }
        canvas.drawPath(
            Path()
              ..moveTo(26, 126)
              ..quadraticBezierTo(30, 116, 38, 114)
              ..moveTo(74, 126)
              ..quadraticBezierTo(70, 116, 62, 114),
            _stroke(_clothShade, 0.9));
        break;
      case 3: // jacket
        _plated(canvas, body, _cloth, _clothShade, off: const Offset(0, 0));
        _bodyShade(canvas, body);
        final np = neck(96, vee: true);
        drawNeck(np);
        // Shirt in the V.
        final shirt = Path()
          ..moveTo(40, 88)
          ..lineTo(50, 126)
          ..lineTo(60, 88)
          ..lineTo(50, 112)
          ..close();
        final vee = Path()
          ..moveTo(40, 86)
          ..lineTo(50, 110)
          ..lineTo(60, 86)
          ..lineTo(60, 126)
          ..lineTo(40, 126)
          ..close();
        canvas.drawPath(vee, _fill(const Color(0xFFF2EBDA)));
        canvas.drawPath(shirt, _fill(const Color(0xFFF2EBDA)));
        // Lapels.
        final ll = Path()
          ..moveTo(38, 86)
          ..lineTo(50, 112)
          ..lineTo(41, 126)
          ..lineTo(26, 126)
          ..lineTo(28, 104)
          ..close();
        final rl = Path()
          ..moveTo(62, 86)
          ..lineTo(50, 112)
          ..lineTo(59, 126)
          ..lineTo(74, 126)
          ..lineTo(72, 104)
          ..close();
        for (final p in [ll, rl]) {
          canvas.drawPath(p, _fill(_mix(_cloth, Colors.white, 0.1)));
          canvas.drawPath(p, _stroke(_clothShade, 1.0));
        }
        // Skin V over the shirt top.
        canvas.drawPath(
            Path()
              ..moveTo(41, 84)
              ..lineTo(50, 102)
              ..lineTo(59, 84)
              ..close(),
            _fill(_skin));
        canvas.drawPath(
            Path()
              ..moveTo(41, 84)
              ..lineTo(50, 102)
              ..lineTo(59, 84)
              ..close(),
            _fill(_skinShade.withValues(alpha: 0.45)));
        break;
      case 4: // turtleneck
        _plated(canvas, body, _cloth, _clothShade, off: const Offset(0, 0));
        _bodyShade(canvas, body);
        final np = neck(80);
        canvas.drawPath(np, _fill(_skin));
        final roll = RRect.fromRectAndRadius(
            const Rect.fromLTWH(38, 78, 24, 18), const Radius.circular(6));
        canvas.drawRRect(roll, _fill(_cloth));
        canvas.drawRRect(roll, _stroke(_clothShade, 0.9));
        for (var y = 82.0; y < 96; y += 3.4) {
          canvas.drawLine(Offset(39.5, y), Offset(60.5, y),
              _stroke(_clothShade.withValues(alpha: 0.55), 0.7));
        }
        break;
      default: // t-shirt
        _plated(canvas, body, _cloth, _clothShade, off: const Offset(0, 0));
        _bodyShade(canvas, body);
        final np = neck(98);
        drawNeck(np);
        canvas.drawPath(
            Path()
              ..moveTo(41, 90)
              ..cubicTo(41, 104, 59, 104, 59, 90),
            _stroke(_clothShade, 2.0));
        // A little chest stripe so the tee has some character.
        canvas.drawLine(const Offset(22, 118), const Offset(78, 118),
            _stroke(_mix(_cloth, Colors.white, 0.45).withValues(alpha: 0.55), 2.2));
        break;
    }
  }

  /// Right-hand side shading on the shoulders (second print plate).
  void _bodyShade(Canvas canvas, Path body) {
    canvas.save();
    canvas.clipPath(body);
    canvas.drawPath(body.shift(const Offset(-5, -3)), _fill(_cloth));
    // Shoulder seam folds.
    canvas.drawPath(
        Path()
          ..moveTo(14, 126)
          ..quadraticBezierTo(18, 110, 30, 102)
          ..moveTo(86, 126)
          ..quadraticBezierTo(82, 110, 70, 102),
        _stroke(_clothShade.withValues(alpha: 0.5), 0.8));
    canvas.restore();
  }

  void _scarf(Canvas canvas) {
    final scarfCol = c.clothingColor == 0 ? const Color(0xFF2E3A9A) : const Color(0xFFD9503C);
    final stripe = _mix(scarfCol, Colors.white, 0.55);
    final ring = Path()
      ..moveTo(36, 92)
      ..cubicTo(40, 102, 60, 102, 64, 92)
      ..lineTo(66, 99)
      ..cubicTo(60, 110, 40, 110, 34, 99)
      ..close();
    canvas.drawPath(ring.shift(const Offset(1, 1.4)), _fill(_mix(scarfCol, Colors.black, 0.35)));
    canvas.drawPath(ring, _fill(scarfCol));
    // Hanging tail.
    final tail = Path()
      ..moveTo(52, 102)
      ..lineTo(66, 104)
      ..lineTo(70, 124)
      ..lineTo(55, 125)
      ..close();
    canvas.drawPath(tail.shift(const Offset(1, 1.4)), _fill(_mix(scarfCol, Colors.black, 0.35)));
    canvas.drawPath(tail, _fill(scarfCol));
    canvas.save();
    canvas.clipPath(tail);
    for (var y = 108.0; y < 126; y += 6) {
      canvas.drawLine(Offset(50, y), Offset(74, y + 1), _stroke(stripe, 1.6));
    }
    canvas.restore();
    canvas.save();
    canvas.clipPath(ring);
    for (var x = 34.0; x < 66; x += 7) {
      canvas.drawLine(Offset(x, 94), Offset(x + 1.5, 112), _stroke(stripe.withValues(alpha: 0.7), 1.2));
    }
    canvas.restore();
  }

  // Nose, eyes, brows, mouth ----------------------------------------------

  void _nose(Canvas canvas) {
    final line = _mix(_skinShade, const Color(0xFF3A1A1A), 0.18);
    switch (c.nose) {
      case 1: // round
        canvas.drawOval(
            Rect.fromCenter(center: const Offset(50, 66), width: 9, height: 6.4),
            _fill(_skinShade.withValues(alpha: 0.55)));
        canvas.drawOval(
            Rect.fromCenter(center: const Offset(49, 65), width: 7.4, height: 5),
            _fill(_skin));
        canvas.drawCircle(const Offset(47.4, 67.4), 0.9, _fill(line));
        canvas.drawCircle(const Offset(52.6, 67.4), 0.9, _fill(line));
        break;
      case 2: // long
        canvas.drawPath(
            Path()
              ..moveTo(48.6, 53)
              ..quadraticBezierTo(47, 62, 46.6, 66.5)
              ..quadraticBezierTo(50, 70.4, 54, 66.5),
            _stroke(line, 1.4));
        canvas.drawPath(
            Path()
              ..moveTo(47, 67.5)
              ..quadraticBezierTo(50, 69.4, 53.2, 67.5)
              ..quadraticBezierTo(50, 66.3, 47, 67.5),
            _fill(_skinShade.withValues(alpha: 0.7)));
        break;
      default: // button
        canvas.drawPath(
            Path()
              ..moveTo(48.4, 59.5)
              ..quadraticBezierTo(46.6, 65, 48, 66.6)
              ..quadraticBezierTo(50, 68, 52.4, 66.4),
            _stroke(line, 1.3));
        canvas.drawOval(
            Rect.fromCenter(center: const Offset(51.2, 62), width: 3.4, height: 7),
            _fill(_skinShade.withValues(alpha: 0.28)));
    }
  }

  void _eyes(Canvas canvas) {
    for (final side in [-1.0, 1.0]) {
      final cx = 50 + side * 11.5;
      const cy = 56.0;
      switch (c.eyes) {
        case 1: // round, white sclera
          final e = Rect.fromCenter(center: Offset(cx, cy), width: 8.6, height: 7.6);
          canvas.drawOval(e, _fill(const Color(0xFFF7F3EA)));
          canvas.drawOval(e, _stroke(_ink.withValues(alpha: 0.7), 0.8));
          canvas.drawCircle(Offset(cx + side * -0.2, cy + 0.2), 2.7, _fill(_irisColor()));
          canvas.drawCircle(Offset(cx, cy + 0.2), 1.4, _fill(_ink));
          canvas.drawCircle(Offset(cx - 0.9, cy - 0.9), 0.75, _fill(Colors.white));
          canvas.drawArc(e, pi * 1.08, pi * 0.84, false, _stroke(_ink, 1.5));
          break;
        case 2: // almond
          final lid = Path()
            ..moveTo(cx - 5.4, cy + 0.6)
            ..quadraticBezierTo(cx, cy - 5.4, cx + 5.4, cy + 0.2)
            ..quadraticBezierTo(cx, cy + 3.6, cx - 5.4, cy + 0.6)
            ..close();
          canvas.drawPath(lid, _fill(const Color(0xFFF7F3EA)));
          canvas.save();
          canvas.clipPath(lid);
          canvas.drawCircle(Offset(cx, cy), 2.8, _fill(_irisColor()));
          canvas.drawCircle(Offset(cx, cy), 1.4, _fill(_ink));
          canvas.drawCircle(Offset(cx - 0.9, cy - 1), 0.7, _fill(Colors.white));
          canvas.restore();
          canvas.drawPath(
              Path()
                ..moveTo(cx - 5.8, cy + 0.9)
                ..quadraticBezierTo(cx, cy - 5.8, cx + 5.8, cy + 0.3),
              _stroke(_ink, 1.6));
          // Little wing at the outer corner.
          canvas.drawLine(Offset(cx + side * 5.4, cy + 0.2),
              Offset(cx + side * 6.6, cy - 0.7), _stroke(_ink, 1.1));
          break;
        case 3: // sleepy: heavy lids
          final e = Rect.fromCenter(center: Offset(cx, cy + 0.6), width: 8.4, height: 6.6);
          canvas.drawOval(e, _fill(const Color(0xFFF7F3EA)));
          canvas.save();
          canvas.clipRect(Rect.fromLTWH(cx - 6, cy + 0.2, 12, 6));
          canvas.drawCircle(Offset(cx, cy + 0.6), 2.7, _fill(_irisColor()));
          canvas.drawCircle(Offset(cx, cy + 0.8), 1.3, _fill(_ink));
          canvas.restore();
          // Lid
          canvas.drawPath(
              Path()
                ..moveTo(cx - 4.6, cy - 1.0)
                ..quadraticBezierTo(cx, cy - 4.0, cx + 4.6, cy - 1.0)
                ..lineTo(cx + 4.6, cy + 0.4)
                ..lineTo(cx - 4.6, cy + 0.4)
                ..close(),
              _fill(_skinShade));
          canvas.drawLine(Offset(cx - 4.9, cy + 0.3), Offset(cx + 4.9, cy + 0.3),
              _stroke(_ink, 1.5));
          break;
        case 4: // happy, closed arcs
          canvas.drawPath(
              Path()
                ..moveTo(cx - 4.4, cy + 1.6)
                ..quadraticBezierTo(cx, cy - 4.2, cx + 4.4, cy + 1.6),
              _stroke(_ink, 1.9));
          break;
        default: // dots
          canvas.drawOval(
              Rect.fromCenter(center: Offset(cx, cy), width: 4.4, height: 5.4),
              _fill(_ink));
          canvas.drawCircle(Offset(cx - 0.8, cy - 1.1), 0.8, _fill(Colors.white));
      }
    }
  }

  Color _irisColor() => switch (c.skin) {
        0 || 1 => const Color(0xFF4F7A96),
        2 || 3 => const Color(0xFF7A5230),
        _ => const Color(0xFF3A2418),
      };

  Color get _browColor => _mix(_hair, const Color(0xFF2A1E1E), 0.4);

  void _brows(Canvas canvas) {
    final col = c.hair == 0 ? _mix(_skinShade, _ink, 0.55) : _browColor;
    for (final side in [-1.0, 1.0]) {
      final cx = 50 + side * 11.5;
      final inner = Offset(50 + side * 5.2, 49.2);
      final outer = Offset(50 + side * 17.2, 49.0);
      switch (c.brows) {
        case 1: // arched
          canvas.drawPath(
              Path()
                ..moveTo(inner.dx, inner.dy + 0.8)
                ..quadraticBezierTo(cx + side * 0.6, 44.2, outer.dx, outer.dy + 1.2),
              _stroke(col, 2.0));
          break;
        case 2: // thick
          canvas.drawPath(
              Path()
                ..moveTo(inner.dx, inner.dy + 0.4)
                ..quadraticBezierTo(cx, 45.6, outer.dx, outer.dy + 0.6),
              _stroke(col, 3.5));
          break;
        case 3: // stern, slanting in
          canvas.drawPath(
              Path()
                ..moveTo(inner.dx, inner.dy + 1.6)
                ..lineTo(outer.dx, outer.dy - 1.8),
              _stroke(col, 2.4));
          break;
        default: // straight
          canvas.drawPath(
              Path()
                ..moveTo(inner.dx, inner.dy)
                ..quadraticBezierTo(cx, 47.6, outer.dx, outer.dy + 0.4),
              _stroke(col, 2.2));
      }
    }
  }

  void _mouth(Canvas canvas) {
    const cx = 50.0;
    const y = 77.5;
    final dark = c.skin >= 5 ? _mix(_lip, const Color(0xFF2A0E16), 0.25) : _mix(_lip, const Color(0xFF2A0E16), 0.55);
    void lowerLip() {
      canvas.drawPath(
          Path()
            ..moveTo(cx - 4, y + 3.2)
            ..quadraticBezierTo(cx, y + 5.2, cx + 4, y + 3.2),
          _stroke(_skinShade.withValues(alpha: 0.55), 1.3));
    }

    switch (c.mouth) {
      case 1: // grin
        final p = Path()
          ..moveTo(cx - 8, y - 1.8)
          ..quadraticBezierTo(cx, y + 0.2, cx + 8, y - 1.8)
          ..quadraticBezierTo(cx + 6.5, y + 8, cx, y + 8)
          ..quadraticBezierTo(cx - 6.5, y + 8, cx - 8, y - 1.8)
          ..close();
        canvas.drawPath(p, _fill(dark));
        canvas.save();
        canvas.clipPath(p);
        canvas.drawRect(Rect.fromLTWH(cx - 9, y - 2.4, 18, 4.6),
            _fill(const Color(0xFFF7F3EA)));
        canvas.drawOval(Rect.fromCenter(center: Offset(cx, y + 8), width: 9, height: 5),
            _fill(_mix(_lip, const Color(0xFFE0707A), 0.5)));
        canvas.restore();
        canvas.drawPath(p, _stroke(_ink, 1.0));
        break;
      case 2: // calm
        canvas.drawPath(
            Path()
              ..moveTo(cx - 6, y)
              ..quadraticBezierTo(cx, y + 0.9, cx + 6, y),
            _stroke(dark, 1.7));
        lowerLip();
        break;
      case 3: // smirk
        canvas.drawPath(
            Path()
              ..moveTo(cx - 5.5, y + 1.2)
              ..quadraticBezierTo(cx + 1, y + 2.4, cx + 6.5, y - 2.2),
            _stroke(dark, 1.8));
        canvas.drawLine(Offset(cx + 6.6, y - 2.2), Offset(cx + 7.7, y - 3.6),
            _stroke(_skinShade, 1.0));
        lowerLip();
        break;
      case 4: // surprised
        final o = Rect.fromCenter(center: const Offset(cx, y + 2), width: 6.6, height: 8.2);
        canvas.drawOval(o, _fill(dark));
        canvas.drawOval(o, _stroke(_lip, 1.5));
        canvas.drawOval(
            Rect.fromCenter(center: const Offset(cx, y + 4.2), width: 3.6, height: 2.2),
            _fill(_mix(_lip, const Color(0xFFE0707A), 0.5)));
        break;
      default: // smile
        canvas.drawPath(
            Path()
              ..moveTo(cx - 7, y - 1.6)
              ..quadraticBezierTo(cx, y + 6.4, cx + 7, y - 1.6),
            _stroke(dark, 1.8));
        // dimples
        canvas.drawLine(const Offset(cx - 8.4, y - 2.4), const Offset(cx - 7.4, y - 0.8),
            _stroke(_skinShade, 0.9));
        canvas.drawLine(const Offset(cx + 8.4, y - 2.4), const Offset(cx + 7.4, y - 0.8),
            _stroke(_skinShade, 0.9));
    }
  }

  // Facial hair ------------------------------------------------------------

  void _facialHair(Canvas canvas) {
    final face = _facePath();
    switch (c.facialHair) {
      case 1: // stubble
        canvas.save();
        canvas.clipPath(face);
        final area = Path()
          ..moveTo(24, 62)
          ..cubicTo(30, 74, 38, 70, 50, 70)
          ..cubicTo(62, 70, 70, 74, 76, 62)
          ..lineTo(76, 96)
          ..lineTo(24, 96)
          ..close();
        canvas.drawPath(area, _fill(_hairShade.withValues(alpha: 0.30)));
        final rnd = Random(7);
        final dot = _fill(_hairShade.withValues(alpha: 0.55));
        for (var i = 0; i < 260; i++) {
          final x = 26 + rnd.nextDouble() * 48;
          final y = 66 + rnd.nextDouble() * 28;
          if (!area.contains(Offset(x, y))) continue;
          canvas.drawCircle(Offset(x, y), 0.4, dot);
        }
        canvas.restore();
        break;
      case 3: // full beard
        var beard = Path()
          ..moveTo(26.5, 55)
          ..cubicTo(25, 72, 32, 93, 50, 93.5)
          ..cubicTo(68, 93, 75, 72, 73.5, 55)
          ..cubicTo(72, 64, 68, 68, 62, 70)
          ..cubicTo(56, 68.5, 44, 68.5, 38, 70)
          ..cubicTo(32, 68, 28, 64, 26.5, 55)
          ..close();
        beard = Path.combine(
            PathOperation.difference,
            beard,
            Path()
              ..addOval(Rect.fromCenter(
                  center: const Offset(50, 77.5), width: 15, height: 8)));
        _plated(canvas, beard, _hair, _hairShade);
        break;
      case 4: // goatee
        var g = Path()
          ..moveTo(40, 72)
          ..cubicTo(44, 70.5, 56, 70.5, 60, 72)
          ..cubicTo(63, 80, 62, 92, 50, 92.5)
          ..cubicTo(38, 92, 37, 80, 40, 72)
          ..close();
        g = Path.combine(
            PathOperation.difference,
            g,
            Path()
              ..addOval(Rect.fromCenter(
                  center: const Offset(50, 76.5), width: 14, height: 7)));
        _plated(canvas, g, _hair, _hairShade);
        break;
    }
  }

  void _moustache(Canvas canvas) {
    final m = Path()
      ..moveTo(50, 71.4)
      ..cubicTo(46, 68.6, 40, 69.2, 36.4, 73.6)
      ..cubicTo(40, 72.4, 45, 74.4, 50, 73.6)
      ..cubicTo(55, 74.4, 60, 72.4, 63.6, 73.6)
      ..cubicTo(60, 69.2, 54, 68.6, 50, 71.4)
      ..close();
    _plated(canvas, m, _hair, _hairShade, off: const Offset(0.6, 1.0));
  }

  // Accessories on the face -------------------------------------------------

  void _accessoryFace(Canvas canvas) {
    if (c.accessory == 2) {
      final rnd = Random(3);
      final col = _mix(_skinShade, const Color(0xFF5A2A18), 0.4)
          .withValues(alpha: c.skin >= 6 ? 0.5 : 0.8);
      for (var i = 0; i < 16; i++) {
        final side = i.isEven ? -1.0 : 1.0;
        final x = 50 + side * (3 + rnd.nextDouble() * 15);
        final y = 62 + rnd.nextDouble() * 7 - (x - 50).abs() * 0.12;
        canvas.drawCircle(Offset(x, y), 0.55 + rnd.nextDouble() * 0.3, _fill(col));
      }
    } else if (c.accessory == 3) {
      canvas.drawCircle(const Offset(59.4, 72.4), 0.95,
          _fill(_mix(_ink, _skinShade, 0.2)));
    }
  }

  // Hair -------------------------------------------------------------------

  void _hairSurface(Canvas canvas, Path p, {bool highlight = true}) {
    _plated(canvas, p, _hair, _hairShade);
    if (highlight) {
      canvas.save();
      canvas.clipPath(p);
      canvas.drawPath(
          Path()
            ..moveTo(33, 37)
            ..quadraticBezierTo(42, 24, 58, 24.6),
          _stroke(_mix(_hair, Colors.white, 0.4).withValues(alpha: 0.55), 2.0));
      canvas.restore();
    }
  }

  void _strands(Canvas canvas, Path clip, List<List<double>> lines) {
    canvas.save();
    canvas.clipPath(clip);
    final p = _stroke(_hairShade.withValues(alpha: 0.7), 0.7);
    for (final l in lines) {
      canvas.drawPath(
          Path()
            ..moveTo(l[0], l[1])
            ..quadraticBezierTo(l[2], l[3], l[4], l[5]),
          p);
    }
    canvas.restore();
  }

  void _hairBack(Canvas canvas) {
    switch (c.hair) {
      case 4: // wavy
        final p = Path()
          ..moveTo(26, 54)
          ..cubicTo(15, 40, 27, 17, 50, 17)
          ..cubicTo(73, 17, 85, 40, 74, 54)
          ..cubicTo(80, 66, 73, 74, 80, 84)
          ..cubicTo(72, 92, 70, 82, 62, 88)
          ..lineTo(38, 88)
          ..cubicTo(30, 82, 28, 92, 20, 84)
          ..cubicTo(27, 74, 20, 66, 26, 54)
          ..close();
        _plated(canvas, p, _hair, _hairShade);
        break;
      case 5: // long
        final p = Path()
          ..moveTo(25, 52)
          ..cubicTo(18, 30, 32, 17, 50, 17)
          ..cubicTo(68, 17, 82, 30, 75, 52)
          ..cubicTo(80, 70, 78, 92, 83, 110)
          ..cubicTo(70, 114, 30, 114, 17, 110)
          ..cubicTo(22, 92, 20, 70, 25, 52)
          ..close();
        _plated(canvas, p, _hair, _hairShade);
        break;
      case 6: // curly
        final p = Path();
        for (var i = 0; i <= 12; i++) {
          final t = pi * 0.92 + (pi * 1.16) * i / 12;
          p.addOval(Rect.fromCircle(
              center: Offset(50 + cos(t) * 28, 46 + sin(t) * 26), radius: 9.5));
        }
        p.addOval(Rect.fromCircle(center: const Offset(50, 36), radius: 24));
        p.addOval(Rect.fromCircle(center: const Offset(24, 62), radius: 7));
        p.addOval(Rect.fromCircle(center: const Offset(76, 62), radius: 7));
        _plated(canvas, p, _hair, _hairShade, off: const Offset(1.2, 1.6));
        _curlSwirls(canvas, p);
        break;
      case 7: // afro
        final p = Path();
        for (var i = 0; i < 16; i++) {
          final t = pi * 2 * i / 16;
          p.addOval(Rect.fromCircle(
              center: Offset(50 + cos(t) * 29, 43 + sin(t) * 28), radius: 12.5));
        }
        p.addOval(Rect.fromCircle(center: const Offset(50, 43), radius: 32));
        _plated(canvas, p, _hair, _hairShade, off: const Offset(1.4, 1.8));
        _curlSwirls(canvas, p);
        break;
      case 9: // ponytail tail
        final p = Path()
          ..moveTo(66, 30)
          ..cubicTo(88, 26, 96, 52, 88, 76)
          ..cubicTo(86, 86, 82, 92, 80, 100)
          ..cubicTo(74, 92, 78, 80, 76, 68)
          ..cubicTo(75, 54, 72, 42, 64, 36)
          ..close();
        _plated(canvas, p, _hair, _hairShade);
        _strands(canvas, p, const [
          [74, 36, 86, 54, 82, 78],
          [70, 38, 80, 56, 78, 84],
        ]);
        break;
      case 10: // braids: crown fill behind head
        final p = Path()
          ..moveTo(26, 56)
          ..cubicTo(19, 34, 32, 19, 50, 19)
          ..cubicTo(68, 19, 81, 34, 74, 56)
          ..close();
        _plated(canvas, p, _hair, _hairShade);
        break;
    }
  }

  void _curlSwirls(Canvas canvas, Path clip) {
    canvas.save();
    canvas.clipPath(clip);
    final p = _stroke(_hairShade.withValues(alpha: 0.65), 0.8);
    final rnd = Random(21);
    for (var i = 0; i < 26; i++) {
      final x = 18 + rnd.nextDouble() * 64;
      final y = 12 + rnd.nextDouble() * 52;
      canvas.drawArc(Rect.fromCircle(center: Offset(x, y), radius: 2.3), rnd.nextDouble() * 6,
          4.2, false, p);
    }
    canvas.restore();
  }

  void _hairFront(Canvas canvas) {
    if (c.hair == 0) return;
    final coverHairline = c.headwear == 1 || c.headwear == 2 || c.headwear == 3;
    if (coverHairline) {
      // Hats hide the top hair, but sideburns still peek out.
      return;
    }
    switch (c.hair) {
      case 1: // buzz
        final p = Path()
          ..moveTo(27.2, 52)
          ..cubicTo(24, 36, 35, 28, 50, 28)
          ..cubicTo(65, 28, 76, 36, 72.8, 52)
          ..cubicTo(71, 44, 66, 38.4, 50, 38.4)
          ..cubicTo(34, 38.4, 29, 44, 27.2, 52)
          ..close();
        canvas.drawPath(p, _fill(_hair.withValues(alpha: 0.92)));
        break;
      case 2: // short
        final p = Path()
          ..moveTo(25.5, 57)
          ..cubicTo(20, 34, 33, 20.5, 50, 20.5)
          ..cubicTo(68, 20.5, 80, 34, 74.5, 57)
          ..cubicTo(73.4, 49, 71, 43, 66, 40)
          ..cubicTo(58, 44, 46, 42, 38, 37)
          ..cubicTo(33, 41, 28.5, 47, 25.5, 57)
          ..close();
        _hairSurface(canvas, p);
        _strands(canvas, p, const [
          [36, 24, 46, 28, 60, 36],
          [30, 30, 36, 34, 44, 38],
          [50, 22, 62, 26, 72, 36],
        ]);
        break;
      case 3: // side part
        final p = Path()
          ..moveTo(25.5, 58)
          ..cubicTo(19, 34, 34, 21, 53, 21.4)
          ..cubicTo(71, 22, 81, 36, 74.5, 58)
          ..cubicTo(74, 49, 71, 43, 65, 39)
          ..cubicTo(58, 45, 47, 41, 38, 33)
          ..cubicTo(35, 41, 29, 47, 25.5, 58)
          ..close();
        _hairSurface(canvas, p);
        canvas.save();
        canvas.clipPath(p);
        canvas.drawPath(
            Path()
              ..moveTo(38, 32)
              ..quadraticBezierTo(38, 24, 36, 20),
            _stroke(_hairShade, 1.0));
        canvas.restore();
        _strands(canvas, p, const [
          [40, 30, 52, 32, 66, 38],
          [40, 26, 56, 26, 72, 36],
          [38, 34, 44, 40, 40, 44],
        ]);
        break;
      case 4: // wavy fringe
        final p = Path()
          ..moveTo(24, 62)
          ..cubicTo(17, 36, 31, 19, 52, 20)
          ..cubicTo(72, 21, 82, 38, 76, 62)
          ..cubicTo(75, 52, 72, 46, 67, 41)
          ..cubicTo(60, 46, 50, 42, 41, 36)
          ..cubicTo(34, 42, 30, 52, 28, 62)
          ..cubicTo(26, 64, 24.4, 64, 24, 62)
          ..close();
        _hairSurface(canvas, p);
        _strands(canvas, p, const [
          [34, 28, 44, 24, 54, 32],
          [58, 24, 70, 28, 74, 40],
        ]);
        break;
      case 5: // long: fringe, curtains at the sides
        final p = Path()
          ..moveTo(24.5, 60)
          ..cubicTo(18, 34, 33, 19.5, 51, 20)
          ..cubicTo(70, 20.5, 82, 36, 75.5, 60)
          ..cubicTo(74.4, 50, 71, 44, 64, 40)
          ..cubicTo(56, 45, 46, 42, 38, 35)
          ..cubicTo(33, 42, 29, 50, 24.5, 60)
          ..close();
        _hairSurface(canvas, p);
        _strands(canvas, p, const [
          [34, 26, 44, 30, 52, 34],
          [60, 26, 70, 30, 74, 42],
        ]);
        break;
      case 6: // curly hairline
        final p = Path();
        const ctr = [
          Offset(33, 40), Offset(41, 35), Offset(50, 33), Offset(59, 35), Offset(67, 40),
        ];
        for (final o in ctr) {
          p.addOval(Rect.fromCircle(center: o, radius: 7.6));
        }
        _plated(canvas, p, _hair, _hairShade, off: const Offset(0.8, 1.2));
        _curlSwirls(canvas, p);
        break;
      case 7: // afro hairline
        final p = Path()
          ..moveTo(28.5, 52)
          ..cubicTo(27, 36, 38, 30, 50, 30)
          ..cubicTo(62, 30, 73, 36, 71.5, 52)
          ..cubicTo(69, 43, 62, 38.2, 50, 38.2)
          ..cubicTo(38, 38.2, 31, 43, 28.5, 52)
          ..close();
        _plated(canvas, p, _hair, _hairShade, off: const Offset(0.6, 1.0));
        break;
      case 8: // bun + slick cap
        canvas.drawOval(Rect.fromCircle(center: const Offset(50, 16), radius: 10.8),
            _fill(_hairShade));
        canvas.drawOval(Rect.fromCircle(center: const Offset(49, 15), radius: 10.2),
            _fill(_hair));
        canvas.drawArc(Rect.fromCircle(center: const Offset(49, 15), radius: 6.4), 3.4, 2.6,
            false, _stroke(_hairShade.withValues(alpha: 0.7), 0.8));
        final p = Path()
          ..moveTo(26.5, 55)
          ..cubicTo(21, 34, 33, 23.4, 50, 23.4)
          ..cubicTo(67, 23.4, 79, 34, 73.5, 55)
          ..cubicTo(72.4, 47, 69, 41, 62, 37.6)
          ..cubicTo(54, 40, 46, 40, 38, 37.6)
          ..cubicTo(31, 41, 27.6, 47, 26.5, 55)
          ..close();
        _hairSurface(canvas, p);
        break;
      case 9: // ponytail: slick cap, fringe swept back
        final p = Path()
          ..moveTo(26, 56)
          ..cubicTo(20, 34, 33, 22.5, 50, 22.5)
          ..cubicTo(68, 22.5, 80, 34, 74, 56)
          ..cubicTo(73, 48, 69, 42, 63, 38)
          ..cubicTo(54, 41, 45, 40, 37, 36)
          ..cubicTo(31, 41, 27.4, 47, 26, 56)
          ..close();
        _hairSurface(canvas, p);
        // tie
        final tie = RRect.fromRectAndRadius(
            Rect.fromCenter(center: const Offset(70.6, 36.6), width: 5, height: 8.4),
            const Radius.circular(2));
        canvas.save();
        canvas.translate(70.6, 36.6);
        canvas.rotate(-0.6);
        canvas.translate(-70.6, -36.6);
        canvas.drawRRect(tie, _fill(_cloth));
        canvas.drawRRect(tie, _stroke(_clothShade, 0.7));
        canvas.restore();
        break;
      case 10: // braids: centre part cap
        final p = Path()
          ..moveTo(26, 57)
          ..cubicTo(20, 34, 33, 22, 50, 22)
          ..cubicTo(67, 22, 80, 34, 74, 57)
          ..cubicTo(73, 49, 70, 43, 65, 38.4)
          ..cubicTo(60, 42, 54, 39, 50, 31)
          ..cubicTo(46, 39, 40, 42, 35, 38.4)
          ..cubicTo(30, 43, 27, 49, 26, 57)
          ..close();
        _hairSurface(canvas, p);
        _strands(canvas, p, const [
          [34, 28, 42, 30, 46, 36],
          [66, 28, 58, 30, 54, 36],
        ]);
        break;
    }
  }

  /// Hair that hangs in front of the shoulders (long curtains, braids).
  void _hairOverClothes(Canvas canvas) {
    if (c.hair == 5 && c.headwear != 3) {
      for (final side in [-1.0, 1.0]) {
        double x(double v) => side < 0 ? v : 100 - v;
        final p = Path()
          ..moveTo(x(25.4), 56)
          ..cubicTo(x(25), 72, x(21.5), 88, x(18.6), 104)
          ..cubicTo(x(23), 109, x(31), 108, x(33), 100)
          ..cubicTo(x(31.4), 86, x(30), 70, x(29), 58)
          ..close();
        _plated(canvas, p, _hair, _hairShade, off: Offset(side * 0.8, 1.2));
        _strands(canvas, p, [
          [x(25), 66, x(23), 82, x(21.4), 100],
          [x(28), 64, x(27), 80, x(28), 98],
        ]);
      }
    } else if (c.hair == 10) {
      for (final side in [-1.0, 1.0]) {
        double x(double v) => side < 0 ? v : 100 - v;
        for (var k = 0; k < 8; k++) {
          final cy = 62.0 + k * 6.3;
          final cx = x(26.6 + sin(k * 1.3) * 1.6 - k * 0.15);
          final seg = Rect.fromCenter(center: Offset(cx, cy), width: 6.6, height: 7.6);
          canvas.drawOval(seg.shift(const Offset(0.6, 0.8)), _fill(_hairShade));
          canvas.drawOval(seg, _fill(_hair));
          canvas.drawArc(seg.deflate(1.3), k.isEven ? 0.4 : 3.5, 2.4, false,
              _stroke(_hairShade.withValues(alpha: 0.8), 0.7));
        }
        final tieC = Offset(x(25.2), 113.2);
        canvas.drawOval(Rect.fromCenter(center: tieC, width: 7.4, height: 5.2),
            _fill(_cloth));
        canvas.drawOval(Rect.fromCenter(center: tieC, width: 7.4, height: 5.2),
            _stroke(_clothShade, 0.7));
      }
    }
  }

  // Headwear ---------------------------------------------------------------

  void _headwear(Canvas canvas) {
    final col = _cloth;
    final shade = _clothShade;
    switch (c.headwear) {
      case 1: // cap
        final dome = Path()
          ..moveTo(24.6, 45)
          ..cubicTo(21, 20, 36, 13.5, 50, 13.5)
          ..cubicTo(64, 13.5, 79, 20, 75.4, 45)
          ..cubicTo(66, 40, 34, 40, 24.6, 45)
          ..close();
        _plated(canvas, dome, col, shade);
        canvas.drawPath(
            Path()
              ..moveTo(50, 14)
              ..cubicTo(44, 24, 43, 32, 44.6, 41)
              ..moveTo(50, 14)
              ..cubicTo(56, 24, 57, 32, 55.4, 41),
            _stroke(shade.withValues(alpha: 0.6), 0.8));
        canvas.drawCircle(const Offset(50, 14), 1.8, _fill(shade));
        final brim = Path()
          ..moveTo(23, 44)
          ..cubicTo(38, 38.4, 62, 38.4, 77, 44)
          ..cubicTo(79, 50.4, 66, 51.2, 50, 51.2)
          ..cubicTo(34, 51.2, 21, 50.4, 23, 44)
          ..close();
        canvas.drawPath(brim.shift(const Offset(0, 1.6)),
            _fill(Colors.black.withValues(alpha: 0.16)));
        canvas.drawPath(brim, _fill(_mix(col, Colors.black, 0.10)));
        canvas.drawPath(brim, _stroke(shade, 0.8));
        break;
      case 2: // beanie
        final dome = Path()
          ..moveTo(24, 44)
          ..cubicTo(19, 20, 34, 12, 50, 12)
          ..cubicTo(66, 12, 81, 20, 76, 44)
          ..close();
        _plated(canvas, dome, col, shade);
        final cuff = RRect.fromRectAndCorners(
            const Rect.fromLTWH(23.4, 35.4, 53.2, 11.6),
            topLeft: const Radius.circular(5),
            topRight: const Radius.circular(5),
            bottomLeft: const Radius.circular(3.4),
            bottomRight: const Radius.circular(3.4));
        canvas.drawRRect(cuff.shift(const Offset(0, 1.2)),
            _fill(Colors.black.withValues(alpha: 0.18)));
        canvas.drawRRect(cuff, _fill(_mix(col, Colors.white, 0.14)));
        canvas.drawRRect(cuff, _stroke(shade, 0.8));
        for (var x = 27.0; x < 75; x += 3.6) {
          canvas.drawLine(Offset(x, 37), Offset(x, 45.6),
              _stroke(shade.withValues(alpha: 0.5), 0.7));
        }
        // pompom
        canvas.drawCircle(const Offset(50, 9), 6.2, _fill(shade));
        canvas.drawCircle(const Offset(49.4, 8.4), 5.8, _fill(_mix(col, Colors.white, 0.5)));
        final rnd = Random(5);
        for (var i = 0; i < 9; i++) {
          canvas.drawCircle(
              Offset(46 + rnd.nextDouble() * 7.6, 5 + rnd.nextDouble() * 7.4),
              0.6, _fill(shade.withValues(alpha: 0.45)));
        }
        break;
      case 3: // sun hat
        const straw = Color(0xFFE8C77E);
        final strawShade = _mix(straw, const Color(0xFF7A4A1A), 0.38);
        final brim = Rect.fromCenter(center: const Offset(50, 32), width: 94, height: 17);
        canvas.drawOval(brim.shift(const Offset(0, 1.8)), _fill(strawShade));
        canvas.drawOval(brim, _fill(straw));
        canvas.save();
        canvas.clipPath(Path()..addOval(brim));
        for (var x = 6.0; x < 96; x += 4) {
          canvas.drawLine(Offset(x, 22), Offset(x - 1.5, 42),
              _stroke(strawShade.withValues(alpha: 0.35), 0.6));
        }
        canvas.restore();
        final crown = Path()
          ..moveTo(32, 32)
          ..cubicTo(30, 10, 40, 8, 50, 8)
          ..cubicTo(60, 8, 70, 10, 68, 32)
          ..cubicTo(60, 36, 40, 36, 32, 32)
          ..close();
        _plated(canvas, crown, straw, strawShade);
        final band = Path()
          ..moveTo(31.6, 28)
          ..cubicTo(40, 32.4, 60, 32.4, 68.4, 28)
          ..lineTo(68.1, 22.6)
          ..cubicTo(60, 27, 40, 27, 31.9, 22.6)
          ..close();
        canvas.drawPath(band, _fill(col));
        canvas.drawPath(band, _stroke(shade, 0.7));
        // Brim shadow on forehead
        canvas.save();
        canvas.clipPath(_facePath());
        canvas.drawOval(Rect.fromCenter(center: const Offset(50, 41), width: 60, height: 14),
            _fill(_skinShade.withValues(alpha: 0.5)));
        canvas.restore();
        break;
      case 4: // headband
        final band = Path()
          ..moveTo(25.6, 46)
          ..cubicTo(38, 38.6, 62, 38.6, 74.4, 46)
          ..lineTo(74.6, 51.4)
          ..cubicTo(62, 44.6, 38, 44.6, 25.4, 51.4)
          ..close();
        _plated(canvas, band, col, shade, off: const Offset(0.4, 1.0));
        canvas.save();
        canvas.clipPath(band);
        for (var x = 24.0; x < 78; x += 8) {
          canvas.drawLine(Offset(x, 36), Offset(x + 4, 54),
              _stroke(_mix(col, Colors.white, 0.55).withValues(alpha: 0.7), 1.4));
        }
        canvas.restore();
        break;
    }
  }

  // Glasses -----------------------------------------------------------------

  void _glasses(Canvas canvas) {
    if (c.glasses == 0) return;
    const frame = Color(0xFF2B2230);
    final lens = Colors.white.withValues(alpha: 0.14);
    switch (c.glasses) {
      case 1: // round
        for (final side in [-1.0, 1.0]) {
          final ctr = Offset(50 + side * 11.5, 56.4);
          canvas.drawCircle(ctr, 8.2, _fill(lens));
          canvas.drawCircle(ctr, 8.2, _stroke(frame, 1.6));
          canvas.drawArc(Rect.fromCircle(center: ctr, radius: 5.4), 3.6, 1.0, false,
              _stroke(Colors.white.withValues(alpha: 0.5), 0.9));
          canvas.drawLine(Offset(50 + side * 19.6, 55), Offset(50 + side * 23.4, 54.4),
              _stroke(frame, 1.2));
        }
        canvas.drawPath(
            Path()
              ..moveTo(48.2, 55)
              ..quadraticBezierTo(50, 53.2, 51.8, 55),
            _stroke(frame, 1.4));
        break;
      case 2: // square
        for (final side in [-1.0, 1.0]) {
          final r = RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset(50 + side * 11.8, 56.2), width: 16.4, height: 12.4),
              const Radius.circular(3));
          canvas.drawRRect(r, _fill(lens));
          canvas.drawRRect(r, _stroke(frame, 1.9));
          canvas.drawLine(Offset(50 + side * 20, 54), Offset(50 + side * 23.4, 53.4),
              _stroke(frame, 1.2));
        }
        canvas.drawLine(const Offset(48.6, 54), const Offset(51.4, 54), _stroke(frame, 1.5));
        break;
      case 3: // sunglasses
        const dark = Color(0xFF1B1722);
        for (final side in [-1.0, 1.0]) {
          final p = Path()
            ..moveTo(50 + side * 3.4, 51.6)
            ..lineTo(50 + side * 20.6, 51.2)
            ..cubicTo(50 + side * 21.4, 58, 50 + side * 17, 63, 50 + side * 12, 62.8)
            ..cubicTo(50 + side * 6, 62.6, 50 + side * 3.6, 58, 50 + side * 3.4, 51.6)
            ..close();
          canvas.drawPath(p, _fill(dark.withValues(alpha: 0.94)));
          canvas.save();
          canvas.clipPath(p);
          canvas.drawLine(Offset(50 + side * 8, 62), Offset(50 + side * 13, 51),
              _stroke(Colors.white.withValues(alpha: 0.28), 1.8));
          canvas.restore();
          canvas.drawLine(Offset(50 + side * 20.6, 52), Offset(50 + side * 24, 52.4),
              _stroke(dark, 1.4));
        }
        canvas.drawLine(const Offset(46.6, 52.4), const Offset(53.4, 52.4),
            _stroke(dark, 1.8));
        break;
    }
  }

  // ------------------------------------------------------------- print look

  void _printOverlay(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final frame = Offset.zero & size;

    // Warm paper wash.
    canvas.drawRect(frame, Paint()..color = const Color(0xFFB88A4A).withValues(alpha: 0.07));

    // Halftone screen: staggered dot grid, bigger toward the shadow side.
    if (w >= 48) {
      final sp = max(2.6, w / 34);
      final dot = Paint()..color = _printInk.withValues(alpha: 0.2);
      var row = 0;
      for (double y = sp / 2; y < h; y += sp * 0.8, row++) {
        final off = row.isOdd ? sp / 2 : 0.0;
        for (double x = off; x < w + sp; x += sp) {
          final nx = x / w, ny = y / h;
          final t = nx * 0.5 + ny * 0.78;
          final k = ((t - 0.66) / 0.5).clamp(0.0, 1.0);
          if (k <= 0.02) continue;
          canvas.drawCircle(Offset(x, y), sp * 0.46 * pow(k, 1.2), dot);
        }
      }
    }

    // Paper grain.
    final rnd = Random(11);
    final g = max(0.7, w / 150);
    final dark = Paint()..color = _printInk.withValues(alpha: 0.10);
    final light = Paint()..color = Colors.white.withValues(alpha: 0.16);
    for (var i = 0; i < 260; i++) {
      final p = Offset(rnd.nextDouble() * w, rnd.nextDouble() * h);
      canvas.drawRect(Rect.fromCenter(center: p, width: g, height: g),
          i.isEven ? dark : light);
    }

    // Edge burn (vignette from the print).
    canvas.drawRect(
        frame,
        Paint()
          ..shader = RadialGradient(
            radius: 0.95,
            colors: [Colors.transparent, _printInk.withValues(alpha: 0.16)],
            stops: const [0.66, 1],
          ).createShader(frame));

    // Little ink stamp overlapping the lower right corner.
    if (w >= 64) {
      canvas.save();
      canvas.translate(w * 0.87, h * 0.9);
      canvas.rotate(-0.28);
      final rad = w * 0.15;
      final ink = _stampInk.withValues(alpha: 0.5);
      canvas.drawCircle(Offset.zero, rad, _stroke(ink, max(0.8, w * 0.012)));
      canvas.drawCircle(Offset.zero, rad * 0.78, _stroke(ink, max(0.5, w * 0.006)));
      for (var i = 0; i < 20; i++) {
        final a = pi * 2 * i / 20;
        canvas.drawLine(Offset(cos(a), sin(a)) * rad * 0.86,
            Offset(cos(a), sin(a)) * rad * 0.97, _stroke(ink, max(0.5, w * 0.006)));
      }
      final star = Path();
      for (var i = 0; i < 10; i++) {
        final a = -pi / 2 + pi * i / 5;
        final rr = i.isEven ? rad * 0.46 : rad * 0.2;
        final pt = Offset(cos(a), sin(a)) * rr;
        i == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
      }
      star.close();
      canvas.drawPath(star, Paint()..color = ink);
      canvas.restore();
    }

    // Thin ink border, with a lighter inner keyline.
    final bw = max(1.0, w / 80);
    canvas.drawRRect(
        RRect.fromRectAndRadius(frame.deflate(bw / 2), Radius.circular(w * 0.018)),
        _stroke(_printInk.withValues(alpha: 0.8), bw));
    if (w >= 64) {
      canvas.drawRect(frame.deflate(bw * 2.2),
          _stroke(Colors.white.withValues(alpha: 0.28), max(0.5, w / 200)));
    }
  }

  @override
  bool shouldRepaint(AvatarPainter old) =>
      old.c != c || old.printed != printed || old.focus != focus;
}
