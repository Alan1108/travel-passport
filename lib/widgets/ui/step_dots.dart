import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/tokens.dart';
import '../../theme/type.dart';

/// Gold progress dots + "PASO 2 DE 6" caption (onboarding top bar).
/// [step] is 1-based. Done dots 8px gold, current 22px gold pill, rest faint.
///
///   StepDots(step: 2)            // total defaults to 6
class StepDots extends StatelessWidget {
  final int step;
  final int total;
  final bool showCaption;
  const StepDots({super.key, required this.step, this.total = 6, this.showCaption = true});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.tr('common.stepOf', args: {'n': step, 'total': total}),
      child: ExcludeSemantics(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 1; i <= total; i++)
              Padding(
                padding: EdgeInsets.only(left: i == 1 ? 0 : 5),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  width: i == step ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                      color: i <= step ? AppColors.gold : const Color(0x33FFFFFF),
                      borderRadius: BorderRadius.circular(4)),
                ),
              ),
          ]),
          if (showCaption) ...[
            const SizedBox(height: 6),
            Text(context.tr('common.stepOf', args: {'n': step, 'total': total}),
                style: AppType.mono(10, color: AppColors.onNightMuted, spacing: 2)),
          ],
        ]),
      ),
    );
  }
}
