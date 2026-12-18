import 'package:flutter_test/flutter_test.dart';
import 'package:travel_passport/data/passport_stats.dart';
import 'package:travel_passport/models/models.dart';

Trip t(String id, String cc, DateTime d, {List<String> photos = const []}) =>
    Trip(id: id, countryCode: cc, place: cc, date: d, photoPaths: photos);

void main() {
  const centroids = {
    'EC': Offset(-78.0, -1.0),
    'ES': Offset(-3.7, 40.0),
    'JP': Offset(138.0, 36.0),
  };
  final trips = [
    t('a', 'ES', DateTime(2025, 3, 14), photos: ['x', 'y']),
    t('b', 'ES', DateTime(2025, 3, 20)),
    t('c', 'JP', DateTime(2025, 10, 4)),
    t('d', 'EC', DateTime(2024, 6, 1)),
  ];
  final profile = PassportProfile(year: 2025);
  final s = PassportStats.fromData(trips, profile, centroids: centroids);

  test('counts', () {
    expect(s.tripCount, 4);
    expect(s.countryCount, 3);
    expect(s.photoCount, 2);
    expect(s.firstTrip!.id, 'd');
    expect(s.lastTrip!.id, 'c');
    expect(s.years, [2024, 2025]);
    expect(s.peakYear, 2025);
    expect(s.mostVisited, (code: 'ES', count: 2));
    expect(s.countriesSortedByStamps.first.code, 'ES');
  });

  test('months and years', () {
    expect(s.stampsByMonth(2025)[2], 2);
    expect(s.monthsActive(2025), 2);
    expect(s.busiestMonth(2025), 3);
    expect(s.busiestMonth(2000), isNull);
    final l = s.lastYears(3);
    expect(l.map((e) => e.year), [2023, 2024, 2025]);
    expect(l.map((e) => e.count), [0, 1, 3]);
  });

  test('km', () {
    // EC -> ES (2025 first), ES -> ES = 0, ES -> JP.
    final ecEs = PassportStats.haversineKm(centroids['EC']!, centroids['ES']!);
    final esJp = PassportStats.haversineKm(centroids['ES']!, centroids['JP']!);
    expect(s.kmFlown(2024), 0); // first trip, no home
    expect(s.kmFlown(2025), closeTo(ecEs + esJp, 1));
    expect(s.kmTotal, closeTo(ecEs + esJp, 1));
    expect(s.worldLapPercent, closeTo((ecEs + esJp) / 40075 * 100, 0.01));
    expect(ecEs, inInclusiveRange(8000, 9500));
  });

  test('home starts the chain', () {
    final home = profile.copyWith(
        homeCity: 'Quito', homeCountryCode: 'EC', homeLat: -0.2, homeLon: -78.5);
    final s2 = PassportStats.fromData(trips, home, centroids: centroids);
    expect(s2.kmFlown(2024), greaterThan(0));
  });
}
