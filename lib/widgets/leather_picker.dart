import 'package:flutter/material.dart';

import 'ui/ui.dart';

/// Pebbled-leather texture (mock `.lth`): base colour + two dot layers.
class LeatherTexturePainter extends CustomPainter {
  final Color base;
  const LeatherTexturePainter(this.base);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = base);
    final light = Paint()..color = const Color(0x14FFFFFF);
    final dark = Paint()..color = const Color(0x26000000);
    for (double y = 1.5; y < size.height; y += 5) {
      for (double x = 1.5; x < size.width; x += 5) {
        canvas.drawCircle(Offset(x, y), 0.9, light);
      }
    }
    for (double y = 4.2; y < size.height; y += 7) {
      for (double x = 4.9; x < size.width; x += 7) {
        canvas.drawCircle(Offset(x, y), 1.0, dark);
      }
    }
  }

  @override
  bool shouldRepaint(LeatherTexturePainter o) => o.base != base;
}

/// A leather-textured box (cover swatches, previews).
class LeatherBox extends StatelessWidget {
  final Color base;
  final Color? spine;
  final double spineWidth;
  final BorderRadius radius;
  final Widget? child;
  const LeatherBox({
    super.key,
    required this.base,
    this.spine,
    this.spineWidth = 6,
    this.radius = const BorderRadius.only(
        topLeft: Radius.circular(2),
        bottomLeft: Radius.circular(2),
        topRight: Radius.circular(8),
        bottomRight: Radius.circular(8)),
    this.child,
  });

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: radius,
        child: Stack(fit: StackFit.expand, children: [
          RepaintBoundary(child: CustomPaint(painter: LeatherTexturePainter(base))),
          if (spine != null)
            Positioned(left: 0, top: 0, bottom: 0, width: spineWidth, child: ColoredBox(color: spine!)),
          ?child,
        ]),
      );
}

String coverLabelKey(int i) => 'onb.cover.$i';
String tableLabelKey(int t) => 'onb.table.$t';

/// Row of the five leather swatches (NAVY / BURDEOS / BOSQUE / NEGRO /
/// MOSTAZA = [CoverPalette]) as in onboarding mock 04.
class LeatherSwatches extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final Color ringBase;
  const LeatherSwatches(
      {super.key,
      required this.value,
      required this.onChanged,
      this.ringBase = AppColors.paperCream});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < CoverPalette.covers.length; i++)
          Pressable(
            onTap: () => onChanged(i),
            semanticLabel: context.tr(coverLabelKey(i)),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 48,
                  height: 66,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(2),
                        bottomLeft: Radius.circular(2),
                        topRight: Radius.circular(8),
                        bottomRight: Radius.circular(8)),
                    boxShadow: i == value
                        ? [
                            const BoxShadow(color: AppColors.ink, spreadRadius: 5),
                            BoxShadow(color: ringBase, spreadRadius: 3),
                          ]
                        : const [],
                  ),
                  child: LeatherBox(
                      base: CoverPalette.covers[i].base, spine: const Color(0x40000000)),
                ),
                const SizedBox(height: 6),
                Text(context.tr(coverLabelKey(i)).toUpperCase(),
                    style: AppType.mono(9, color: AppColors.ink, spacing: 0.5)),
              ]),
            ),
          ),
      ],
    );
  }
}

/// The three table surfaces as cards (Night flight / Escritorio nogal /
/// Tapete de corte), mock 04.
class TableChoiceCards extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final Color ringBase;
  const TableChoiceCards(
      {super.key,
      required this.value,
      required this.onChanged,
      this.ringBase = AppColors.paperCream});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      for (final t in TableThemes.order) ...[
        Expanded(
          child: Pressable(
            onTap: () => onChanged(t),
            semanticLabel: context.tr(tableLabelKey(t)),
            child: Column(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                height: 64,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: TableThemes.previews[t]),
                  boxShadow: t == value
                      ? [
                          const BoxShadow(color: AppColors.ink, spreadRadius: 5),
                          BoxShadow(color: ringBase, spreadRadius: 3),
                        ]
                      : const [],
                ),
              ),
              const SizedBox(height: 10),
              Text(context.tr(tableLabelKey(t)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.body(12, color: AppColors.ink)),
            ]),
          ),
        ),
        if (t != TableThemes.order.last) const SizedBox(width: 10),
      ],
    ]);
  }
}
