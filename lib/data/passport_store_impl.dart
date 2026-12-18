import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';
import 'passport_store.dart';

class PassportStoreImpl extends PassportStore {
  static const _profileKey = 'passport_profile_v1';
  static const _tripsKey = 'passport_trips_v1';

  final _rng = Random();
  final _uuid = const Uuid();

  PassportProfile _profile = PassportProfile(year: DateTime.now().year);
  List<Trip> _trips = [];
  bool _loaded = false;
  SharedPreferences? _prefs;

  @override
  PassportProfile get profile => _profile;

  @override
  List<Trip> get trips => List.unmodifiable(_trips);

  @override
  Set<String> get visitedCodes => {
        for (final t in _trips)
          if (t.countryCode != null && t.countryCode!.isNotEmpty)
            t.countryCode!.toUpperCase(),
      };

  @override
  bool get loaded => _loaded;

  @override
  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final prefs = _prefs!;

      final rawProfile = prefs.getString(_profileKey);
      if (rawProfile != null) {
        try {
          _profile = PassportProfile.fromJson(
              jsonDecode(rawProfile) as Map<String, dynamic>);
        } catch (_) {
          _profile = PassportProfile(year: DateTime.now().year);
        }
      }

      final rawTrips = prefs.getString(_tripsKey);
      final trips = <Trip>[];
      if (rawTrips != null) {
        try {
          for (final e in jsonDecode(rawTrips) as List) {
            try {
              trips.add(Trip.fromJson(Map<String, dynamic>.from(e as Map)));
            } catch (_) {
              // skip corrupt entry
            }
          }
        } catch (_) {
          // corrupt list: start empty
        }
      }
      _trips = trips;
      _sort();
    } catch (_) {
      // prefs unavailable: keep defaults
    }
    _loaded = true;
    notifyListeners();
  }

  void _sort() => _trips.sort((a, b) {
        final c = a.date.compareTo(b.date);
        return c != 0 ? c : a.id.compareTo(b.id);
      });

  Future<SharedPreferences> _getPrefs() async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<void> _persistTrips() async {
    final prefs = await _getPrefs();
    await prefs.setString(
        _tripsKey, jsonEncode(_trips.map((t) => t.toJson()).toList()));
  }

  Future<Directory> _photosDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'photos'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<List<String>> _copyPhotos(List<String> sources) async {
    if (sources.isEmpty) return const [];
    final dir = await _photosDir();
    final out = <String>[];
    for (final src in sources) {
      try {
        final ext = p.extension(src);
        final dest = p.join(dir.path, '${_uuid.v4()}$ext');
        await File(src).copy(dest);
        out.add(dest);
      } catch (_) {
        // skip unreadable photo
      }
    }
    return out;
  }

  Future<void> _deleteFiles(Iterable<String> paths) async {
    for (final path in paths) {
      try {
        final f = File(path);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
  }

  @override
  Future<void> saveProfile(PassportProfile profile) async {
    _profile = profile;
    final prefs = await _getPrefs();
    await prefs.setString(_profileKey, profile.encode());
    notifyListeners();
  }

  @override
  Future<Trip> addTrip(Trip t,
      {List<String> sourcePhotoPaths = const []}) async {
    final copied = await _copyPhotos(sourcePhotoPaths);
    var trip = t.copyWith(photoPaths: [...t.photoPaths, ...copied]);
    if (trip.stampStyle == 0 && trip.stampRotation == 0) {
      trip = trip.copyWith(
        stampStyle: _rng.nextInt(6),
        stampRotation: (_rng.nextDouble() * 0.4) - 0.2,
      );
    }
    _trips.add(trip);
    _sort();
    await _persistTrips();
    notifyListeners();
    return trip;
  }

  @override
  Future<void> updateTrip(Trip t,
      {List<String> newSourcePhotoPaths = const []}) async {
    final idx = _trips.indexWhere((e) => e.id == t.id);
    if (idx < 0) return;
    final old = _trips[idx];
    final copied = await _copyPhotos(newSourcePhotoPaths);
    final updated = t.copyWith(photoPaths: [...t.photoPaths, ...copied]);
    // Delete photos that were removed by the edit.
    final removed =
        old.photoPaths.where((path) => !updated.photoPaths.contains(path));
    _trips[idx] = updated;
    _sort();
    await _persistTrips();
    await _deleteFiles(removed);
    notifyListeners();
  }

  @override
  Future<void> deleteTrip(String id) async {
    final idx = _trips.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final old = _trips.removeAt(idx);
    await _persistTrips();
    await _deleteFiles(old.photoPaths);
    notifyListeners();
  }
}
