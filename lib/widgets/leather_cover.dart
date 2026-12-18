import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../theme/tokens.dart';
import 'dot_emblem.dart';

/// Front of the passport book. Sizes itself to the given constraints,
/// keeping a 0.72 aspect, leaving room for stickers peeking from behind.
class LeatherCover extends StatelessWidget {
  final PassportProfile profile;
  final bool showStickers;
  const LeatherCover({super.key, required this.profile, this.showStickers = true});

  static const aspect = 0.72;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final availW = c.hasBoundedWidth ? c.maxWidth : 360.0;
      final availH = c.hasBoundedHeight ? c.maxHeight : 560.0;
      final k = showStickers ? 0.84 : 1.0;
      final bw = math.min(availW * k, availH * k * aspect);
      final bh = bw / aspect;
      final color = CoverPalette
          .covers[profile.coverColor.clamp(0, CoverPalette.covers.length - 1)];
      return SizedBox(
        width: availW.isFinite ? availW : bw,
        height: availH.isFinite ? availH : bh,
        child: Center(
          child: SizedBox(
            width: showStickers ? bw / k : bw,
            height: showStickers ? bh / k : bh,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                if (showStickers) ..._stickers(bw, bh),
                SizedBox(width: bw, height: bh, child: _Book(profile, color, bw)),
              ],
            ),
          ),
        ),
      );
    });
  }

  List<Widget> _stickers(double bw, double bh) {
    return [
      // Postcard peeking out of the bottom-right.
      Positioned(
        right: -bw * 0.02,
        bottom: -bh * 0.01,
        child: Transform.rotate(
          angle: 0.16,
          child: _Postcard(width: bw * 0.52),
        ),
      ),
      // Barcode ticket peeking out of the top-left.
      Positioned(
        left: -bw * 0.0,
        top: bh * 0.0,
        child: Transform.rotate(
          angle: -0.2,
          child: _Ticket(width: bw * 0.5),
        ),
      ),
    ];
  }
}

class _Book extends StatelessWidget {
  final PassportProfile profile;
  final CoverColor color;
  final double w;
  const _Book(this.profile, this.color, this.w);

  @override
  Widget build(BuildContext context) {
    final h = w / LeatherCover.aspect;
    final radius = BorderRadius.circular(w * 0.07);
    final ink = AppColors.foil;
    final spine = w * 0.13;
    final label = GoogleFonts.archivoNarrow(
      color: ink.withValues(alpha: 0.85),
      fontSize: w * 0.034,
      fontWeight: FontWeight.w700,
      letterSpacing: w * 0.007,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.38),
              blurRadius: w * 0.08,
              offset: Offset(w * 0.035, w * 0.05)),
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: w * 0.012,
              offset: Offset(w * 0.006, w * 0.012)),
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
                  gradient: LinearGradient(colors: [
                    Colors.black.withValues(alpha: 0.38),
                    Colors.black.withValues(alpha: 0.22),
                    Colors.black.withValues(alpha: 0.05),
                  ], stops: const [0, 0.7, 1]),
                ),
              ),
            ),
            // crease highlight + shadow at the hinge
            Positioned(
              left: spine - w * 0.012,
              top: 0,
              bottom: 0,
              width: w * 0.024,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    Colors.black.withValues(alpha: 0.35),
                    Colors.white.withValues(alpha: 0.10),
                  ]),
                ),
              ),
            ),
            // elastic strap
            Positioned(
              left: spine * 0.42,
              top: 0,
              bottom: 0,
              width: w * 0.026,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.34),
                  border: Border.symmetric(
                    vertical: BorderSide(
                        color: Colors.white.withValues(alpha: 0.06),
                        width: 0.8),
                  ),
                ),
              ),
            ),
            CustomPaint(painter: _StitchPainter(w, spine, ink)),
            // Content
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                    spine + w * 0.09, h * 0.07, w * 0.095, h * 0.075),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(profile.subtitle.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: label),
                        ),
                        SizedBox(width: w * 0.03),
                        Text('${profile.year}', style: label),
                      ],
                    ),
                    SizedBox(height: h * 0.04),
                    Flexible(
                      flex: 0,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.topLeft,
                        child: Text(
                          profile.title.toUpperCase(),
                          style: GoogleFonts.anton(
                            color: ink,
                            fontSize: w * 0.175,
                            height: 0.96,
                            letterSpacing: -w * 0.002,
                            shadows: [
                              Shadow(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  offset: Offset(0, w * 0.004),
                                  blurRadius: w * 0.006),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: h * 0.02),
                        child: LayoutBuilder(
                          builder: (context, c) {
                            final d = (c.maxWidth < c.maxHeight
                                    ? c.maxWidth
                                    : c.maxHeight) *
                                0.92;
                            return Center(child: DotEmblem(size: d));
                          },
                        ),
                      ),
                    ),
                    Text(
                      profile.ownerName.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: label.copyWith(
                          fontSize: w * 0.04,
                          letterSpacing: w * 0.016,
                          color: ink),
                    ),
                  ],
                ),
              ),
            ),
            // Diagonal soft light/shadow
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.10),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.32),
                    ],
                    stops: const [0, 0.42, 1],
                  ),
                ),
              ),
            ),
            // edge bevel
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                      color: Colors.black.withValues(alpha: 0.35), width: 1.2),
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
    final inset = w * 0.036;
    final rr = RRect.fromRectAndRadius(
        Rect.fromLTWH(inset, inset, size.width - inset * 2, size.height - inset * 2),
        Radius.circular(w * 0.05));
    final path = Path()..addRRect(rr);
    final dash = w * 0.016, gap = w * 0.011;
    final fg = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.0065
      ..strokeCap = StrokeCap.round;
    final sh = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.0065
      ..strokeCap = StrokeCap.round;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        final seg = m.extractPath(d, math.min(d + dash, m.length));
        canvas.drawPath(seg.shift(Offset(0, w * 0.0055)), sh);
        canvas.drawPath(seg, fg);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StitchPainter old) => old.w != w;
}

class _Postcard extends StatelessWidget {
  final double width;
  const _Postcard({required this.width});

  @override
  Widget build(BuildContext context) {
    final h = width * 0.66;
    return Container(
      width: width,
      height: h,
      decoration: BoxDecoration(
        color: const Color(0xFFF1E7CF),
        borderRadius: BorderRadius.circular(2),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: width * 0.05,
              offset: Offset(0, width * 0.02)),
        ],
      ),
      padding: EdgeInsets.all(width * 0.05),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('GREETINGS',
                    style: GoogleFonts.anton(
                        color: const Color(0xFFB02A2A),
                        fontSize: width * 0.13,
                        height: 1)),
                Text('FROM',
                    style: GoogleFonts.archivoNarrow(
                        color: AppColors.ink,
                        fontSize: width * 0.07,
                        fontWeight: FontWeight.w700,
                        letterSpacing: width * 0.02)),
              ],
            ),
          ),
          Container(
            width: width * 0.16,
            height: width * 0.2,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.ink.withValues(alpha: 0.5), width: 1),
              color: AppColors.inkGreen.withValues(alpha: 0.18),
            ),
          ),
        ],
      ),
    );
  }
}

class _Ticket extends StatelessWidget {
  final double width;
  const _Ticket({required this.width});

  @override
  Widget build(BuildContext context) {
    final h = width * 0.44;
    return Container(
      width: width,
      height: h,
      padding: EdgeInsets.all(width * 0.045),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F3EA),
        borderRadius: BorderRadius.circular(3),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: width * 0.05,
              offset: Offset(0, width * 0.02)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('BOARDING PASS',
              style: GoogleFonts.archivoNarrow(
                  color: AppColors.ink,
                  fontSize: width * 0.055,
                  fontWeight: FontWeight.w700,
                  letterSpacing: width * 0.01)),
          SizedBox(height: width * 0.02),
          Expanded(
            child: CustomPaint(
                painter: _BarcodePainter(), size: Size.infinite),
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
      final bw = 1 + rnd.nextInt(3) * 1.2;
      canvas.drawRect(Rect.fromLTWH(x, 0, bw, size.height), p);
      x += bw + 1 + rnd.nextInt(3) * 1.1;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
