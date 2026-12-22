import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/models.dart';

/// Bundled offline country list (assets/data/countries.json).
class Countries {
  Countries._();

  static List<Country>? _all;
  static Map<String, Country> _byCode = {};
  static Future<void>? _loading;

  static Future<void> ensureLoaded() => _loading ??= _load();

  static Future<void> _load() async {
    final raw = await rootBundle.loadString('assets/data/countries.json');
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    final countries = [
      for (final m in list)
        Country(
          (m['code'] as String).toUpperCase(),
          m['name'] as String,
          flagFor(m['code'] as String),
          m['continent'] as String?,
          m['name_es'] as String?,
        ),
    ];
    _byCode = {for (final c in countries) c.code: c};
    _all = countries;
    _sortedFor = null;
    _sortForLanguage();
  }

  static String? _sortedFor;

  /// Keeps [_all] in alphabetical order of the current display language.
  static void _sortForLanguage() {
    final all = _all;
    if (all == null || _sortedFor == Country.displayLanguage) return;
    all.sort((a, b) => _fold(a.name).compareTo(_fold(b.name)));
    _sortedFor = Country.displayLanguage;
  }

  /// Display name of a trip's place: the country's localised name when the
  /// trip stores a known country under its English name, else the text as typed.
  static String placeLabel(Trip t) {
    final c = t.countryCode == null ? null : _byCode[t.countryCode!.toUpperCase()];
    if (c == null) return t.place;
    final p = _fold(t.place.trim());
    return (p == _fold(c.nameEn) || p == _fold(c.nameEs ?? '')) ? c.name : t.place;
  }

  static Future<List<Country>> all() async {
    await ensureLoaded();
    _sortForLanguage();
    return _all!;
  }

  /// Returns null if not loaded yet or unknown.
  static Country? byCode(String code) => _byCode[code.toUpperCase()];

  /// Continent name for an alpha-2 code (null if unknown / not loaded).
  static String? continentOf(String code) => _byCode[code.toUpperCase()]?.continent;

  /// Regional-indicator flag emoji for an alpha-2 code.
  static String flagFor(String code) {
    final c = code.toUpperCase();
    if (c.length != 2) return '\u{1F3F3}';
    final a = c.codeUnitAt(0), b = c.codeUnitAt(1);
    if (a < 65 || a > 90 || b < 65 || b > 90) return '\u{1F3F3}';
    return String.fromCharCodes([0x1F1E6 + a - 65, 0x1F1E6 + b - 65]);
  }

  /// Case/diacritic-insensitive; empty query returns everything.
  /// Returns an empty list if not loaded yet.
  static List<Country> search(String query) {
    _sortForLanguage();
    final all = _all;
    if (all == null) return const [];
    final q = _fold(query.trim());
    if (q.isEmpty) return all;
    final starts = <Country>[], contains = <Country>[];
    for (final c in all) {
      final n = _fold(c.name);
      final en = _fold(c.nameEn);
      if (n.startsWith(q) || en.startsWith(q) || c.code.toLowerCase() == q) {
        starts.add(c);
      } else if (n.contains(q) || en.contains(q)) {
        contains.add(c);
      }
    }
    return [...starts, ...contains];
  }

  static const _from = 'àáâãäåāçćčďèéêëēěìíîïłñńňòóôõöøőŕřśšşťùúûüůűýÿźžż';
  static const _to = 'aaaaaaa' 'ccc' 'd' 'eeeeee' 'iiii' 'l' 'nnn' 'ooooooo' 'rr' 'sss' 't' 'uuuuuu' 'yy' 'zzz';

  static String _fold(String s) {
    final lower = s.toLowerCase();
    final sb = StringBuffer();
    for (final ch in lower.split('')) {
      final i = _from.indexOf(ch);
      sb.write(i >= 0 ? _to[i] : ch);
    }
    return sb.toString();
  }
}
