import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/countries.dart';
import '../data/passport_stats.dart';
import '../data/passport_store.dart';
import '../models/models.dart';
import '../widgets/globe.dart';
import '../widgets/stamp_widget.dart';
import '../widgets/ui/ui.dart';
import '../widgets/world_map.dart';
import 'add_trip_screen.dart';
import 'trip_detail_screen.dart';

/// 06 MI MUNDO: the dotted globe, year filter and the selected-country sheet.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final GlobeController _globe = GlobeController();
  String? _selected;
  String? _selectedName;
  int? _year; // null = TODO

  @override
  void initState() {
    super.initState();
    Countries.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
    GlobeController.preload();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = context.read<PassportStore>().profile;
      if (p.hasHome) _globe.rotateToLatLon(p.homeLat!, p.homeLon!);
    });
  }

  Future<void> _onCountry(String code) async {
    if (_selected == code) {
      _deselect();
      return;
    }
    setState(() {
      _selected = code;
      _selectedName = Countries.byCode(code)?.name;
    });
    _globe.rotateTo(code);
    if (_selectedName == null) {
      final n = await WorldMap.nameOf(code);
      if (mounted && _selected == code) setState(() => _selectedName = n ?? code);
    }
  }

  void _deselect() => setState(() {
        _selected = null;
        _selectedName = null;
      });

  void _stamp(String code) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => AddTripScreen(initialCountry: Countries.byCode(code))));
  }

  void _open(Trip t) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => TripDetailScreen(trip: t)));

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PassportStore>();
    final stats = PassportStats.from(store);
    final years = stats.years.reversed.toList();
    if (_year != null && !years.contains(_year)) _year = null;
    final trips = _year == null
        ? store.trips
        : store.trips.where((t) => t.date.year == _year).toList();
    final visited = <String>{
      for (final t in trips)
        if (t.countryCode != null && t.countryCode!.isNotEmpty) t.countryCode!.toUpperCase()
    };
    final prof = store.profile;
    final home = prof.hasHome ? (prof.homeLat!, prof.homeLon!) : null;
    final sel = _selected;
    final selTrips = sel == null
        ? const <Trip>[]
        : (trips.where((t) => t.countryCode?.toUpperCase() == sel).toList()
          ..sort((a, b) => b.date.compareTo(a.date)));
    final km = _year == null ? stats.kmTotal : stats.kmFlown(_year!);

    return Scaffold(
      backgroundColor: AppColors.nightDeep,
      body: NightBackdrop(
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(builder: (context, box) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                  child: Row(children: [
                    RoundIconButton(AppIconName.back,
                        semanticLabel: context.tr('common.back'),
                        onPressed: () => Navigator.of(context).maybePop()),
                    Expanded(
                      child: Text(context.tr('globe.title'),
                          textAlign: TextAlign.center,
                          style: AppType.display(22, color: AppColors.onNight, spacing: 2)),
                    ),
                    home == null
                        ? const SizedBox(width: 44)
                        : RoundIconButton(AppIconName.home,
                            semanticLabel: context.tr('globe.home'),
                            onPressed: () =>
                                _globe.rotateToLatLon(home.$1, home.$2, zoom: 1.35)),
                  ]),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    children: [
                      _YearChip(context.tr('globe.all'), _year == null,
                          () => setState(() => _year = null)),
                      for (final y in years)
                        _YearChip('$y', _year == y, () => setState(() => _year = y)),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Globe(
                          visited: visited,
                          selected: sel,
                          controller: _globe,
                          homePoint: home,
                          onTap: _onCountry,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(context.tr('globe.hint'),
                          textAlign: TextAlign.center,
                          style: AppType.mono(10, color: AppColors.onNightMuted, spacing: 1.6)),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: sel == null
                          ? _StatsPanel(
                              countries: visited.length,
                              stamps: trips.length,
                              km: km,
                              year: _year)
                          : _CountryPanel(
                              code: sel,
                              name: _selectedName ?? sel,
                              trips: selTrips,
                              maxList: (box.maxHeight * 0.5 - 190).clamp(64.0, 260.0),
                              onClose: _deselect,
                              onStamp: () => _stamp(sel),
                              onOpen: _open,
                            ),
                    ),
                  ]),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _YearChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _YearChip(this.label, this.selected, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Pressable(
        onTap: onTap,
        semanticLabel: label,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.paperCream : AppColors.navyGlass,
            borderRadius: BorderRadius.circular(17),
            border: selected ? null : Border.all(color: AppColors.hairlineNight),
          ),
          child: Text(label.toUpperCase(),
              style: AppType.mono(12,
                  color: selected ? AppColors.ink : AppColors.onNight, spacing: 1.2)),
        ),
      ),
    );
  }
}

BoxDecoration _paper() => const BoxDecoration(
      color: AppColors.paperCream,
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 30, offset: Offset(0, -8))],
    );

class _StatsPanel extends StatelessWidget {
  final int countries, stamps;
  final double km;
  final int? year;
  const _StatsPanel(
      {required this.countries, required this.stamps, required this.km, required this.year});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    String kmText() {
      if (km >= 10000) return '${(km / 1000).round()}K';
      if (km >= 1000) return '${(km / 1000).toStringAsFixed(1)}K';
      return km.round().toString();
    }

    Widget cell(String value, String label, {bool divider = true}) => Expanded(
          child: Container(
            decoration: BoxDecoration(
                border: divider
                    ? const Border(right: BorderSide(color: Color(0x331E2447)))
                    : null),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(value, style: AppType.display(30, color: AppColors.ink)),
              const SizedBox(height: 4),
              Text(label.toUpperCase(), style: AppType.mono(9.5, color: AppColors.mutedInk)),
            ]),
          ),
        );
    return Container(
      width: double.infinity,
      decoration: _paper(),
      padding: EdgeInsets.fromLTRB(18, 22, 18, 20 + bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Align(
          alignment: Alignment.centerLeft,
          child: SectionLabel(
              year == null ? context.tr('globe.allTime') : context.tr('globe.inYear', args: {'year': year!}),
              color: AppColors.mutedInk),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(children: [
            cell('$countries', context.tr('globe.countries', count: countries)),
            cell('$stamps', context.tr('globe.stamps', count: stamps)),
            cell(kmText(), context.tr('globe.km'), divider: false),
          ]),
        ),
      ]),
    );
  }
}

class _CountryPanel extends StatelessWidget {
  final String code, name;
  final List<Trip> trips;
  final double maxList;
  final VoidCallback onClose, onStamp;
  final void Function(Trip) onOpen;
  const _CountryPanel({
    required this.code,
    required this.name,
    required this.trips,
    required this.maxList,
    required this.onClose,
    required this.onStamp,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    final flag = Countries.flagFor(code);
    return GestureDetector(
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) > 250) onClose();
      },
      child: Container(
        width: double.infinity,
        decoration: _paper(),
        padding: EdgeInsets.fromLTRB(18, 8, 18, 14 + (bottom > 0 ? bottom - 8 : 0)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Pressable(
            onTap: onClose,
            semanticLabel: context.tr('common.close'),
            child: SizedBox(
              height: 22,
              width: 120,
              child: Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.ink.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
            ),
          ),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SectionLabel(context.tr('globe.selected'), color: AppColors.mutedInk),
                const SizedBox(height: 6),
                Row(children: [
                  Text(flag, style: const TextStyle(fontSize: 26, height: 1.1)),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(name.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.display(30, color: AppColors.ink, spacing: 0.3)),
                  ),
                ]),
              ]),
            ),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${trips.length}',
                  style: AppType.display(40, color: AppColors.stampRed, height: 0.95)),
              const SizedBox(height: 2),
              Text(context.tr('globe.stampsLabel', count: trips.length).toUpperCase(),
                  style: AppType.mono(9, color: AppColors.mutedInk)),
            ]),
          ]),
          const SizedBox(height: 10),
          if (trips.isNotEmpty) ...[
            const Divider(height: 1, color: Color(0x331E2447)),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxList),
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: trips.length,
                separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0x261E2447)),
                itemBuilder: (_, i) => _TripRow(trip: trips[i], onTap: () => onOpen(trips[i])),
              ),
            ),
            const SizedBox(height: 12),
          ] else
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 2, 0, 14),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(context.tr('globe.noStamps'),
                    style: AppType.serif(19, color: AppColors.labelInk, italic: true)),
              ),
            ),
          PillButton(context.tr('globe.stampCountry', args: {'name': name}),
              variant: PillVariant.navy, leadingIcon: AppIconName.stamp, onPressed: onStamp),
        ]),
      ),
    );
  }
}

class _TripRow extends StatelessWidget {
  final Trip trip;
  final VoidCallback onTap;
  const _TripRow({required this.trip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ink = stampInkFor(trip);
    final title = (trip.city != null && trip.city!.trim().isNotEmpty) ? trip.city! : Countries.placeLabel(trip);
    final cap = AppType.mono(10, color: AppColors.mutedInk, spacing: 0.8, height: 1);
    Widget dot() => Text('  ·  ', style: cap);
    return Pressable(
      onTap: onTap,
      semanticLabel: title,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                shape: BoxShape.circle, border: Border.all(color: ink, width: 1.5)),
            child: Center(child: AppIcon(AppIconName.stamp, size: 20, color: ink)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.body(17, color: AppColors.ink, weight: FontWeight.w700, height: 1.1)),
              const SizedBox(height: 5),
              Row(children: [
                Text('${context.monthShort(trip.date.month)} ${trip.date.year}', style: cap),
                if (trip.rating > 0) ...[dot(), StarRow(trip.rating, size: 8)],
                if (trip.tags.isNotEmpty)
                  Flexible(
                    child: Text('  ·  ${tagLabel(context, trip.tags.first)}',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: cap),
                  ),
              ]),
            ]),
          ),
          AppIcon(AppIconName.chevronRight, size: 20, color: AppColors.ink.withValues(alpha: 0.7)),
        ]),
      ),
    );
  }
}
