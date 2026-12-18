import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'app_icons.dart';
import 'pressable.dart';

enum RoundIconVariant {
  /// Navy translucent fill + thin light border (top bars over night).
  dark,
  /// Cream fill, ink icon.
  cream,
  /// Coral fill, ink icon.
  coral,
  /// Transparent, 1.5px ink outline (top bars over paper, e.g. Nuevo sello cancel).
  outline,
  /// Solid ink fill, cream icon (confirm check on paper).
  ink,
}

/// 44px circle icon button (mock top bars). [semanticLabel] is required for a11y.
///
///   RoundIconButton(AppIconName.close, semanticLabel: 'Cerrar', onPressed: pop)
///   RoundIconButton(AppIconName.check, variant: RoundIconVariant.ink, ...)
class RoundIconButton extends StatelessWidget {
  final AppIconName icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final RoundIconVariant variant;
  final double size;
  final double iconSize;
  const RoundIconButton(this.icon,
      {super.key,
      required this.onPressed,
      required this.semanticLabel,
      this.variant = RoundIconVariant.dark,
      this.size = 44,
      this.iconSize = 20});

  @override
  Widget build(BuildContext context) {
    late final Color bg, fg;
    BoxBorder? border;
    switch (variant) {
      case RoundIconVariant.dark:
        bg = AppColors.navyGlass;
        fg = AppColors.onNight;
        border = Border.all(color: AppColors.hairlineNight);
      case RoundIconVariant.cream:
        bg = AppColors.paperCream;
        fg = AppColors.ink;
      case RoundIconVariant.coral:
        bg = AppColors.coral;
        fg = AppColors.ink;
      case RoundIconVariant.outline:
        bg = Colors.transparent;
        fg = AppColors.ink;
        border = Border.all(color: const Color(0x331E2447), width: 1.5);
      case RoundIconVariant.ink:
        bg = AppColors.ink;
        fg = AppColors.paperCream;
    }
    return Pressable(
      onTap: onPressed,
      semanticLabel: semanticLabel,
      child: Opacity(
        opacity: onPressed == null ? 0.4 : 1,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: border),
          alignment: Alignment.center,
          child: AppIcon(icon, size: iconSize, color: fg),
        ),
      ),
    );
  }
}
