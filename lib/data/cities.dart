import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// A city from the bundled offline dataset (assets/data/cities.json,
/// built from GeoNames by tool/build_cities.py).
class City {
  final String name;
  final String countryCode; // alpha-2
  final double lat;
  final double lon;
  final int population;

  /// Province / state (GeoNames admin1, ASCII); empty when unknown.
  final String admin;
  const City(this.name, this.countryCode, this.lat, this.lon,
      [this.population = 0, this.admin = '']);
}

class Cities {
  Cities._();

  static List<City> _all = const [];
  static List<String> _folded = const [];
  static Future<void>? _loading;
  static bool get loaded => _all.isNotEmpty;

  static Future<void> ensureLoaded() => _loading ??= _load();

  static Future<void> _load() async {
    final raw = await rootBundle.loadString('assets/data/cities.json');
    final rows = jsonDecode(raw) as List; // sorted by population desc
    _all = [
      for (final r in rows)
        City(r[0] as String, r[1] as String, (r[2] as num).toDouble(),
            (r[3] as num).toDouble(), (r[4] as num).toInt(),
            r.length > 5 ? r[5] as String : ''),
    ];
    _folded = [for (final c in _all) fold(c.name)];
  }

  /// Case/diacritic-insensitive. Prefix matches first, then substring
  /// matches; each group ranked by population (dataset order).
  static List<City> search(String q, {String? countryCode, int limit = 8}) {
    final f = fold(q.trim());
    final cc = countryCode?.toUpperCase();
    final starts = <City>[], contains = <City>[];
    for (var i = 0; i < _all.length; i++) {
      final c = _all[i];
      if (cc != null && c.countryCode != cc) continue;
      if (f.isEmpty) {
        starts.add(c);
      } else if (_folded[i].startsWith(f)) {
        starts.add(c);
      } else if (_folded[i].contains(f)) {
        contains.add(c);
      }
      if (starts.length >= limit && (f.isEmpty || contains.length >= limit)) {
        break;
      }
    }
    return [...starts, ...contains].take(limit).toList();
  }

  /// Best match for an exact (folded) name, optionally within a country.
  static City? byName(String name, {String? countryCode}) {
    final f = fold(name.trim());
    final cc = countryCode?.toUpperCase();
    for (var i = 0; i < _all.length; i++) {
      if (_folded[i] == f && (cc == null || _all[i].countryCode == cc)) {
        return _all[i];
      }
    }
    return null;
  }

  static const _from =
      'àáâãäåāçćčďèéêëēěìíîïłñńňòóôõöøőŕřśšşťùúûüůűýÿźžż';
  static const _to = 'aaaaaaaccc' 'd' 'eeeeee' 'iiii' 'l' 'nnn' 'ooooooo'
      'rr' 'sss' 't' 'uuuuuu' 'yy' 'zzz';

  static String fold(String s) {
    final sb = StringBuffer();
    for (final ch in s.toLowerCase().split('')) {
      final i = _from.indexOf(ch);
      sb.write(i >= 0 ? _to[i] : ch);
    }
    return sb.toString();
  }
}
