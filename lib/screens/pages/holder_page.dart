import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/passport_stats.dart';
import '../../models/models.dart';
import '../../widgets/avatar/avatar_slot.dart';
import '../../widgets/dot_emblem.dart';
import '../../widgets/ui/ui.dart';
import '../avatar_builder_screen.dart';
import '../cover_editor_screen.dart';
import 'book_data.dart';
import '../../data/countries.dart';

/// 01 Titular: photo, origin / issued / first stamp, name, numbers, stamps
/// per year and the MRZ strip.
class HolderPage extends StatelessWidget {
  final int pageNumber;
  final PassportProfile profile;
  final PassportStats stats;
  final Future<void> Function(PassportProfile) onSaveProfile;
  const HolderPage({
    super.key,
    required this.pageNumber,
    required this.profile,
    required this.stats,
    required this.onSaveProfile,
  });

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final id = passportId(p);
    final name = p.ownerName.trim().isEmpty ? context.tr('book.holder.noName') : p.ownerName.trim();
    final parts = name.toUpperCase().split(RegExp(r'\s+'));
    final given = parts.first;
    final surname = parts.length > 1 ? parts.sublist(1).join(' ') : '';
    final country = homeCountryName(p);
    final origin = p.hasHome
        ? (country == null ? p.homeCity! : '${p.homeCity}, $country')
        : context.tr('book.holder.noHome');
    final issued = context.fmtDate(IssuedAt.value ?? DateTime.now(), pattern: 'd MMM y').toUpperCase();
    final first = stats.firstTrip;
    final firstLine = first == null
        ? context.tr('book.holder.firstNone')
        : '${first.city?.trim().isNotEmpty == true ? first.city : Countries.placeLabel(first)} · ${first.date.year}';

    return PaperPage(
      number: pageNumber.toString().padLeft(2, '0'),
      title: context.tr('book.holder.title'),
      trailing: id,
      blockColor: null,
      child: LayoutBuilder(builder: (context, c) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _PhotoRow(
              profile: p,
              origin: origin,
              issued: issued,
              first: firstLine,
              onSaveProfile: onSaveProfile),
          const SizedBox(height: 10),
          _NameBlock(given: given, surname: surname),
          const SizedBox(height: 10),
          _StatBoxes(stats: stats),
          const SizedBox(height: 10),
          Expanded(child: _YearChart(stats: stats)),
          const SizedBox(height: 8),
          _Mrz(profile: p, id: id, stats: stats),
        ]);
      }),
    );
  }
}

class _PhotoRow extends StatelessWidget {
  final PassportProfile profile;
  final String origin, issued, first;
  final Future<void> Function(PassportProfile) onSaveProfile;
  const _PhotoRow({
    required this.profile,
    required this.origin,
    required this.issued,
    required this.first,
    required this.onSaveProfile,
  });

  static const _w = 108.0;
  static const _h = 135.0;

  Future<void> _editAvatar(BuildContext context) async {
    final got = await AvatarBuilderScreen.open(context, initial: profile.avatar);
    if (got != null) await onSaveProfile(profile.copyWith(avatar: got));
  }

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final avatarMode = p.photoMode == 0;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(right: 6, bottom: 6),
        child: Container(
          width: _w,
          height: _h,
          decoration: const BoxDecoration(
              color: AppColors.indigo,
              boxShadow: [BoxShadow(color: AppColors.coral, offset: Offset(6, 6))]),
          child: Stack(fit: StackFit.expand, children: [
            const CustomPaint(painter: _DotsPainter()),
            if (avatarMode)
              AvatarSlot(
                  config: p.avatar,
                  width: _w,
                  dark: true,
                  onTap: () => _editAvatar(context))
            else
              Center(
                  child: DotEmblem(lat: p.homeLat, lon: p.homeLon, size: _w - 14)),
            Positioned(
              right: 6,
              top: 6,
              child: RoundIconButton(AppIconName.edit,
                  variant: RoundIconVariant.cream,
                  size: 30,
                  iconSize: 15,
                  semanticLabel: context.tr('book.holder.editPhoto'),
                  onPressed: () => _editAvatar(context)),
            ),
            if (avatarMode)
              Positioned(
                left: 6,
                bottom: 6,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.ink,
                      boxShadow: [BoxShadow(color: AppColors.paperCream, spreadRadius: 2)]),
                  child: ClipOval(
                      child: DotEmblem(lat: p.homeLat, lon: p.homeLon, size: 38, dense: false)),
                ),
              ),
          ]),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: SizedBox(
          height: _h,
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _InfoItem(context.tr('book.holder.origin'), origin,
                    onTap: p.hasHome
                        ? null
                        : () => Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => const CoverEditorScreen()))),
                const _Hair(),
                _InfoItem(context.tr('book.holder.issued'), issued),
                const _Hair(),
                _InfoItem(context.tr('book.holder.first'), first),
              ]),
        ),
      ),
    ]);
  }
}

class _Hair extends StatelessWidget {
  const _Hair();
  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: const Color(0x221E2447));
}

class _InfoItem extends StatelessWidget {
  final String label, value;
  final VoidCallback? onTap;
  const _InfoItem(this.label, this.value, {this.onTap});

  @override
  Widget build(BuildContext context) {
    final w = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppType.mono(9, color: AppColors.mutedInk, spacing: 1.5)),
      const SizedBox(height: 1),
      Text(value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppType.label(16, spacing: 0, height: 1.1)),
    ]);
    return onTap == null ? w : Pressable(onTap: onTap, child: w);
  }
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0x26FFFFFF);
    for (double y = 3; y < size.height; y += 6) {
      for (double x = 3; x < size.width; x += 6) {
        canvas.drawCircle(Offset(x, y), 0.75, p);
      }
    }
  }

  @override
  bool shouldRepaint(_DotsPainter o) => false;
}

class _NameBlock extends StatelessWidget {
  final String given, surname;
  const _NameBlock({required this.given, required this.surname});

  Widget _line(String s) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(s,
            maxLines: 1,
            style: AppType.display(42, color: AppColors.indigo, spacing: 0.5, height: 0.95)
                .copyWith(shadows: const [
              Shadow(color: AppColors.coral, offset: Offset(3, 3)),
            ])),
      );

  @override
  Widget build(BuildContext context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _line(given),
            if (surname.isNotEmpty) _line(surname),
          ]);
}

class _StatBoxes extends StatelessWidget {
  final PassportStats stats;
  const _StatBoxes({required this.stats});

  @override
  Widget build(BuildContext context) {
    Widget box(int n, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
            decoration: BoxDecoration(
                border: Border.all(color: AppColors.ink, width: 1.5),
                borderRadius: BorderRadius.circular(6)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$n', style: AppType.display(22)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(label.toUpperCase(),
                    style: AppType.mono(9, color: AppColors.labelInk, spacing: 1)),
              ),
            ]),
          ),
        );
    return Row(children: [
      box(stats.countryCount, context.tr('book.holder.countries')),
      const SizedBox(width: 8),
      box(stats.tripCount, context.tr('book.holder.stamps')),
      const SizedBox(width: 8),
      box(stats.photoCount, context.tr('book.holder.photos')),
    ]);
  }
}

class _YearChart extends StatelessWidget {
  final PassportStats stats;
  const _YearChart({required this.stats});

  @override
  Widget build(BuildContext context) {
    final years = stats.lastYears(8);
    final peak = years.fold<int>(0, (m, y) => math.max(m, y.count));
    final peakIdx = peak == 0 ? -1 : years.lastIndexWhere((y) => y.count == peak);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(context.tr('book.holder.perYear').toUpperCase(),
            style: AppType.mono(9, color: AppColors.mutedInk, spacing: 1.5)),
        if (peakIdx >= 0)
          Text('${years[peakIdx].year} · $peak',
              style: AppType.mono(9, color: AppColors.inkRed, spacing: 1.5)),
      ]),
      const SizedBox(height: 6),
      Expanded(
        child: LayoutBuilder(builder: (context, c) {
          final maxBar = math.max(8.0, c.maxHeight - 18);
          return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 0; i < years.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        width: double.infinity,
                        height: peak == 0
                            ? 3
                            : math.max(3, maxBar * years[i].count / peak),
                        decoration: BoxDecoration(
                          color: i == peakIdx
                              ? AppColors.coral
                              : (years[i].count == 0
                                  ? AppColors.indigo.withValues(alpha: 0.28)
                                  : AppColors.indigo),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('${years[i].year % 100}'.padLeft(2, '0'),
                          style: AppType.mono(9, spacing: 0)),
                    ]),
              ),
            ],
          ]);
        }),
      ),
    ]);
  }
}

class _Mrz extends StatelessWidget {
  final PassportProfile profile;
  final String id;
  final PassportStats stats;
  const _Mrz({required this.profile, required this.id, required this.stats});

  static const _w = 30;
  String _pad(String s) => s.length >= _w ? s.substring(0, _w) : s.padRight(_w, '<');

  @override
  Widget build(BuildContext context) {
    final l1 = _pad('P<${iso3(profile.homeCountryCode)}${mrzName(profile)}');
    final city = stripAccents((profile.homeCity ?? 'UTO').toUpperCase())
        .replaceAll(RegExp(r'[^A-Z]'), '');
    final city3 = (city.isEmpty ? 'UTO' : city).padRight(3, '<').substring(0, 3);
    final l2 = _pad(
        '${id.replaceAll('-', '')}<$city3<${profile.year}<${stats.countryCount}CTRY<${stats.tripCount}<<');
    final style = AppType.mono(11.5, spacing: 1.2, height: 1.55);
    return Container(
      padding: const EdgeInsets.only(top: 8),
      decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0x551E2447)))),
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
