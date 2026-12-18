import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/passport_store.dart';
import '../models/models.dart';
import '../widgets/avatar/avatar_slot.dart';
import '../widgets/dot_map.dart';
import '../widgets/home_city_field.dart';
import '../widgets/leather_cover.dart';
import '../widgets/leather_picker.dart';
import '../widgets/ui/ui.dart';
import 'avatar_builder_screen.dart';

/// Cover editor: night backdrop, live cover preview and cream paper sections
/// (name, title, origin, photo, leather, table, language). Nothing is saved
/// until the gold SAVE pill is pressed.
class CoverEditorScreen extends StatefulWidget {
  const CoverEditorScreen({super.key});

  @override
  State<CoverEditorScreen> createState() => _CoverEditorScreenState();
}

class _CoverEditorScreenState extends State<CoverEditorScreen> {
  late PassportProfile _p;
  late final TextEditingController _owner, _title, _subtitle, _year;
  int _homeKey = 0;

  @override
  void initState() {
    super.initState();
    _p = context.read<PassportStore>().profile;
    _owner = TextEditingController(text: _p.ownerName);
    _title = TextEditingController(text: _p.title);
    _subtitle = TextEditingController(text: _p.subtitle);
    _year = TextEditingController(text: '${_p.year}');
  }

  @override
  void dispose() {
    _owner.dispose();
    _title.dispose();
    _subtitle.dispose();
    _year.dispose();
    super.dispose();
  }

  void _sync() => setState(() {
        _p = _p.copyWith(
          ownerName: _owner.text,
          title: _title.text,
          subtitle: _subtitle.text,
          year: int.tryParse(_year.text) ?? _p.year,
        );
      });

  void _onHome(HomeLocation? h) {
    if (h == null) return;
    // copyWith keeps old values for nulls, so only overwrite what we have.
    _p = _p.copyWith(
      homeCountryCode: h.countryCode,
      homeCity: h.city,
      homeLat: h.lat,
      homeLon: h.lon,
    );
  }

  void _clearHome() => setState(() {
        _p = _p.copyWith(clearHome: true);
        _homeKey++; // rebuild the field empty
      });

  Future<void> _editAvatar() async {
    final got = await AvatarBuilderScreen.open(context, initial: _p.avatar);
    if (got != null && mounted) setState(() => _p = _p.copyWith(avatar: got));
  }

  Future<void> _save() async {
    HapticFeedback.lightImpact();
    final nav = Navigator.of(context);
    await context.read<PassportStore>().saveProfile(_p);
    if (mounted) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.night,
      resizeToAvoidBottomInset: true,
      body: NightBackdrop(
        animate: false,
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
              child: Row(children: [
                RoundIconButton(AppIconName.back,
                    semanticLabel: context.tr('common.back'),
                    onPressed: () => Navigator.of(context).maybePop()),
                Expanded(
                  child: Text(context.tr('onb.editor.title'),
                      textAlign: TextAlign.center,
                      style: AppType.display(22, color: AppColors.paperCream, spacing: 2)),
                ),
                PillButton(context.tr('common.save'),
                    variant: PillVariant.gold,
                    fullWidth: false,
                    compact: true,
                    onPressed: _save),
              ]),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
                children: [
                  SizedBox(height: 300, child: LeatherCover(profile: _p)),
                  const SizedBox(height: 10),
                  _Sheet(children: [
                    _Section(
                      label: context.tr('onb.editor.name'),
                      child: _field(_owner, hint: context.tr('onb.name.hint')),
                    ),
                    _Section(
                      label: context.tr('onb.editor.titleLabel'),
                      child: Column(children: [
                        _field(_title, lines: 3),
                        const SizedBox(height: 14),
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(
                            flex: 3,
                            child: _labelled(context.tr('onb.editor.tag'), _field(_subtitle)),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 2,
                            child: _labelled(
                                context.tr('onb.editor.year'), _field(_year, number: true)),
                          ),
                        ]),
                      ]),
                    ),
                    _Section(
                      label: context.tr('onb.editor.origin'),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        HomeCityField(
                          key: ValueKey(_homeKey),
                          initialCountryCode: _p.homeCountryCode,
                          initialCity: _p.homeCity,
                          onChanged: _onHome,
                        ),
                        if (_p.homeCountryCode != null || _p.hasHome)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _TextLink(
                                label: context.tr('onb.editor.removeOrigin'),
                                onTap: _clearHome),
                          ),
                      ]),
                    ),
                    _Section(
                      label: context.tr('onb.editor.photo'),
                      child: _photo(),
                    ),
                    _Section(
                      label: context.tr('onb.leather.label'),
                      child: LeatherSwatches(
                          value: _p.coverColor,
                          onChanged: (i) => setState(() => _p = _p.copyWith(coverColor: i))),
                    ),
                    _Section(
                      label: context.tr('onb.table.label'),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 4),
                        child: TableChoiceCards(
                            value: _p.tableTheme,
                            onChanged: (i) => setState(() => _p = _p.copyWith(tableTheme: i))),
                      ),
                    ),
                    _Section(
                      label: context.tr('common.language'),
                      last: true,
                      child: SegmentedPill<String>(
                        expand: true,
                        options: [
                          ('auto', context.tr('common.language.auto')),
                          ('es', context.tr('common.language.es')),
                          ('en', context.tr('common.language.en')),
                        ],
                        value: _p.language,
                        onChanged: (v) => setState(() => _p = _p.copyWith(language: v)),
                      ),
                    ),
                  ]),
                  SizedBox(height: 28 + MediaQuery.of(context).padding.bottom),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _photo() {
    final hasAvatar = _p.avatar != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SegmentedPill<int>(
        expand: true,
        options: [(0, context.tr('onb.photo.avatar')), (1, context.tr('onb.photo.globe'))],
        value: _p.photoMode,
        onChanged: (v) => setState(() => _p = _p.copyWith(photoMode: v)),
      ),
      const SizedBox(height: 14),
      if (_p.photoMode == 1) _globePreview() else
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Container(
          decoration: const BoxDecoration(
              boxShadow: [BoxShadow(color: AppColors.coral, offset: Offset(5, 5))]),
          child: AvatarSlot(config: _p.avatar, width: 76, onTap: _editAvatar),
        ),
        const SizedBox(width: 22),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PillButton(
              hasAvatar ? context.tr('onb.editor.editAvatar') : context.tr('onb.editor.createAvatar'),
              variant: PillVariant.navy,
              compact: true,
              onPressed: _editAvatar,
            ),
            if (hasAvatar)
              Align(
                alignment: Alignment.centerLeft,
                child: _TextLink(
                    label: context.tr('common.remove'),
                    onTap: () => setState(() => _p = _p.copyWith(clearAvatar: true))),
              ),
          ]),
        ),
      ]),
    ]);
  }

  /// Live preview of the holder-page photo in "origin globe" mode.
  Widget _globePreview() {
    final has = _p.hasHome;
    final lat = has ? _p.homeLat! : -12.0;
    final lon = has ? _p.homeLon! : -62.0;
    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Container(
        width: 96,
        height: 96,
        decoration: const BoxDecoration(
          color: AppColors.indigo,
          boxShadow: [BoxShadow(color: AppColors.coral, offset: Offset(5, 5))],
        ),
        child: Center(
            child: DotGlobe(size: 84, lat: lat, lon: lon, pin: has ? (lat, lon) : null)),
      ),
      const SizedBox(width: 22),
      Expanded(
        child: Text(
          has ? context.tr('onb.photo.globeTitle') : context.tr('onb.photo.globeBody'),
          style: AppType.serif(16, height: 1.25),
        ),
      ),
    ]);
  }

  Widget _labelled(String label, Widget child) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionLabel(label),
        child,
      ]);

  Widget _field(TextEditingController c,
      {int lines = 1, bool number = false, String? hint}) {
    return TextField(
      controller: c,
      minLines: 1,
      maxLines: lines,
      keyboardType: number
          ? TextInputType.number
          : (lines > 1 ? TextInputType.multiline : TextInputType.text),
      textCapitalization: TextCapitalization.characters,
      cursorColor: AppColors.coral,
      scrollPadding: const EdgeInsets.only(bottom: 240),
      onChanged: (_) => _sync(),
      style: AppType.typed(20),
      decoration: InputDecoration(
        isDense: true,
        filled: false,
        hintText: hint,
        hintStyle: AppType.typed(17, color: AppColors.ink.withValues(alpha: 0.3)),
        contentPadding: const EdgeInsets.fromLTRB(2, 10, 2, 10),
        border: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.ink, width: 2)),
        enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.ink, width: 2)),
        focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.coral, width: 2)),
      ),
    );
  }
}

/// Cream sheet with the paper dot texture, rounded like the Compartir panel.
class _Sheet extends StatelessWidget {
  final List<Widget> children;
  const _Sheet({required this.children});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          boxShadow: AppShadows.lift,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(children: [
            const Positioned.fill(child: ColoredBox(color: AppColors.paperCream)),
            const Positioned.fill(
                child: RepaintBoundary(child: CustomPaint(painter: PaperTexturePainter()))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
            ),
          ]),
        ),
      );
}

class _Section extends StatelessWidget {
  final String label;
  final Widget child;
  final bool last;
  const _Section({required this.label, required this.child, this.last = false});

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.only(top: 14, bottom: last ? 0 : 16),
        decoration: BoxDecoration(
          border: last ? null : const Border(bottom: BorderSide(color: Color(0x1A1E2447))),
        ),
        margin: const EdgeInsets.only(bottom: 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionLabel(label),
          const SizedBox(height: 8),
          child,
        ]),
      );
}

class _TextLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _TextLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        semanticLabel: label,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(label.toUpperCase(),
              style: AppType.mono(10, color: AppColors.ink, spacing: 1)
                  .copyWith(decoration: TextDecoration.underline)),
        ),
      );
}
