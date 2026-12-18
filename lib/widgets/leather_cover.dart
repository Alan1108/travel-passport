import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import '../models/models.dart';
import '../screens/pages/book_data.dart';
import '../theme/tokens.dart';
import '../theme/type.dart';
import 'dot_emblem.dart';

/// Front of the passport book (mock 01 Portada). Sizes itself to the given
/// constraints, keeping the book at a 0.72 aspect and leaving room for the
/// stickers peeking out around it.
///
/// [stampCount] / [routeTo] only feed the peeking stickers (barcode ticket,
/// boarding pass).
class LeatherCover extends StatelessWidget {
  final PassportProfile profile;
  final bool showStickers;
  final int stampCount;
  final String? routeTo;
  const LeatherCover({
    super.key,
    required this.profile,
    this.showStickers = true,
    this.stampCount = 0,
    this.routeTo,
  });

  static const aspect = 0.72;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final availW = c.hasBoundedWidth ? c.maxWidth : 360.0;
      final availH = c.hasBoundedHeight ? c.maxHeight : 560.0;
      // Stickers need room: ~12% above, ~8% below and ~14% to the right.
      final kw = showStickers ? 0.74 : 1.0;
      final kh = showStickers ? 0.80 : 1.0;
      final bw = math.min(availW * kw, availH * kh * aspect);
      final bh = bw / aspect;
      final color = CoverPalette
          .covers[profile.coverColor.clamp(0, CoverPalette.covers.length - 1)];
      final w = availW.isFinite ? availW : bw;
      final h = availH.isFinite ? availH : bh;
      final left = (w - bw) / 2 - (showStickers ? bw * 0.03 : 0);
      final top = (h - bh) / 2 + (showStickers ? bh * 0.03 : 0);
      final s = bw / 280;
      final id = passportId(profile);
      final home = (profile.homeCity ?? '').trim();
      final from = home.isEmpty ? 'UTO' : codeOf(home);
      return SizedBox(
        width: w,
        height: h,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (showStickers) ...[
              // Postcard peeking out of the top.
              Positioned(
                left: left + bw * 0.36,
                top: top - bh * 0.11,
                child: Transform.rotate(
                  angle: -4 * math.pi / 180,
                  child: _Postcard(
                      s: s,
                      place: home.isEmpty
                          ? context.tr('book.cover.world')
                          : home.toUpperCase()),
                ),
              ),
              // Boarding pass peeking out of the right edge.
              Positioned(
                left: left + bw - 26 * s,
                top: top + bh * 0.65,
                child: Transform.rotate(
                  angle: 8 * math.pi / 180,
                  child: _Ticket(
                      s: s,
                      route: '$from → ${routeTo ?? '???'}',
                      seat: context.tr('book.cover.seat')),
                ),
              ),
            ],
            Positioned(
              left: left,
              top: top,
              width: bw,
              height: bh,
              child: _Book(profile, color, bw),
            ),
            if (showStickers)
              // Barcode ticket tucked over the bottom edge.
              Positioned(
                left: left + bw * 0.32,
                top: top + bh - 14 * s,
                child: Transform.rotate(
                  angle: 2 * math.pi / 180,
                  child: _BarcodeTicket(
                      s: s,
                      label: context.tr('book.cover.ticket',
                          count: stampCount, args: {'id': id})),
                ),
              ),
          ],
        ),
      );
    });
  }

  static String codeOf(String city) {
    final c = stripAccents(city.toUpperCase()).replaceAll(RegExp(r'[^A-Z]'), '');
    return (c.isEmpty ? 'UTO' : c.padRight(3, 'X')).substring(0, 3);
  }
}

class _Book extends StatelessWidget {
  final PassportProfile profile;
  final CoverColor color;
  final double w;
  const _Book(this.profile, this.color, this.w);

  @override
  Widget build(BuildContext context) {
    final s = w / 280;
    final radius = BorderRadius.only(
      topLeft: Radius.circular(6 * s),
      bottomLeft: Radius.circular(6 * s),
      topRight: Radius.circular(16 * s),
      bottomRight: Radius.circular(16 * s),
    );
    final navy = profile.coverColor == 0;
    final ink = navy ? const Color(0xFFE8E2D0) : AppColors.foil;
    final soft = navy ? AppColors.indigoPale : AppColors.foil.withValues(alpha: 0.8);
    final spine = 18 * s;
    final country = homeCountryName(profile) ?? profile.subtitle;
    final emblem = 150 * s;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
              color: const Color(0xAA000000),
              blurRadius: 40 * s,
              offset: Offset(0, 24 * s)),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color.base, color.dark],
                ),
              ),
            ),
            RepaintBoundary(
              child: CustomPaint(
                painter: _GrainPainter(color.dark, w),
                isComplex: true,
              ),
            ),
            // Spine band
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: spine,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color.dark,
                  boxShadow: const [
                    BoxShadow(color: Color(0x55000000), offset: Offset(-2, 0), blurRadius: 4)
                  ],
                ),
              ),
            ),
            CustomPaint(painter: _StitchPainter(w, spine, ink)),
            // Header: country left, year right.
            Positioned(
              left: 40 * s,
              right: 22 * s,
              top: 30 * s,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(country.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.mono(10 * s, color: soft, spacing: 1.5 * s)),
                  ),
                  SizedBox(width: 6 * s),
                  Text('${profile.year}',
                      style: AppType.mono(10 * s, color: soft, spacing: 1.5 * s)),
                ],
              ),
            ),
            // Title
            Positioned(
              left: 40 * s,
              right: 22 * s,
              top: 52 * s,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  profile.title.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: AppType.display(38 * s, color: ink, spacing: 1 * s, height: 1.0),
                ),
              ),
            ),
            // Emblem centred on the home location.
            Positioned(
              left: 40 * s,
              right: 22 * s,
              top: 138 * s,
              height: emblem,
              child: Center(
                child: DotEmblem(
                  size: emblem,
                  lat: profile.hasHome ? profile.homeLat : null,
                  lon: profile.hasHome ? profile.homeLon : null,
                ),
              ),
            ),
            // Owner
            Positioned(
              left: 26 * s,
              right: 10 * s,
              bottom: 30 * s,
              child: Text(
                profile.ownerName.toUpperCase(),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.label(12 * s, color: soft, spacing: 3 * s),
              ),
            ),
            // Soft light across the leather
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.07),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.22),
                    ],
                    stops: const [0, 0.45, 1],
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: const Color(0x12FFFFFF), width: 1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Procedural pebbled-leather grain. Seeded so it is stable, and wrapped in a
/// RepaintBoundary so it is rasterised once.
class _GrainPainter extends CustomPainter {
  final Color dark;
  final double w;
  _GrainPainter(this.dark, this.w);

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(1108);
    final unit = size.width / 300;
    final count = (size.width * size.height / (5.5 * unit * unit)).round();
    final shade = Paint()..style = PaintingStyle.stroke;
    final hi = Paint()..style = PaintingStyle.stroke;
    for (var i = 0; i < count; i++) {
      final pos = Offset(
          rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      final r = (1.1 + rnd.nextDouble() * 1.7) * unit;
      shade
        ..strokeWidth = 0.9 * unit
        ..color = Colors.black.withValues(alpha: 0.10 + rnd.nextDouble() * 0.12);
      hi
        ..strokeWidth = 0.8 * unit
        ..color = Colors.white.withValues(alpha: 0.04 + rnd.nextDouble() * 0.07);
      final rect = Rect.fromCircle(center: pos, radius: r);
      // shadow on lower-right rim, highlight on upper-left rim
      canvas.drawArc(rect, -0.2, 2.3, false, shade);
      canvas.drawArc(rect, 2.9, 2.5, false, hi);
    }
  }

  @override
  bool shouldRepaint(covariant _GrainPainter old) =>
      old.dark != dark || old.w != w;
}

class _StitchPainter extends CustomPainter {
  final double w;
  final double spine;
  final Color color;
  _StitchPainter(this.w, this.spine, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final s = w / 280;
    final rr = RRect.fromLTRBAndCorners(
      spine + 8 * s,
      10 * s,
      size.width - 10 * s,
      size.height - 10 * s,
      topLeft: Radius.circular(4 * s),
      bottomLeft: Radius.circular(4 * s),
      topRight: Radius.circular(10 * s),
      bottomRight: Radius.circular(10 * s),
    );
    final path = Path()..addRRect(rr);
    final dash = 5 * s, gap = 4 * s;
    final fg = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * s
      ..strokeCap = StrokeCap.round;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, math.min(d + dash, m.length)), fg);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StitchPainter old) => old.w != w;
}

class _Postcard extends StatelessWidget {
  final double s;
  final String place;
  const _Postcard({required this.s, required this.place});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110 * s,
      height: 74 * s,
      padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 8 * s),
      decoration: BoxDecoration(
        color: const Color(0xFF8B5E5A),
        borderRadius: BorderRadius.circular(3 * s),
        boxShadow: [
          BoxShadow(
              color: const Color(0x77000000),
              blurRadius: 14 * s,
              offset: Offset(0, 6 * s)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('book.cover.greetings'),
              style: AppType.serif(15 * s, color: AppColors.paperCream, italic: true, height: 1.1)),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(place,
                  maxLines: 1,
                  style: AppType.display(17 * s,
                      color: const Color(0xFFF7D9A8), spacing: 1 * s)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Ticket extends StatelessWidget {
  final double s;
  final String route, seat;
  const _Ticket({required this.s, required this.route, required this.seat});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 66 * s,
      height: 92 * s,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.paperCream,
        borderRadius: BorderRadius.circular(6 * s),
        boxShadow: [
          BoxShadow(
              color: const Color(0x77000000),
              blurRadius: 14 * s,
              offset: Offset(0, 6 * s)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 30 * s, color: AppColors.coral),
          Padding(
            padding: EdgeInsets.all(6 * s),
            child: Text('$route\n$seat',
                maxLines: 2,
                overflow: TextOverflow.clip,
                style: AppType.mono(9 * s, spacing: 0, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class _BarcodeTicket extends StatelessWidget {
  final double s;
  final String label;
  const _BarcodeTicket({required this.s, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100 * s,
      height: 46 * s,
      padding: EdgeInsets.fromLTRB(8 * s, 6 * s, 8 * s, 4 * s),
      decoration: BoxDecoration(
        color: AppColors.paperCream,
        borderRadius: BorderRadius.circular(3 * s),
        boxShadow: [
          BoxShadow(
              color: const Color(0x66000000),
              blurRadius: 12 * s,
              offset: Offset(0, 6 * s)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: CustomPaint(painter: _BarcodePainter(), size: Size.infinite),
          ),
          SizedBox(height: 2 * s),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(label, style: AppType.mono(7 * s, spacing: 0)),
          ),
        ],
      ),
    );
  }
}

class _BarcodePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(5);
    final p = Paint()..color = AppColors.ink;
    var x = 0.0;
    while (x < size.width) {
      final bw = 1 + rnd.nextInt(3) * 1.1;
      canvas.drawRect(Rect.fromLTWH(x, 0, math.min(bw, size.width - x), size.height), p);
      x += bw + 1 + rnd.nextInt(3) * 1.0;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
