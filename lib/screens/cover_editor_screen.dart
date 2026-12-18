import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/passport_store.dart';
import '../models/models.dart';
import '../theme/tokens.dart';
import '../widgets/leather_cover.dart';
import '../widgets/mat_background.dart';

class CoverEditorScreen extends StatefulWidget {
  const CoverEditorScreen({super.key});

  @override
  State<CoverEditorScreen> createState() => _CoverEditorScreenState();
}

class _CoverEditorScreenState extends State<CoverEditorScreen> {
  late PassportProfile _p;
  late final TextEditingController _owner, _title, _subtitle, _year;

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

  Future<void> _save() async {
    final nav = Navigator.of(context);
    await context.read<PassportStore>().saveProfile(_p);
    if (mounted) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.matDeep,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Edit cover'),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('Save',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: MatBackground(
        leafShadows: false,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            children: [
              SizedBox(height: 330, child: LeatherCover(profile: _p)),
              const SizedBox(height: 16),
              _Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _field(_owner, 'Owner name'),
                    _field(_title, 'Title', lines: 3),
                    _field(_subtitle, 'Label'),
                    _field(_year, 'Year', number: true),
                    const SizedBox(height: 4),
                    const Text('Leather',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                            color: Colors.black54)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 10,
                      children: [
                        for (var i = 0; i < CoverPalette.covers.length; i++)
                          _Swatch(
                            color: CoverPalette.covers[i],
                            selected: _p.coverColor == i,
                            onTap: () => setState(
                                () => _p = _p.copyWith(coverColor: i)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label,
      {int lines = 1, bool number = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: c,
        minLines: 1,
        maxLines: lines,
        keyboardType: number
            ? TextInputType.number
            : (lines > 1 ? TextInputType.multiline : TextInputType.text),
        textCapitalization: TextCapitalization.characters,
        onChanged: (_) => _sync(),
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final Widget child;
  const _Panel({required this.child});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.paper,
          borderRadius: BorderRadius.circular(14),
        ),
        child: child,
      );
}

class _Swatch extends StatelessWidget {
  final CoverColor color;
  final bool selected;
  final VoidCallback onTap;
  const _Swatch(
      {required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: color.name,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color.base, color.dark]),
            border: Border.all(
                color: selected ? AppColors.ink : Colors.transparent,
                width: 3),
          ),
          child: selected
              ? const Icon(Icons.check, color: Colors.white, size: 20)
              : null,
        ),
      ),
    );
  }
}
