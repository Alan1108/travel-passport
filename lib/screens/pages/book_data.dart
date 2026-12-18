import 'package:shared_preferences/shared_preferences.dart';

import '../../data/countries.dart';
import '../../models/models.dart';

enum BookKind { holder, countries, visa, year, finale }

/// One page of the book. [trips] are the stamps on a visa page, [year] is the
/// year shown on a year page.
class BookPageSpec {
  final BookKind kind;
  final List<Trip> trips;
  final int? year;
  final bool lastVisa;
  const BookPageSpec(this.kind,
      {this.trips = const [], this.year, this.lastVisa = false});
}

/// The dynamic page list: holder, countries, visas (chronological, 5 stamps
/// each), the latest year, then the final page.
class BookPlan {
  static const perVisaPage = 5;
  final List<BookPageSpec> pages;
  final int visaStart;
  const BookPlan._(this.pages, this.visaStart);

  int get length => pages.length;

  factory BookPlan.of(List<Trip> trips) {
    final sorted = [...trips]..sort((a, b) => a.date.compareTo(b.date));
    final visaCount = sorted.isEmpty ? 1 : (sorted.length / perVisaPage).ceil();
    final pages = <BookPageSpec>[
      const BookPageSpec(BookKind.holder),
      const BookPageSpec(BookKind.countries),
      for (var v = 0; v < visaCount; v++)
        BookPageSpec(BookKind.visa,
            trips: sorted.skip(v * perVisaPage).take(perVisaPage).toList(),
            lastVisa: v == visaCount - 1),
      if (sorted.isNotEmpty)
        BookPageSpec(BookKind.year, year: sorted.last.date.year),
      const BookPageSpec(BookKind.finale),
    ];
    return BookPlan._(pages, 2);
  }

  /// Page index holding the [i]-th trip (chronological order).
  int pageOfTrip(int i) => visaStart + i ~/ perVisaPage;
}

/// Stable document number derived from the holder, e.g. 'TP-0042'.
String passportId(PassportProfile p) {
  var h = 17;
  for (final c in '${p.ownerName.trim().toUpperCase()}|${p.homeCity ?? ''}'.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return 'TP-${(h % 9999 + 1).toString().padLeft(4, '0')}';
}

/// Date the passport was first opened (stored once in SharedPreferences).
class IssuedAt {
  IssuedAt._();
  static const _key = 'passport_issued_at_v1';
  static DateTime? value;
  static Future<void>? _loading;

  static Future<void> ensure() => _loading ??= _load();

  static Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      var d = raw == null ? null : DateTime.tryParse(raw);
      if (d == null) {
        d = DateTime.now();
        await prefs.setString(_key, d.toIso8601String());
      }
      value = d;
    } catch (_) {
      value = DateTime.now();
    }
  }
}

String stripAccents(String s) {
  const from = 'ÁÀÂÄÃÅÉÈÊËÍÌÎÏÓÒÔÖÕÚÙÛÜÑÇ';
  const to = 'AAAAAAEEEEIIIIOOOOOUUUUNC';
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    final i = from.indexOf(c);
    b.write(i >= 0 ? to[i] : c);
  }
  return b.toString();
}

/// "Quito" and "Ecuador": display city + country of the holder's home.
String? homeCountryName(PassportProfile p) {
  final cc = p.homeCountryCode;
  if (cc == null || cc.isEmpty) return null;
  return Countries.byCode(cc)?.name;
}

/// ICAO-style alpha-3 for the MRZ (UTO = the passport world's own country).
String iso3(String? alpha2) {
  if (alpha2 == null) return 'UTO';
  return _iso3[alpha2.toUpperCase()] ?? '${alpha2.toUpperCase()}X';
}

const _iso3 = {
  'AR': 'ARG', 'AU': 'AUS', 'AT': 'AUT', 'BE': 'BEL', 'BO': 'BOL', 'BR': 'BRA',
  'CA': 'CAN', 'CL': 'CHL', 'CN': 'CHN', 'CO': 'COL', 'CR': 'CRI', 'CU': 'CUB',
  'CZ': 'CZE', 'DK': 'DNK', 'DO': 'DOM', 'EC': 'ECU', 'EG': 'EGY', 'SV': 'SLV',
  'ES': 'ESP', 'FI': 'FIN', 'FR': 'FRA', 'DE': 'D<<', 'GR': 'GRC', 'GT': 'GTM',
  'HN': 'HND', 'HK': 'HKG', 'HU': 'HUN', 'IS': 'ISL', 'IN': 'IND', 'ID': 'IDN',
  'IE': 'IRL', 'IL': 'ISR', 'IT': 'ITA', 'JP': 'JPN', 'KE': 'KEN', 'KR': 'KOR',
  'MX': 'MEX', 'MA': 'MAR', 'NL': 'NLD', 'NZ': 'NZL', 'NI': 'NIC', 'NO': 'NOR',
  'PA': 'PAN', 'PY': 'PRY', 'PE': 'PER', 'PH': 'PHL', 'PL': 'POL', 'PT': 'PRT',
  'PR': 'PRI', 'RO': 'ROU', 'RU': 'RUS', 'SA': 'SAU', 'SG': 'SGP', 'ZA': 'ZAF',
  'SE': 'SWE', 'CH': 'CHE', 'TH': 'THA', 'TR': 'TUR', 'UA': 'UKR', 'AE': 'ARE',
  'GB': 'GBR', 'US': 'USA', 'UY': 'URY', 'VE': 'VEN', 'VN': 'VNM',
};

/// 'SURNAME<<GIVEN' for the MRZ (accents/punctuation stripped; the first word
/// is the given name, the rest the surname).
String mrzName(PassportProfile p) {
  final raw = stripAccents(p.ownerName.toUpperCase())
      .replaceAll(RegExp(r'[^A-Z ]'), '')
      .trim();
  final words = raw.isEmpty ? <String>[] : raw.split(RegExp(r'\s+'));
  if (words.isEmpty) return 'TRAVELER<<';
  if (words.length == 1) return '${words.first}<<';
  return '${words.sublist(1).join('<')}<<${words.first}';
}
