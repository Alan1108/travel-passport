import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../data/countries.dart';
import '../data/passport_store.dart';
import '../models/models.dart';
import '../theme/tokens.dart';
import '../widgets/mat_background.dart';
import '../widgets/paper_sheet.dart';
import '../widgets/stamp_widget.dart';
import 'add_trip_screen.dart';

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

    return Scaffold(
      backgroundColor: AppColors.matDeep,
      body: MatBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Row(
                  children: [
                    _Circle(Icons.arrow_back_rounded, 'Back',
                        () => Navigator.of(context).maybePop()),
                    const Spacer(),
                    _Circle(Icons.edit_rounded, 'Edit stamp', () {
                      Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => AddTripScreen(editing: t)));
                    }),
                    const SizedBox(width: 10),
                    _Circle(Icons.delete_outline_rounded, 'Delete stamp',
                        () => _confirmDelete(context, t)),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x66000000), blurRadius: 22, offset: Offset(0, 12))
                      ],
                    ),
                    child: PaperSheet(
                      seed: stampHash(t.id),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 20, 22, 26),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const PageHeader(left: 'ENTRY', right: 'ENTRADA'),
                            const SizedBox(height: 18),
                            Center(
                              child: StampWidget(trip: t, size: 270, animate: true),
                            ),
                            const SizedBox(height: 14),
                            Center(
                              child: Text(
                                flag == null ? t.place : '$flag  ${t.place}',
                                textAlign: TextAlign.center,
                                style: PaperType.typed(size: 24),
                              ),
                            ),
                            if (hasCity)
                              Center(
                                child: Text(t.city!,
                                    style: PaperType.body(
                                        size: 16,
                                        color: AppColors.ink.withValues(alpha: 0.7))),
                              ),
                            const SizedBox(height: 18),
                            _Row('DATE / FECHA',
                                DateFormat('d MMMM yyyy').format(t.date)),
                            if (t.rating > 0)
                              _Row('RATING / VALORACIÓN', '',
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      for (var i = 0; i < 5; i++)
                                        Icon(
                                            i < t.rating
                                                ? Icons.star_rounded
                                                : Icons.star_outline_rounded,
                                            size: 22,
                                            color: i < t.rating
                                                ? AppColors.inkRed
                                                : AppColors.ink.withValues(alpha: 0.3)),
                                    ],
                                  )),
                            if (t.tags.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [for (final g in t.tags) _Tag(g)],
                                ),
                              ),
                            if (hasNote) ...[
                              const SizedBox(height: 18),
                              Text('NOTES / NOTAS',
                                  style: PaperType.label(
                                      size: 10,
                                      color: AppColors.ink.withValues(alpha: 0.6))),
                              const SizedBox(height: 6),
                              Text(t.note!.trim(),
                                  style: PaperType.typed(size: 16)),
                            ],
                            if (t.photoPaths.isNotEmpty) ...[
                              const SizedBox(height: 22),
                              Text('PHOTOS / FOTOS',
                                  style: PaperType.label(
                                      size: 10,
                                      color: AppColors.ink.withValues(alpha: 0.6))),
                              const SizedBox(height: 8),
                              _Gallery(paths: t.photoPaths),
                            ],
                          ],
                        ),
                      ),
                    ),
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
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.paper,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: AppColors.ink.withValues(alpha: 0.5))),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Erase this stamp?', style: PaperType.typed(size: 22)),
              const SizedBox(height: 10),
              Text(
                  '${t.place} will be lifted from your passport, photos included. This cannot be undone.',
                  style: PaperType.body(size: 15)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text('KEEP IT',
                        style: PaperType.label(size: 13, spacing: 2)),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.inkRed,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6))),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text('ERASE',
                        style: PaperType.label(
                            size: 13, spacing: 2, color: AppColors.paper)),
                  ),
                ],
              ),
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

class _Circle extends StatelessWidget {
  final IconData icon;
  final String tip;
  final VoidCallback onTap;
  const _Circle(this.icon, this.tip, this.onTap);

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tip,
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

class _Row extends StatelessWidget {
  final String label, value;
  final Widget? trailing;
  const _Row(this.label, this.value, {this.trailing});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: Border(
              bottom: BorderSide(color: AppColors.ink.withValues(alpha: 0.25), width: 0.8)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: PaperType.label(
                      size: 10.5, color: AppColors.ink.withValues(alpha: 0.65))),
            ),
            trailing ?? Text(value, style: PaperType.typed(size: 16)),
          ],
        ),
      );
}

class _Tag extends StatelessWidget {
  final String text;
  const _Tag(this.text);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.ink.withValues(alpha: 0.55)),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(text.toUpperCase(),
            style: PaperType.label(size: 11, spacing: 1.6)),
      );
}

class _Gallery extends StatelessWidget {
  final List<String> paths;
  const _Gallery({required this.paths});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: paths.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8),
      itemBuilder: (context, i) => GestureDetector(
        onTap: () => Navigator.of(context).push(PageRouteBuilder<void>(
          opaque: false,
          pageBuilder: (_, _, _) => _Fullscreen(paths: paths, initial: i),
          transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
        )),
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: const [
              BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 2))
            ],
          ),
          child: Image.file(File(paths[i]),
              fit: BoxFit.cover,
              cacheWidth: 300,
              errorBuilder: (_, _, _) => const ColoredBox(
                  color: AppColors.paperEdge,
                  child: Icon(Icons.broken_image_outlined))),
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
      backgroundColor: Colors.black.withValues(alpha: 0.94),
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
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  Text('${_i + 1} / ${widget.paths.length}',
                      style: PaperType.label(size: 13, color: Colors.white, spacing: 2)),
                  const SizedBox(width: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
