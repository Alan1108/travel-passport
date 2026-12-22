import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../widgets/book/open_book.dart';
import '../../widgets/stamp_widget.dart';
import '../../widgets/ui/ui.dart';
import '../trip_detail_screen.dart';
import '../../data/countries.dart';

/// Where each stamp lands (centre, as a fraction of the scatter area): the
/// same loose zig-zag as the mock.
const _slots = <Offset>[
  Offset(0.23, 0.15),
  Offset(0.77, 0.18),
  Offset(0.24, 0.5),
  Offset(0.77, 0.49),
  Offset(0.27, 0.86),
  Offset(0.76, 0.85),
];

/// 03 Visas: up to five stamps scattered on cream paper, a dashed "+ SELLO"
/// slot on the last visa page, and the latest trip of the page at the foot.
class VisaPage extends StatelessWidget {
  final int pageNumber;
  final List<Trip> trips;
  final bool showAddSlot;
  final PageMode mode;
  final VoidCallback onAdd;
  const VisaPage({
    super.key,
    required this.pageNumber,
    required this.trips,
    required this.showAddSlot,
    required this.mode,
    required this.onAdd,
  });

  String _yearLabel() {
    if (trips.isEmpty) return '${DateTime.now().year}';
    final a = trips.first.date.year, b = trips.last.date.year;
    return a == b ? '$a' : '$a–${(b % 100).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final last = trips.isEmpty ? null : trips.last;
    return PaperPage(
      number: pageNumber.toString().padLeft(2, '0'),
      title: '${context.tr('book.visa.title')} · ${_yearLabel()}',
      trailing: context.tr('book.visa.stamps', count: trips.length),
      blockColor: null,
      child: Stack(children: [
        // Faint vertical watermark on the right edge.
        Positioned(
          right: 0,
          top: 16,
          child: RotatedBox(
            quarterTurns: 1,
            child: Text(context.tr('book.visa.watermark'),
                style: AppType.display(40,
                    color: const Color(0x121E2447), spacing: 6)),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: LayoutBuilder(
                builder: (context, c) => _scatter(context, c)),
          ),
          const SizedBox(height: 8),
          _LastTrip(trip: last),
        ]),
      ]),
    );
  }

  Widget _scatter(BuildContext context, BoxConstraints c) {
    // While the page is being revealed behind a curl the stamps stay hidden,
    // so the thunk animation plays once it is actually visible (live).
    final hidden = mode == PageMode.reveal;
    final size = math.min(math.min(c.maxWidth * 0.42, c.maxHeight * 0.32), 140.0).toDouble();
    Widget at(int slot, String seed, Widget child, {double dx = 0, double dy = 0}) {
      final r = math.Random(stampHash(seed));
      final s = _slots[slot];
      final jx = (r.nextDouble() - 0.5) * 0.08, jy = (r.nextDouble() - 0.5) * 0.04;
      final left = ((s.dx + jx + dx) * c.maxWidth - size / 2)
          .clamp(0.0, math.max(0.0, c.maxWidth - size)).toDouble();
      final top = ((s.dy + jy + dy) * c.maxHeight - size / 2)
          .clamp(0.0, math.max(0.0, c.maxHeight - size)).toDouble();
      return Positioned(left: left, top: top, width: size, height: size, child: child);
    }

    final children = <Widget>[];
    if (!hidden) {
      for (var i = 0; i < trips.length && i < _slots.length; i++) {
        final t = trips[i];
        children.add(at(
          i,
          t.id,
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => TripDetailScreen(trip: t))),
            child: StampWidget(trip: t, size: size, animate: mode == PageMode.live),
          ),
        ));
      }
    }
    if (showAddSlot && trips.length < _slots.length) {
      children.add(at(
        trips.length,
        'slot${trips.length}',
        _AddSlot(onTap: onAdd, big: trips.isEmpty),
      ));
    }
    return Stack(clipBehavior: Clip.none, children: children);
  }
}

class _AddSlot extends StatelessWidget {
  final VoidCallback onTap;
  final bool big;
  const _AddSlot({required this.onTap, required this.big});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Pressable(
        onTap: onTap,
        semanticLabel: context.tr('book.visa.slotAria'),
        child: SizedBox(
          width: 92,
          height: 92,
          child: CustomPaint(
            painter: const DashedRRectPainter(
                color: Color(0x551E2447), radius: 46, strokeWidth: 2, dash: 5, gap: 4),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const AppIcon(AppIconName.add, size: 22, color: Color(0xAA1E2447)),
              const SizedBox(height: 4),
              Text(context.tr('book.visa.slot').toUpperCase(),
                  style: AppType.mono(9, color: const Color(0xAA1E2447), spacing: 1.5)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _LastTrip extends StatelessWidget {
  final Trip? trip;
  const _LastTrip({required this.trip});

  @override
  Widget build(BuildContext context) {
    final t = trip;
    String line;
    String? tag;
    if (t == null) {
      line = context.tr('book.visa.empty');
    } else {
      final place = (t.city?.trim().isNotEmpty ?? false) ? t.city!.trim() : Countries.placeLabel(t);
      line = '$place, ${context.fmtDate(t.date, pattern: 'd MMM y')}.';
      tag = t.tags.isEmpty ? null : t.tags.first;
    }
    return Container(
      padding: const EdgeInsets.only(top: 10),
      decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0x551E2447)))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('book.visa.last').toUpperCase(),
                  style: AppType.mono(9, color: AppColors.mutedInk, spacing: 1.5)),
              const SizedBox(height: 2),
              Text(line,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.serif(22, italic: true, height: 1.08)),
            ]),
          ),
          if (tag != null) ...[
            const SizedBox(width: 10),
            Transform.rotate(
              angle: -3 * math.pi / 180,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 96),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                decoration: BoxDecoration(
                    color: AppColors.gold, borderRadius: BorderRadius.circular(3)),
                child: Text(tagLabel(context, tag),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.mono(10, spacing: 1)),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 8),
        Text(
            context
                .tr(t == null ? 'book.visa.emptyTap' : 'book.visa.tap')
                .toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.mono(9, color: AppColors.mutedInk, spacing: 1.5)),
      ]),
    );
  }
}
