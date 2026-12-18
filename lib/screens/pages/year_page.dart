import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/passport_stats.dart';
import '../../widgets/ui/ui.dart';

const _rot = [-8.0, 6.0, -4.0, 5.0, -10.0, 3.0, -6.0, 8.0, -3.0, 4.0, -7.0, 5.0];

/// 05 Tu año, sellado (indigo): month grid, summary sentence and km flown.
class YearPage extends StatelessWidget {
  final int pageNumber;
  final int year;
  final PassportStats stats;
  const YearPage(
      {super.key, required this.pageNumber, required this.year, required this.stats});

  String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  String _month(BuildContext context, int m) =>
      context.fmtDate(DateTime(year, m), pattern: 'MMMM');

  /// Returns (plain, emphasised) parts of the summary sentence.
  (String, String) _summary(BuildContext context) {
    final counts = stats.stampsByMonth(year);
    final total = counts.fold<int>(0, (a, b) => a + b);
    final active = stats.monthsActive(year);
    if (total == 0) return ('', '');
    final firstM = counts.indexWhere((c) => c > 0) + 1;
    if (active == 1) {
      if (total == 1) {
        return (
          context.tr('book.year.sumOne', args: {'month': _month(context, firstM)}),
          context.tr('book.year.sumOneEm')
        );
      }
      return (
        context.tr('book.year.sumBurst',
            args: {'month': _month(context, firstM), 'count': total}),
        context.tr('book.year.sumBurstEm')
      );
    }
    final plain = context.tr('book.year.sumMany',
        count: active, args: {'first': _month(context, firstM)});
    final peak = counts.reduce(math.max);
    final em = peak <= 1
        ? context.tr('book.year.even')
        : context.tr('book.year.busiest', args: {
            'month': _cap(_month(context, stats.busiestMonth(year)!)),
          });
    return (plain, em);
  }

  @override
  Widget build(BuildContext context) {
    final counts = stats.stampsByMonth(year);
    final total = counts.fold<int>(0, (a, b) => a + b);
    final busiest = stats.busiestMonth(year);
    final busiestCount = busiest == null ? 0 : counts[busiest - 1];
    final (plain, em) = _summary(context);
    final km = stats.kmFlown(year);
    final pct = km / PassportStats.worldLapKm * 100;
    final nf = NumberFormat.decimalPattern(context.lang);
    return PaperPage(
      number: pageNumber.toString().padLeft(2, '0'),
      title: context.tr('book.year.tag', args: {'year': year}),
      trailing: '$total',
      color: AppColors.indigo,
      onColor: AppColors.onNight,
      badgeColor: AppColors.paperCream,
      texture: false,
      blockColor: null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 308,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.tr('book.year.title'),
                    style: AppType.display(34,
                        color: AppColors.paperCream, height: 0.98)),
                const SizedBox(height: 10),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: plain),
                    TextSpan(text: em, style: const TextStyle(fontStyle: FontStyle.italic)),
                  ]),
                  style: AppType.serif(17, color: const Color(0xFFE3E6FF), height: 1.2),
                ),
                const SizedBox(height: 16),
                _MonthGrid(
                    year: year, counts: counts, busiest: busiest, busiestCount: busiestCount),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
              color: AppColors.paperCream, borderRadius: BorderRadius.circular(8)),
          clipBehavior: Clip.antiAlias,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              color: AppColors.mint,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(context.tr('book.year.km', args: {'year': year}),
                    style: AppType.mono(10, spacing: 1.5)),
                const AppIcon(AppIconName.trip, size: 13, color: AppColors.ink),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 11),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                      context.tr('book.year.kmValue',
                          args: {'km': nf.format(km.round())}),
                      style: AppType.display(30, height: 1)),
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: Container(
                    height: 10,
                    color: const Color(0x221E2447),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: (pct / 100).clamp(0.0, 1.0),
                      child: Container(color: AppColors.indigo),
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                    pct < 1
                        ? context.tr('book.year.lapZero')
                        : context.tr('book.year.lap', args: {'pct': pct.round()}),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.serif(15, height: 1.1)),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  final int year;
  final List<int> counts;
  final int? busiest;
  final int busiestCount;
  const _MonthGrid(
      {required this.year,
      required this.counts,
      required this.busiest,
      required this.busiestCount});

  @override
  Widget build(BuildContext context) {
    const d = 52.0;
    return Column(children: [
      for (var r = 0; r < 3; r++) ...[
        if (r > 0) const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (var k = 0; k < 4; k++)
            SizedBox(
              width: 308 / 4,
              child: Center(child: _cell(context, r * 4 + k, d)),
            ),
        ]),
      ],
    ]);
  }

  Widget _cell(BuildContext context, int i, double d) {
    final m = i + 1, n = counts[i];
    final label = context.monthShort(m);
    if (n == 0) {
      return Container(
        width: d,
        height: d,
        alignment: Alignment.center,
        child: CustomPaint(
          painter: const DashedRRectPainter(
              color: Color(0x55FFFFFF), radius: 26, dash: 4, gap: 3),
          child: SizedBox(
              width: d,
              height: d,
              child: Center(
                  child: Text(label,
                      style: AppType.display(13, color: const Color(0xFFC9CDF5))))),
        ),
      );
    }
    final shown = m == busiest && busiestCount > 1;
    return Transform.rotate(
      angle: _rot[i] * math.pi / 180,
      child: Container(
        width: d,
        height: d,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: shown ? AppColors.coral : AppColors.paperCream,
          boxShadow: shown
              ? const [
                  BoxShadow(color: AppColors.indigo, spreadRadius: 3),
                  BoxShadow(color: AppColors.coral, spreadRadius: 5),
                ]
              : null,
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(label,
              style: AppType.display(14,
                  color: shown ? AppColors.ink : AppColors.indigo, spacing: 0.3)),
          Text(context.tr('book.year.stampsShort', count: n),
              style: AppType.mono(7.5,
                  color: shown ? AppColors.ink : AppColors.indigo, spacing: 0)),
        ]),
      ),
    );
  }
}
