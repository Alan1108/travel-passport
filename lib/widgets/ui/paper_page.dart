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

/// Dot grid (4px) + very faint graph-paper lines (every 24px).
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
  }

  @override
  bool shouldRepaint(PaperTexturePainter o) => false;
}
