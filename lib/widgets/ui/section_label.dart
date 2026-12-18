import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../theme/type.dart';

/// Tiny Share Tech Mono caps label ("LUGAR", "TINTA"). Uppercases itself.
///
///   SectionLabel('Etiquetas')              // on paper
///   SectionLabel('Cuero', onDark: true)    // on night
class SectionLabel extends StatelessWidget {
  final String text;
  final bool onDark;
  final Color? color;
  final double size;
  const SectionLabel(this.text,
      {super.key, this.onDark = false, this.color, this.size = 10});

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: AppType.mono(size,
            color: color ?? (onDark ? AppColors.onNightMuted : AppColors.labelInk),
            spacing: 1.5),
      );
}
