import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../theme/type.dart';
import 'pressable.dart';

/// 2-4 option pill switch (mock: Historia 9:16 / Cuadrado 1:1). Selected = navy.
///
///   `SegmentedPill<int>`(
///     options: const [(0, 'Historia 9:16'), (1, 'Cuadrado 1:1')],
///     value: fmt, onChanged: (v) => setState(() => fmt = v))
///
/// [onDark]: translucent track + cream selected pill, for night backgrounds.
class SegmentedPill<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  final bool onDark;
  /// Expand to the available width, options share it equally.
  final bool expand;
  const SegmentedPill(
      {super.key,
      required this.options,
      required this.value,
      required this.onChanged,
      this.onDark = false,
      this.expand = false});

  @override
  Widget build(BuildContext context) {
    assert(options.length >= 2 && options.length <= 4);
    final track = onDark ? const Color(0x24FFFFFF) : const Color(0x1A1E2447);
    final selBg = onDark ? AppColors.paperCream : AppColors.ink;
    final selFg = onDark ? AppColors.ink : AppColors.paperCream;
    final idleFg = onDark ? AppColors.onNight : AppColors.ink;
    Widget seg((T, String) o) {
      final sel = o.$1 == value;
      final w = AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: sel ? selBg : Colors.transparent,
            borderRadius: BorderRadius.circular(17)),
        child: Text(o.$2,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.label(12, color: sel ? selFg : idleFg, spacing: 0.3)),
      );
      final p = Pressable(
          onTap: () => onChanged(o.$1), semanticLabel: o.$2, child: w);
      return expand ? Expanded(child: p) : p;
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration:
          BoxDecoration(color: track, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          children: [for (final o in options) seg(o)]),
    );
  }
}
