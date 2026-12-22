import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../data/countries.dart';
import '../data/passport_store.dart';
import '../data/tags.dart';
import '../models/models.dart';
import '../widgets/stamp_widget.dart';
import '../widgets/ui/ui.dart';
import 'country_globe_picker.dart';

/// 07 NUEVO SELLO: full-screen cream form with a live stamp preview.
class AddTripScreen extends StatefulWidget {
  final Trip? editing;

  /// Country to prefill when adding (e.g. from the globe).
  final Country? initialCountry;
  const AddTripScreen({super.key, this.editing, this.initialCountry});

  @override
  State<AddTripScreen> createState() => _AddTripScreenState();
}

class _AddTripScreenState extends State<AddTripScreen> {
  final _place = TextEditingController();
  final _city = TextEditingController();
  final _note = TextEditingController();
  final _custom = TextEditingController();
  final _customFocus = FocusNode();
  final _placeFocus = FocusNode();

  late String _id;
  Country? _country;
  late DateTime _date;
  int _rating = 0;
  final List<String> _tags = [];
  List<String> _existing = [];
  final List<String> _added = [];
  late int _style;
  late double _rot;
  late int _ink;
  bool _flag = false;
  bool _placeError = false;
  bool _saving = false;
  bool _thunk = false;
  bool _addingTag = false;
  List<Country> _suggestions = const [];

  bool get _isEdit => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    final rnd = Random();
    _id = e?.id ?? const Uuid().v4();
    _date = e?.date ?? DateTime.now();
    _style = e?.stampStyle ?? rnd.nextInt(6);
    _rot = e?.stampRotation ?? (rnd.nextDouble() - 0.5) * 0.42;
    _flag = e?.flagStamp ?? false;
    _ink = e == null ? 0 : (e.inkIndex ?? stampHash(e.id) % kStampInks.length);
    final ic = widget.initialCountry;
    if (e == null && ic != null) {
      _country = ic;
      _place.text = ic.name;
    }
    if (e != null) {
      _place.text = Countries.placeLabel(e);
      _city.text = e.city ?? '';
      _note.text = e.note ?? '';
      _rating = e.rating;
      _tags.addAll(e.tags);
      _existing = List.of(e.photoPaths);
    }
    _place.addListener(_onPlaceChanged);
    _customFocus.addListener(() {
      if (!_customFocus.hasFocus && _addingTag) _commitTag();
    });
    Countries.ensureLoaded().then((_) {
      if (!mounted) return;
      if (e?.countryCode != null) {
        final c = Countries.byCode(e!.countryCode!);
        final label = Countries.placeLabel(e);
        // Only a place stored under the country's own name stays linked to it.
        if (c != null && label == c.name) {
          _country = c;
          if (_place.text != label) _place.text = label;
        }
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _place.dispose();
    _city.dispose();
    _note.dispose();
    _custom.dispose();
    _customFocus.dispose();
    _placeFocus.dispose();
    super.dispose();
  }

  void _onPlaceChanged() {
    final q = _place.text.trim();
    if (_country != null && q != _country!.name) _country = null;
    _suggestions = (q.isEmpty || _country != null)
        ? const []
        : Countries.search(q).take(4).toList();
    if (q.isNotEmpty) _placeError = false;
    setState(() {});
  }

  void _setCountry(Country c) {
    _country = c;
    _place.value = TextEditingValue(
        text: c.name, selection: TextSelection.collapsed(offset: c.name.length));
    _suggestions = const [];
    _placeError = false;
  }

  void _pick(Country c) {
    setState(() => _setCountry(c));
    FocusScope.of(context).nextFocus();
  }

  Future<void> _pickOnGlobe() async {
    FocusScope.of(context).unfocus();
    await Countries.ensureLoaded();
    if (!mounted) return;
    final visited = context.read<PassportStore>().visitedCodes;
    final c = await showCountryGlobePicker(context,
        initialCode: _country?.code, visited: visited);
    if (c == null || !mounted) return;
    setState(() => _setCountry(c));
  }

  Trip _draft() {
    final place = _place.text.trim();
    return Trip(
      id: _id,
      countryCode: _country?.code,
      // Known countries are stored under their English name (shown localised
      // by Countries.placeLabel). _country is cleared as soon as the text
      // stops matching its name.
      place: _country != null
          ? _country!.nameEn
          : (place.isEmpty ? context.tr('stamp.placeDefault') : place),
      city: _city.text.trim().isEmpty ? null : _city.text.trim(),
      date: _date,
      rating: _rating,
      tags: List.of(_tags),
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      photoPaths: List.of(_existing),
      stampStyle: _style,
      stampRotation: _rot,
      flagStamp: _flag && _country != null,
      inkIndex: _ink,
    );
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year + 1, 12, 31),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
              primary: AppColors.ink,
              onPrimary: AppColors.paperCream,
              surface: AppColors.paperCream,
              onSurface: AppColors.ink),
          datePickerTheme: DatePickerThemeData(
            backgroundColor: AppColors.paperCream,
            surfaceTintColor: Colors.transparent,
            headerBackgroundColor: AppColors.ink,
            headerForegroundColor: AppColors.paperCream,
            headerHeadlineStyle: AppType.display(26, color: AppColors.paperCream),
            dayStyle: AppType.body(14, color: AppColors.ink),
            yearStyle: AppType.body(15, color: AppColors.ink),
            weekdayStyle: AppType.mono(11, color: AppColors.mutedInk),
            todayBorder: const BorderSide(color: AppColors.coral, width: 1.5),
            todayForegroundColor: const WidgetStatePropertyAll(AppColors.ink),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            cancelButtonStyle: TextButton.styleFrom(
                foregroundColor: AppColors.ink, textStyle: AppType.label(13, spacing: 1.5)),
            confirmButtonStyle: TextButton.styleFrom(
                foregroundColor: AppColors.stampRed,
                textStyle: AppType.label(13, spacing: 1.5)),
          ),
        ),
        child: child!,
      ),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickPhotos() async {
    try {
      final files = await ImagePicker().pickMultiImage();
      if (files.isEmpty) return;
      setState(() {
        for (final f in files) {
          if (!_added.contains(f.path)) _added.add(f.path);
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr('stamp.photoError'))));
    }
  }

  void _commitTag() {
    final t = _custom.text.trim().replaceFirst(RegExp(r'^#+'), '');
    setState(() {
      if (t.isNotEmpty && !_tags.any((x) => x.toLowerCase() == t.toLowerCase())) {
        _tags.add(t);
      }
      _custom.clear();
      _addingTag = false;
    });
  }

  Future<void> _save() async {
    if (_place.text.trim().isEmpty) {
      setState(() => _placeError = true);
      return;
    }
    if (_saving) return;
    FocusScope.of(context).unfocus();
    // Typed a country name without picking it: link it anyway.
    if (_country == null) {
      final q = _place.text.trim().toLowerCase();
      for (final c in Countries.search(_place.text.trim())) {
        if (c.name.toLowerCase() == q) _country = c;
      }
    }
    final store = context.read<PassportStore>();
    final nav = Navigator.of(context);
    StampWidget.forget(_id);
    setState(() {
      _saving = true;
      _thunk = true;
    });
    final trip = _draft();
    final minWait = Future<void>.delayed(const Duration(milliseconds: 720));
    if (_isEdit) {
      await store.updateTrip(trip, newSourcePhotoPaths: _added);
    } else {
      await store.addTrip(trip, sourcePhotoPaths: _added);
    }
    await minWait;
    if (mounted) nav.pop();
  }

  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final draft = _draft();
    final kb = MediaQuery.of(context).viewInsets.bottom > 0;
    final tagOptions = [
      ...kSuggestedTags,
      ..._tags.where((t) => !kSuggestedTags.contains(t)),
    ];
    // Light paper screen: dark status bar icons on iOS and Android.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark, // Android
        statusBarBrightness: Brightness.light, // iOS
      ),
      child: Scaffold(
      backgroundColor: AppColors.paperCream,
      resizeToAvoidBottomInset: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const RepaintBoundary(child: CustomPaint(painter: PaperTexturePainter())),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
                  child: Row(children: [
                    RoundIconButton(AppIconName.close,
                        variant: RoundIconVariant.outline,
                        semanticLabel: context.tr('common.cancel'),
                        onPressed: () => Navigator.of(context).maybePop()),
                    Expanded(
                      child: Text(
                          context.tr(_isEdit ? 'stamp.edit.title' : 'stamp.add.title'),
                          textAlign: TextAlign.center,
                          style: AppType.display(22, spacing: 2)),
                    ),
                    RoundIconButton(AppIconName.check,
                        variant: RoundIconVariant.ink,
                        semanticLabel: context.tr('stamp.add.save'),
                        onPressed: _saving ? null : _save),
                  ]),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(0, 0, 0, kb ? 24 : 12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      _preview(draft),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                        child: _form(tagOptions),
                      ),
                    ]),
                  ),
                ),
                if (!kb)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                    child: PillButton(
                      context.tr(_isEdit ? 'stamp.submitEdit' : 'stamp.submit'),
                      leadingIcon: AppIconName.stamp,
                      onPressed: _saving ? null : _save,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }

  Widget _preview(Trip draft) {
    return Container(
      height: 156,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0x441E2447))),
      ),
      child: Stack(alignment: Alignment.center, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _saving
              ? null
              : () => setState(() {
                    _style = (_style + 1) % 6;
                    _rot = (Random().nextDouble() - 0.5) * 0.42;
                  }),
          child: StampWidget(
            key: ValueKey(_thunk),
            trip: draft,
            size: 140,
            animate: _thunk,
          ),
        ),
        Positioned(
          left: 18,
          bottom: 10,
          child: Pressable(
            onTap: _saving
                ? null
                : () => setState(() {
                      _style = (_style + 1) % 6;
                      _rot = (Random().nextDouble() - 0.5) * 0.42;
                    }),
            semanticLabel: context.tr('stamp.changeStyle'),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0x331E2447), width: 1.5)),
              child: const Center(
                  child: AppIcon(AppIconName.rotate, size: 18, color: AppColors.ink)),
            ),
          ),
        ),
        Positioned(
          right: 18,
          bottom: 10,
          child: Text(context.tr('common.preview'),
              style: AppType.mono(9, color: AppColors.mutedInk, spacing: 1.5)),
        ),
      ]),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: SectionLabel(t),
      );

  Widget _box({required Widget child, double height = 44, bool error = false, double radius = 10}) =>
      Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: error ? AppColors.stampRed : AppColors.ink, width: 1.5),
        ),
        child: child,
      );

  InputDecoration get _bare => const InputDecoration(
        isDense: true,
        isCollapsed: true,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        filled: false,
      );

  Widget _form(List<String> tagOptions) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // LUGAR
      _label(context.tr('stamp.place')),
      Row(children: [
        Expanded(
          child: _box(
            height: 48,
            error: _placeError,
            child: Row(children: [
              if (_country != null)
                Text(_country!.flag, style: const TextStyle(fontSize: 20, height: 1.1))
              else
                const AppIcon(AppIconName.pin, size: 18, color: AppColors.mutedInk),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _place,
                  focusNode: _placeFocus,
                  textAlignVertical: TextAlignVertical.center,
                  textCapitalization: TextCapitalization.words,
                  cursorColor: AppColors.stampRed,
                  style: AppType.body(17, color: AppColors.ink, weight: FontWeight.w700, height: 1.2),
                  decoration: _bare.copyWith(
                    hintText: context.tr('stamp.placeHint'),
                    hintStyle: AppType.body(17,
                        color: AppColors.ink.withValues(alpha: 0.35),
                        weight: FontWeight.w600,
                        height: 1.2),
                  ),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(width: 8),
        Pressable(
          onTap: _pickOnGlobe,
          semanticLabel: context.tr('stamp.pickOnGlobe'),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
                color: AppColors.ink, borderRadius: BorderRadius.circular(10)),
            child: const Center(
                child: AppIcon(AppIconName.globe, size: 20, color: AppColors.paperCream)),
          ),
        ),
      ]),
      if (_placeError)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(context.tr('stamp.placeError'),
              style: AppType.label(12, color: AppColors.stampRed, spacing: 0.4)),
        ),
      if (_suggestions.isNotEmpty)
        Container(
          margin: const EdgeInsets.only(top: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.ink.withValues(alpha: 0.25)),
          ),
          child: Column(children: [
            for (final c in _suggestions)
              Pressable(
                onTap: () => _pick(c),
                semanticLabel: c.name,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  child: Row(children: [
                    Text(c.flag, style: const TextStyle(fontSize: 20, height: 1.1)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(c.name,
                            style: AppType.body(16, color: AppColors.ink))),
                  ]),
                ),
              ),
          ]),
        ),
      const SizedBox(height: 14),

      // CIUDAD / FECHA
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _label(context.tr('stamp.city')),
            _box(
              child: TextField(
                controller: _city,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                cursorColor: AppColors.stampRed,
                textAlignVertical: TextAlignVertical.center,
                style: AppType.body(16, color: AppColors.ink, height: 1.2),
                decoration: _bare,
              ),
            ),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _label(context.tr('stamp.date')),
            Pressable(
              onTap: _pickDate,
              semanticLabel: context.tr('stamp.date'),
              child: _box(
                child: Row(children: [
                  const AppIcon(AppIconName.calendar, size: 18, color: AppColors.ink),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(context.fmtDate(_date, pattern: 'dd MMM yyyy'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.body(16, color: AppColors.ink, height: 1.2)),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ]),
      const SizedBox(height: 10),

      // VALORACIÓN
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        SectionLabel(context.tr('stamp.rating')),
        Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 1; i <= 5; i++)
            _StarButton(
              filled: i <= _rating,
              label: context.tr('stamp.star', count: i),
              onTap: () => setState(() => _rating = _rating == i ? 0 : i),
            ),
        ]),
      ]),
      const SizedBox(height: 6),

      // TINTA
      _label(context.tr('stamp.ink')),
      Row(children: [
        for (var i = 0; i < 4; i++) ...[
          _InkDot(
            color: kStampInks[i],
            selected: _ink == i,
            label: context.tr('stamp.ink.$i'),
            onTap: () => setState(() => _ink = i),
          ),
          if (i < 3) const SizedBox(width: 10),
        ],
        const Spacer(),
        _FlagToggle(
          label: context.tr('stamp.flag'),
          on: _flag && _country != null,
          enabled: _country != null,
          onTap: () => setState(() => _flag = !_flag),
        ),
      ]),
      const SizedBox(height: 16),

      // ETIQUETAS
      _label(context.tr('stamp.tags')),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final t in tagOptions)
          PaperChip(
            tagLabel(context, t),
            selected: _tags.contains(t),
            onTap: () => setState(() => _tags.contains(t) ? _tags.remove(t) : _tags.add(t)),
          ),
        if (_addingTag)
          SizedBox(
            width: 150,
            height: 32,
            child: DecoratedBox(
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.ink, width: 1.5)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: _custom,
                  focusNode: _customFocus,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _commitTag(),
                  cursorColor: AppColors.stampRed,
                  style: AppType.body(13, color: AppColors.ink, height: 1.2),
                  decoration: _bare.copyWith(
                    prefixText: '#',
                    prefixStyle: AppType.body(13, color: AppColors.mutedInk, height: 1.2),
                    hintText: context.tr('stamp.newTag'),
                    hintStyle: AppType.body(13,
                        color: AppColors.ink.withValues(alpha: 0.35), height: 1.2),
                  ),
                ),
              ),
            ),
          )
        else
          PaperChip.add(context.tr('stamp.addTag'), onTap: () => setState(() => _addingTag = true)),
      ]),
      const SizedBox(height: 16),

      // FOTOS · NOTA
      _label(context.tr('stamp.photosNote')),
      _photosAndNote(),
    ]);
  }

  Widget _photosAndNote() {
    final photos = [..._existing, ..._added];
    final addTile = Pressable(
      onTap: _pickPhotos,
      semanticLabel: context.tr('stamp.addPhotos'),
      child: SizedBox(
        width: 76,
        height: 76,
        child: CustomPaint(
          painter: const DashedRRectPainter(color: AppColors.ink, radius: 10),
          child: const Center(
              child: AppIcon(AppIconName.addPhoto, size: 24, color: AppColors.ink)),
        ),
      ),
    );
    final note = Container(
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0x55FFFFFF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0x331E2447), width: 1.5),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: AppIcon(AppIconName.note, size: 20, color: AppColors.labelInk),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _note,
            minLines: 2,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            textCapitalization: TextCapitalization.sentences,
            cursorColor: AppColors.stampRed,
            style: AppType.serif(17, color: AppColors.ink, italic: true, height: 1.25),
            decoration: _bare.copyWith(
              hintText: context.tr('stamp.notePh'),
              hintStyle: AppType.serif(17, color: AppColors.labelInk, italic: true, height: 1.25),
            ),
          ),
        ),
      ]),
    );
    Widget thumb(String path, VoidCallback remove) => Padding(
          padding: const EdgeInsets.only(left: 8),
          child: SizedBox(
            width: 76,
            height: 76,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(File(path),
                      fit: BoxFit.cover,
                      cacheWidth: 250,
                      errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFD9CCAE))),
                ),
              ),
              Positioned(
                right: -6,
                top: -6,
                child: Pressable(
                  onTap: remove,
                  semanticLabel: context.tr('stamp.removePhoto'),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                        color: AppColors.ink, shape: BoxShape.circle),
                    child: const Center(
                        child: AppIcon(AppIconName.close,
                            size: 12, color: AppColors.paperCream, strokeWidth: 2.4)),
                  ),
                ),
              ),
            ]),
          ),
        );
    if (photos.isEmpty) {
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        addTile,
        const SizedBox(width: 8),
        Expanded(child: note),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 84,
        child: ListView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: const EdgeInsets.only(top: 6, right: 8),
          children: [
            addTile,
            for (final p in _existing) thumb(p, () => setState(() => _existing.remove(p))),
            for (final p in _added) thumb(p, () => setState(() => _added.remove(p))),
          ],
        ),
      ),
      const SizedBox(height: 8),
      note,
    ]);
  }
}

class _StarButton extends StatelessWidget {
  final bool filled;
  final String label;
  final VoidCallback onTap;
  const _StarButton({required this.filled, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        semanticLabel: label,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: filled ? 1.0 : 0.0),
              duration: const Duration(milliseconds: 140),
              builder: (_, v, _) => CustomPaint(
                size: const Size(24, 24),
                painter: _StarPainter(v),
              ),
            ),
          ),
        ),
      );
}

class _StarPainter extends CustomPainter {
  final double fill;
  const _StarPainter(this.fill);
  @override
  void paint(Canvas canvas, Size size) {
    final path = AppIcon.pathFor(AppIconName.star).transform(
        (Matrix4.identity()..scaleByDouble(size.width / 24, size.height / 24, 1, 1)).storage);
    if (fill > 0) {
      canvas.drawPath(path, Paint()..color = AppColors.stampRed.withValues(alpha: fill));
    }
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.miter
          ..color = AppColors.stampRed);
  }

  @override
  bool shouldRepaint(_StarPainter o) => o.fill != fill;
}

class _InkDot extends StatelessWidget {
  final Color color;
  final bool selected;
  final String label;
  final VoidCallback onTap;
  const _InkDot(
      {required this.color, required this.selected, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        semanticLabel: label,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: selected
                ? [
                    BoxShadow(color: color, spreadRadius: 5),
                    const BoxShadow(color: AppColors.paperCream, spreadRadius: 3),
                  ]
                : null,
          ),
        ),
      );
}

class _FlagToggle extends StatelessWidget {
  final String label;
  final bool on, enabled;
  final VoidCallback onTap;
  const _FlagToggle(
      {required this.label, required this.on, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = on ? AppColors.paperCream : AppColors.ink;
    return Pressable(
      onTap: enabled ? onTap : null,
      semanticLabel: label,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: on ? AppColors.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.ink, width: 1.5),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            AppIcon(AppIconName.flag, size: 16, color: fg),
            const SizedBox(width: 6),
            Text(label, style: AppType.label(12, color: fg, spacing: 1.5)),
          ]),
        ),
      ),
    );
  }
}
