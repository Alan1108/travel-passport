import 'package:flutter/material.dart';

import '../../data/countries.dart';
import '../../data/passport_stats.dart';
import '../../widgets/ui/ui.dart';
import '../map_screen.dart';

/// 04 Países (coral): giant country count, flag tiles, most visited.
class CountriesPage extends StatelessWidget {
  final int pageNumber;
  final PassportStats stats;
  const CountriesPage({super.key, required this.pageNumber, required this.stats});

  @override
  Widget build(BuildContext context) {
    final list = stats.countriesSortedByStamps;
    final n = stats.countryCount;
    final shown = list.take(9).toList();
    final rest = list.skip(9).map((e) => e.code).toList();
    // Only worth a line when one country really stands out.
    final most = stats.mostVisited;
    final top = (most != null &&
            most.count > 1 &&
            (list.length < 2 || list[1].count < most.count))
        ? most
        : null;
    return PaperPage(
      number: pageNumber.toString().padLeft(2, '0'),
      title: context.tr('book.countries.title'),
      color: AppColors.coral,
      onColor: AppColors.ink,
      badgeColor: AppColors.ink,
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
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('$n',
                      style: AppType.display(112, height: 0.9, spacing: 0)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n == 0 ? context.tr('book.countries.zeroWord') : context.tr('book.countries.word', count: n),
                                style: AppType.serif(26, height: 1.02)),
                            if (n > 0)
                              Text(
                                  context.tr('book.countries.cont',
                                      count: stats.continentCount.clamp(1, 99)),
                                  style: AppType.serif(26, italic: true, height: 1.02)),
                          ]),
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                if (n == 0) _Empty() else ...[
                  _Grid(items: shown),
                  if (rest.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                        context.tr('book.countries.more', args: {
                          'list': rest.length <= 4
                              ? rest.join(' · ')
                              : '${rest.take(4).join(' · ')} · +${rest.length - 4}'
                        }),
                        style: AppType.mono(10, spacing: 1.5)),
                  ],
                ],
              ]),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.only(top: 10),
          decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.ink, width: 1.5))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: top == null
                  ? const SizedBox(height: 44)
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(context.tr('book.countries.most').toUpperCase(),
                          style: AppType.mono(9, spacing: 1.5)),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                            context
                                .tr('book.countries.mostLine',
                                    count: top.count,
                                    args: {'name': _name(top.code)})
                                .toUpperCase(),
                            maxLines: 1,
                            style: AppType.display(22)),
                      ),
                    ]),
            ),
            const SizedBox(width: 10),
            Pressable(
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const MapScreen())),
              semanticLabel: context.tr('book.nav.globe'),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                    border: Border.all(color: AppColors.ink, width: 1.5),
                    borderRadius: BorderRadius.circular(22)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const AppIcon(AppIconName.globe, size: 18, color: AppColors.ink),
                  const SizedBox(width: 8),
                  Text(context.tr('book.countries.see').toUpperCase(),
                      style: AppType.label(12, spacing: 1.5)),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  static String _name(String code) => Countries.byCode(code)?.name ?? code;
}

class _Grid extends StatelessWidget {
  final List<({String code, int count})> items;
  const _Grid({required this.items});

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (final e in items) FlagTile(e.code, count: e.count, width: 96),
    ]);
  }
}

class _Empty extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          border: Border.all(color: const Color(0x661E2447), width: 1.5),
          borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr('book.countries.empty'),
            style: AppType.serif(26, italic: true, height: 1.05)),
        const SizedBox(height: 8),
        Text(context.tr('book.countries.emptyHint'),
            style: AppType.body(15, weight: FontWeight.w700)),
      ]),
    );
  }
}
