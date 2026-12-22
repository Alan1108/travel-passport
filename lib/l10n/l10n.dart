import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'strings.dart';
import '../models/models.dart';

/// Hand-rolled Spanish + English localization.
///
/// Setup (main.dart does this already):
///   await initL10nDates();                          // intl date data for es/en
///   L10nRoot(language: profile.language, builder: (ctx, lang) => MaterialApp(...))
///
/// Usage in widgets:
///   context.tr('common.save')                              // plain
///   context.tr('book.hello', args: {'name': 'Ana'})        // 'Hola, {name}'
///   context.tr('book.stamps', count: n)                    // 'book.stamps.one' / '.other', {count} auto-filled
///   context.lang                                           // 'es' | 'en' (resolved)
///   context.fmtDate(d)                                     // '4 abr 2026' / 'Apr 4, 2026'
///   context.fmtDate(d, pattern: 'MMMM y')                  // any intl pattern, localized
///   context.monthShort(3)                                  // 'MAR' (1..12, uppercased short name)
///
/// Keys: `area.thing` (common., book., globe., stamp., onb., share.). Fallback
/// order: current language -> English -> the key itself (visible in debug).
/// Plural choice: count==0 uses `key.zero` if it exists, count==1 -> `key.one`,
/// else `key.other`. Strings live in strings_*.dart (const maps, merged in strings.dart).
class L10n {
  L10n._();

  /// Resolves 'auto'|'es'|'en' + the device locale to 'es' or 'en'.
  /// 'auto' -> 'es' if the device language is Spanish, else 'en'.
  static String resolve(String language, [Locale? device]) {
    if (language == 'es' || language == 'en') return language;
    final d = device ?? WidgetsBinding.instance.platformDispatcher.locale;
    return d.languageCode == 'es' ? 'es' : 'en';
  }

  static String lookup(String lang, String key,
      {Map<String, Object> args = const {}, int? count}) {
    String? find(String k) => (lang == 'es' ? esStrings[k] : enStrings[k]) ?? enStrings[k];
    String? raw;
    if (count != null) {
      if (count == 0) raw = find('$key.zero');
      raw ??= find(count == 1 ? '$key.one' : '$key.other');
    }
    raw ??= find(key) ?? key;
    final all = <String, Object>{'count': ?count, ...args};
    if (all.isEmpty) return raw;
    return raw.replaceAllMapped(RegExp(r'\{(\w+)\}'),
        (m) => all.containsKey(m[1]) ? '${all[m[1]]}' : m[0]!);
  }
}

/// Provides the resolved language to the tree (rebuilds dependents on change).
class L10nScope extends InheritedWidget {
  /// Resolved: 'es' or 'en'.
  final String lang;
  const L10nScope({super.key, required this.lang, required super.child});

  static String of(BuildContext context) {
    final s = context.dependOnInheritedWidgetOfExactType<L10nScope>();
    return s?.lang ?? L10n.resolve('auto');
  }

  @override
  bool updateShouldNotify(L10nScope old) => old.lang != lang;
}

/// Root helper: resolves profile language ('auto'|'es'|'en') against the
/// device locale (reacting to OS language changes) and provides [L10nScope].
class L10nRoot extends StatefulWidget {
  final String language;
  final Widget Function(BuildContext context, String lang) builder;
  const L10nRoot({super.key, required this.language, required this.builder});

  @override
  State<L10nRoot> createState() => _L10nRootState();
}

class _L10nRootState extends State<L10nRoot> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) => setState(() {});

  @override
  Widget build(BuildContext context) {
    final lang = L10n.resolve(widget.language);
    Country.displayLanguage = lang;
    return L10nScope(lang: lang, child: Builder(builder: (c) => widget.builder(c, lang)));
  }
}

/// Initialises intl date symbols for both languages. Call once in main().
Future<void> initL10nDates() async {
  await initializeDateFormatting('es');
  await initializeDateFormatting('en');
  Intl.defaultLocale = 'es';
}

extension TrX on BuildContext {
  /// Translate [key]; see [L10n] for conventions.
  String tr(String key, {Map<String, Object> args = const {}, int? count}) =>
      L10n.lookup(L10nScope.of(this), key, args: args, count: count);

  /// 'es' or 'en'.
  String get lang => L10nScope.of(this);

  /// Localized date. Default pattern: yMMMd ('4 abr 2026' / 'Apr 4, 2026').
  String fmtDate(DateTime d, {String? pattern}) {
    final f = pattern == null
        ? DateFormat.yMMMd(lang)
        : DateFormat(pattern, lang);
    return f.format(d);
  }

  /// Uppercased short month name, month 1..12 ('ENE', 'FEB'.. / 'JAN'..).
  String monthShort(int month) => tr('common.month.short.$month').toUpperCase();
}
