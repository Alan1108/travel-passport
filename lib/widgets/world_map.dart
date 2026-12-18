import 'dart:convert';
import 'dart:ui' show Offset;

import 'package:flutter/services.dart' show rootBundle;

/// One country outline from assets/data/world.json.
class MapCountry {
  final String code;
  final String name;
  final List<List<Offset>> rings; // (lon, lat)
  final Offset centroid; // (lon, lat) of the largest ring
  const MapCountry(this.code, this.name, this.rings, this.centroid);
}

class WorldData {
  final List<MapCountry> countries;
  const WorldData(this.countries);

  static Future<WorldData>? _future;
  static Future<WorldData> load() => _future ??= _read();

  static Future<WorldData> _read() async {
    final raw = await rootBundle.loadString('assets/data/world.json');
    final list = (jsonDecode(raw)['countries'] as List).cast<Map>();
    final out = <MapCountry>[];
    for (final c in list) {
      final rings = <List<Offset>>[];
      for (final r in (c['rings'] as List)) {
        rings.add([
          for (final p in (r as List))
            Offset((p[0] as num).toDouble(), (p[1] as num).toDouble())
        ]);
      }
      out.add(MapCountry(
          c['code'] as String, c['name'] as String, rings, _centroid(rings)));
    }
    return WorldData(out);
  }

  static Offset _centroid(List<List<Offset>> rings) {
    var best = rings.first;
    var bestArea = -1.0;
    for (final r in rings) {
      final a = _area(r).abs();
      if (a > bestArea) {
        bestArea = a;
        best = r;
      }
    }
    var cx = 0.0, cy = 0.0, a2 = 0.0;
    for (var i = 0; i < best.length; i++) {
      final p = best[i], q = best[(i + 1) % best.length];
      final cr = p.dx * q.dy - q.dx * p.dy;
      a2 += cr;
      cx += (p.dx + q.dx) * cr;
      cy += (p.dy + q.dy) * cr;
    }
    if (a2.abs() < 1e-9) return best.first;
    return Offset(cx / (3 * a2), cy / (3 * a2));
  }

  static double _area(List<Offset> r) {
    var a = 0.0;
    for (var i = 0; i < r.length; i++) {
      final p = r[i], q = r[(i + 1) % r.length];
      a += p.dx * q.dy - q.dx * p.dy;
    }
    return a / 2;
  }

  static bool contains(List<Offset> ring, Offset pt) {
    var inside = false;
    for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
      final a = ring[i], b = ring[j];
      if ((a.dy > pt.dy) != (b.dy > pt.dy) &&
          pt.dx < (b.dx - a.dx) * (pt.dy - a.dy) / (b.dy - a.dy) + a.dx) {
        inside = !inside;
      }
    }
    return inside;
  }

  MapCountry? hit(Offset lonLat) {
    for (final c in countries) {
      for (final r in c.rings) {
        if (contains(r, lonLat)) return c;
      }
    }
    return null;
  }
}

/// Name lookup helper over the bundled outlines.
class WorldMap {
  WorldMap._();

  /// Name lookup for a country code (after the asset has loaded).
  static Future<String?> nameOf(String code) async {
    final w = await WorldData.load();
    for (final c in w.countries) {
      if (c.code == code) return c.name;
    }
    return null;
  }
}
