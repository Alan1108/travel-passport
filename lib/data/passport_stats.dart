import 'dart:math' as math;
import 'dart:ui' show Offset;

import '../models/models.dart';
import '../widgets/world_map.dart';
import 'cities.dart';
import 'countries.dart';
import 'passport_store.dart';

/// Aggregated numbers for the Paises / Year / Share screens.
///
///   await PassportStats.ensureLoaded();            // once (main preloads), centroids for km
///   final s = PassportStats.from(store);           // cheap; rebuild when store changes
///   s.countryCount, s.tripCount, s.continentCount, s.photoCount
///   s.stampsPerYear (`Map<int,int>`), s.lastYears(8) -> [(year,count)...]
///   s.peakYear, s.mostVisited (code,count)?, s.firstTrip, s.lastTrip
///   s.stampsByMonth(2025) -> 12 ints, s.monthsActive(y), s.busiestMonth(y) (1..12 or null)
///   s.kmFlown(2025), s.kmTotal, s.worldLapPercent (kmTotal / 40075 * 100, can exceed 100)
///   s.countriesSortedByStamps -> [(code,count)] desc, ties by code
///   s.years -> years with stamps, ascending
///
/// km method: trips sorted by date (ties by id). Position of a trip = city
/// coordinates (Cities.byName(city, country)) when known, else the country
/// centroid (largest-ring centroid of WorldData). Legs are great-circle
/// (haversine, R=6371 km) between consecutive positions; the first leg starts at the
/// profile home (homeLat/homeLon) when set, else the first trip has no leg.
/// There is NO return-home leg. A leg counts toward the year of its destination trip.
/// Legs with an unknown endpoint are skipped (the chain continues from the
/// next known position). Rough by design: "km voladas", not an odometer.
class PassportStats {
  final List<Trip> trips;
  final PassportProfile profile;
  final Map<String, Offset> _centroids; // code -> (lon, lat)

  static const earthRadiusKm = 6371.0;
  static const worldLapKm = 40075.0;

  static Map<String, Offset> _sharedCentroids = const {};

  /// Loads country centroids from the world dataset (idempotent).
  static Future<void> ensureLoaded() async {
    if (_sharedCentroids.isNotEmpty) return;
    final w = await WorldData.load();
    _sharedCentroids = {for (final c in w.countries) c.code.toUpperCase(): c.centroid};
  }

  PassportStats._(this.trips, this.profile, this._centroids) {
    _compute();
  }

  factory PassportStats.from(PassportStore store, {Map<String, Offset>? centroids}) =>
      PassportStats.fromData(store.trips, store.profile, centroids: centroids);

  factory PassportStats.fromData(List<Trip> trips, PassportProfile profile,
      {Map<String, Offset>? centroids}) {
    final sorted = [...trips]..sort((a, b) {
        final c = a.date.compareTo(b.date);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    return PassportStats._(sorted, profile, centroids ?? _sharedCentroids);
  }

  // --- computed ---
  final Map<int, int> stampsPerYear = {};
  final Map<String, int> _perCountry = {};
  final Map<int, double> _kmPerYear = {};
  final Map<int, List<int>> _months = {};
  int countryCount = 0;
  int continentCount = 0;
  int photoCount = 0;
  double kmTotal = 0;

  int get tripCount => trips.length;
  Trip? get firstTrip => trips.isEmpty ? null : trips.first;
  Trip? get lastTrip => trips.isEmpty ? null : trips.last;

  void _compute() {
    final continents = <String>{};
    for (final t in trips) {
      photoCount += t.photoPaths.length;
      stampsPerYear[t.date.year] = (stampsPerYear[t.date.year] ?? 0) + 1;
      (_months[t.date.year] ??= List.filled(12, 0))[t.date.month - 1]++;
      final cc = t.countryCode?.toUpperCase();
      if (cc != null && cc.isNotEmpty) {
        _perCountry[cc] = (_perCountry[cc] ?? 0) + 1;
        final cont = Countries.continentOf(cc);
        if (cont != null) continents.add(cont);
      }
    }
    countryCount = _perCountry.length;
    continentCount = continents.length;

    Offset? prev = profile.hasHome ? Offset(profile.homeLon!, profile.homeLat!) : null;
    for (final t in trips) {
      final p = _position(t);
      if (p == null) continue;
      if (prev != null) {
        final km = haversineKm(prev, p);
        if (km > 0) {
          _kmPerYear[t.date.year] = (_kmPerYear[t.date.year] ?? 0) + km;
          kmTotal += km;
        }
      }
      prev = p;
    }
  }

  Offset? _position(Trip t) {
    final cc = t.countryCode?.toUpperCase();
    if (t.city != null && t.city!.trim().isNotEmpty && Cities.loaded) {
      final c = Cities.byName(t.city!, countryCode: cc);
      if (c != null) return Offset(c.lon, c.lat);
    }
    return cc == null ? null : _centroids[cc];
  }

  /// Great-circle distance in km between two (lon, lat) degree points.
  static double haversineKm(Offset a, Offset b) {
    double r(double d) => d * math.pi / 180;
    final dLat = r(b.dy - a.dy), dLon = r(b.dx - a.dx);
    final h = math.pow(math.sin(dLat / 2), 2) +
        math.cos(r(a.dy)) * math.cos(r(b.dy)) * math.pow(math.sin(dLon / 2), 2);
    return 2 * earthRadiusKm * math.asin(math.min(1.0, math.sqrt(h)));
  }

  /// Years with at least one stamp, ascending.
  List<int> get years => (stampsPerYear.keys.toList()..sort());

  /// Last [n] calendar years ending at the latest stamped year (or this year),
  /// including zero years, oldest first.
  List<({int year, int count})> lastYears([int n = 8]) {
    final end = years.isEmpty ? DateTime.now().year : years.last;
    return [
      for (var y = end - n + 1; y <= end; y++) (year: y, count: stampsPerYear[y] ?? 0)
    ];
  }

  /// Year with the most stamps (earliest on ties), null when empty.
  int? get peakYear {
    int? best;
    for (final y in years) {
      if (best == null || stampsPerYear[y]! > stampsPerYear[best]!) best = y;
    }
    return best;
  }

  /// Countries by stamp count desc (ties by code).
  List<({String code, int count})> get countriesSortedByStamps {
    final l = [for (final e in _perCountry.entries) (code: e.key, count: e.value)];
    l.sort((a, b) => b.count != a.count ? b.count.compareTo(a.count) : a.code.compareTo(b.code));
    return l;
  }

  ({String code, int count})? get mostVisited {
    final l = countriesSortedByStamps;
    return l.isEmpty ? null : l.first;
  }

  /// 12 ints (Jan..Dec) of stamps in [year].
  List<int> stampsByMonth(int year) => List.of(_months[year] ?? List.filled(12, 0));

  int monthsActive(int year) => stampsByMonth(year).where((c) => c > 0).length;

  /// Busiest month 1..12 in [year] (earliest on ties), null if no stamps.
  int? busiestMonth(int year) {
    final m = stampsByMonth(year);
    var best = -1, bestC = 0;
    for (var i = 0; i < 12; i++) {
      if (m[i] > bestC) {
        bestC = m[i];
        best = i;
      }
    }
    return best < 0 ? null : best + 1;
  }

  double kmFlown(int year) => _kmPerYear[year] ?? 0;

  /// kmTotal as percent of one lap around the equator (can exceed 100).
  double get worldLapPercent => kmTotal / worldLapKm * 100;
}
