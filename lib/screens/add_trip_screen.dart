import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../data/countries.dart';
import '../data/passport_store.dart';
import '../data/tags.dart';
import '../models/models.dart';
import '../theme/tokens.dart';
import '../widgets/mat_background.dart';
import '../widgets/paper_sheet.dart';
import '../widgets/stamp_widget.dart';

class AddTripScreen extends StatefulWidget {
  final Trip? editing;
  const AddTripScreen({super.key, this.editing});

  @override
  State<AddTripScreen> createState() => _AddTripScreenState();
}

class _AddTripScreenState extends State<AddTripScreen> {
  final _place = TextEditingController();
  final _city = TextEditingController();
  final _note = TextEditingController();
  final _custom = TextEditingController();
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
  bool _placeError = false;
  bool _saving = false;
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
    if (e != null) {
      _place.text = e.place;
      _city.text = e.city ?? '';
      _note.text = e.note ?? '';
      _rating = e.rating;
      _tags.addAll(e.tags);
      _existing = List.of(e.photoPaths);
    }
    _place.addListener(_onPlaceChanged);
    Countries.ensureLoaded().then((_) {
      if (!mounted) return;
      if (e?.countryCode != null) {
        _country = Countries.byCode(e!.countryCode!);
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
    _placeFocus.dispose();
    super.dispose();
  }

  void _onPlaceChanged() {
    final q = _place.text.trim();
    if (_country != null && q != _country!.name) _country = null;
    _suggestions = (q.isEmpty || _country != null) ? const [] : Countries.search(q).take(5).toList();
    if (q.isNotEmpty) _placeError = false;
    setState(() {});
  }

  void _pick(Country c) {
    _country = c;
    _place.value = TextEditingValue(
        text: c.name, selection: TextSelection.collapsed(offset: c.name.length));
    setState(() => _suggestions = const []);
    FocusScope.of(context).nextFocus();
  }

  Trip _draft() {
    final place = _place.text.trim();
    return Trip(
      id: _id,
      countryCode: _country?.code,
      place: place.isEmpty ? 'Your place' : place,
      city: _city.text.trim().isEmpty ? null : _city.text.trim(),
      date: _date,
      rating: _rating,
      tags: List.of(_tags),
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      photoPaths: List.of(_existing),
      stampStyle: _style,
      stampRotation: _rot,
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year + 1, 12, 31),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
              primary: AppColors.ink, onPrimary: AppColors.paper,
              surface: AppColors.paper, onSurface: AppColors.ink),
          dialogTheme: const DialogThemeData(backgroundColor: AppColors.paper),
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
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open your photos.')));
    }
  }

  void _addCustomTag() {
    final t = _custom.text.trim();
    if (t.isEmpty) return;
    setState(() {
      if (!_tags.any((x) => x.toLowerCase() == t.toLowerCase())) _tags.add(t);
      _custom.clear();
    });
  }

  Future<void> _save() async {
    if (_place.text.trim().isEmpty) {
      setState(() => _placeError = true);
      return;
    }
    if (_saving) return;
    setState(() => _saving = true);
    final store = context.read<PassportStore>();
    final nav = Navigator.of(context);
    // Typed a country name without picking it: link it anyway.
    if (_country == null) {
      final q = _place.text.trim().toLowerCase();
      for (final c in Countries.search(_place.text.trim())) {
        if (c.name.toLowerCase() == q) _country = c;
      }
    }
    final trip = _draft();
    if (_isEdit) {
      await store.updateTrip(trip, newSourcePhotoPaths: _added);
    } else {
      await store.addTrip(trip, sourcePhotoPaths: _added);
    }
    nav.pop();
  }

  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final draft = _draft();
    final tagOptions = [
      ...kSuggestedTags,
      ..._tags.where((t) => !kSuggestedTags.contains(t)),
    ];
    return Scaffold(
      backgroundColor: AppColors.matDeep,
      resizeToAvoidBottomInset: true,
      body: MatBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Row(
                  children: [
                    _Circle(Icons.close_rounded, 'Close', () => Navigator.of(context).maybePop()),
                    Expanded(
                      child: Text(_isEdit ? 'EDIT STAMP' : 'NEW STAMP',
                          textAlign: TextAlign.center,
                          style: PaperType.label(
                              size: 14, color: Colors.white, spacing: 4, weight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: const [
                        BoxShadow(color: Color(0x66000000), blurRadius: 22, offset: Offset(0, 12))
                      ],
                    ),
                    child: PaperSheet(
                      seed: 5,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 20, 22, 26),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const PageHeader(left: 'NEW ENTRY', right: 'NUEVA ENTRADA'),
                            const SizedBox(height: 14),
                            Center(child: StampWidget(trip: draft, size: 210)),
                            Center(
                              child: TextButton.icon(
                                onPressed: () => setState(() {
                                  _style = (_style + 1) % 6;
                                  _rot = (Random().nextDouble() - 0.5) * 0.42;
                                }),
                                icon: const Icon(Icons.autorenew_rounded,
                                    size: 18, color: AppColors.ink),
                                label: Text('CHANGE STAMP',
                                    style: PaperType.label(size: 12, spacing: 2)),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _placeField(),
                            const SizedBox(height: 16),
                            _textField(_city, 'CITY / CIUDAD (OPTIONAL)', hint: 'e.g. Oaxaca'),
                            const SizedBox(height: 18),
                            _label('DATE / FECHA'),
                            const SizedBox(height: 6),
                            GestureDetector(
                              onTap: _pickDate,
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: _underline(),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                          DateFormat('dd MMM yyyy').format(_date).toUpperCase(),
                                          style: PaperType.typed(size: 18)),
                                    ),
                                    const Icon(Icons.calendar_month_rounded,
                                        color: AppColors.ink, size: 22),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            _label('HOW WAS IT? / VALORACIÓN'),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                for (var i = 1; i <= 5; i++)
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () =>
                                        setState(() => _rating = _rating == i ? 0 : i),
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 4),
                                      child: SizedBox(
                                        width: 44,
                                        height: 44,
                                        child: Icon(
                                          i <= _rating
                                              ? Icons.star_rounded
                                              : Icons.star_outline_rounded,
                                          size: 36,
                                          color: i <= _rating
                                              ? AppColors.inkRed
                                              : AppColors.ink.withValues(alpha: 0.4),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _label('TAGS / ETIQUETAS'),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final t in tagOptions)
                                  _TagChip(
                                    text: t,
                                    on: _tags.contains(t),
                                    onTap: () => setState(() =>
                                        _tags.contains(t) ? _tags.remove(t) : _tags.add(t)),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _textField(_custom, 'ADD YOUR OWN',
                                      onSubmitted: (_) => _addCustomTag()),
                                ),
                                IconButton(
                                  tooltip: 'Add tag',
                                  onPressed: _addCustomTag,
                                  icon: const Icon(Icons.add_circle_outline_rounded,
                                      color: AppColors.ink),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _textField(_note, 'NOTES / NOTAS',
                                hint: 'What do you want to remember?', lines: 4),
                            const SizedBox(height: 20),
                            _label('PHOTOS / FOTOS'),
                            const SizedBox(height: 8),
                            _photos(),
                            const SizedBox(height: 28),
                            _saveButton(),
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

  Widget _label(String t) => Text(t,
      style: PaperType.label(size: 10.5, color: AppColors.ink.withValues(alpha: 0.65)));

  BoxDecoration _underline({Color? color}) => BoxDecoration(
        border: Border(
            bottom: BorderSide(color: color ?? AppColors.ink.withValues(alpha: 0.55), width: 1.2)),
      );

  Widget _textField(TextEditingController c, String label,
      {String? hint, int lines = 1, ValueChanged<String>? onSubmitted}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        TextField(
          controller: c,
          minLines: lines,
          maxLines: lines,
          onChanged: (_) => setState(() {}),
          onSubmitted: onSubmitted,
          textCapitalization: TextCapitalization.sentences,
          cursorColor: AppColors.inkRed,
          style: PaperType.typed(size: 17),
          decoration: InputDecoration(
            isDense: true,
            hintText: hint,
            hintStyle: PaperType.typed(size: 17, color: AppColors.ink.withValues(alpha: 0.3)),
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.ink.withValues(alpha: 0.55))),
            focusedBorder:
                const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.ink, width: 2)),
          ),
        ),
      ],
    );
  }

  Widget _placeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('COUNTRY OR PLACE / PAÍS O LUGAR'),
        TextField(
          controller: _place,
          focusNode: _placeFocus,
          textCapitalization: TextCapitalization.words,
          cursorColor: AppColors.inkRed,
          style: PaperType.typed(size: 19),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Start typing a country, or any place',
            hintStyle: PaperType.typed(size: 16, color: AppColors.ink.withValues(alpha: 0.3)),
            errorText: _placeError ? 'Every stamp needs a place.' : null,
            errorStyle: PaperType.label(size: 12, color: AppColors.inkRed, spacing: 0.5),
            prefixIcon: _country == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Center(
                        widthFactor: 1,
                        child: Text(_country!.flag, style: const TextStyle(fontSize: 24))),
                  ),
            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.ink.withValues(alpha: 0.55))),
            focusedBorder:
                const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.ink, width: 2)),
          ),
        ),
        if (_suggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.6),
              border: Border.all(color: AppColors.ink.withValues(alpha: 0.35)),
            ),
            child: Column(
              children: [
                for (final c in _suggestions)
                  InkWell(
                    onTap: () => _pick(c),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          Text(c.flag, style: const TextStyle(fontSize: 22)),
                          const SizedBox(width: 12),
                          Expanded(child: Text(c.name, style: PaperType.body(size: 16))),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _photos() {
    Widget thumb(String path, VoidCallback remove) => Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 84,
              height: 84,
              padding: const EdgeInsets.all(3),
              color: Colors.white,
              child: Image.file(File(path),
                  fit: BoxFit.cover,
                  cacheWidth: 250,
                  errorBuilder: (_, _, _) =>
                      const ColoredBox(color: AppColors.paperEdge)),
            ),
            Positioned(
              right: -8,
              top: -8,
              child: GestureDetector(
                onTap: remove,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(color: AppColors.inkRed, shape: BoxShape.circle),
                  child: const Icon(Icons.close_rounded, size: 16, color: AppColors.paper),
                ),
              ),
            ),
          ],
        );
    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: [
        for (final p in _existing)
          thumb(p, () => setState(() => _existing.remove(p))),
        for (final p in _added) thumb(p, () => setState(() => _added.remove(p))),
        GestureDetector(
          onTap: _pickPhotos,
          child: SizedBox(
            width: 84,
            height: 84,
            child: CustomPaint(
              painter: DashedRRectPainter(
                  color: AppColors.ink.withValues(alpha: 0.6), radius: 6, dash: 6, gap: 4),
              child: const Center(
                  child: Icon(Icons.add_photo_alternate_outlined,
                      color: AppColors.ink, size: 28)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _saveButton() {
    return GestureDetector(
      onTap: _save,
      child: Container(
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.inkRed,
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [
            BoxShadow(color: Color(0x44000000), blurRadius: 10, offset: Offset(0, 5))
          ],
        ),
        child: _saving
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.paper))
            : Text(_isEdit ? 'SAVE CHANGES' : 'STAMP IT',
                style: PaperType.label(
                    size: 16, color: AppColors.paper, spacing: 3, weight: FontWeight.w800)),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String text;
  final bool on;
  final VoidCallback onTap;
  const _TagChip({required this.text, required this.on, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: on ? AppColors.ink : Colors.transparent,
            border: Border.all(color: AppColors.ink.withValues(alpha: on ? 1 : 0.5)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(text.toUpperCase(),
              style: PaperType.label(
                  size: 12, spacing: 1.4, color: on ? AppColors.paper : AppColors.ink)),
        ),
      );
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
