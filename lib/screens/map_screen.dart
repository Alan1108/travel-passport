import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/passport_store.dart';
import '../models/models.dart';
import '../theme/tokens.dart';
import '../widgets/mat_background.dart';
import '../widgets/world_map.dart';
import 'add_trip_screen.dart';
import 'trip_detail_screen.dart';

const int _kCountryTotal = 195;

const _months = [
  'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
  'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'
];

String _fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}';

TextStyle _label(double size, {Color color = AppColors.ink, double ls = 1.6}) =>
    GoogleFonts.archivoNarrow(
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: ls,
        color: color);

TextStyle _typed(double size, {Color color = AppColors.ink}) =>
    GoogleFonts.specialElite(fontSize: size, color: color, height: 1.25);

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PassportStore>();
    final visited = store.visitedCodes;
    final n = visited.length;
    final pct = (n / _kCountryTotal).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: AppColors.matDeep,
      body: MatBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: AppColors.foil),
                    tooltip: 'Back',
                  ),
                  const SizedBox(width: 4),
                  Text('WORLD MAP',
                      style: _label(15, color: AppColors.foil, ls: 3)),
                ]),
                const SizedBox(height: 12),
                _Stats(count: n, pct: pct),
                const SizedBox(height: 16),
                _MapCard(
                  visited: visited,
                  onTap: (code) => _onCountry(context, code),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  const Icon(Icons.pinch_rounded,
                      size: 14, color: AppColors.foil),
                  const SizedBox(width: 6),
                  Text('Pinch to zoom, drag to pan, tap a country.',
                      style: _label(12, color: AppColors.foil, ls: 0.6)
                          .copyWith(fontWeight: FontWeight.w500)),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onCountry(BuildContext context, String code) async {
    final name = await WorldMap.nameOf(code) ?? code;
    if (!context.mounted) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _CountrySheet(code: code, fallbackName: name),
    );
  }
}

class _Stats extends StatelessWidget {
  final int count;
  final double pct;
  const _Stats({required this.count, required this.pct});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('$count',
                style: GoogleFonts.archivoNarrow(
                    fontSize: 56,
                    height: 0.9,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('of $_kCountryTotal countries',
                  style: _label(18, color: AppColors.foil, ls: 0.8)),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('${(pct * 100).toStringAsFixed(pct < 0.1 ? 1 : 0)}%',
                  style: _typed(20, color: AppColors.foil)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Semantics(
          label: 'Explored $count of $_kCountryTotal countries',
          child: SizedBox(
            height: 26,
            width: double.infinity,
            child: CustomPaint(painter: _RulerPainter(pct)),
          ),
        ),
      ],
    );
  }
}

/// Progress bar drawn like a wooden/paper ruler with tick marks.
class _RulerPainter extends CustomPainter {
  final double pct;
  _RulerPainter(this.pct);

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
        Offset.zero & size, const Radius.circular(3));
    canvas.drawRRect(r, Paint()..color = AppColors.paper);
    canvas.save();
    canvas.clipRRect(r);
    final fillW = size.width * pct;
    canvas.drawRect(Rect.fromLTWH(0, 0, fillW, size.height),
        Paint()..color = AppColors.inkRed.withValues(alpha: 0.88));
    final tick = Paint()
      ..color = AppColors.ink.withValues(alpha: 0.75)
      ..strokeWidth = 1;
    const steps = 50;
    for (var i = 0; i <= steps; i++) {
      final x = size.width * i / steps;
      final h = i % 10 == 0
          ? size.height * 0.6
          : i % 5 == 0
              ? size.height * 0.4
              : size.height * 0.22;
      canvas.drawLine(Offset(x, size.height), Offset(x, size.height - h), tick);
    }
    canvas.restore();
    // end-of-progress marker
    final mx = fillW.clamp(1.5, size.width - 1.5);
    canvas.drawRect(Rect.fromLTWH(mx - 1.5, 0, 3, size.height),
        Paint()..color = AppColors.ink);
  }

  @override
  bool shouldRepaint(_RulerPainter old) => old.pct != pct;
}

class _MapCard extends StatelessWidget {
  final Set<String> visited;
  final void Function(String) onTap;
  const _MapCard({required this.visited, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.paperEdge, width: 1.5),
        boxShadow: const [
          BoxShadow(
              color: Color(0x55000000), blurRadius: 14, offset: Offset(0, 6)),
        ],
      ),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, 6),
          child: Row(children: [
            Text('PLANISPHERE', style: _label(11, ls: 2.4)),
            const Spacer(),
            Text('SCALE 1:110M',
                style: _label(11, color: AppColors.ink.withValues(alpha: 0.55))),
          ]),
        ),
        Container(
          decoration: BoxDecoration(
            border: Border.all(
                color: AppColors.ink.withValues(alpha: 0.5), width: 1),
            color: const Color(0xFFF8F2E4),
          ),
          child: ClipRect(
            child: WorldMap(visited: visited, onTap: onTap),
          ),
        ),
      ]),
    );
  }
}

class _CountrySheet extends StatelessWidget {
  final String code;
  final String fallbackName;
  const _CountrySheet({required this.code, required this.fallbackName});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PassportStore>();
    final trips =
        store.trips.where((t) => t.countryCode == code).toList().reversed.toList();
    final name = fallbackName;
    final isVisited = trips.isNotEmpty;

    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
      decoration: const BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.paperEdge,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 14),
              Text(isVisited ? 'STAMPED' : 'NOT YET VISITED',
                  style: _label(11,
                      color: isVisited ? AppColors.inkRed : AppColors.ink
                          .withValues(alpha: 0.55),
                      ls: 2.4)),
              const SizedBox(height: 2),
              Text(name.toUpperCase(),
                  style: GoogleFonts.archivoNarrow(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink)),
              const SizedBox(height: 10),
              if (isVisited)
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: trips.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: AppColors.paperEdge),
                    itemBuilder: (context, i) => _TripRow(trip: trips[i]),
                  ),
                )
              else ...[
                Text('No stamp from here yet.', style: _typed(15)),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.inkRed,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4)),
                    ),
                    onPressed: () {
                      final nav = Navigator.of(context);
                      nav.pop();
                      nav.push(MaterialPageRoute<void>(
                          builder: (_) => const AddTripScreen()));
                    },
                    icon: const Icon(Icons.approval_rounded),
                    label: Text('ADD STAMP', style: _label(15, color: Colors.white, ls: 2)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TripRow extends StatelessWidget {
  final Trip trip;
  const _TripRow({required this.trip});

  @override
  Widget build(BuildContext context) {
    final sub = [
      if (trip.city != null && trip.city!.isNotEmpty) trip.city!,
      _fmtDate(trip.date),
    ].join('  -  ');
    return InkWell(
      onTap: () {
        final nav = Navigator.of(context);
        nav.pop();
        nav.push(MaterialPageRoute<void>(
            builder: (_) => TripDetailScreen(trip: trip)));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(trip.place, style: _typed(17)),
                const SizedBox(height: 2),
                Text(sub,
                    style: _label(12,
                        color: AppColors.ink.withValues(alpha: 0.6), ls: 1)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded,
              color: AppColors.ink.withValues(alpha: 0.5)),
        ]),
      ),
    );
  }
}
