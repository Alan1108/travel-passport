import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/countries.dart';
import '../data/passport_store.dart';
import '../models/models.dart';
import '../widgets/stamp_widget.dart';
import '../widgets/ui/ui.dart';
import 'add_trip_screen.dart';

/// One stamp, full size: big stamp on a cream paper card, details below.
class TripDetailScreen extends StatelessWidget {
  final Trip trip;
  const TripDetailScreen({super.key, required this.trip});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PassportStore>();
    final t = store.trips.where((x) => x.id == trip.id).firstOrNull ?? trip;
    final flag = t.countryCode == null ? null : Countries.flagFor(t.countryCode!);
    final hasCity = t.city != null && t.city!.trim().isNotEmpty;
    final hasNote = t.note != null && t.note!.trim().isNotEmpty;
    final sub = [
      if (hasCity && t.place.trim().isNotEmpty) Countries.placeLabel(t),
      context.fmtDate(t.date, pattern: 'd MMM yyyy'),
    ].join('  ·  ');

    return Scaffold(
      backgroundColor: AppColors.nightDeep,
      body: NightBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
                child: Row(
                  children: [
                    RoundIconButton(AppIconName.back,
                        semanticLabel: context.tr('common.back'),
                        onPressed: () => Navigator.of(context).maybePop()),
                    const SizedBox(width: 52),
                    Expanded(
                      child: Text(context.tr('stamp.detail.title'),
                          textAlign: TextAlign.center,
                          style: AppType.display(22, color: AppColors.onNight, spacing: 2)),
                    ),
                    RoundIconButton(AppIconName.edit,
                        semanticLabel: context.tr('stamp.detail.edit'),
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => AddTripScreen(editing: t)))),
                    const SizedBox(width: 8),
                    RoundIconButton(AppIconName.delete,
                        semanticLabel: context.tr('stamp.detail.delete'),
                        onPressed: () => _confirmDelete(context, t)),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.paperCream,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppShadows.lift,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(children: [
                      const Positioned.fill(
                          child: RepaintBoundary(
                              child: CustomPaint(painter: PaperTexturePainter()))),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                    color: AppColors.ink,
                                    borderRadius: BorderRadius.circular(10)),
                                child: Text('${t.date.year}',
                                    style: AppType.mono(10, color: AppColors.paperCream)),
                              ),
                              const Spacer(),
                              if (t.rating > 0) StarRow(t.rating, size: 14),
                            ]),
                            const SizedBox(height: 12),
                            Center(child: StampWidget(trip: t, size: 250, animate: true)),
                            const SizedBox(height: 8),
                            const _Dashed(),
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                if (flag != null) ...[
                                  Text(flag, style: const TextStyle(fontSize: 28, height: 1.1)),
                                  const SizedBox(width: 10),
                                ],
                                Expanded(
                                  child: Text((hasCity ? t.city! : Countries.placeLabel(t)).toUpperCase(),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppType.display(32, color: AppColors.ink, spacing: 0.4)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(sub.toUpperCase(),
                                style: AppType.mono(11, color: AppColors.mutedInk, spacing: 1.2)),
                            if (t.tags.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Wrap(spacing: 8, runSpacing: 8, children: [
                                for (final g in t.tags)
                                  PaperChip(tagLabel(context, g), selected: true),
                              ]),
                            ],
                            if (hasNote) ...[
                              const SizedBox(height: 20),
                              SectionLabel(context.tr('stamp.detail.note')),
                              const SizedBox(height: 6),
                              Text(t.note!.trim(),
                                  style: AppType.serif(22, color: AppColors.ink, italic: true, height: 1.2)),
                            ],
                            if (t.photoPaths.isNotEmpty) ...[
                              const SizedBox(height: 22),
                              SectionLabel(context.tr('stamp.detail.photos')),
                              const SizedBox(height: 8),
                              _Gallery(paths: t.photoPaths),
                            ],
                          ],
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Trip t) async {
    final store = context.read<PassportStore>();
    final nav = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0xCC070A1C),
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.paperCream,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ctx.tr('stamp.detail.deleteTitle').toUpperCase(),
                  style: AppType.display(24, color: AppColors.ink, spacing: 0.6, height: 1.1)),
              const SizedBox(height: 10),
              Text(ctx.tr('stamp.detail.deleteBody', args: {'place': t.city?.trim().isNotEmpty == true ? t.city! : Countries.placeLabel(t)}),
                  style: AppType.serif(19, color: AppColors.labelInk, italic: true, height: 1.25)),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: PillButton(ctx.tr('stamp.detail.keep'),
                      variant: PillVariant.navy,
                      compact: true,
                      onPressed: () => Navigator.pop(ctx, false)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PillButton(ctx.tr('stamp.detail.erase'),
                      variant: PillVariant.coral,
                      compact: true,
                      onPressed: () => Navigator.pop(ctx, true)),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
    if (ok == true) {
      await store.deleteTrip(t.id);
      nav.maybePop();
    }
  }
}

class _Dashed extends StatelessWidget {
  const _Dashed();
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 1,
        child: CustomPaint(painter: _DashPainter(), size: const Size(double.infinity, 1)),
      );
}

class _DashPainter extends CustomPainter {
  const _DashPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x551E2447)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, 0.5), Offset(x + 4, 0.5), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter o) => false;
}

class _Gallery extends StatelessWidget {
  final List<String> paths;
  const _Gallery({required this.paths});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: paths.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8),
      itemBuilder: (context, i) => Pressable(
        onTap: () => Navigator.of(context).push(PageRouteBuilder<void>(
          opaque: false,
          pageBuilder: (_, _, _) => _Fullscreen(paths: paths, initial: i),
          transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
        )),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(File(paths[i]),
              fit: BoxFit.cover,
              cacheWidth: 300,
              errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFD9CCAE))),
        ),
      ),
    );
  }
}

class _Fullscreen extends StatefulWidget {
  final List<String> paths;
  final int initial;
  const _Fullscreen({required this.paths, required this.initial});

  @override
  State<_Fullscreen> createState() => _FullscreenState();
}

class _FullscreenState extends State<_Fullscreen> {
  late final PageController _c = PageController(initialPage: widget.initial);
  late int _i = widget.initial;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.nightDeep.withValues(alpha: 0.96),
      body: Stack(
        children: [
          PageView.builder(
            controller: _c,
            itemCount: widget.paths.length,
            onPageChanged: (i) => setState(() => _i = i),
            itemBuilder: (_, i) => InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: Center(
                child: Image.file(File(widget.paths[i]), fit: BoxFit.contain),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
              child: Row(
                children: [
                  RoundIconButton(AppIconName.close,
                      semanticLabel: context.tr('common.close'),
                      onPressed: () => Navigator.pop(context)),
                  const Spacer(),
                  Text(
                      context.tr('stamp.detail.photoOf',
                          args: {'n': _i + 1, 'total': widget.paths.length}),
                      style: AppType.mono(12, color: AppColors.onNight, spacing: 2)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
