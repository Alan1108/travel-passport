import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/passport_store.dart';
import '../models/models.dart';
import '../theme/tokens.dart';
import '../widgets/mat_background.dart';
import '../widgets/paper_sheet.dart';
import '../widgets/stamp_widget.dart';
import 'add_trip_screen.dart';
import 'map_screen.dart';
import 'trip_detail_screen.dart';

const _perPage = 4;

class PagesScreen extends StatefulWidget {
  const PagesScreen({super.key});

  @override
  State<PagesScreen> createState() => _PagesScreenState();
}

class _PagesScreenState extends State<PagesScreen> {
  final _controller = PageController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final before = context.read<PassportStore>().trips.length;
    await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AddTripScreen()));
    if (!mounted) return;
    final after = context.read<PassportStore>().trips;
    if (after.length > before && _controller.hasClients) {
      final pages = 1 + max<int>(1, (after.length / _perPage).ceil());
      _controller.animateToPage(pages - 1,
          duration: const Duration(milliseconds: 650), curve: Curves.easeInOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PassportStore>();
    final trips = store.trips;
    final stampPages = max(1, (trips.length / _perPage).ceil());
    final total = 1 + stampPages;

    return Scaffold(
      backgroundColor: AppColors.matDeep,
      body: MatBackground(
        child: SafeArea(
          child: Column(
            children: [
              _TopBar(
                onBack: () => Navigator.of(context).maybePop(),
                onMap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const MapScreen())),
              ),
              Expanded(
                child: LayoutBuilder(builder: (context, c) {
                  final availH = c.maxHeight - 88;
                  final w = min(c.maxWidth - 28, availH * 0.72);
                  final h = w / 0.72;
                  return Align(
                    alignment: const Alignment(0, -0.2),
                    child: Hero(
                      tag: 'passport-book',
                      child: _Book(
                        width: w,
                        height: h,
                        child: PageView.builder(
                          controller: _controller,
                          itemCount: total,
                          itemBuilder: (context, i) => _TurningPage(
                            controller: _controller,
                            index: i,
                            child: i == 0
                                ? _DataPage(store: store, total: total)
                                : _StampPage(
                                    pageNo: i + 1,
                                    total: total,
                                    isLast: i == total - 1,
                                    store: store,
                                    trips: trips
                                        .skip((i - 1) * _perPage)
                                        .take(_perPage)
                                        .toList(),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _AddButton(onTap: _add),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onMap;
  const _TopBar({required this.onBack, required this.onMap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          _RoundBtn(icon: Icons.arrow_back_rounded, tooltip: 'Back', onTap: onBack),
          Expanded(
            child: Text('MY STAMPS',
                textAlign: TextAlign.center,
                style: PaperType.label(
                    size: 14, color: Colors.white, spacing: 4, weight: FontWeight.w800)),
          ),
          _RoundBtn(icon: Icons.public_rounded, tooltip: 'World map', onTap: onMap),
        ],
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _RoundBtn({required this.icon, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.matDeep.withValues(alpha: 0.75),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 26),
        decoration: BoxDecoration(
          color: AppColors.inkRed,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE9B8A8), width: 1.2),
          boxShadow: const [
            BoxShadow(color: Color(0x66000000), blurRadius: 14, offset: Offset(0, 6))
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.approval_rounded, color: AppColors.paper, size: 22),
            const SizedBox(width: 10),
            Text('ADD STAMP',
                style: PaperType.label(
                    size: 15, color: AppColors.paper, spacing: 2.4, weight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

/// The open booklet frame: shadow, page-block edge and spine crease.
class _Book extends StatelessWidget {
  final double width, height;
  final Widget child;
  const _Book({required this.width, required this.height, required this.child});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          // Page-block thickness peeking out on the right/bottom.
          for (var i = 3; i >= 1; i--)
            Positioned(
              left: 2.0 * i,
              top: 2.0 * i,
              right: -2.0 * i,
              bottom: -2.0 * i,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color.lerp(AppColors.paper, AppColors.paperEdge, i / 3),
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: i == 3
                      ? const [
                          BoxShadow(
                              color: Color(0x73000000), blurRadius: 24, offset: Offset(0, 14))
                        ]
                      : null,
                ),
              ),
            ),
          Positioned.fill(
            child: ClipRRect(borderRadius: BorderRadius.circular(6), child: child),
          ),
          // Spine crease.
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 22,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.28),
                      Colors.black.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Perspective page-turn: pages hinge on their inner edge and darken as they leave.
class _TurningPage extends StatelessWidget {
  final PageController controller;
  final int index;
  final Widget child;
  const _TurningPage({required this.controller, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        var page = 0.0;
        if (controller.hasClients && controller.position.haveDimensions) {
          page = controller.page ?? 0;
        }
        final d = (page - index).clamp(-1.0, 1.0); // >0 leaving left, <0 arriving
        final m = Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateY(d * 0.95);
        return Transform(
          transform: m,
          alignment: d > 0 ? Alignment.centerRight : Alignment.centerLeft,
          child: Stack(
            fit: StackFit.expand,
            children: [
              child!,
              if (d != 0)
                IgnorePointer(
                  child: ColoredBox(color: Colors.black.withValues(alpha: d.abs() * 0.32)),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------

class _Folio extends StatelessWidget {
  final int pageNo;
  final int total;
  const _Folio(this.pageNo, this.total);

  @override
  Widget build(BuildContext context) => Text(
        '$pageNo / $total',
        style: PaperType.label(
            size: 11, spacing: 2, color: AppColors.ink.withValues(alpha: 0.55)),
      );
}

class _DataPage extends StatelessWidget {
  final PassportStore store;
  final int total;
  const _DataPage({required this.store, required this.total});

  @override
  Widget build(BuildContext context) {
    final p = store.profile;
    final name = p.ownerName.trim().isEmpty ? 'YOUR NAME' : p.ownerName.trim();
    final parts = name.split(RegExp(r'\s+'));
    final given = parts.first.toUpperCase();
    final surname = parts.length > 1 ? parts.sublist(1).join(' ').toUpperCase() : '';
    final countries = store.visitedCodes.length;
    final trips = store.trips.length;

    return PaperSheet(
      seed: 11,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 22, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeader(left: 'HOLDER', right: 'TITULAR'),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 92,
                  height: 118,
                  decoration: BoxDecoration(
                    color: AppColors.ink.withValues(alpha: 0.06),
                    border: Border.all(color: AppColors.ink.withValues(alpha: 0.45)),
                  ),
                  alignment: Alignment.center,
                  child: Text(given.characters.first,
                      style: PaperType.typed(
                          size: 54, color: AppColors.ink.withValues(alpha: 0.35))),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Field('GIVEN NAME / NOMBRE', given),
                      if (surname.isNotEmpty) _Field('SURNAME / APELLIDOS', surname),
                      _Field('ISSUED / EXPEDIDO', '${p.year}'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Container(height: 0.8, color: AppColors.ink.withValues(alpha: 0.35)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _Stat(countries, 'COUNTRIES', 'PAÍSES')),
                Container(width: 0.8, height: 64, color: AppColors.ink.withValues(alpha: 0.3)),
                Expanded(child: _Stat(trips, 'TRIPS', 'VIAJES')),
              ],
            ),
            const SizedBox(height: 14),
            Container(height: 0.8, color: AppColors.ink.withValues(alpha: 0.35)),
            const Spacer(),
            Text(
              trips == 0
                  ? 'Valid for every place you have not been yet.'
                  : 'Valid for every place you can still reach.',
              textAlign: TextAlign.center,
              style: PaperType.typed(size: 14, color: AppColors.ink.withValues(alpha: 0.75)),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _Folio(1, total),
                Row(children: [
                  Text('TURN THE PAGE', style: PaperType.label(size: 10, spacing: 2,
                      color: AppColors.ink.withValues(alpha: 0.55))),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_right_alt_rounded, size: 16,
                      color: AppColors.ink.withValues(alpha: 0.55)),
                ]),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label, value;
  const _Field(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: PaperType.label(
                    size: 9.5, spacing: 1.4, color: AppColors.ink.withValues(alpha: 0.6))),
            const SizedBox(height: 2),
            Text(value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: PaperType.typed(size: 17)),
          ],
        ),
      );
}

class _Stat extends StatelessWidget {
  final int n;
  final String en, es;
  const _Stat(this.n, this.en, this.es);

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(n.toString().padLeft(2, '0'),
              style: PaperType.typed(size: 40, color: AppColors.inkRed)),
          Text('$en / $es',
              style: PaperType.label(size: 10, spacing: 1.6,
                  color: AppColors.ink.withValues(alpha: 0.7))),
        ],
      );
}

class _StampPage extends StatelessWidget {
  final int pageNo, total;
  final bool isLast;
  final PassportStore store;
  final List<Trip> trips;
  const _StampPage({
    required this.pageNo,
    required this.total,
    required this.isLast,
    required this.store,
    required this.trips,
  });

  @override
  Widget build(BuildContext context) {
    return PaperSheet(
      seed: pageNo * 7 + 3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 22, 18, 12),
        child: Column(
          children: [
            const PageHeader(),
            const SizedBox(height: 6),
            Expanded(
              child: trips.isEmpty
                  ? const _EmptyOutline()
                  : LayoutBuilder(builder: (context, c) => _scatter(context, c)),
            ),
            if (isLast) ...[
              const SizedBox(height: 6),
              _Mrz(store: store),
            ],
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerRight, child: _Folio(pageNo, total)),
          ],
        ),
      ),
    );
  }

  Widget _scatter(BuildContext context, BoxConstraints c) {
    final cw = c.maxWidth / 2;
    final ch = c.maxHeight / 2;
    final size = min(min(cw, ch) * 0.98, 190.0);
    return Stack(
      children: [
        for (var i = 0; i < trips.length; i++)
          Builder(builder: (context) {
            final t = trips[i];
            final r = Random(stampHash(t.id));
            final col = i % 2, row = i ~/ 2;
            final slackX = max(0.0, cw - size), slackY = max(0.0, ch - size);
            final x = col * cw + slackX * (0.1 + r.nextDouble() * 0.8);
            final y = row * ch + slackY * (0.1 + r.nextDouble() * 0.8);
            return Positioned(
              left: x,
              top: y,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => TripDetailScreen(trip: t))),
                child: StampWidget(trip: t, size: size, animate: true),
              ),
            );
          }),
      ],
    );
  }
}

class _EmptyOutline extends StatelessWidget {
  const _EmptyOutline();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 6),
      child: CustomPaint(
        painter: DashedRRectPainter(
            color: AppColors.inkRed.withValues(alpha: 0.65), radius: 18),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.rotate(
                  angle: -0.12,
                  child: Icon(Icons.approval_rounded, size: 46,
                      color: AppColors.inkRed.withValues(alpha: 0.5)),
                ),
                const SizedBox(height: 14),
                Text('Your first stamp\ngoes here',
                    textAlign: TextAlign.center,
                    style: PaperType.typed(size: 22, color: AppColors.inkRed)),
                const SizedBox(height: 10),
                Text(
                  'Back from somewhere good? Press Add stamp and ink it in.',
                  textAlign: TextAlign.center,
                  style: PaperType.body(
                      size: 14, color: AppColors.ink.withValues(alpha: 0.7)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Machine-readable zone strip.
class _Mrz extends StatelessWidget {
  final PassportStore store;
  const _Mrz({required this.store});

  String _pad(String s) => s.length >= 44 ? s.substring(0, 44) : s.padRight(44, '<');

  @override
  Widget build(BuildContext context) {
    final name = store.profile.ownerName
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z ]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '<<');
    final l1 = _pad('P<TRV${name.isEmpty ? 'TRAVELER' : name}');
    final l2 = _pad(
        'TP${store.profile.year}<${store.visitedCodes.length.toString().padLeft(3, '0')}C'
        '${store.trips.length.toString().padLeft(3, '0')}T<<');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.35),
        border: Border.symmetric(
            horizontal: BorderSide(color: AppColors.ink.withValues(alpha: 0.3), width: 0.8)),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l1, style: PaperType.mono(size: 15)),
            Text(l2, style: PaperType.mono(size: 15)),
          ],
        ),
      ),
    );
  }
}
