import 'package:flutter/material.dart';

import '../../data/passport_stats.dart';
import '../../models/models.dart';
import '../../widgets/ui/ui.dart';
import 'book_data.dart';

/// Last page (mustard): "next stop?" invitation and the MRZ strip.
class FinalPage extends StatelessWidget {
  final int pageNumber;
  final PassportProfile profile;
  final PassportStats stats;
  const FinalPage(
      {super.key, required this.pageNumber, required this.profile, required this.stats});

  @override
  Widget build(BuildContext context) {
    final id = passportId(profile);
    final empty = stats.tripCount == 0;
    return PaperPage(
      number: pageNumber.toString().padLeft(2, '0'),
      title: context.tr('book.final.tag'),
      trailing: context.tr('book.final.end'),
      color: AppColors.gold,
      onColor: AppColors.ink,
      badgeColor: AppColors.ink,
      texture: false,
      blockColor: null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Spacer(),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(context.tr('book.final.title'),
              style: AppType.display(92, height: 0.9)),
        ),
        const SizedBox(height: 14),
        Text(context.tr(empty ? 'book.final.lineEmpty' : 'book.final.line'),
            style: AppType.serif(22, italic: true, height: 1.1)),
        const Spacer(),
        _MrzFoot(profile: profile, id: id, stats: stats),
      ]),
    );
  }
}

class _MrzFoot extends StatelessWidget {
  final PassportProfile profile;
  final String id;
  final PassportStats stats;
  const _MrzFoot({required this.profile, required this.id, required this.stats});

  @override
  Widget build(BuildContext context) {
    String pad(String s) => s.length >= 34 ? s.substring(0, 34) : s.padRight(34, '<');
    final l1 = pad('P<${iso3(profile.homeCountryCode)}${mrzName(profile)}');
    final l2 = pad(
        '${id.replaceAll('-', '')}<${profile.year}<${stats.countryCount}CTRY<${stats.tripCount}');
    final style = AppType.mono(12, spacing: 1.2, height: 1.55);
    return Container(
      padding: const EdgeInsets.only(top: 10),
      decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0x661E2447)))),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l1, style: style),
          Text(l2, style: style),
        ]),
      ),
    );
  }
}
