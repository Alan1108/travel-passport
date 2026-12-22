import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/models.dart';
import '../theme/tokens.dart';
import '../theme/type.dart';
import 'paper_sheet.dart' show paintDashed;
import 'ui/app_icons.dart';
import '../data/countries.dart';

int stampHash(String s) {
  var h = 0x811C9DC5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0x7FFFFFFF;
  }
  return h;
}

/// Ink palette shared by every stamp: 0 red, 1 navy, 2 green, 3 purple.
const kStampInks = [
  AppColors.stampRed,
  AppColors.ink,
  AppColors.inkGreen,
  AppColors.inkPurple,
];

/// Ink used for [t]: its inkIndex, or a stable pick derived from its id.
Color stampInkFor(Trip t) => kStampInks[
    (t.inkIndex ?? stampHash(t.id) % kStampInks.length).clamp(0, 3)];

/// Display form of a stored tag: '#playa'. Suggested tags are stored in
/// English ("Beach") and shown in the current language.
String tagLabel(BuildContext context, String tag) {
  final key = 'stamp.tag.${tag.toLowerCase().replaceFirst(RegExp(r'^#+'), '')}';
  final t = context.tr(key);
  final base = (t == key ? tag : t).replaceFirst(RegExp(r'^#+'), '');
  return '#${base.toLowerCase().replaceAll(' ', '')}';
}

/// Localised words and dates a stamp prints (the painter has no context).
class StampLabels {
  final String entry, arrival, departure;
  final String dateLong; // 04 ABR 2026
  final String dateShort; // 04 ABR
  final String monthYear; // ABR 26
  const StampLabels({
    this.entry = 'ENTRADA',
    this.arrival = 'LLEGADA',
    this.departure = 'SALIDA',
    this.dateLong = '',
    this.dateShort = '',
    this.monthYear = '',
  });

  static String _dd(DateTime d) => d.day.toString().padLeft(2, '0');

  factory StampLabels.of(BuildContext context, Trip t) => StampLabels(
        entry: context.tr('stamp.entry').toUpperCase(),
        arrival: context.tr('stamp.arrival').toUpperCase(),
        departure: context.tr('stamp.departure').toUpperCase(),
        dateLong: '${_dd(t.date)} ${context.monthShort(t.date.month)} ${t.date.year}',
        dateShort: '${_dd(t.date)} ${context.monthShort(t.date.month)}',
        monthYear:
            '${context.monthShort(t.date.month)} ${(t.date.year % 100).toString().padLeft(2, '0')}',
      );

  @override
  bool operator ==(Object other) =>
      other is StampLabels &&
      other.entry == entry &&
      other.arrival == arrival &&
      other.departure == departure &&
      other.dateLong == dateLong &&
      other.dateShort == dateShort &&
      other.monthYear == monthYear;

  @override
  int get hashCode => Object.hash(entry, arrival, departure, dateLong, dateShort, monthYear);
}

/// A trip rendered as a rubber-ink stamp.
class StampWidget extends StatefulWidget {
  final Trip trip;
  final double size;
  final bool animate;
  const StampWidget({super.key, required this.trip, this.size = 150, this.animate = false});

  /// Trip ids whose entrance animation already played this session.
  static final Set<String> _seen = {};

  /// Lets [id] play its thunk entrance again (used when a stamp is re-saved).
  static void forget(String id) => _seen.remove(id);

  @override
  State<StampWidget> createState() => _StampWidgetState();
}

class _StampWidgetState extends State<StampWidget> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void initState() {
    super.initState();
    // Plays every time the stamp appears live (each time its page is reached).
    if (widget.animate) {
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
    final labels = StampLabels.of(context, t);
    Widget paint(double spread) => RepaintBoundary(
          child: CustomPaint(
            size: Size.square(widget.size),
            isComplex: true,
            willChange: false,
            painter: StampPainter(t, labels: labels, spread: spread),
          ),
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

/// Dashed "+ SELLO" slot where a stamp has not been placed yet.
class EmptyStampSlot extends StatelessWidget {
  final double size;
  final VoidCallback? onTap;
  const EmptyStampSlot({super.key, this.size = 96, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.ink.withValues(alpha: 0.67);
    final slot = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SlotPainter(AppColors.ink.withValues(alpha: 0.33)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(AppIconName.add, size: size * 0.23, color: c),
            SizedBox(height: size * 0.04),
            Text(context.tr('stamp.slot'),
                style: AppType.mono(size * 0.094, color: c, spacing: 1.5)),
          ],
        ),
      ),
    );
    if (onTap == null) return slot;
    return Semantics(
      button: true,
      label: context.tr('stamp.slot.semantics'),
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: slot),
    );
  }
}

class _SlotPainter extends CustomPainter {
  final Color color;
  const _SlotPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()..addOval((Offset.zero & size).deflate(1));
    paintDashed(
        canvas,
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color,
        5,
        4);
  }

  @override
  bool shouldRepaint(_SlotPainter o) => o.color != color;
}

class StampPainter extends CustomPainter {
  final Trip trip;
  final StampLabels labels;
  final double spread;
  StampPainter(this.trip, {this.labels = const StampLabels(), this.spread = 0});

  late double s;
  late Color ink;
  late double sw; // stroke scale

  @override
  void paint(Canvas canvas, Size size) {
    s = size.shortestSide;
    final h = stampHash(trip.id);
    ink = stampInkFor(trip);
    sw = 1 + spread * 0.5;
    final bounds = Offset.zero & size;

    // Wet ink bleed during the thunk.
    if (spread > 0.02) {
      canvas.saveLayer(bounds,
          Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: spread * 5, sigmaY: spread * 5));
      _body(canvas, h);
      canvas.restore();
    }

    canvas.saveLayer(bounds, Paint()..color = const Color(0xE0000000));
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
      ..color = Colors.black.withValues(alpha: 0.3)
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

  // ---- helpers ---------------------------------------------------------------

  Paint _stroke(double w, [Color? c]) => Paint()
    ..style = PaintingStyle.stroke
    ..color = c ?? ink
    ..strokeWidth = w * sw
    ..strokeJoin = StrokeJoin.round;

  /// Lays text out at [style], shrinking to fit [maxW].
  TextPainter _t(String text, TextStyle style, {double? maxW}) {
    TextPainter mk(TextStyle st) => TextPainter(
          text: TextSpan(text: text, style: st),
          textDirection: ui.TextDirection.ltr,
          maxLines: 1,
        )..layout();
    var tp = mk(style);
    if (maxW != null && tp.width > maxW) {
      tp = mk(style.copyWith(
          fontSize: style.fontSize! * maxW / tp.width,
          letterSpacing: (style.letterSpacing ?? 0) * maxW / tp.width));
    }
    return tp;
  }

  TextPainter _disp(String t, double px, {double? maxW}) =>
      _t(t.toUpperCase(), AppType.display(px, color: ink, spacing: 0.4, height: 1.0), maxW: maxW);
  TextPainter _mono(String t, double px, {double ls = 0, double? maxW}) =>
      _t(t, AppType.mono(px, color: ink, spacing: ls, height: 1.0), maxW: maxW);

  String get _place => Countries.placeLabel(trip);
  bool get _hasCity => trip.city != null && trip.city!.trim().isNotEmpty;
  String get _title => (_hasCity ? trip.city! : _place);

  /// Stars filled for the rating, centred on [c].
  void _stars(Canvas canvas, Offset c, double rad, {Color? color, bool left = false}) {
    final n = trip.rating.clamp(0, 5);
    if (n == 0) return;
    final step = rad * 2.6;
    final x0 = left ? c.dx + rad : c.dx - (n - 1) * step / 2;
    final fill = Paint()..color = color ?? ink;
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

  /// Centred column: text painters and an optional star row (null entry).
  void _column(Canvas canvas, Offset center, List<TextPainter?> items,
      {required double gap, required double starRad}) {
    var total = 0.0;
    for (final it in items) {
      total += it?.height ?? starRad * 2;
    }
    total += gap * (items.length - 1);
    var y = center.dy - total / 2;
    for (final it in items) {
      if (it != null) {
        it.paint(canvas, Offset(center.dx - it.width / 2, y));
        y += it.height + gap;
      } else {
        _stars(canvas, Offset(center.dx, y + starRad), starRad);
        y += starRad * 2 + gap;
      }
    }
  }

  void _body(Canvas canvas, int h) {
    if (trip.flagStamp && trip.countryCode != null) {
      _flagCard(canvas);
      return;
    }
    switch (trip.stampStyle.abs() % 6) {
      case 0:
        _circle(canvas, labels.entry, dashedInner: false);
      case 1:
        _rect(canvas, h.isOdd ? labels.departure : labels.arrival);
      case 2:
        _diamond(canvas);
      case 3:
        _pill(canvas);
      case 4:
        _circle(canvas, labels.departure, dashedInner: true);
      default:
        _ticket(canvas, h);
    }
  }

  static String _flagEmoji(String code) => String.fromCharCodes(
      code.toUpperCase().codeUnits.map((c) => 0x1F1E6 + c - 0x41));

  // ---- styles -------------------------------------------------------------------

  /// Mock: 124px double-ring circle, ENTRADA / CITY / date / stars.
  void _circle(Canvas canvas, String word, {required bool dashedInner}) {
    final d = s * 0.94;
    final k = d / 124;
    final c = Offset(s / 2, s / 2);
    final R = d / 2;
    canvas.drawCircle(c, R - 1.5 * k, _stroke(3 * k));
    final inner = _stroke(1.5 * k);
    if (dashedInner) {
      paintDashed(canvas, Path()..addOval(Rect.fromCircle(center: c, radius: R - 8.75 * k)),
          inner, 4 * k, 3 * k);
    } else {
      canvas.drawCircle(c, R - 8.75 * k, inner);
    }
    final w = d * 0.66;
    _column(
        canvas,
        c,
        [
          _mono(word, 9 * k, ls: 2 * k, maxW: w),
          _disp(_title, 26 * k, maxW: w),
          _mono(labels.dateLong, 10 * k, maxW: w),
          if (trip.rating > 0) null,
        ],
        gap: 2.5 * k,
        starRad: 5 * k);
  }

  /// Mock: 132x92 green-ish box, label + rule, city in Anton, place · date.
  void _rect(Canvas canvas, String word) {
    final w = s * 0.94, h = w * 92 / 132, k = w / 132;
    final r = Rect.fromCenter(center: Offset(s / 2, s / 2), width: w, height: h);
    canvas.drawRRect(
        RRect.fromRectAndRadius(r.deflate(1.5 * k), Radius.circular(4 * k)), _stroke(3 * k));
    final x0 = r.left + 10 * k, x1 = r.right - 10 * k;
    var y = r.top + 8 * k;
    final label = _mono(word, 9 * k, ls: 2 * k);
    label.paint(canvas, Offset(x0, y));
    final n = trip.rating.clamp(0, 5);
    if (n > 0) {
      final rad = 3.4 * k, step = rad * 2.6;
      final sw0 = (n - 1) * step + rad * 2;
      if (x0 + label.width + 8 * k < x1 - sw0) {
        _stars(canvas, Offset(x1 - sw0, y + label.height / 2), rad, left: true);
      }
    }
    y += label.height + 3 * k;
    canvas.drawLine(Offset(x0, y), Offset(x1, y), _stroke(1.5 * k));
    y += 4 * k;
    final city = _disp(_title, 25 * k, maxW: x1 - x0);
    city.paint(canvas, Offset(x0, y + 1 * k));
    y += city.height + 6 * k;
    final sub = _hasCity ? '${_place.toUpperCase()} · ${labels.dateShort}' : labels.dateLong;
    _mono(sub, 10 * k, maxW: x1 - x0).paint(canvas, Offset(x0, y));
  }

  /// Flag card: bordered card, flag block on the left, city + country + date.
  void _flagCard(Canvas canvas) {
    final w = s * 0.94, h = w * 100 / 132, k = w / 132;
    final r = Rect.fromCenter(center: Offset(s / 2, s / 2), width: w, height: h);
    canvas.drawRRect(
        RRect.fromRectAndRadius(r.deflate(1 * k), Radius.circular(4 * k)), _stroke(2 * k));
    final blockW = 53 * k, blockH = h - 12 * k;
    final bh = min(blockH, blockW * 0.68);
    // Text first, so the flag + text group can be centred in the card.
    final avail = r.width - 14 * k - blockW - 9 * k;
    final title = _disp(_title, 20 * k, maxW: avail);
    final c1 = _hasCity ? _place.toUpperCase() : '';
    final lines = [
      title,
      if (c1.isNotEmpty) _mono(c1, 9 * k, maxW: avail),
      _mono(labels.dateLong, 9 * k, maxW: avail),
    ];
    final textW = lines.fold<double>(0, (a, t) => max(a, t.width));
    final groupW = blockW + 9 * k + textW;
    final left = r.center.dx - groupW / 2;
    final block = Rect.fromLTWH(left, r.center.dy - bh / 2, blockW, bh);
    // Flag glyph cropped into the block (the emoji is wider than tall).
    canvas.save();
    canvas.clipRect(block);
    final fs = blockW * 1.07;
    final tp = TextPainter(
      text: TextSpan(text: _flagEmoji(trip.countryCode!), style: TextStyle(fontSize: fs, height: 1)),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    // The emoji glyph sits high in its text box: nudge it down to the block centre.
    tp.paint(
        canvas,
        Offset(block.center.dx - tp.width / 2,
            block.center.dy - tp.height / 2 + blockW * 0.063));
    canvas.restore();
    final x0 = block.right + 9 * k;
    var total = lines.fold<double>(0, (a, t) => a + t.height) + 3 * k * (lines.length - 1);
    final star = trip.rating > 0 ? 9 * k : 0.0;
    total += star == 0 ? 0 : star + 3 * k;
    var y = r.center.dy - total / 2;
    for (final l in lines) {
      l.paint(canvas, Offset(x0, y));
      y += l.height + 3 * k;
    }
    _stars(canvas, Offset(x0, y + star / 2), 4 * k, color: AppColors.stampRed, left: true);
  }

  /// Mock: square rotated 45deg, CITY in Anton, PLACE · MMM YY.
  void _diamond(Canvas canvas) {
    final a = s * 0.66;
    final c = Offset(s / 2, s / 2);
    final k = a / 116;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(pi / 4);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: a - 3 * k, height: a - 3 * k),
            Radius.circular(6 * k)),
        _stroke(3 * k));
    canvas.restore();
    final w = a * 0.82;
    _column(
        canvas,
        c,
        [
          _disp(_title, 22 * k * 1.15, maxW: w),
          _mono(_hasCity ? '${_place.toUpperCase()} · ${labels.monthYear}' : labels.dateLong,
              9 * k * 1.15,
              maxW: w),
          if (trip.rating > 0) null,
        ],
        gap: 3 * k,
        starRad: 4.2 * k);
  }

  /// Mock: 150x76 pill with a double rule, city in Anton, place · date.
  void _pill(Canvas canvas) {
    final w = s * 0.94, h = w * 76 / 150, k = w / 150;
    final r = Rect.fromCenter(center: Offset(s / 2, s / 2), width: w, height: h);
    final rr = RRect.fromRectAndRadius(r.deflate(0.5 * k), Radius.circular(h / 2));
    canvas.drawRRect(rr, _stroke(1.1 * k));
    canvas.drawRRect(rr.deflate(2 * k), _stroke(1.1 * k));
    canvas.drawRRect(rr.deflate(4 * k), _stroke(1.1 * k));
    final iw = w * 0.74;
    _column(
        canvas,
        r.center,
        [
          _disp(_title, 22 * k, maxW: iw),
          _mono(
              _hasCity ? '${_place.toUpperCase()} · ${labels.dateLong}' : labels.dateLong,
              9 * k,
              ls: 1.2 * k,
              maxW: iw),
          if (trip.rating > 0) null,
        ],
        gap: 3 * k,
        starRad: 3.6 * k);
  }

  /// Perforated ticket with a numbered stub.
  void _ticket(Canvas canvas, int h) {
    final w = s * 0.94, ht = w * 0.62, k = w / 150;
    final r = Rect.fromCenter(center: Offset(s / 2, s / 2), width: w, height: ht).deflate(1.5 * k);
    final n = 6 * k;
    final cr = 5 * k;
    final p = Path()
      ..moveTo(r.left + cr, r.top)
      ..lineTo(r.right - cr, r.top)
      ..quadraticBezierTo(r.right, r.top, r.right, r.top + cr)
      ..lineTo(r.right, r.center.dy - n)
      ..arcToPoint(Offset(r.right, r.center.dy + n), radius: Radius.circular(n), clockwise: false)
      ..lineTo(r.right, r.bottom - cr)
      ..quadraticBezierTo(r.right, r.bottom, r.right - cr, r.bottom)
      ..lineTo(r.left + cr, r.bottom)
      ..quadraticBezierTo(r.left, r.bottom, r.left, r.bottom - cr)
      ..lineTo(r.left, r.center.dy + n)
      ..arcToPoint(Offset(r.left, r.center.dy - n), radius: Radius.circular(n), clockwise: false)
      ..lineTo(r.left, r.top + cr)
      ..quadraticBezierTo(r.left, r.top, r.left + cr, r.top)
      ..close();
    paintDashed(canvas, p, _stroke(2.4 * k)..strokeCap = StrokeCap.round, 6 * k, 3.4 * k);
    final stubX = r.left + 26 * k;
    paintDashed(
        canvas,
        Path()
          ..moveTo(stubX, r.top + 4 * k)
          ..lineTo(stubX, r.bottom - 4 * k),
        _stroke(1.2 * k),
        3 * k,
        2.4 * k);
    final no = _mono('No ${(h % 9000 + 1000)}', 7 * k, ls: 1.5 * k);
    canvas.save();
    canvas.translate(r.left + 13 * k, r.center.dy);
    canvas.rotate(-pi / 2);
    no.paint(canvas, Offset(-no.width / 2, -no.height / 2));
    canvas.restore();
    final cx = (stubX + r.right) / 2;
    final iw = r.right - stubX - 16 * k;
    _column(
        canvas,
        Offset(cx, r.center.dy),
        [
          _disp(_title, 24 * k, maxW: iw),
          _mono(_hasCity ? _place.toUpperCase() : labels.dateLong, 9 * k, maxW: iw),
          if (_hasCity) _mono(labels.dateLong, 9 * k, maxW: iw),
          if (trip.rating > 0) null,
        ],
        gap: 3 * k,
        starRad: 4 * k);
  }

  @override
  bool shouldRepaint(StampPainter old) =>
      old.spread != spread ||
      old.labels != labels ||
      old.trip.id != trip.id ||
      old.trip.inkIndex != trip.inkIndex ||
      old.trip.place != trip.place ||
      old.trip.city != trip.city ||
      old.trip.date != trip.date ||
      old.trip.rating != trip.rating ||
      old.trip.stampStyle != trip.stampStyle ||
      old.trip.flagStamp != trip.flagStamp ||
      old.trip.countryCode != trip.countryCode;
}

/// Five small stars, [rating] filled and the rest outlined.
class StarRow extends StatelessWidget {
  final int rating;
  final double size;
  final Color color;
  final bool hollowRest;
  const StarRow(this.rating,
      {super.key, this.size = 10, this.color = AppColors.stampRed, this.hollowRest = true});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(size * 5 + size * 0.35 * 4, size),
        painter: _StarRowPainter(rating.clamp(0, 5), color, hollowRest),
      );
}

class _StarRowPainter extends CustomPainter {
  final int n;
  final Color color;
  final bool hollow;
  const _StarRowPainter(this.n, this.color, this.hollow);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height / 2;
    final step = r * 2.7;
    for (var i = 0; i < 5; i++) {
      final filled = i < n;
      if (!filled && !hollow) continue;
      final p = Path();
      final o = Offset(r + i * step, r);
      for (var k = 0; k < 10; k++) {
        final a = -pi / 2 + k * pi / 5;
        final rr = k.isEven ? r : r * 0.45;
        final pt = o + Offset(cos(a), sin(a)) * rr;
        k == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
      }
      p.close();
      if (filled) {
        canvas.drawPath(p, Paint()..color = color);
      } else {
        canvas.drawPath(
            p,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.9
              ..strokeJoin = StrokeJoin.round
              ..color = color.withValues(alpha: 0.7));
      }
    }
  }

  @override
  bool shouldRepaint(_StarRowPainter o) => o.n != n || o.color != color || o.hollow != hollow;
}
