import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/avatar.dart';
import '../ui/ui.dart';
import 'avatar_view.dart';

/// Which part of the 100 x 125 portrait each category zooms to in its chips.
const _faceFocus = Rect.fromLTWH(11, 10, 78, 97.5);
const _eyesFocus = Rect.fromLTWH(30, 42, 40, 50);
const _mouthFocus = Rect.fromLTWH(30, 58, 40, 50);
const _clothesFocus = Rect.fromLTWH(8, 27.5, 84, 105);

enum _Tab { face, hair, eyes, mouth, facialHair, glasses, hat, clothes, photo }

String _tabKey(_Tab t) => 'onb.bt.${t.name}';

/// Reusable character builder: live preview on top, category tabs and option
/// chips below. Needs a bounded height. Emits every change via [onChanged].
class AvatarBuilder extends StatefulWidget {
  final AvatarConfig initial;
  final ValueChanged<AvatarConfig> onChanged;

  const AvatarBuilder({super.key, required this.initial, required this.onChanged});

  @override
  State<AvatarBuilder> createState() => _AvatarBuilderState();
}

class _AvatarBuilderState extends State<AvatarBuilder> {
  late AvatarConfig _c = widget.initial;
  final _history = <AvatarConfig>[];
  _Tab _tab = _Tab.face;
  int _pop = 0; // bumps to retrigger the preview "pop"
  final _rnd = Random();

  void _set(AvatarConfig next, {bool haptic = true}) {
    if (next == _c) return;
    if (haptic) HapticFeedback.selectionClick();
    setState(() {
      _history.add(_c);
      if (_history.length > 40) _history.removeAt(0);
      _c = next;
      _pop++;
    });
    widget.onChanged(_c);
  }

  void _undo() {
    if (_history.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _c = _history.removeLast();
      _pop++;
    });
    widget.onChanged(_c);
  }

  void _surprise() {
    HapticFeedback.lightImpact();
    // Keep the background the user picked: it is about the photo, not the person.
    _set(AvatarConfig.random(_rnd).copyWith(background: _c.background), haptic: false);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return LayoutBuilder(builder: (context, box) {
      final h = box.maxHeight;
      final panelH = (h * 0.52).clamp(200.0, 360.0);
      final previewH = (h - panelH - 8).clamp(120.0, 520.0);
      // Preview size: fit the 4:5 photo (plus its coral offset) in the area.
      final photoH = (previewH - 74).clamp(96.0, 330.0);
      final photoW = photoH * kAvatarW / kAvatarH;

      return Column(
        children: [
          SizedBox(
            height: previewH,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8, bottom: 8),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(_pop),
                    tween: Tween(begin: reduce || _pop == 0 ? 1 : 0.97, end: 1),
                    duration: reduce ? Duration.zero : const Duration(milliseconds: 260),
                    curve: Curves.easeOutBack,
                    builder: (_, v, child) => Transform.scale(scale: v, child: child),
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        boxShadow: [
                          BoxShadow(color: AppColors.coral, offset: Offset(7, 7)),
                        ],
                      ),
                      child: AvatarView(config: _c, size: photoW, passportPhoto: false),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ActionPill(
                      label: context.tr('common.undo'),
                      icon: AppIconName.back,
                      onTap: _history.isEmpty ? null : _undo,
                    ),
                    const SizedBox(width: 10),
                    _ActionPill(
                      label: context.tr('onb.photo.surprise'),
                      icon: AppIconName.rotate,
                      filled: true,
                      onTap: _surprise,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: panelH,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
              child: ColoredBox(
                color: AppColors.paperCream,
                child: Column(
                  children: [
                    _tabs(),
                    Expanded(
                      child: ListView(
                        key: PageStorageKey('avatar-tab-${_tab.name}'),
                        padding: const EdgeInsets.fromLTRB(0, 4, 0, 28),
                        children: _rows(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _tabs() {
    return SizedBox(
      height: 58,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: _Tab.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final t = _Tab.values[i];
          final sel = t == _tab;
          return Pressable(
            semanticLabel: context.tr(_tabKey(t)),
            onTap: () => setState(() => _tab = t),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: sel ? AppColors.ink : const Color(0x1A1E2447),
                borderRadius: BorderRadius.circular(17),
              ),
              child: Text(context.tr(_tabKey(t)).toUpperCase(),
                  style: AppType.label(12,
                      color: sel ? AppColors.paperCream : AppColors.ink, spacing: 1)),
            ),
          );
        },
      ),
    );
  }

  // ------------------------------------------------------------- option rows

  List<Widget> _rows() {
    switch (_tab) {
      case _Tab.face:
        return [
          _swatchRow('skin', AvatarOptions.skins, 'skin', _c.skin,
              (i) => _set(_c.copyWith(skin: i))),
          _chipRow('face', 'face', AvatarOptions.faceNames.length, _c.face, _faceFocus,
              (i) => _c.copyWith(face: i), (i) => _set(_c.copyWith(face: i))),
          _chipRow('nose', 'nose', AvatarOptions.noseNames.length, _c.nose, _mouthFocusNose,
              (i) => _c.copyWith(nose: i, glasses: 0, facialHair: 0, accessory: 0),
              (i) => _set(_c.copyWith(nose: i))),
          _chipRow('extras', 'accessory', AvatarOptions.accessoryNames.length, _c.accessory,
              _faceFocus, (i) => _c.copyWith(accessory: i, headwear: 0),
              (i) => _set(_c.copyWith(accessory: i))),
        ];
      case _Tab.hair:
        return [
          _chipRow('style', 'hair', AvatarOptions.hairNames.length, _c.hair, _faceFocus,
              (i) => _c.copyWith(hair: i, headwear: 0), (i) => _set(_c.copyWith(hair: i))),
          _swatchRow('colour', AvatarOptions.hairColors, 'hairColor', _c.hairColor,
              (i) => _set(_c.copyWith(hairColor: i))),
        ];
      case _Tab.eyes:
        return [
          _chipRow('eyes', 'eyes', AvatarOptions.eyeNames.length, _c.eyes, _eyesFocus,
              (i) => _c.copyWith(eyes: i, glasses: 0), (i) => _set(_c.copyWith(eyes: i))),
          _chipRow('brows', 'brows', AvatarOptions.browNames.length, _c.brows, _eyesFocus,
              (i) => _c.copyWith(brows: i, glasses: 0), (i) => _set(_c.copyWith(brows: i))),
        ];
      case _Tab.mouth:
        return [
          _chipRow('expression', 'mouth', AvatarOptions.mouthNames.length, _c.mouth,
              _mouthFocus, (i) => _c.copyWith(mouth: i, facialHair: 0),
              (i) => _set(_c.copyWith(mouth: i))),
        ];
      case _Tab.facialHair:
        return [
          _chipRow('facialHair', 'facialHair', AvatarOptions.facialHairNames.length,
              _c.facialHair, _mouthFocus, (i) => _c.copyWith(facialHair: i),
              (i) => _set(_c.copyWith(facialHair: i))),
          _swatchRow('colour', AvatarOptions.hairColors, 'hairColor', _c.hairColor,
              (i) => _set(_c.copyWith(hairColor: i)), noteKey: 'onb.bl.sameAsHair'),
        ];
      case _Tab.glasses:
        return [
          _chipRow('glasses', 'glasses', AvatarOptions.glassesNames.length, _c.glasses,
              _eyesFocus, (i) => _c.copyWith(glasses: i),
              (i) => _set(_c.copyWith(glasses: i))),
        ];
      case _Tab.hat:
        return [
          _chipRow('headwear', 'headwear', AvatarOptions.headwearNames.length, _c.headwear,
              _faceFocus, (i) => _c.copyWith(headwear: i),
              (i) => _set(_c.copyWith(headwear: i))),
          _swatchRow('colour', AvatarOptions.clothingColors, 'clothingColor', _c.clothingColor,
              (i) => _set(_c.copyWith(clothingColor: i)), noteKey: 'onb.bl.matchesClothes'),
        ];
      case _Tab.clothes:
        return [
          _chipRow('clothes', 'clothing', AvatarOptions.clothingNames.length, _c.clothing,
              _clothesFocus, (i) => _c.copyWith(clothing: i),
              (i) => _set(_c.copyWith(clothing: i))),
          _swatchRow('colour', AvatarOptions.clothingColors, 'clothingColor', _c.clothingColor,
              (i) => _set(_c.copyWith(clothingColor: i))),
        ];
      case _Tab.photo:
        return [
          _swatchRow('background', AvatarOptions.backgrounds, 'bg', _c.background,
              (i) => _set(_c.copyWith(background: i))),
        ];
    }
  }

  static const _mouthFocusNose = Rect.fromLTWH(27, 46, 46, 57.5);

  Widget _rowLabel(String labelKey, {String? noteKey}) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(
          children: [
            SectionLabel(context.tr('onb.bl.$labelKey')),
            if (noteKey != null) ...[
              const SizedBox(width: 8),
              Text(context.tr(noteKey),
                  style: AppType.body(12,
                      color: AppColors.mutedInk, weight: FontWeight.w500)),
            ],
          ],
        ),
      );

  Widget _swatchRow(String label, List<Color> colors, String group, int selected,
      ValueChanged<int> onTap,
      {String? noteKey}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _rowLabel(label, noteKey: noteKey),
        SizedBox(
          height: 50,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            itemCount: colors.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _Swatch(
              color: colors[i],
              name: context.tr('onb.av.$group.$i'),
              selected: i == selected,
              onTap: () => onTap(i),
            ),
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _chipRow(String label, String group, int count, int selected, Rect focus,
      AvatarConfig Function(int) preview, ValueChanged<int> onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _rowLabel(label),
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: count,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => _OptionChip(
              config: preview(i),
              name: context.tr('onb.av.$group.$i'),
              focus: focus,
              selected: i == selected,
              onTap: () => onTap(i),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class _OptionChip extends StatelessWidget {
  final AvatarConfig config;
  final String name;
  final Rect focus;
  final bool selected;
  final VoidCallback onTap;
  const _OptionChip(
      {required this.config,
      required this.name,
      required this.focus,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: name,
      child: SizedBox(
        width: 64,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: selected ? AppColors.ink : const Color(0x401E2447),
                  width: selected ? 2.5 : 1,
                ),
              ),
              child: AvatarView(
                  config: config, size: 52, passportPhoto: false, focus: focus),
            ),
            const SizedBox(height: 4),
            Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.mono(9.5,
                    color: selected ? AppColors.ink : AppColors.mutedInk, spacing: 0.3)),
          ],
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  final Color color;
  final String name;
  final bool selected;
  final VoidCallback onTap;
  const _Swatch(
      {required this.color,
      required this.name,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: name,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(color: const Color(0x331E2447), width: 1.5),
            boxShadow: selected
                ? const [
                    BoxShadow(color: AppColors.ink, spreadRadius: 5),
                    BoxShadow(color: AppColors.paperCream, spreadRadius: 3),
                  ]
                : const [],
          ),
        ),
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final String label;
  final AppIconName icon;
  final VoidCallback? onTap;
  final bool filled;
  const _ActionPill(
      {required this.label, required this.icon, required this.onTap, this.filled = false});

  @override
  Widget build(BuildContext context) {
    final fg = filled ? AppColors.ink : AppColors.onNight;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: filled ? AppColors.gold : AppColors.navyGlass,
            borderRadius: BorderRadius.circular(22),
            border: filled ? null : Border.all(color: AppColors.hairlineNight),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            AppIcon(icon, size: 16, color: fg),
            const SizedBox(width: 8),
            Text(label.toUpperCase(), style: AppType.label(12, color: fg, spacing: 1.5)),
          ]),
        ),
      ),
    );
  }
}
