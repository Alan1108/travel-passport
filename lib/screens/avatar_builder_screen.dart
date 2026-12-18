import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/avatar.dart';
import '../widgets/avatar/avatar_builder.dart';
import '../widgets/ui/ui.dart';

/// Full-screen passport-photo builder. Pops with the chosen [AvatarConfig]
/// when saved, or null when closed without saving.
class AvatarBuilderScreen extends StatefulWidget {
  final AvatarConfig? initial;
  const AvatarBuilderScreen({super.key, this.initial});

  /// Opens the builder. [initial] null starts from a random character so the
  /// first preview is never blank.
  static Future<AvatarConfig?> open(BuildContext context, {AvatarConfig? initial}) {
    return Navigator.of(context).push<AvatarConfig>(PageRouteBuilder(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, _, _) => AvatarBuilderScreen(initial: initial),
      transitionsBuilder: (ctx, a, _, child) {
        if (MediaQuery.of(ctx).disableAnimations) return child;
        return FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.04), end: Offset.zero)
                .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
            child: child,
          ),
        );
      },
    ));
  }

  @override
  State<AvatarBuilderScreen> createState() => _AvatarBuilderScreenState();
}

class _AvatarBuilderScreenState extends State<AvatarBuilderScreen> {
  late AvatarConfig _c = widget.initial ?? AvatarConfig.random();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.night,
      body: NightBackdrop(
        animate: false,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
                child: Row(
                  children: [
                    RoundIconButton(AppIconName.close,
                        semanticLabel: context.tr('onb.builder.closeNoSave'),
                        onPressed: () => Navigator.of(context).pop()),
                    Expanded(
                      child: Text(context.tr('onb.builder.title'),
                          textAlign: TextAlign.center,
                          style: AppType.display(22,
                              color: AppColors.paperCream, spacing: 2)),
                    ),
                    PillButton(context.tr('common.save'),
                        variant: PillVariant.gold,
                        fullWidth: false,
                        compact: true,
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          Navigator.of(context).pop(_c);
                        }),
                  ],
                ),
              ),
              Expanded(
                child: AvatarBuilder(
                  initial: _c,
                  onChanged: (c) => _c = c,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
