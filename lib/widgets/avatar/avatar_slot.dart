import 'package:flutter/material.dart';

import '../../models/avatar.dart';
import '../../l10n/l10n.dart';
import '../../theme/tokens.dart';
import '../../theme/type.dart';
import '../ui/app_icons.dart';
import 'avatar_view.dart';

/// The passport photo slot: the avatar when set, otherwise a dashed
/// "ADD YOUR PHOTO" placeholder. Tapping either calls [onTap].
class AvatarSlot extends StatelessWidget {
  final AvatarConfig? config;
  final double width;
  final VoidCallback onTap;
  /// Placeholder drawn in cream (for use on the indigo holder-page block).
  final bool dark;
  const AvatarSlot(
      {super.key,
      required this.config,
      required this.width,
      required this.onTap,
      this.dark = false});

  @override
  Widget build(BuildContext context) {
    final h = width * kAvatarH / kAvatarW;
    final cfg = config;
    return Semantics(
      button: true,
      label: cfg == null ? 'Add your photo' : 'Edit your photo',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: h,
          child: cfg != null
              ? AvatarView(config: cfg, size: width)
              : CustomPaint(
                  painter: DashedFramePainter(
                      (dark ? AppColors.paperCream : AppColors.ink)
                          .withValues(alpha: dark ? 0.6 : 0.5)),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(AppIconName.camera,
                            size: width * 0.3,
                            color: (dark ? AppColors.paperCream : AppColors.ink)
                                .withValues(alpha: 0.75)),
                        const SizedBox(height: 6),
                        Text(context.tr('book.holder.editPhoto').toUpperCase(),
                            textAlign: TextAlign.center,
                            style: AppType.mono((width * 0.09).clamp(8.0, 12.0),
                                spacing: 1,
                                color: (dark ? AppColors.paperCream : AppColors.ink)
                                    .withValues(alpha: 0.8))),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Dashed rectangle outline.
class DashedFramePainter extends CustomPainter {
  final Color color;
  DashedFramePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1), const Radius.circular(3)));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = color;
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, (d + 5).clamp(0, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedFramePainter old) => old.color != color;
}
