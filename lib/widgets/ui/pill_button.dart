import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../theme/type.dart';
import 'app_icons.dart';
import 'pressable.dart';

enum PillVariant {
  /// Coral fill, ink text (Compartir imagen).
  coral,
  /// Gold gradient with soft shadow (primary onboarding CTA: EMPEZAR).
  gold,
  /// Cream fill, ink text.
  cream,
  /// Ink/navy fill, cream text (on paper pages).
  navy,
}

/// Pill CTA: Archivo Narrow 700 caps, letter-spacing 2 (mock: 54px tall, r27,
/// 15px). Label is uppercased automatically.
///
///   PillButton('Empezar', variant: PillVariant.gold, trailingIcon: AppIconName.forward, onPressed: next)
///   PillButton('Compartir imagen', leadingIcon: AppIconName.share, onPressed: share)
///   PillButton('Guardar', variant: PillVariant.navy, fullWidth: false, compact: true, onPressed: save)
class PillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final PillVariant variant;
  final AppIconName? leadingIcon;
  final AppIconName? trailingIcon;
  final bool fullWidth;
  /// 44px tall, 13px text (secondary actions).
  final bool compact;
  const PillButton(this.label,
      {super.key,
      required this.onPressed,
      this.variant = PillVariant.coral,
      this.leadingIcon,
      this.trailingIcon,
      this.fullWidth = true,
      this.compact = false});

  @override
  Widget build(BuildContext context) {
    final h = compact ? 44.0 : 54.0;
    Color fg = AppColors.ink;
    BoxDecoration deco;
    switch (variant) {
      case PillVariant.coral:
        deco = BoxDecoration(
            color: AppColors.coral, borderRadius: BorderRadius.circular(h / 2));
      case PillVariant.gold:
        deco = BoxDecoration(
          borderRadius: BorderRadius.circular(h / 2),
          gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFF2C969), Color(0xFFC9962F)]),
          boxShadow: const [
            BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 8))
          ],
        );
      case PillVariant.cream:
        deco = BoxDecoration(
            color: AppColors.paperCream, borderRadius: BorderRadius.circular(h / 2));
      case PillVariant.navy:
        fg = AppColors.paperCream;
        deco = BoxDecoration(
            color: AppColors.ink, borderRadius: BorderRadius.circular(h / 2));
    }
    final isz = compact ? 16.0 : 18.0;
    final content = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leadingIcon != null) ...[
          AppIcon(leadingIcon!, size: isz + 2, color: fg),
          const SizedBox(width: 10),
        ],
        Flexible(
          child: Text(label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.label(compact ? 13 : 15, color: fg, spacing: 2)),
        ),
        if (trailingIcon != null) ...[
          const SizedBox(width: 10),
          AppIcon(trailingIcon!, size: isz, color: fg),
        ],
      ],
    );
    return Pressable(
      onTap: onPressed,
      semanticLabel: label,
      child: Opacity(
        opacity: onPressed == null ? 0.4 : 1,
        child: Container(
          height: h,
          padding: EdgeInsets.symmetric(horizontal: compact ? 18 : 28),
          decoration: deco,
          alignment: Alignment.center,
          child: content,
        ),
      ),
    );
  }
}
