import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/passport_stats.dart';
import '../data/passport_store.dart';
import '../widgets/book/open_book.dart';
import '../widgets/leather_cover.dart';
import '../widgets/mat_background.dart';
import '../widgets/tilt.dart';
import '../widgets/ui/ui.dart';
import 'add_trip_screen.dart';
import 'map_screen.dart';
import 'pages/book_data.dart';
import 'pages/countries_page.dart';
import 'pages/final_page.dart';
import 'pages/holder_page.dart';
import 'pages/visa_page.dart';
import 'pages/year_page.dart';
import 'share_screen.dart';

// Debug aids: --dart-define=DEBUG_PAGE=2 opens the book on page 2,
// DEBUG_TURN=0.5 freezes a forward turn mid-curl, DEBUG_LANDSCAPE=true forces landscape.
const _dbgPage = int.fromEnvironment('DEBUG_PAGE', defaultValue: -1);
const _dbgTurn = String.fromEnvironment('DEBUG_TURN');
const _dbgLandscape = bool.fromEnvironment('DEBUG_LANDSCAPE');

class PagesScreen extends StatefulWidget {
  const PagesScreen({super.key});

  @override
  State<PagesScreen> createState() => _PagesScreenState();
}

class _PagesScreenState extends State<PagesScreen>
    with SingleTickerProviderStateMixin {
  final _ctrl = OpenBookController();
  // Zoom-in while the cover swings open (and zoom-out when closing).
  late final AnimationController _zoom = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
    value: _dbgPage >= 0 ? 1 : 0,
  );
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    if (_dbgLandscape) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
    // The cover swings open on its spine (no fade): start closed, then open.
    if (_dbgPage < 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 380));
        if (!mounted) return;
        _zoom.forward();
        _ctrl.open();
      });
    }
    PassportStats.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
    IssuedAt.ensure().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    if (_dbgLandscape) {
      SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    }
    _ctrl.dispose();
    _zoom.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    // Close the cover on its spine first, then drop back to the cover screen.
    if (_ctrl.isOpen) {
      _zoom.reverse();
      await _ctrl.close();
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _add() async {
    final store = context.read<PassportStore>();
    final before = store.trips.map((t) => t.id).toSet();
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const AddTripScreen()));
    if (!mounted) return;
    final trips = store.trips;
    final i = trips.indexWhere((t) => !before.contains(t.id));
    if (i < 0) return;
    final plan = BookPlan.of(trips);
    // Let the book rebuild with its new page count first.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _ctrl.goToPage(plan.pageOfTrip(i)),
    );
  }

  void _share() =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const ShareScreen()));

  void _map() =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const MapScreen()));

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PassportStore>();
    final trips = store.trips;
    final plan = BookPlan.of(trips);
    final stats = PassportStats.from(store);
    final cc =
        CoverPalette.covers[store.profile.coverColor.clamp(
          0,
          CoverPalette.covers.length - 1,
        )];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: AppColors.night,
        body: MatBackground(
          leafShadows: false,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, c) {
                final land = c.maxWidth > c.maxHeight;
                return Stack(
                  children: [
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _zoom,
                        builder: (context, child) {
                          final t = Curves.easeInOutCubic.transform(
                            _zoom.value,
                          );
                          // Subtle lean with the phone once the book is open.
                          return TiltBuilder(
                            builder: (context, tilt, _) => Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, 0.0006)
                                ..scaleByDouble(
                                  0.8 + 0.2 * t,
                                  0.8 + 0.2 * t,
                                  1,
                                  1,
                                )
                                ..rotateX(tilt.dy * 0.03 * t)
                                ..rotateY(tilt.dx * 0.035 * t),
                              child: child,
                            ),
                          );
                        },
                        child: OpenBook(
                          controller: _ctrl,
                          pageCount: plan.length,
                          initialPage: max(0, _dbgPage),
                          startOpen: _dbgPage >= 0,
                          debugTurn: double.tryParse(_dbgTurn),
                          padding: land
                              ? const EdgeInsets.fromLTRB(64, 60, 64, 4)
                              : const EdgeInsets.fromLTRB(30, 64, 12, 92),
                          boardColor: cc.base,
                          boardDark: cc.dark,
                          cover: LeatherCover(
                            profile: store.profile,
                            showStickers: false,
                          ),
                          pageBuilder: (context, i, mode) =>
                              _buildPage(context, store, stats, plan, i, mode),
                        ),
                      ),
                    ),
                    // Bars fade in once the cover has swung open.
                    Positioned.fill(
                      child: ListenableBuilder(
                        listenable: _ctrl,
                        builder: (context, child) => IgnorePointer(
                          ignoring: !_ctrl.isOpen,
                          child: AnimatedOpacity(
                            opacity: _ctrl.isOpen ? 1 : 0,
                            duration: const Duration(milliseconds: 260),
                            child: child,
                          ),
                        ),
                        child: Stack(
                          children: [
                            // Top bar: close, page counter, globe (share on the year page).
                            Positioned(
                              left: 14,
                              right: 14,
                              top: 8,
                              child: ListenableBuilder(
                                listenable: _ctrl,
                                builder: (context, _) {
                                  final i = _ctrl.page.clamp(
                                    0,
                                    plan.length - 1,
                                  );
                                  final isYear =
                                      plan.pages[i].kind == BookKind.year;
                                  return Row(
                                    children: [
                                      RoundIconButton(
                                        AppIconName.close,
                                        semanticLabel: context.tr(
                                          'book.nav.close',
                                        ),
                                        onPressed: _close,
                                      ),
                                      const Spacer(),
                                      if (land) ...[
                                        PillButton(
                                          context.tr('book.newStamp'),
                                          compact: true,
                                          fullWidth: false,
                                          leadingIcon: AppIconName.addStamp,
                                          onPressed: _add,
                                        ),
                                        const SizedBox(width: 8),
                                      ],
                                      if (isYear)
                                        RoundIconButton(
                                          AppIconName.share,
                                          semanticLabel: context.tr(
                                            'book.nav.share',
                                          ),
                                          onPressed: _share,
                                        )
                                      else
                                        RoundIconButton(
                                          AppIconName.globe,
                                          semanticLabel: context.tr(
                                            'book.nav.globe',
                                          ),
                                          onPressed: _map,
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                            ListenableBuilder(
                              listenable: _ctrl,
                              builder: (context, _) {
                                final i = _ctrl.page.clamp(0, plan.length - 1);
                                final onCountries =
                                    plan.pages[i].kind == BookKind.countries;
                                final prev = RoundIconButton(
                                  AppIconName.chevronLeft,
                                  size: 48,
                                  iconSize: 22,
                                  semanticLabel: context.tr('book.nav.prev'),
                                  onPressed: _ctrl.canPrev ? _ctrl.prev : null,
                                );
                                final next = RoundIconButton(
                                  AppIconName.chevronRight,
                                  size: 48,
                                  iconSize: 22,
                                  semanticLabel: context.tr('book.nav.next'),
                                  onPressed: _ctrl.canNext ? _ctrl.next : null,
                                );
                                if (land) {
                                  return Stack(
                                    children: [
                                      Positioned(
                                        left: 10,
                                        top: 0,
                                        bottom: 0,
                                        child: Center(child: prev),
                                      ),
                                      Positioned(
                                        right: 10,
                                        top: 0,
                                        bottom: 0,
                                        child: Center(child: next),
                                      ),
                                    ],
                                  );
                                }
                                return Positioned(
                                  left: 14,
                                  right: 14,
                                  bottom: 16,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      prev,
                                      Flexible(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(27),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Color(0x66000000),
                                                  blurRadius: 18,
                                                  offset: Offset(0, 8),
                                                ),
                                              ],
                                            ),
                                            child: IntrinsicWidth(
                                              child: PillButton(
                                                context.tr('book.newStamp'),
                                                fullWidth: false,
                                                variant: onCountries
                                                    ? PillVariant.cream
                                                    : PillVariant.coral,
                                                leadingIcon:
                                                    AppIconName.addStamp,
                                                onPressed: _add,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      next,
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPage(
    BuildContext context,
    PassportStore store,
    PassportStats stats,
    BookPlan plan,
    int i,
    PageMode mode,
  ) {
    if (i < 0 || i >= plan.length) return const SizedBox.shrink();
    final spec = plan.pages[i];
    final n = i + 1;
    switch (spec.kind) {
      case BookKind.holder:
        return HolderPage(
          pageNumber: n,
          profile: store.profile,
          stats: stats,
          onSaveProfile: store.saveProfile,
        );
      case BookKind.countries:
        return CountriesPage(pageNumber: n, stats: stats);
      case BookKind.visa:
        return VisaPage(
          pageNumber: n,
          trips: spec.trips,
          showAddSlot: spec.lastVisa,
          mode: mode,
          onAdd: _add,
        );
      case BookKind.year:
        return YearPage(pageNumber: n, year: spec.year!, stats: stats);
      case BookKind.finale:
        return FinalPage(pageNumber: n, profile: store.profile, stats: stats);
    }
  }
}
