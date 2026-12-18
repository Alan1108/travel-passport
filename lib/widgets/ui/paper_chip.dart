import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../theme/type.dart';
import 'app_icons.dart';
import 'pressable.dart';

/// Dashed rounded-rect outline painter (chips, empty slots).
class DashedRRectPainter extends CustomPainter {
  final Color color;
  final double radius, strokeWidth, dash, gap;
  const DashedRRectPainter(
      {required this.color,
      this.radius = 16,
      this.strokeWidth = 1.5,
      this.dash = 4,
      this.gap = 3});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(strokeWidth / 2), Radius.circular(radius)));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = color;
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += dash + gap) {
        canvas.drawPath(m.extractPath(d, d + dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedRRectPainter o) =>
      o.color != color || o.radius != radius || o.dash != dash || o.gap != gap;
}

/// Tag chip on paper. [selected]: filled ink-navy; otherwise dashed outline.
/// [PaperChip.add] is the dashed "+ etiqueta" chip.
///
///   PaperChip('#templos', selected: true, onTap: toggle)
///   PaperChip.add('etiqueta', onTap: addTag)
class PaperChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool _add;
  final VoidCallback? onTap;
  const PaperChip(this.label, {super.key, this.selected = false, this.onTap})
      : _add = false;
  const PaperChip.add(this.label, {super.key, this.onTap})
      : selected = false,
        _add = true;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.paperCream : AppColors.ink;
    final text = Text(label,
        style: AppType.body(13, color: fg, weight: FontWeight.w600, height: 1));
    final inner = Row(mainAxisSize: MainAxisSize.min, children: [
      if (_add) ...[
        AppIcon(AppIconName.add, size: 14, color: fg),
        const SizedBox(width: 4),
      ],
      text,
    ]);
    final chip = selected
        ? Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
                color: AppColors.ink, borderRadius: BorderRadius.circular(16)),
            child: Center(widthFactor: 1, child: inner))
        : CustomPaint(
            painter: const DashedRRectPainter(color: Color(0x771E2447)),
            child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Center(widthFactor: 1, child: inner)));
    return Pressable(
        onTap: onTap, semanticLabel: label, child: chip);
  }
}
