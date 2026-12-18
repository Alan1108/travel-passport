import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/countries.dart';
import '../data/passport_store.dart';
import '../models/avatar.dart';
import '../widgets/avatar/avatar_view.dart';
import '../widgets/dot_map.dart';
import '../widgets/home_city_field.dart';
import '../widgets/leather_picker.dart';
import '../widgets/ui/ui.dart';
import 'avatar_builder_screen.dart';

/// Default avatar for the onboarding preview (mock: indigo backdrop, coral top).
const kOnboardingAvatar = AvatarConfig(
    skin: 1, hair: 2, hairColor: 0, clothing: 0, clothingColor: 0, background: 4);

enum _AvTab { skin, hair, outfit, bg }

/// First-run flow (mock 00-05): welcome, name, photo, origin, leather+table,
/// issue. Saves the profile with onboarded=true when the passport is issued;
/// the app gate (main.dart) then fades to the cover.
class OnboardingScreen extends StatefulWidget {
  /// Debug/test hook: start on this step.
  final int initialStep;
  const OnboardingScreen({super.key, this.initialStep = 0});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  static const _steps = 6;

  late int _step = widget.initialStep;
  bool _forward = true;
  final _name = TextEditingController();
  HomeLocation? _home;
  AvatarConfig _avatar = kOnboardingAvatar;
  bool _avatarSkipped = false;
  int _photoMode = 0;
  _AvTab _tab = _AvTab.skin;
  late int _cover;
  late int _table;
  late final AnimationController _stamp =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  bool _issuing = false;

  @override
  void initState() {
    super.initState();
    final p = context.read<PassportStore>().profile;
    _cover = p.coverColor;
    _table = p.tableTheme;
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _stamp.dispose();
    super.dispose();
  }

  String get _cleanName => _name.text.trim().replaceAll(RegExp(r'\s+'), ' ');

  bool get _canContinue => _step != 1 || _cleanName.isNotEmpty;

  void _go(int to) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _forward = to > _step;
      _step = to.clamp(0, _steps - 1);
    });
  }

  void _next() {
    if (_step < _steps - 1 && _canContinue) _go(_step + 1);
  }

  void _skip() {
    if (_step == 2) _avatarSkipped = true;
    if (_step == 3) _home = null;
    _go(_step + 1);
  }

  Future<void> _issue() async {
    if (_issuing) return;
    final store = context.read<PassportStore>();
    setState(() => _issuing = true);
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce) {
      _stamp.value = 1;
    } else {
      Timer(const Duration(milliseconds: 300), HapticFeedback.heavyImpact);
      await _stamp.forward();
    }
    await Future<void>.delayed(Duration(milliseconds: reduce ? 300 : 900));
    final h = _home;
    final hasCity = h?.city != null && h?.lat != null && h?.lon != null;
    await store.saveProfile(store.profile.copyWith(
      onboarded: true,
      ownerName: _cleanName.toUpperCase(),
      coverColor: _cover,
      tableTheme: _table,
      avatar: _avatarSkipped ? null : _avatar,
      photoMode: _photoMode,
      homeCountryCode: h?.countryCode,
      homeCity: hasCity ? h!.city : null,
      homeLat: hasCity ? h!.lat : null,
      homeLon: hasCity ? h!.lon : null,
    ));
  }

  // ------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.of(context).viewInsets.bottom > 0;
    return Scaffold(
      backgroundColor: AppColors.night,
      resizeToAvoidBottomInset: true,
      body: NightBackdrop(
        child: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 360),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: _step == 0
                ? KeyedSubtree(key: const ValueKey('welcome'), child: _welcome())
                : KeyedSubtree(
                    key: const ValueKey('steps'),
                    child: Column(
                      children: [
                        _topBar(),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 360),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              layoutBuilder: (cur, prev) =>
                                  Stack(fit: StackFit.expand, children: [...prev, ?cur]),
                              transitionBuilder: (child, a) {
                                final incoming = child.key == ValueKey(_step);
                                final dir = (incoming == _forward) ? 1.0 : -1.0;
                                if (MediaQuery.of(context).disableAnimations) {
                                  return FadeTransition(opacity: a, child: child);
                                }
                                return FadeTransition(
                                  opacity: a,
                                  child: SlideTransition(
                                    position: Tween(
                                            begin: Offset(0.08 * dir, 0),
                                            end: Offset.zero)
                                        .animate(a),
                                    child: child,
                                  ),
                                );
                              },
                              child: KeyedSubtree(
                                  key: ValueKey(_step), child: _page(context)),
                            ),
                          ),
                        ),
                        if (!keyboard) _bottomBar(),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() => Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            RoundIconButton(AppIconName.back,
                semanticLabel: context.tr('common.back'),
                onPressed: _issuing ? null : () => _go(_step - 1)),
            StepDots(step: _step + 1, total: _steps),
            const SizedBox(width: 44),
          ],
        ),
      );

  Widget _bottomBar() {
    final last = _step == _steps - 1;
    final canSkip = _step >= 2 && _step <= 4;
    return Padding(
      padding: EdgeInsets.fromLTRB(22, 4, 22, last ? 14 : 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PillButton(
            last ? context.tr('onb.issue.cta') : context.tr('common.continue'),
            variant: PillVariant.gold,
            leadingIcon: last ? AppIconName.stamp : null,
            onPressed: _canContinue && !_issuing
                ? () {
                    HapticFeedback.selectionClick();
                    last ? _issue() : _next();
                  }
                : null,
          ),
          if (!last)
            SizedBox(
              height: 44,
              child: canSkip
                  ? Pressable(
                      onTap: _skip,
                      semanticLabel: context.tr('onb.skip'),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(context.tr('onb.skip'),
                              style: AppType.body(13,
                                  color: AppColors.onNightMuted,
                                  weight: FontWeight.w500)
                                  .copyWith(letterSpacing: 1)),
                        ),
                      ),
                    )
                  : null,
            ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------- welcome

  Widget _welcome() {
    return LayoutBuilder(builder: (context, c) {
      final tall = c.maxHeight >= 700;
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 6),
            child: Text('TRAVEL PASSPORT',
                style: AppType.mono(11, color: AppColors.onNightMuted, spacing: 3)),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: 290,
                    height: 430,
                    child: Stack(clipBehavior: Clip.none, children: [
                      Positioned(
                        left: 14,
                        top: 12,
                        child: Transform.rotate(
                          angle: -3 * math.pi / 180,
                          child: _BlankPassport(
                              base: CoverPalette.covers[_cover].base,
                              dark: CoverPalette.covers[_cover].dark),
                        ),
                      ),
                      Positioned(
                        left: 180,
                        top: 322,
                        child: Transform.rotate(
                            angle: 12 * math.pi / 180, child: const _NoStampsSticker()),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(
                header: true,
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: context.tr('onb.welcome.title1')),
                    TextSpan(
                        text: context.tr('onb.welcome.title2'),
                        style: const TextStyle(fontStyle: FontStyle.italic)),
                  ]),
                  style: AppType.serif(tall ? 40 : 34, color: AppColors.paperCream, height: 1.0),
                ),
              ),
              const SizedBox(height: 10),
              Text(context.tr('onb.welcome.body'),
                  style: AppType.body(16,
                      color: AppColors.indigoPale, weight: FontWeight.w400, height: 1.35)),
            ]),
          ),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: PillButton(context.tr('onb.welcome.cta'),
                variant: PillVariant.gold,
                trailingIcon: AppIconName.forward,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  _go(1);
                }),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 14, 0, 16),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const AppIcon(AppIconName.lock, size: 12, color: Color(0xFF8D94C9)),
              const SizedBox(width: 6),
              Text(context.tr('onb.welcome.private'),
                  style: AppType.mono(10, color: const Color(0xFF8D94C9))),
            ]),
          ),
        ],
      );
    });
  }

  // ------------------------------------------------------------- pages

  Widget _page(BuildContext context) => switch (_step) {
        1 => _PaperStep(
            number: '01',
            kicker: context.tr('onb.holder'),
            title: context.tr('onb.name.title'),
            lead: context.tr('onb.name.lead'),
            top: [_nameField()],
            bottom: _coverPreview(),
          ),
        2 => _PaperStep(
            number: '02',
            kicker: context.tr('onb.photo.kicker'),
            title: context.tr('onb.photo.title'),
            lead: context.tr('onb.photo.lead'),
            top: _photoStep(),
          ),
        3 => _PaperStep(
            number: '03',
            kicker: context.tr('onb.origin.kicker'),
            title: context.tr('onb.origin.title'),
            lead: context.tr('onb.origin.lead'),
            top: [
              HomeCityField(
                initialCountryCode: _home?.countryCode,
                initialCity: _home?.city,
                showPreview: false,
                onChanged: (h) => setState(() => _home = h),
              ),
            ],
            bottom: HomeMiniMap(location: _home),
          ),
        4 => _PaperStep(
            number: '04',
            kicker: context.tr('onb.leather.kicker'),
            title: context.tr('onb.leather.title'),
            lead: context.tr('onb.leather.lead'),
            top: [
              SectionLabel(context.tr('onb.leather.label')),
              const SizedBox(height: 6),
              LeatherSwatches(value: _cover, onChanged: (i) => setState(() => _cover = i)),
              const SizedBox(height: 14),
              SectionLabel(context.tr('onb.table.label')),
              const SizedBox(height: 10),
              TableChoiceCards(value: _table, onChanged: (i) => setState(() => _table = i)),
            ],
            bottom: Row(children: [
              const AppIcon(AppIconName.settings, size: 16, color: Color(0xFF4A4536)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(context.tr('onb.leather.note'),
                    style: AppType.body(13,
                        color: const Color(0xFF4A4536), weight: FontWeight.w500)),
              ),
            ]),
          ),
        _ => _issuePage(),
      };

  Widget _nameField() {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionLabel(context.tr('onb.name.label')),
        const SizedBox(height: 6),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          cursorColor: AppColors.coral,
          maxLength: 40,
          buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
          style: AppType.typed(24),
          onSubmitted: (_) => _next(),
          decoration: InputDecoration(
            isDense: true,
            filled: false,
            hintText: context.tr('onb.name.hint'),
            hintStyle: AppType.typed(20, color: AppColors.ink.withValues(alpha: 0.3)),
            contentPadding: const EdgeInsets.fromLTRB(2, 14, 2, 14),
            border: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.ink, width: 2)),
            enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.ink, width: 2)),
            focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.coral, width: 2)),
          ),
        ),
        const SizedBox(height: 6),
        Text(context.tr('onb.name.helper'),
            style: AppType.mono(10, color: AppColors.mutedInk, spacing: 0.5)),
      ]),
    );
  }

  Widget _coverPreview() {
    final cover = CoverPalette.covers[_cover];
    final name = _cleanName.isEmpty ? '' : _cleanName.toUpperCase();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionLabel(context.tr('onb.name.preview')),
      const SizedBox(height: 8),
      SizedBox(
        height: 128,
        child: LeatherBox(
          base: cover.base,
          spine: cover.dark,
          spineWidth: 12,
          radius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              bottomLeft: Radius.circular(4),
              topRight: Radius.circular(12),
              bottomRight: Radius.circular(12)),
          child: Stack(children: [
            Positioned(
              left: 24,
              top: 16,
              child: Text('TRAVEL\nPASSPORT',
                  style: AppType.display(22, color: const Color(0xFFE8E2D0), spacing: 0)),
            ),
            const Positioned(right: 14, top: 12, child: DotGlobe(size: 70)),
            Positioned(
              left: 24,
              right: 90,
              bottom: 14,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                    border: Border(
                        bottom: BorderSide(color: Color(0x80E8B64A), width: 1))),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(name.isEmpty ? '' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.label(12, color: AppColors.gold, spacing: 2)),
                ),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }

  // -------------------------------------------------------- photo step

  List<Widget> _photoStep() {
    final globe = _photoMode == 1;
    final h = _home;
    final pin = (h?.lat != null && h?.lon != null) ? (h!.lat!, h.lon!) : null;
    return [
      SegmentedPill<int>(
        expand: true,
        options: [(0, context.tr('onb.photo.avatar')), (1, context.tr('onb.photo.globe'))],
        value: _photoMode,
        onChanged: (v) => setState(() => _photoMode = v),
      ),
      const SizedBox(height: 14),
      if (globe)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _PhotoFrame(
            color: AppColors.indigo,
            child: Center(child: DotGlobe(size: 124, lat: pin?.$1 ?? -12, lon: pin?.$2 ?? -62, pin: pin)),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('onb.photo.globeTitle'), style: AppType.serif(18, height: 1.2)),
              const SizedBox(height: 8),
              Text(context.tr('onb.photo.globeBody'),
                  style: AppType.mono(10, color: AppColors.mutedInk, spacing: 0.3, height: 1.4)),
            ]),
          ),
        ])
      else
        _avatarEditor(),
    ];
  }

  Widget _avatarEditor() {
    final a = _avatar;
    final glasses = a.glasses != 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _PhotoFrame(
          color: AvatarOptions.backgrounds[a.background],
          child: OverflowBox(
            alignment: Alignment.topCenter,
            maxHeight: 190,
            maxWidth: 150,
            child: AvatarView(config: a, size: 150, passportPhoto: false),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _InkPill(
              label: context.tr('onb.photo.surprise'),
              icon: AppIconName.rotate,
              filled: true,
              onTap: () {
                HapticFeedback.lightImpact();
                final r = AvatarConfig.random();
                setState(() => _avatar = r.copyWith(
                    background: 4 + math.Random().nextInt(AvatarOptions.backgrounds.length - 4)));
              },
            ),
            const SizedBox(height: 8),
            _InkPill(
              label: glasses ? context.tr('onb.photo.glassesOff') : context.tr('onb.photo.glassesOn'),
              onTap: () => setState(() => _avatar = a.copyWith(glasses: glasses ? 0 : 1)),
            ),
            const SizedBox(height: 8),
            Text(context.tr('onb.photo.note'),
                style: AppType.mono(10, color: AppColors.mutedInk, spacing: 0.3, height: 1.4)),
            Pressable(
              onTap: _openBuilder,
              semanticLabel: context.tr('onb.photo.more'),
              child: Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 4),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(
                    child: Text(context.tr('onb.photo.more').toUpperCase(),
                        style: AppType.mono(10, color: AppColors.ink, spacing: 1)
                            .copyWith(decoration: TextDecoration.underline)),
                  ),
                  const SizedBox(width: 4),
                  const AppIcon(AppIconName.forward, size: 12),
                ]),
              ),
            ),
          ]),
        ),
      ]),
      const SizedBox(height: 14),
      SegmentedPill<_AvTab>(
        expand: true,
        options: [
          (_AvTab.skin, context.tr('onb.tab.skin')),
          (_AvTab.hair, context.tr('onb.tab.hair')),
          (_AvTab.outfit, context.tr('onb.tab.outfit')),
          (_AvTab.bg, context.tr('onb.tab.bg')),
        ],
        value: _tab,
        onChanged: (v) => setState(() => _tab = v),
      ),
      const SizedBox(height: 12),
      ..._tabBody(),
    ]);
  }

  Future<void> _openBuilder() async {
    final got = await AvatarBuilderScreen.open(context, initial: _avatar);
    if (got != null && mounted) setState(() => _avatar = got);
  }

  List<Widget> _tabBody() {
    final a = _avatar;
    switch (_tab) {
      case _AvTab.skin:
        return [
          _Swatches(AvatarOptions.skins, a.skin, 'onb.av.skin',
              (i) => setState(() => _avatar = a.copyWith(skin: i))),
        ];
      case _AvTab.hair:
        return [
          _StyleRow(
            count: AvatarOptions.hairNames.length,
            keyPrefix: 'onb.av.hair',
            value: a.hair,
            onTap: (i) => setState(() => _avatar = a.copyWith(hair: i, headwear: 0)),
          ),
          const SizedBox(height: 12),
          _Swatches(AvatarOptions.hairColors, a.hairColor, 'onb.av.hairColor',
              (i) => setState(() => _avatar = a.copyWith(hairColor: i))),
        ];
      case _AvTab.outfit:
        return [
          _StyleRow(
            count: AvatarOptions.clothingNames.length,
            keyPrefix: 'onb.av.clothing',
            value: a.clothing,
            onTap: (i) => setState(() => _avatar = a.copyWith(clothing: i)),
          ),
          const SizedBox(height: 12),
          _Swatches(AvatarOptions.clothingColors, a.clothingColor, 'onb.av.clothingColor',
              (i) => setState(() => _avatar = a.copyWith(clothingColor: i))),
        ];
      case _AvTab.bg:
        return [
          _Swatches(AvatarOptions.backgrounds, a.background, 'onb.av.bg',
              (i) => setState(() => _avatar = a.copyWith(background: i))),
        ];
    }
  }

  // ------------------------------------------------------------- issue

  Widget _issuePage() {
    final h = _home;
    final country = h == null ? null : Countries.byCode(h.countryCode);
    final now = DateTime.now();
    final issued = '${now.day} ${context.monthShort(now.month)} ${now.year}';
    final from = h == null
        ? context.tr('onb.issue.noOrigin')
        : [if (h.city != null) h.city!, ?country?.name].join(', ');
    final stampPlace =
        (h?.city ?? country?.name ?? context.tr('onb.issue.world')).toUpperCase();
    final showAvatar = _photoMode == 0 && !_avatarSkipped;
    final pin = (h?.lat != null && h?.lon != null) ? (h!.lat!, h.lon!) : null;

    Widget field(String label, String value) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.toUpperCase(),
                style: AppType.mono(9, color: AppColors.mutedInk, height: 1.2)),
            const SizedBox(height: 3),
            Text(value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppType.typed(17, height: 1.2)),
          ],
        );

    return _PaperStep(
      number: '05',
      kicker: context.tr('onb.issue.kicker'),
      title: context.tr('onb.issue.title'),
      lead: context.tr('onb.issue.lead'),
      top: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (showAvatar || _photoMode == 1)
            _PhotoFrame(
              width: 92,
              height: 108,
              shadow: 5,
              color: showAvatar ? AvatarOptions.backgrounds[_avatar.background] : AppColors.indigo,
              child: showAvatar
                  ? OverflowBox(
                      alignment: Alignment.topCenter,
                      maxHeight: 116,
                      maxWidth: 92,
                      child: AvatarView(config: _avatar, size: 92, passportPhoto: false))
                  : Center(
                      child: DotGlobe(
                          size: 76, lat: pin?.$1 ?? -12, lon: pin?.$2 ?? -62, pin: pin)),
            ),
          if (showAvatar || _photoMode == 1) const SizedBox(width: 20),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              field(context.tr('onb.issue.holder'), _cleanName.toUpperCase()),
              const SizedBox(height: 12),
              field(context.tr('onb.issue.origin'), from),
              const SizedBox(height: 12),
              field(context.tr('onb.issue.issued'), issued),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        SizedBox(
          height: 158,
          child: Center(
            child: AnimatedBuilder(
              animation: _stamp,
              builder: (context, _) => _IssuedStamp(t: _stamp.value, place: stampPlace, year: now.year),
            ),
          ),
        ),
      ],
      bottom: _Mrz(name: _cleanName, cc: country?.code ?? 'XX', city: h?.city, year: now.year),
      thud: _stamp,
    );
  }
}

// ======================================================== page scaffolding

/// Cream page on the indigo block with the mock's header row, title (Anton 34),
/// serif lead, content and an optional bottom-pinned part. Scrolls when short.
class _PaperStep extends StatelessWidget {
  final String number, kicker, title, lead;
  final List<Widget> top;
  final Widget? bottom;
  final Animation<double>? thud;
  const _PaperStep({
    required this.number,
    required this.kicker,
    required this.title,
    required this.lead,
    required this.top,
    this.bottom,
    this.thud,
  });

  @override
  Widget build(BuildContext context) {
    final mono = AppType.mono(10, color: AppColors.mutedInk, spacing: 1.5);
    Widget page = PaperPage(
      padding: const EdgeInsets.fromLTRB(30, 20, 22, 18),
      child: LayoutBuilder(builder: (context, c) {
        return SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Flexible(child: Text('$number · ${kicker.toUpperCase()}', style: mono, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 8),
                    Text(context.tr('onb.holderTag'), style: mono),
                  ]),
                  const SizedBox(height: 12),
                  Semantics(
                    header: true,
                    child: Text(title.toUpperCase(),
                        style: AppType.display(34, spacing: 0.5, height: 1.0)),
                  ),
                  const SizedBox(height: 12),
                  Text(lead,
                      style: AppType.serif(18, color: const Color(0xFF3A3F63), height: 1.25)),
                  const SizedBox(height: 14),
                  ...top,
                ]),
                if (bottom != null)
                  Padding(padding: const EdgeInsets.only(top: 16), child: bottom!),
              ],
            ),
          ),
        );
      }),
    );
    if (thud != null) {
      page = AnimatedBuilder(
        animation: thud!,
        builder: (context, child) {
          final t = thud!.value;
          final k = (t > 0.36 && t < 0.58) ? (1 - ((t - 0.44).abs() / 0.14)).clamp(0.0, 1.0) : 0.0;
          return Transform.translate(offset: Offset(0, 3 * k), child: child);
        },
        child: page,
      );
    }
    return page;
  }
}

// =============================================================== pieces

class _PhotoFrame extends StatelessWidget {
  final Color color;
  final Widget child;
  final double width, height, shadow;
  const _PhotoFrame(
      {required this.color,
      required this.child,
      this.width = 150,
      this.height = 176,
      this.shadow = 7});

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: color,
          boxShadow: [BoxShadow(color: AppColors.coral, offset: Offset(shadow, shadow))],
        ),
        child: child,
      );
}

class _InkPill extends StatelessWidget {
  final String label;
  final AppIconName? icon;
  final bool filled;
  final VoidCallback onTap;
  const _InkPill({required this.label, required this.onTap, this.icon, this.filled = false});

  @override
  Widget build(BuildContext context) {
    final fg = filled ? AppColors.paperCream : AppColors.ink;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: filled ? AppColors.ink : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.ink, width: 1.5),
        ),
        alignment: Alignment.center,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            AppIcon(icon!, size: 16, color: fg),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.label(11.5, color: fg, spacing: 0.6)),
          ),
        ]),
      ),
    );
  }
}

class _Swatches extends StatelessWidget {
  final List<Color> colors;
  final int value;
  final String keyPrefix;
  final ValueChanged<int> onTap;
  const _Swatches(this.colors, this.value, this.keyPrefix, this.onTap);

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 10,
        runSpacing: 12,
        children: [
          for (var i = 0; i < colors.length; i++)
            Pressable(
              onTap: () => onTap(i),
              semanticLabel: context.tr('$keyPrefix.$i'),
              child: Container(
                width: 36,
                height: 36,
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors[i],
                  border: Border.all(color: const Color(0x331E2447), width: 1.5),
                  boxShadow: i == value
                      ? const [
                          BoxShadow(color: AppColors.ink, spreadRadius: 5),
                          BoxShadow(color: AppColors.paperCream, spreadRadius: 3),
                        ]
                      : const [],
                ),
              ),
            ),
        ],
      );
}

class _StyleRow extends StatelessWidget {
  final int count;
  final String keyPrefix;
  final int value;
  final ValueChanged<int> onTap;
  const _StyleRow(
      {required this.count,
      required this.keyPrefix,
      required this.value,
      required this.onTap});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: count,
          clipBehavior: Clip.none,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final sel = i == value;
            return Pressable(
              onTap: () => onTap(i),
              child: Container(
                constraints: const BoxConstraints(minWidth: 64),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: sel ? AppColors.ink : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.ink, width: 1.5),
                ),
                child: Text(context.tr('$keyPrefix.$i'),
                    style: AppType.body(12,
                        color: sel ? AppColors.paperCream : AppColors.ink)),
              ),
            );
          },
        ),
      );
}

class _Mrz extends StatelessWidget {
  final String name, cc;
  final String? city;
  final int year;
  const _Mrz({required this.name, required this.cc, required this.city, required this.year});

  static String _fit(String s) => s.length >= 30 ? s.substring(0, 30) : s.padRight(30, '<');

  @override
  Widget build(BuildContext context) {
    const from = 'ÁÀÄÂÉÈËÊÍÌÏÎÓÒÖÔÚÙÜÛÑÇ';
    const to = 'AAAAEEEEIIIIOOOOUUUUNC';
    final parts = name
        .toUpperCase()
        .split('')
        .map((c) => from.contains(c) ? to[from.indexOf(c)] : c)
        .join()
        .replaceAll(RegExp(r'[^A-Z ]'), '')
        .split(' ')
        .where((s) => s.isNotEmpty)
        .toList();
    final sur = parts.isEmpty ? '' : parts.last;
    final given = parts.length > 1 ? parts.sublist(0, parts.length - 1).join('<') : '';
    final cityCode = (city ?? 'XXX')
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z]'), '')
        .padRight(3, 'X')
        .substring(0, 3);
    final l1 = _fit('P<$cc$sur<<$given');
    final l2 = _fit('TP0001<$cityCode<$year');
    return Container(
      padding: const EdgeInsets.only(top: 8),
      decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0x551E2447)))),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text('$l1\n$l2',
            style: AppType.mono(11.5, spacing: 1.2, height: 1.6)),
      ),
    );
  }
}

/// Round red "EMITIDO" ink stamp. t = 0: faint dashed ghost; 0..1 thunks in.
class _IssuedStamp extends StatelessWidget {
  final double t;
  final String place;
  final int year;
  const _IssuedStamp({required this.t, required this.place, required this.year});

  @override
  Widget build(BuildContext context) {
    final drop = Curves.easeInCubic.transform((t / 0.4).clamp(0.0, 1.0));
    final settle = Curves.easeOut.transform(((t - 0.4) / 0.35).clamp(0.0, 1.0));
    final scale = t == 0 ? 1.0 : 2.4 - 1.4 * drop + 0.05 * (1 - settle) * (t > 0.4 ? 1 : 0);
    final opacity = t == 0 ? 1.0 : (t / 0.25).clamp(0.0, 1.0) * (0.5 + 0.4 * drop);
    return Opacity(
      opacity: opacity,
      child: Transform.rotate(
        angle: -12 * math.pi / 180,
        child: Transform.scale(
          scale: scale,
          child: SizedBox(
            width: 136,
            height: 136,
            child: CustomPaint(
              painter: _StampRingPainter(ghost: t == 0),
              child: t == 0
                  ? Center(
                      child: Text(context.tr('onb.issue.ghost'),
                          textAlign: TextAlign.center,
                          style: AppType.mono(9,
                              color: AppColors.stampRed.withValues(alpha: 0.5), spacing: 1.5)))
                  : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('TRAVEL PASSPORT',
                          style: AppType.mono(9, color: AppColors.stampRed, spacing: 2)),
                      Text(context.tr('onb.issue.stamp'),
                          style: AppType.display(30, color: AppColors.stampRed, spacing: 0, height: 1.05)),
                      Text('$place · $year',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.mono(10, color: AppColors.stampRed, spacing: 0.5)),
                    ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _StampRingPainter extends CustomPainter {
  final bool ghost;
  const _StampRingPainter({required this.ghost});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final col = AppColors.stampRed.withValues(alpha: ghost ? 0.35 : 1);
    final outer = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = col;
    if (ghost) {
      final path = Path()..addOval(Rect.fromCircle(center: c, radius: r - 1.5));
      for (final m in path.computeMetrics()) {
        for (double d = 0; d < m.length; d += 12) {
          canvas.drawPath(m.extractPath(d, math.min(d + 7, m.length)), outer);
        }
      }
      return;
    }
    canvas.drawCircle(c, r - 1.5, outer);
    canvas.drawCircle(
        c,
        r - 3 - 5.75,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = col);
  }

  @override
  bool shouldRepaint(_StampRingPainter o) => o.ghost != ghost;
}

// ============================================================= welcome art

class _BlankPassport extends StatelessWidget {
  final Color base, dark;
  const _BlankPassport({required this.base, required this.dark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      height: 356,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(6),
            bottomLeft: Radius.circular(6),
            topRight: Radius.circular(14),
            bottomRight: Radius.circular(14)),
        boxShadow: const [BoxShadow(color: Color(0xAA000000), blurRadius: 40, offset: Offset(0, 24))],
      ),
      child: LeatherBox(
        base: base,
        radius: const BorderRadius.only(
            topLeft: Radius.circular(6),
            bottomLeft: Radius.circular(6),
            topRight: Radius.circular(14),
            bottomRight: Radius.circular(14)),
        child: Stack(children: [
          Positioned(left: 0, top: 0, bottom: 0, width: 16, child: ColoredBox(color: dark)),
          Positioned(
            left: 24,
            top: 10,
            right: 10,
            bottom: 10,
            child: CustomPaint(painter: _DashedBorderPainter()),
          ),
          Positioned(
            left: 30,
            right: 14,
            top: 44,
            child: Text('TRAVEL\nPASSPORT',
                textAlign: TextAlign.center,
                style: AppType.display(34, color: const Color(0xFFE8E2D0), spacing: 0)),
          ),
          const Positioned(left: 68, top: 134, child: DotGlobe(size: 130)),
          Positioned(
            left: 24,
            right: 10,
            bottom: 26,
            child: Text('— — — — — — —',
                textAlign: TextAlign.center,
                style: AppType.mono(11, color: const Color(0x80C9CFF5), spacing: 3)),
          ),
        ]),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(RRect.fromRectAndCorners(Offset.zero & size,
          topLeft: const Radius.circular(4),
          bottomLeft: const Radius.circular(4),
          topRight: const Radius.circular(10),
          bottomRight: const Radius.circular(10)));
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0x30FFFFFF);
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, math.min(d + 4, m.length)), p);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter o) => false;
}

class _NoStampsSticker extends StatelessWidget {
  const _NoStampsSticker();

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 104,
        height: 104,
        child: CustomPaint(
          painter: _StickerRingPainter(),
          child: Opacity(
            opacity: 0.9,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(context.tr('onb.welcome.sticker1'),
                  style: AppType.mono(9, color: AppColors.gold, spacing: 2)),
              Text(context.tr('onb.welcome.sticker2'),
                  style: AppType.display(22, color: AppColors.gold, spacing: 0)),
              Text(context.tr('onb.welcome.sticker3'),
                  style: AppType.mono(9, color: AppColors.gold, spacing: 2)),
            ]),
          ),
        ),
      );
}

class _StickerRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addOval(Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 - 1.5));
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = AppColors.gold;
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, math.min(d + 6, m.length)), p);
      }
    }
  }

  @override
  bool shouldRepaint(_StickerRingPainter o) => false;
}
