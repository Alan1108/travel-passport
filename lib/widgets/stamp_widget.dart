import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../models/models.dart';
import '../theme/tokens.dart';
import 'paper_sheet.dart';

int stampHash(String s) {
  var h = 0x811C9DC5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0x7FFFFFFF;
  }
  return h;
}

const _inks = [AppColors.ink, AppColors.inkRed, AppColors.inkGreen, AppColors.inkPurple];

/// A trip rendered as a rubber-ink stamp.
class StampWidget extends StatefulWidget {
  final Trip trip;
  final double size;
  final bool animate;
  const StampWidget({super.key, required this.trip, this.size = 150, this.animate = false});

  /// Trip ids whose entrance animation already played this session.
  static final Set<String> _seen = {};

  @override
  State<StampWidget> createState() => _StampWidgetState();
}

class _StampWidgetState extends State<StampWidget> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void initState() {
    super.initState();
    if (widget.animate && !StampWidget._seen.contains(widget.trip.id)) {
      StampWidget._seen.add(widget.trip.id);
      _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 620))
        ..forward();
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.trip;
    Widget paint(double spread) => CustomPaint(
          size: Size.square(widget.size),
          painter: StampPainter(t, spread: spread),
        );
    final rotated = _c == null
        ? Transform.rotate(angle: t.stampRotation, child: paint(0))
        : AnimatedBuilder(
            animation: _c!,
            builder: (_, _) {
              final v = _c!.value;
              // Hover, then thunk down at ~45%.
              final down = Curves.easeInCubic.transform((v / 0.45).clamp(0.0, 1.0));
              final scale = 1.4 - 0.4 * down +
                  (v > 0.45 ? sin((v - 0.45) / 0.55 * pi) * 0.025 : 0);
              final opacity = (v / 0.3).clamp(0.0, 1.0);
              final spread = v < 0.45 ? 0.0 : (1 - (v - 0.45) / 0.55).clamp(0.0, 1.0);
              return Opacity(
                opacity: opacity,
                child: Transform.rotate(
                  angle: t.stampRotation + (1 - down) * 0.12,
                  child: Transform.scale(scale: scale, child: paint(spread)),
                ),
              );
            },
          );
    return SizedBox(width: widget.size, height: widget.size, child: rotated);
  }
}

class _Ln {
  final String text;
  final double size; // fraction of stamp size
  final bool stars;
  final double ls;
  const _Ln(this.text, this.size, {this.stars = false, this.ls = 0.6});
}

class StampPainter extends CustomPainter {
  final Trip trip;
  final double spread;
  StampPainter(this.trip, {this.spread = 0});

  late double s;
  late Color ink;
  late double sw; // stroke scale

  @override
  void paint(Canvas canvas, Size size) {
    s = size.shortestSide;
    final h = stampHash(trip.id);
    ink = _inks[h % _inks.length];
    sw = 1 + spread * 0.5;
    final bounds = Offset.zero & size;

    // Wet ink bleed during the thunk.
    if (spread > 0.02) {
      canvas.saveLayer(bounds,
          Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: spread * 5, sigmaY: spread * 5));
      _body(canvas, h);
      canvas.restore();
    }

    canvas.saveLayer(bounds, Paint()..color = const Color(0xD9000000));
    _body(canvas, h);
    _distress(canvas, Random(h));
    canvas.restore();
  }

  void _distress(Canvas canvas, Random r) {
    final erase = Paint()..blendMode = BlendMode.dstOut..color = Colors.black;
    for (var i = 0; i < 110; i++) {
      canvas.drawCircle(Offset(r.nextDouble() * s, r.nextDouble() * s),
          s * (0.002 + r.nextDouble() * r.nextDouble() * 0.012), erase);
    }
    // Patches of thin ink where the rubber didn't press evenly.
    final thin = Paint()
      ..blendMode = BlendMode.dstOut
      ..color = Colors.black.withValues(alpha: 0.35)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.02);
    for (var i = 0; i < 3; i++) {
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(r.nextDouble() * s, r.nextDouble() * s),
              width: s * (0.15 + r.nextDouble() * 0.25),
              height: s * (0.05 + r.nextDouble() * 0.1)),
          thin);
    }
    final scratch = Paint()
      ..blendMode = BlendMode.dstOut
      ..color = Colors.black
      ..strokeWidth = s * 0.004
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 2; i++) {
      final o = Offset(r.nextDouble() * s, r.nextDouble() * s);
      final a = r.nextDouble() * pi;
      canvas.drawLine(o, o + Offset(cos(a), sin(a)) * s * 0.18, scratch);
    }
  }

  Paint _stroke(double w) => Paint()
    ..style = PaintingStyle.stroke
    ..color = ink
    ..strokeWidth = w * s * sw
    ..strokeJoin = StrokeJoin.round;

  TextPainter _tp(String t, double fs, {double ls = 0.6, double? maxW}) {
    TextPainter mk(double f) => TextPainter(
          text: TextSpan(
              text: t,
              style: GoogleFonts.specialElite(
                  color: ink, fontSize: f, letterSpacing: ls * f / 10, height: 1)),
          textDirection: ui.TextDirection.ltr,
        )..layout();
    var tp = mk(fs);
    if (maxW != null && tp.width > maxW) tp = mk(fs * maxW / tp.width);
    return tp;
  }

  String get _place => trip.place.toUpperCase();
  String get _date => DateFormat('dd MMM yyyy').format(trip.date).toUpperCase();

  void _body(Canvas canvas, int h) {
    switch (trip.stampStyle.abs() % 6) {
      case 0:
        _circle(canvas);
      case 1:
        _roundRect(canvas);
      case 2:
        _octagon(canvas);
      case 3:
        _oval(canvas);
      case 4:
        _arrival(canvas, h);
      default:
        _ticket(canvas, h);
    }
  }

  // ---- layout helpers -----------------------------------------------------

  void _lines(Canvas canvas, Rect r, List<_Ln> ls) {
    final items = <Object>[];
    var total = 0.0;
    final gap = s * 0.022;
    for (final l in ls) {
      if (l.stars) {
        items.add(l);
        total += l.size * s;
      } else {
        final tp = _tp(l.text, l.size * s, ls: l.ls, maxW: r.width);
        items.add(tp);
        total += tp.height;
      }
    }
    total += gap * (ls.length - 1);
    var y = r.center.dy - total / 2;
    for (final it in items) {
      if (it is TextPainter) {
        it.paint(canvas, Offset(r.center.dx - it.width / 2, y));
        y += it.height + gap;
      } else {
        final l = it as _Ln;
        _starRow(canvas, Offset(r.center.dx, y + l.size * s / 2), l.size * s / 2);
        y += l.size * s + gap;
      }
    }
  }

  void _starRow(Canvas canvas, Offset c, double rad) {
    final n = trip.rating.clamp(0, 5);
    if (n == 0) return;
    final step = rad * 2.5;
    final x0 = c.dx - (n - 1) * step / 2;
    final fill = Paint()..color = ink;
    for (var i = 0; i < n; i++) {
      final p = Path();
      final o = Offset(x0 + i * step, c.dy);
      for (var k = 0; k < 10; k++) {
        final a = -pi / 2 + k * pi / 5;
        final rr = k.isEven ? rad : rad * 0.42;
        final pt = o + Offset(cos(a), sin(a)) * rr;
        k == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(p..close(), fill);
    }
  }

  List<_Ln> _standard({double place = 0.125}) => [
        _Ln(_place, place, ls: 1.2),
        if (trip.city != null && trip.city!.trim().isNotEmpty)
          _Ln(trip.city!.toUpperCase(), 0.07),
        _Ln(_date, 0.075),
        if (trip.rating > 0) const _Ln('', 0.06, stars: true),
      ];

  void _arcText(Canvas canvas, String text, double radius, bool bottom, double fs) {
    final c = Offset(s / 2, s / 2);
    var tps = [for (final ch in text.characters) _tp(ch, fs, ls: 0)];
    final sp = fs * 0.12;
    double total() => tps.fold(0.0, (a, t) => a + t.width + sp) - sp;
    final maxArc = pi * 1.15 * radius;
    if (total() > maxArc) {
      final f = fs * maxArc / total();
      tps = [for (final ch in text.characters) _tp(ch, f, ls: 0)];
    }
    final tot = total();
    var pos = -tot / 2;
    for (final tp in tps) {
      final mid = pos + tp.width / 2;
      final ang = mid / radius;
      canvas.save();
      if (!bottom) {
        final a = -pi / 2 + ang;
        canvas.translate(c.dx + cos(a) * radius, c.dy + sin(a) * radius);
        canvas.rotate(a + pi / 2);
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height));
      } else {
        final a = pi / 2 - ang;
        canvas.translate(c.dx + cos(a) * radius, c.dy + sin(a) * radius);
        canvas.rotate(a - pi / 2);
        tp.paint(canvas, Offset(-tp.width / 2, 0));
      }
      canvas.restore();
      pos += tp.width + sp;
    }
  }

  // ---- styles ---------------------------------------------------------------

  void _circle(Canvas canvas) {
    final c = Offset(s / 2, s / 2);
    canvas.drawCircle(c, s * 0.47, _stroke(0.028));
    canvas.drawCircle(c, s * 0.405, _stroke(0.01));
    canvas.drawCircle(c, s * 0.215, _stroke(0.008));
    _arcText(canvas, _place, s * 0.255, false, s * 0.085);
    final city = (trip.city != null && trip.city!.trim().isNotEmpty)
        ? trip.city!.toUpperCase()
        : 'ENTRY';
    _arcText(canvas, city, s * 0.25, true, s * 0.065);
    final dot = Paint()..color = ink;
    canvas.drawCircle(Offset(s * 0.5 - s * 0.31, s / 2), s * 0.011, dot);
    canvas.drawCircle(Offset(s * 0.5 + s * 0.31, s / 2), s * 0.011, dot);
    final d = DateFormat('dd MMM').format(trip.date).toUpperCase();
    _lines(canvas, Rect.fromCenter(center: c, width: s * 0.36, height: s * 0.34), [
      _Ln(d, 0.075),
      _Ln('${trip.date.year}', 0.07),
      if (trip.rating > 0) const _Ln('', 0.045, stars: true),
    ]);
  }

  void _roundRect(Canvas canvas) {
    final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.04, s * 0.2, s * 0.92, s * 0.6), Radius.circular(s * 0.08));
    canvas.drawRRect(r, _stroke(0.028));
    canvas.drawRRect(r.deflate(s * 0.04), _stroke(0.009));
    _lines(canvas, r.deflate(s * 0.075).outerRect, _standard());
  }

  void _octagon(Canvas canvas) {
    Path oct(double rad) {
      final p = Path();
      for (var i = 0; i < 8; i++) {
        final a = pi / 8 + i * pi / 4;
        final pt = Offset(s / 2 + cos(a) * rad, s / 2 + sin(a) * rad);
        i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
      }
      return p..close();
    }

    canvas.drawPath(oct(s * 0.51), _stroke(0.03));
    canvas.drawPath(oct(s * 0.44), _stroke(0.009));
    _lines(canvas, Rect.fromCenter(center: Offset(s / 2, s / 2), width: s * 0.66, height: s * 0.5),
        _standard(place: 0.11));
  }

  void _oval(Canvas canvas) {
    final r = Rect.fromLTWH(s * 0.03, s * 0.17, s * 0.94, s * 0.66);
    canvas.drawOval(r, _stroke(0.026));
    canvas.drawOval(r.deflate(s * 0.04), _stroke(0.009));
    _lines(canvas, Rect.fromCenter(center: r.center, width: s * 0.6, height: s * 0.34),
        _standard(place: 0.11));
  }

  void _arrival(Canvas canvas, int h) {
    final departure = h.isOdd;
    final r = Rect.fromLTWH(s * 0.03, s * 0.2, s * 0.94, s * 0.6);
    canvas.drawRect(r, _stroke(0.03));
    canvas.drawRect(r.deflate(s * 0.035), _stroke(0.008));
    // Label band with arrow.
    final label = _tp(departure ? 'DEPARTURE' : 'ARRIVAL', s * 0.06, ls: 2.5);
    final top = r.top + s * 0.075;
    final aw = s * 0.2;
    final total = label.width + s * 0.04 + aw;
    final x0 = s / 2 - total / 2;
    label.paint(canvas, Offset(x0, top));
    final ay = top + label.height / 2;
    final ax0 = x0 + label.width + s * 0.04;
    final ar = _stroke(0.016)..strokeCap = StrokeCap.round;
    final a = Path()
      ..moveTo(ax0, ay)
      ..lineTo(ax0 + aw, ay)
      ..moveTo(ax0 + aw - s * 0.035, ay - s * 0.03)
      ..lineTo(ax0 + aw, ay)
      ..lineTo(ax0 + aw - s * 0.035, ay + s * 0.03);
    if (departure) {
      canvas.save();
      canvas.translate(ax0 + aw / 2, ay);
      canvas.scale(-1, 1);
      canvas.translate(-(ax0 + aw / 2), -ay);
      canvas.drawPath(a, ar);
      canvas.restore();
    } else {
      canvas.drawPath(a, ar);
    }
    canvas.drawLine(Offset(r.left + s * 0.035, top + s * 0.08),
        Offset(r.right - s * 0.035, top + s * 0.08), _stroke(0.008));
    _lines(
        canvas,
        Rect.fromLTRB(r.left + s * 0.07, top + s * 0.1, r.right - s * 0.07, r.bottom - s * 0.05),
        _standard(place: 0.105));
  }

  void _ticket(Canvas canvas, int h) {
    final r = Rect.fromLTWH(s * 0.03, s * 0.2, s * 0.94, s * 0.6);
    final n = s * 0.05;
    final p = Path()
      ..moveTo(r.left + s * 0.04, r.top)
      ..lineTo(r.right - s * 0.04, r.top)
      ..quadraticBezierTo(r.right, r.top, r.right, r.top + s * 0.04)
      ..lineTo(r.right, r.center.dy - n)
      ..arcToPoint(Offset(r.right, r.center.dy + n),
          radius: Radius.circular(n), clockwise: false)
      ..lineTo(r.right, r.bottom - s * 0.04)
      ..quadraticBezierTo(r.right, r.bottom, r.right - s * 0.04, r.bottom)
      ..lineTo(r.left + s * 0.04, r.bottom)
      ..quadraticBezierTo(r.left, r.bottom, r.left, r.bottom - s * 0.04)
      ..lineTo(r.left, r.center.dy + n)
      ..arcToPoint(Offset(r.left, r.center.dy - n),
          radius: Radius.circular(n), clockwise: false)
      ..lineTo(r.left, r.top + s * 0.04)
      ..quadraticBezierTo(r.left, r.top, r.left + s * 0.04, r.top)
      ..close();
    final dp = _stroke(0.018)..strokeCap = StrokeCap.round;
    paintDashed(canvas, p, dp, s * 0.05, s * 0.028);
    final stubX = r.left + s * 0.2;
    paintDashed(
        canvas,
        Path()
          ..moveTo(stubX, r.top + s * 0.03)
          ..lineTo(stubX, r.bottom - s * 0.03),
        _stroke(0.008),
        s * 0.02,
        s * 0.016);
    // Stub number, rotated.
    final no = _tp('No ${(h % 9000 + 1000)}', s * 0.05, ls: 2);
    canvas.save();
    canvas.translate(r.left + s * 0.1, r.center.dy);
    canvas.rotate(-pi / 2);
    no.paint(canvas, Offset(-no.width / 2, -no.height / 2));
    canvas.restore();
    _lines(
        canvas,
        Rect.fromLTRB(stubX + s * 0.03, r.top + s * 0.06, r.right - s * 0.05, r.bottom - s * 0.06),
        _standard(place: 0.1));
  }

  @override
  bool shouldRepaint(StampPainter old) =>
      old.spread != spread ||
      old.trip.id != trip.id ||
      old.trip.place != trip.place ||
      old.trip.city != trip.city ||
      old.trip.date != trip.date ||
      old.trip.rating != trip.rating ||
      old.trip.stampStyle != trip.stampStyle;
}
