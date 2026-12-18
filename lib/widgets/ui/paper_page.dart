import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../theme/type.dart';

/// A flat "book page" for 2D screens: cream paper with a fine dot/graph
/// texture, left-edge binding shade, rounded outer corners and the indigo
/// page-block offset shadow seen in the mocks (block peeks 6px right / 6px
/// down). Fills its parent; put it in a Padding / Expanded.
///
///   PaperPage(
///     number: '01', title: 'TITULAR', trailing: 'TP-0042',
///     child: ...)                                  // header row + content
///   PaperPage(color: AppColors.coral, onColor: AppColors.ink,
///     badgeColor: AppColors.ink, number: '02', title: 'DÓNDE HAS ESTADO', child: ...)
///   PaperPage(color: AppColors.indigo, texture: false, ...)
///
/// Content padding default: fromLTRB(30, 22, 22, 20) (spine side is larger).
class PaperPage extends StatelessWidget {
  final Widget child;
  final String? number;
  final String? title;
  final String? trailing;
  final Color color;
  /// Text colour of the header row.
  final Color onColor;
  /// Pill behind [number]; defaults to ink (or cream on dark pages).
  final Color? badgeColor;
  /// Colour of the page block peeking out behind the page (null = none).
  final Color? blockColor;
  final bool texture;
  final EdgeInsets padding;
  const PaperPage({
    super.key,
    required this.child,
    this.number,
    this.title,
    this.trailing,
    this.color = AppColors.paperCream,
    this.onColor = AppColors.ink,
    this.badgeColor,
    this.blockColor = AppColors.spine,
    this.texture = true,
    this.padding = const EdgeInsets.fromLTRB(30, 22, 22, 20),
  });

  @override
  Widget build(BuildContext context) {
    final hasHeader = number != null || title != null || trailing != null;
    final dark = onColor.computeLuminance() > 0.5;
    final badge = badgeColor ?? (dark ? AppColors.paperCream : AppColors.ink);
    final badgeText = badge.computeLuminance() > 0.5 ? color : AppColors.paperCream;
    final headerMuted = dark ? onColor : AppColors.mutedInk;
    return Stack(children: [
      if (blockColor != null)
        Positioned.fill(
          top: 4,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: blockColor,
              borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  bottomLeft: Radius.circular(4),
                  topRight: Radius.circular(14),
                  bottomRight: Radius.circular(14)),
              boxShadow: AppShadows.lift,
            ),
          ),
        ),
      Positioned.fill(
        right: blockColor != null ? 6 : 0,
        bottom: blockColor != null ? 6 : 0,
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(2),
              bottomLeft: Radius.circular(2),
              topRight: Radius.circular(AppSpace.pageRadius),
              bottomRight: Radius.circular(AppSpace.pageRadius)),
          child: Stack(fit: StackFit.expand, children: [
            ColoredBox(color: color),
            if (texture)
              const RepaintBoundary(
                  child: CustomPaint(painter: PaperTexturePainter())),
            // Spine shade (inset 14px 0 18px -12px).
            const Positioned(
              left: 0, top: 0, bottom: 0, width: 30,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      colors: [Color(0x1F000000), Color(0x00000000)]),
                ),
              ),
            ),
            Padding(
              padding: padding,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (hasHeader)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              if (number != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                      color: badge,
                                      borderRadius: BorderRadius.circular(10)),
                                  child: Text(number!,
                                      style: AppType.mono(10,
                                          color: badgeText, spacing: 1.5)),
                                ),
                              if (number != null && title != null)
                                const SizedBox(width: 8),
                              if (title != null)
                                Flexible(
                                  child: Text(title!.toUpperCase(),
                                      overflow: TextOverflow.ellipsis,
                                      style: AppType.mono(10,
                                          color: onColor, spacing: 1.5)),
                                ),
                            ]),
                          ),
                          if (trailing != null)
                            Text(trailing!.toUpperCase(),
                                style: AppType.mono(10,
                                    color: headerMuted, spacing: 1.5)),
                        ]),
                  ),
                Expanded(child: child),
              ]),
            ),
          ]),
        ),
      ),
    ]);
  }
}

/// Paper texture: dot grid (4px), faint graph lines, a fine passport-style
/// guilloche (interlaced wavy lines), paper fibres and speckles, and a soft
/// warm vignette. Deterministic (seeded) and painted once per size.
class PaperTexturePainter extends CustomPainter {
  const PaperTexturePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final dots = Paint()..color = const Color(0x0A000000);
    for (double y = 2; y < size.height; y += 4) {
      for (double x = 2; x < size.width; x += 4) {
        canvas.drawCircle(Offset(x, y), 0.6, dots);
      }
    }
    final grid = Paint()
      ..color = const Color(0x0F4B55D6)
      ..strokeWidth = 0.5;
    for (double x = 0; x < size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    // Guilloche: two families of sine waves that interlace into a woven band
    // pattern, like the security background on real passport pages.
    final wave = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.55
      ..color = const Color(0x0C3A479C);
    final wave2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.55
      ..color = const Color(0x0AB02A2A);
    const gap = 7.0;
    var i = 0;
    for (double y = -10; y < size.height + 10; y += gap, i++) {
      for (final second in const [false, true]) {
        final path = Path();
        final amp = 5.0 + (i % 5);
        final freq = (second ? 0.045 : 0.032);
        final phase = i * 0.55 + (second ? 1.7 : 0.0);
        for (double x = 0; x <= size.width + 8; x += 8) {
          final yy = y + amp * math.sin(x * freq + phase);
          x == 0 ? path.moveTo(x, yy) : path.lineTo(x, yy);
        }
        canvas.drawPath(path, second ? wave2 : wave);
      }
    }

    // Paper fibres and speckles.
    final rnd = math.Random(41);
    final fibre = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5
      ..strokeCap = StrokeCap.round;
    final n = (size.width * size.height / 900).clamp(80, 520).toInt();
    for (var k = 0; k < n; k++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final len = 3 + rnd.nextDouble() * 9;
      final ang = rnd.nextDouble() * math.pi;
      fibre.color = (rnd.nextBool() ? const Color(0xFF8A7650) : const Color(0xFFFFFFFF))
          .withValues(alpha: 0.05 + rnd.nextDouble() * 0.06);
      final c = Offset(math.cos(ang) * len, math.sin(ang) * len);
      final bend = Offset(-c.dy, c.dx) * (rnd.nextDouble() - 0.5) * 0.6;
      canvas.drawPath(
          Path()
            ..moveTo(x, y)
            ..quadraticBezierTo(x + c.dx / 2 + bend.dx, y + c.dy / 2 + bend.dy, x + c.dx, y + c.dy),
          fibre);
    }
    final fleck = Paint();
    for (var k = 0; k < n ~/ 2; k++) {
      fleck.color = const Color(0xFF6B5B3A).withValues(alpha: 0.05 + rnd.nextDouble() * 0.07);
      canvas.drawCircle(Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
          0.35 + rnd.nextDouble() * 0.6, fleck);
    }

    // Warm aged edges.
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 1.05,
          colors: const [Color(0x00000000), Color(0x14705A2A)],
          stops: const [0.62, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(PaperTexturePainter o) => false;
}
