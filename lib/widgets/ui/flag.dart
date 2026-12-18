import 'package:flutter/material.dart';

import '../../data/countries.dart';
import '../../theme/tokens.dart';
import '../../theme/type.dart';

/// Mini paper card with a big flag emoji, the country code (Anton) and a
/// count label ("×9"), slightly rotated, as in the Países mock.
///
///   FlagTile('EC', count: 9)                       // '×9'
///   FlagTile('MX', count: 2, label: '+2')          // custom label
///   FlagTile('PE')                                 // no count
/// Rotation defaults to a stable -2.5..2.5 degrees derived from the code.
class FlagTile extends StatelessWidget {
  final String code;
  final int? count;
  final String? label;
  final double? rotationDegrees;
  final double width;
  const FlagTile(this.code,
      {super.key, this.count, this.label, this.rotationDegrees, this.width = 96});

  @override
  Widget build(BuildContext context) {
    final cc = code.toUpperCase();
    final deg = rotationDegrees ??
        ((cc.codeUnits.fold<int>(7, (a, b) => a * 31 + b) % 6) - 2.5);
    final tag = label ?? (count != null ? '×$count' : null);
    return Transform.rotate(
      angle: deg * 3.1415926 / 180,
      child: Container(
        width: width,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
            color: AppColors.paperCream,
            borderRadius: BorderRadius.circular(4),
            boxShadow: AppShadows.tile),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            height: 40,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: AppColors.paperFoil, borderRadius: BorderRadius.circular(2)),
            child: Text(Countries.flagFor(cc),
                style: const TextStyle(fontSize: 30, height: 1.1)),
          ),
          const SizedBox(height: 5),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(cc, style: AppType.display(15)),
            if (tag != null) Text(tag, style: AppType.mono(10, spacing: 0)),
          ]),
        ]),
      ),
    );
  }
}
