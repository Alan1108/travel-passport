import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/countries.dart';
import '../data/passport_store.dart';
import '../models/models.dart';
import '../widgets/globe.dart';
import '../widgets/ui/ui.dart';

/// Full-height modal: spin the globe or search the list, then stamp the place.
Future<Country?> showCountryGlobePicker(
  BuildContext context, {
  String? initialCode,
  Set<String> visited = const {},
}) {
  return showModalBottomSheet<Country>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.96,
      child: _GlobePicker(initialCode: initialCode, visited: visited),
    ),
  );
}

const _row = 56.0;

class _GlobePicker extends StatefulWidget {
  final String? initialCode;
  final Set<String> visited;
  const _GlobePicker({this.initialCode, required this.visited});

  @override
  State<_GlobePicker> createState() => _GlobePickerState();
}

class _GlobePickerState extends State<_GlobePicker> {
  final GlobeController _globe = GlobeController(autoRotate: true);
  final _search = TextEditingController();
  final _focus = FocusNode();
  final _searchKey = GlobalKey();
  final _scroll = ScrollController();
  List<Country> _items = const [];
  String? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialCode?.toUpperCase();
    Countries.ensureLoaded().then((_) {
      if (!mounted) return;
      setState(() => _items = Countries.search(_search.text));
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollToSelected(animate: false),
      );
    });
    GlobeController.preload().then((_) {
      if (mounted) setState(() {});
    });
    _search.addListener(() {
      setState(() => _items = Countries.search(_search.text));
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToSelected({bool animate = true}) {
    final i = _items.indexWhere((c) => c.code == _selected);
    if (i < 0 || !_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    final target = (i * _row - _row * 1.5).clamp(0.0, max);
    if (animate) {
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scroll.jumpTo(target);
    }
  }

  void _fromList(Country c) {
    _focus.unfocus();
    setState(() => _selected = c.code);
    if (GlobeController.hasShape(c.code)) _globe.rotateTo(c.code);
  }

  void _fromGlobe(String code) {
    if (_search.text.isNotEmpty) {
      _search.clear(); // list listener refreshes
    }
    setState(() {
      _selected = code;
      _items = Countries.search('');
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToSelected());
    _globe.rotateTo(code);
  }

  Country? get _country =>
      _selected == null ? null : Countries.byCode(_selected!);

  @override
  Widget build(BuildContext context) {
    final kb = MediaQuery.of(context).viewInsets.bottom;
    final typing = kb > 0;
    final sel = _country;
    final onGlobe = sel != null && GlobeController.hasShape(sel.code);

    final prof = context.watch<PassportStore>().profile;
    final globe = Stack(
      children: [
        Positioned.fill(
          bottom: 40,
          child: Globe(
            visited: widget.visited,
            selected: _selected,
            focusCode: widget.initialCode,
            controller: _globe,
            homePoint: prof.hasHome ? (prof.homeLat!, prof.homeLon!) : null,
            onTap: _fromGlobe,
          ),
        ),
        if (sel != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 6,
            child: Center(child: _Tag(country: sel, onGlobe: onGlobe)),
          ),
      ],
    );

    // The sheet is not inside a Scaffold, so lift it above the keyboard here.
    return Padding(
      padding: EdgeInsets.only(bottom: kb),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: Material(
          color: AppColors.paperCream,
          child: Column(
            children: [
              // Night sky with the dotted globe. Same widget at the same slot
              // whether typing or not, so neither the globe nor the search
              // field gets rebuilt (which would drop focus).
              Expanded(
                flex: typing ? 5 : 11,
                child: NightBackdrop(
                  animate: false,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: Row(
                          children: [
                            RoundIconButton(AppIconName.close,
                                semanticLabel: context.tr('common.close'),
                                onPressed: () => Navigator.of(context).pop()),
                            Expanded(
                              child: Text(
                                context.tr('globe.picker.title'),
                                textAlign: TextAlign.center,
                                style: AppType.display(20,
                                    color: AppColors.onNight, spacing: 2),
                              ),
                            ),
                            const SizedBox(width: 44),
                          ],
                        ),
                      ),
                      Expanded(child: globe),
                    ],
                  ),
                ),
              ),
              // paper: search + list
              Container(
                color: AppColors.paperCream,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.ink, width: 1.5),
                  ),
                  child: Row(children: [
                    const AppIcon(AppIconName.search, size: 18, color: AppColors.ink),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        key: _searchKey,
                        controller: _search,
                        focusNode: _focus,
                        cursorColor: AppColors.stampRed,
                        style: AppType.body(17,
                            color: AppColors.ink, weight: FontWeight.w700, height: 1.2),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          isDense: true,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                          hintText: context.tr('globe.picker.search'),
                          hintStyle: AppType.body(17,
                              color: AppColors.ink.withValues(alpha: 0.35),
                              weight: FontWeight.w600,
                              height: 1.2),
                        ),
                      ),
                    ),
                    if (_search.text.isNotEmpty)
                      Pressable(
                        onTap: _search.clear,
                        semanticLabel: context.tr('common.clear'),
                        child: const SizedBox(
                          width: 32,
                          height: 32,
                          child: Center(
                              child: AppIcon(AppIconName.close, size: 16, color: AppColors.ink)),
                        ),
                      ),
                  ]),
                ),
              ),
              Expanded(
                flex: 9,
                child: ColoredBox(
                  color: AppColors.paperCream,
                  child: _items.isEmpty
                      ? Center(
                          child: Text(
                            context.tr('globe.picker.empty'),
                            style: AppType.serif(18, color: AppColors.labelInk, italic: true),
                          ),
                        )
                      : ListView.builder(
                          controller: _scroll,
                          itemExtent: _row,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: _items.length,
                          itemBuilder: (_, i) {
                            final c = _items[i];
                            return _CountryRow(
                              country: c,
                              selected: c.code == _selected,
                              stamped: widget.visited.contains(c.code),
                              onTap: () => _fromList(c),
                            );
                          },
                        ),
                ),
              ),
              if (!typing)
                Container(
                  color: AppColors.paperCream,
                  padding: EdgeInsets.fromLTRB(
                      16, 8, 16, 14 + MediaQuery.of(context).padding.bottom * 0),
                  child: PillButton(
                    context.tr('globe.picker.confirm'),
                    leadingIcon: AppIconName.stamp,
                    onPressed: sel == null ? null : () => Navigator.of(context).pop(sel),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final Country country;
  final bool onGlobe;
  const _Tag({required this.country, required this.onGlobe});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.paperCream,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(country.flag, style: const TextStyle(fontSize: 18, height: 1.1)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              country.name.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.display(17, color: AppColors.ink, spacing: 0.6),
            ),
          ),
          if (!onGlobe) ...[
            const SizedBox(width: 8),
            Text(context.tr('globe.picker.tooSmall'),
                style: AppType.mono(8.5, color: AppColors.mutedInk, spacing: 1)),
          ],
        ],
      ),
    );
  }
}

class _CountryRow extends StatelessWidget {
  final Country country;
  final bool selected;
  final bool stamped;
  final VoidCallback onTap;
  const _CountryRow({
    required this.country,
    required this.selected,
    required this.stamped,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: country.name,
      child: Container(
        decoration: BoxDecoration(
          color: selected ? AppColors.coral.withValues(alpha: 0.16) : null,
          borderRadius: BorderRadius.circular(10),
          border: selected ? Border.all(color: AppColors.coral, width: 1.5) : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Text(country.flag, style: const TextStyle(fontSize: 24, height: 1.1)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                country.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.body(17, color: AppColors.ink, weight: FontWeight.w700),
              ),
            ),
            if (stamped)
              Text(context.tr('globe.picker.stamped'),
                  style: AppType.mono(10, color: AppColors.stampRed, spacing: 1.5)),
          ],
        ),
      ),
    );
  }
}
