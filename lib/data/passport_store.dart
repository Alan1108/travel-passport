import 'package:flutter/foundation.dart';
import '../models/models.dart';

/// App state + persistence contract. Implemented in passport_store_impl.dart
/// (SharedPreferences JSON for trips/profile; photos copied to app documents dir).
/// Provided with `provider` at the app root: context.watch().
abstract class PassportStore extends ChangeNotifier {
  PassportProfile get profile;
  /// Sorted by date ascending (oldest first = page order).
  List<Trip> get trips;
  /// Country codes with at least one trip.
  Set<String> get visitedCodes;
  bool get loaded;

  Future<void> load();
  Future<void> saveProfile(PassportProfile p);
  /// Copies [sourcePaths] into the documents dir and stores the new Trip.
  Future<Trip> addTrip(Trip t, {List<String> sourcePhotoPaths = const []});
  Future<void> updateTrip(Trip t, {List<String> newSourcePhotoPaths = const []});
  Future<void> deleteTrip(String id);
}
