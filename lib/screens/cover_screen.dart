import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/passport_stats.dart';
import '../data/passport_store.dart';
import '../widgets/leather_cover.dart';
import '../widgets/mat_background.dart';
import '../widgets/tilt.dart';
import '../widgets/ui/ui.dart';
import 'cover_editor_screen.dart';
import 'map_screen.dart';
import 'pages/book_data.dart';
import 'share_screen.dart';

class CoverScreen extends StatefulWidget {
  final VoidCallback onOpen;
  const CoverScreen({super.key, required this.onOpen});

  @override
  State<CoverScreen> createState() => _CoverScreenState();
}

class _CoverScreenState extends State<CoverScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    IssuedAt.ensure();
    PassportStats.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
    // Debug aid: --dart-define=DEBUG_PAGE=n jumps straight into the open book.
    if (const int.fromEnvironment('DEBUG_PAGE', defaultValue: -1) >= 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onOpen());
    }
  }

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  void _push(Widget w) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PassportStore>();
    final stats = PassportStats.from(store);
    final profile = store.profile;
    // Dissolve while the book screen comes in (and back in when it closes).
    final under =
        ModalRoute.of(context)?.secondaryAnimation ?? kAlwaysDismissedAnimation;
    final fade = ReverseAnimation(
      CurvedAnimation(parent: under, curve: const Interval(0.0, 0.7)),
    );
    final theme = profile.tableTheme.clamp(0, TableThemes.names.length - 1);
    final caption = '${context.tr('onb.table.$theme')} · ${profile.year}'
        .toUpperCase();
    final last = stats.lastTrip;
    final routeTo = last == null
        ? null
        : LeatherCover.codeOf(
            (last.city?.trim().isNotEmpty ?? false) ? last.city! : last.place,
          );
    return Scaffold(
      backgroundColor: AppColors.night,
      body: MatBackground(
        leafShadows: false,
        child: SafeArea(
          child: FadeTransition(
            opacity: fade,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                  child: Row(
                    children: [
                      RoundIconButton(
                        AppIconName.globe,
                        semanticLabel: context.tr('book.nav.globe'),
                        onPressed: () => _push(const MapScreen()),
                      ),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            caption,
                            style: AppType.mono(
                              11,
                              color: AppColors.onNightMuted,
                              spacing: 2,
                            ),
                          ),
                        ),
                      ),
                      RoundIconButton(
                        AppIconName.settings,
                        semanticLabel: context.tr('book.nav.settings'),
                        onPressed: () => _push(const CoverEditorScreen()),
                      ),
                      const SizedBox(width: 8),
                      RoundIconButton(
                        AppIconName.share,
                        semanticLabel: context.tr('book.nav.share'),
                        onPressed: () => _push(const ShareScreen()),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: AnimatedBuilder(
                      animation: _idle,
                      builder: (context, child) {
                        final t =
                            Curves.easeInOut.transform(_idle.value) * 2 - 1;
                        // The idle float plus the phone's tilt (gyro/accelerometer):
                        // the passport leans and shifts as the phone moves.
                        return TiltBuilder(
                          builder: (context, tilt, _) => Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.0008)
                              ..translateByDouble(
                                tilt.dx * -14,
                                t * -6 + tilt.dy * 10,
                                0,
                                1,
                              )
                              ..rotateX(t * 0.025 + tilt.dy * 0.3)
                              ..rotateY(t * 0.035 + tilt.dx * 0.38)
                              ..rotateZ(math.sin(t) * 0.006),
                            child: child,
                          ),
                        );
                      },
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.onOpen,
                        child: Semantics(
                          button: true,
                          label: context.tr('book.cover.openAria'),
                          child: Hero(
                            tag: 'passport-book',
                            child: LeatherCover(
                              profile: profile,
                              stampCount: stats.tripCount,
                              routeTo: routeTo,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _StatsTrio(stats: stats),
                const SizedBox(height: 14),
                IntrinsicWidth(
                  child: PillButton(
                    context.tr('book.cover.open'),
                    variant: PillVariant.cream,
                    fullWidth: false,
                    trailingIcon: AppIconName.forward,
                    onPressed: widget.onOpen,
                  ),
                ),
                const SizedBox(height: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatsTrio extends StatelessWidget {
  final PassportStats stats;
  const _StatsTrio({required this.stats});

  @override
  Widget build(BuildContext context) {
    Widget item(int n, String key) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$n', style: AppType.display(26, color: AppColors.onNight)),
        const SizedBox(height: 2),
        Text(
          context.tr(key, count: n),
          style: AppType.mono(10, color: AppColors.onNightMuted, spacing: 1.5),
        ),
      ],
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          item(stats.countryCount, 'book.cover.countries'),
          const SizedBox(width: 28),
          item(stats.tripCount, 'book.cover.stamps'),
          const SizedBox(width: 28),
          item(stats.continentCount, 'book.cover.continents'),
        ],
      ),
    );
  }
}
