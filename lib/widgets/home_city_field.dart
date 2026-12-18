import 'package:flutter/material.dart';

import '../data/cities.dart';
import '../data/countries.dart';
import '../models/models.dart';
import 'dot_map.dart';
import 'ui/ui.dart';
import 'world_map.dart';

/// Result of [HomeCityField]: a country, and optionally a city with coords.
/// When the city is free text that is not in the dataset, [lat]/[lon] are the
/// country's centroid.
class HomeLocation {
  final String countryCode;
  final String? city;
  final double? lat;
  final double? lon;
  const HomeLocation(this.countryCode, this.city, this.lat, this.lon);
}

/// Country + city pickers (offline autocomplete), onboarding mock 03 look:
/// outlined fields on paper, the city box carries its suggestion list inline
/// (province on the right), optional dotted mini map. Suggestions render
/// inline so the keyboard never covers them.
class HomeCityField extends StatefulWidget {
  final String? initialCountryCode;
  final String? initialCity;
  final ValueChanged<HomeLocation?> onChanged;
  final bool showPreview;
  const HomeCityField({
    super.key,
    this.initialCountryCode,
    this.initialCity,
    required this.onChanged,
    this.showPreview = true,
  });

  @override
  State<HomeCityField> createState() => _HomeCityFieldState();
}

class _HomeCityFieldState extends State<HomeCityField> {
  final _countryCtl = TextEditingController();
  final _cityCtl = TextEditingController();
  final _countryFocus = FocusNode();
  final _cityFocus = FocusNode();
  Country? _country;
  City? _picked;
  bool _cityCommitted = false;
  Map<String, Offset> _centroids = const {};

  @override
  void initState() {
    super.initState();
    final cc = widget.initialCountryCode;
    if (cc != null) {
      _country = Countries.byCode(cc);
      _countryCtl.text = _country?.name ?? '';
    }
    final city = widget.initialCity;
    if (city != null) {
      _cityCtl.text = city;
      _cityCommitted = true;
    }
    _countryFocus.addListener(() => setState(() {}));
    _cityFocus.addListener(() => setState(() {}));
    Future.wait([Cities.ensureLoaded(), WorldData.load()]).then((r) {
      if (!mounted) return;
      final w = r[1] as WorldData;
      setState(() => _centroids = {for (final c in w.countries) c.code: c.centroid});
    });
  }

  @override
  void dispose() {
    _countryCtl.dispose();
    _cityCtl.dispose();
    _countryFocus.dispose();
    _cityFocus.dispose();
    super.dispose();
  }

  /// (lat, lon) of the country centre, or its biggest city as a fallback.
  (double, double)? _countryCenter() {
    final cc = _country?.code;
    if (cc == null) return null;
    final c = _centroids[cc];
    if (c != null) return (c.dy, c.dx);
    final top = Cities.search('', countryCode: cc, limit: 1);
    return top.isEmpty ? null : (top.first.lat, top.first.lon);
  }

  HomeLocation? _current() {
    final cc = _country?.code;
    if (cc == null) return null;
    final text = _cityCtl.text.trim();
    if (text.isEmpty) {
      final c = _countryCenter();
      return HomeLocation(cc, null, c?.$1, c?.$2);
    }
    final match = (_picked != null &&
            Cities.fold(_picked!.name) == Cities.fold(text))
        ? _picked
        : Cities.byName(text, countryCode: cc);
    if (match != null) return HomeLocation(cc, match.name, match.lat, match.lon);
    final c = _countryCenter();
    return HomeLocation(cc, text, c?.$1, c?.$2);
  }

  void _emit() => widget.onChanged(_current());

  void _onCountryText(String v) {
    if (_country != null && v != _country!.name) {
      _country = null;
      _picked = null;
      _cityCtl.clear();
      _cityCommitted = false;
    }
    setState(() {});
    _emit();
  }

  void _pickCountry(Country c) {
    _country = c;
    _countryCtl.text = c.name;
    _picked = null;
    _cityCtl.clear();
    _cityCommitted = false;
    setState(() {});
    _emit();
    _cityFocus.requestFocus();
  }

  void _onCityText(String v) {
    _cityCommitted = false;
    _picked = null;
    setState(() {});
    _emit();
  }

  void _pickCity(City c) {
    _picked = c;
    _cityCtl.text = c.name;
    _cityCommitted = true;
    setState(() {});
    _emit();
    _cityFocus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final countryHits = (_countryFocus.hasFocus &&
            _country == null &&
            _countryCtl.text.trim().isNotEmpty)
        ? Countries.search(_countryCtl.text).take(5).toList()
        : const <Country>[];
    final cityText = _cityCtl.text.trim();
    final cityHits = (_cityFocus.hasFocus &&
            _country != null &&
            !_cityCommitted &&
            cityText.isNotEmpty)
        ? Cities.search(cityText, countryCode: _country!.code, limit: 4)
        : const <City>[];
    final freeText = _country != null &&
        cityText.isNotEmpty &&
        Cities.byName(cityText, countryCode: _country!.code) == null &&
        _picked == null;
    final loc = _current();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Label(context.tr('onb.country.label')),
        const SizedBox(height: 6),
        _OutlineBox(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _InputRow(
              height: 46,
              controller: _countryCtl,
              focusNode: _countryFocus,
              hint: context.tr('onb.country.hint'),
              leading: _country == null
                  ? const AppIcon(AppIconName.globe, size: 18, color: AppColors.mutedInk)
                  : Text(_country!.flag, style: const TextStyle(fontSize: 18)),
              style: AppType.body(17, weight: FontWeight.w700),
              onChanged: _onCountryText,
              textInputAction: TextInputAction.next,
            ),
            for (var i = 0; i < countryHits.length; i++)
              _SuggestionRow(
                selected: i == 0,
                lead: Text(countryHits[i].flag, style: const TextStyle(fontSize: 16)),
                text: countryHits[i].name,
                onTap: () => _pickCountry(countryHits[i]),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        _Label(context.tr('onb.city.label')),
        const SizedBox(height: 6),
        _OutlineBox(
          dim: _country == null,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _InputRow(
              height: 44,
              controller: _cityCtl,
              focusNode: _cityFocus,
              enabled: _country != null,
              hint: _country == null
                  ? context.tr('onb.city.hintFirst')
                  : context.tr('onb.city.hint'),
              leading: const AppIcon(AppIconName.search, size: 18),
              style: AppType.body(16),
              onChanged: _onCityText,
              textInputAction: TextInputAction.done,
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 160),
              alignment: Alignment.topCenter,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < cityHits.length; i++)
                  _SuggestionRow(
                    selected: i == 0,
                    lead: const AppIcon(AppIconName.pin, size: 16),
                    text: cityHits[i].name,
                    caption: cityHits[i].admin,
                    onTap: () => _pickCity(cityHits[i]),
                  ),
              ]),
            ),
          ]),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: freeText
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    context.tr('onb.city.freeText', args: {'country': _country!.name}),
                    style: AppType.body(13, color: AppColors.mutedInk, weight: FontWeight.w500),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        if (widget.showPreview) ...[
          const SizedBox(height: 14),
          HomeMiniMap(location: loc),
        ],
      ],
    );
  }
}

/// Dotted mini map with a coral pin and lat/lon caption (mock 03).
class HomeMiniMap extends StatelessWidget {
  final HomeLocation? location;
  const HomeMiniMap({super.key, required this.location});

  static String coord(BuildContext context, double lat, double lon) {
    final es = context.lang == 'es';
    final ns = lat >= 0 ? 'N' : 'S';
    final ew = lon >= 0 ? 'E' : (es ? 'O' : 'W');
    return '${lat.abs().toStringAsFixed(2)}° $ns · ${lon.abs().toStringAsFixed(2)}° $ew';
  }

  @override
  Widget build(BuildContext context) {
    final l = location;
    final has = l?.lat != null && l?.lon != null;
    return Semantics(
      label: context.tr('onb.mapLabel'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: ColoredBox(
          color: AppColors.ink,
          child: Stack(children: [
            DotMap(lat: has ? l!.lat : null, lon: has ? l!.lon : null),
            if (has)
              Positioned(
                left: 10,
                bottom: 8,
                child: Text(coord(context, l!.lat!, l.lon!),
                    style: AppType.mono(9, color: AppColors.paperCream, spacing: 1.5)),
              ),
          ]),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: AppType.mono(10, color: const Color(0xFF4A4536)));
}

class _OutlineBox extends StatelessWidget {
  final Widget child;
  final bool dim;
  const _OutlineBox({required this.child, this.dim = false});
  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        duration: const Duration(milliseconds: 160),
        opacity: dim ? 0.5 : 1,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.ink, width: 1.5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: child,
        ),
      );
}

class _InputRow extends StatelessWidget {
  final double height;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final Widget leading;
  final TextStyle style;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final TextInputAction textInputAction;
  const _InputRow({
    required this.height,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.leading,
    required this.style,
    required this.onChanged,
    required this.textInputAction,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            SizedBox(width: 22, child: Center(child: leading)),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                enabled: enabled,
                onChanged: onChanged,
                textInputAction: textInputAction,
                textCapitalization: TextCapitalization.words,
                autocorrect: false,
                scrollPadding: const EdgeInsets.only(bottom: 220),
                cursorColor: AppColors.coral,
                style: style,
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  filled: false,
                  hintText: hint,
                  hintStyle: style.copyWith(
                      color: AppColors.ink.withValues(alpha: 0.35),
                      fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ]),
        ),
      );
}

class _SuggestionRow extends StatelessWidget {
  final bool selected;
  final Widget lead;
  final String text;
  final String? caption;
  final VoidCallback onTap;
  const _SuggestionRow({
    required this.selected,
    required this.lead,
    required this.text,
    required this.onTap,
    this.caption,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.paperCream : AppColors.ink;
    return Pressable(
      onTap: onTap,
      semanticLabel: text,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : Colors.transparent,
          border: selected
              ? null
              : const Border(top: BorderSide(color: Color(0x1A1E2447))),
        ),
        child: Row(children: [
          IconTheme(
              data: IconThemeData(color: fg, size: 16),
              child: SizedBox(width: 22, child: Center(child: lead))),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.body(15, color: fg)),
          ),
          if (caption != null && caption!.isNotEmpty) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Text(caption!.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.mono(10,
                      color: selected ? AppColors.onNightMuted : AppColors.mutedInk)),
            ),
          ],
        ]),
      ),
    );
  }
}
