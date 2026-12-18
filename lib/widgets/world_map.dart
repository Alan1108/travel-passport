import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../theme/tokens.dart';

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

/// Offline world map. Visited countries are inked like a rubber stamp.
class WorldMap extends StatefulWidget {
  final Set<String> visited;
  final void Function(String code)? onTap;
  const WorldMap({super.key, required this.visited, this.onTap});

  /// Name lookup for a country code (after the asset has loaded).
  static Future<String?> nameOf(String code) async {
    final w = await WorldData.load();
    for (final c in w.countries) {
      if (c.code == code) return c.name;
    }
    return null;
  }

  @override
  State<WorldMap> createState() => _WorldMapState();
}

class _WorldMapState extends State<WorldMap> {
  static const double _lonMin = -180, _lonMax = 180, _latMax = 84, _latMin = -58;
  static const double _aspect = (_lonMax - _lonMin) / (_latMax - _latMin);

  late final Future<WorldData> _data = WorldData.load();
  String? _flash;
  Size _pathSize = Size.zero;
  Map<String, ui.Path> _paths = {};

  Offset _project(Offset ll, Size s) => Offset(
        (ll.dx - _lonMin) / (_lonMax - _lonMin) * s.width,
        (_latMax - ll.dy) / (_latMax - _latMin) * s.height,
      );

  Offset _unproject(Offset p, Size s) => Offset(
        _lonMin + p.dx / s.width * (_lonMax - _lonMin),
        _latMax - p.dy / s.height * (_latMax - _latMin),
      );

  void _ensurePaths(WorldData d, Size s) {
    if (s == _pathSize) return;
    _pathSize = s;
    _paths = {
      for (final c in d.countries)
        c.code: () {
          final path = ui.Path();
          for (final r in c.rings) {
            path.addPolygon([for (final p in r) _project(p, s)], true);
          }
          return path;
        }()
    };
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WorldData>(
      future: _data,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const AspectRatio(
            aspectRatio: _aspect,
            child: Center(
                child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.ink))),
          );
        }
        final data = snap.data!;
        return AspectRatio(
          aspectRatio: _aspect,
          child: LayoutBuilder(builder: (context, box) {
            final size = Size(box.maxWidth, box.maxHeight);
            _ensurePaths(data, size);
            return InteractiveViewer(
              minScale: 1,
              maxScale: 8,
              boundaryMargin: const EdgeInsets.all(24),
              clipBehavior: Clip.hardEdge,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) {
                  final hit = data.hit(_unproject(d.localPosition, size));
                  if (hit == null) return;
                  setState(() => _flash = hit.code);
                  Future.delayed(const Duration(milliseconds: 450), () {
                    if (mounted) setState(() => _flash = null);
                  });
                  widget.onTap?.call(hit.code);
                },
                child: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: CustomPaint(
                    painter: _MapPainter(
                      data: data,
                      paths: _paths,
                      visited: widget.visited,
                      flash: _flash,
                      project: (p) => _project(p, size),
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _MapPainter extends CustomPainter {
  final WorldData data;
  final Map<String, ui.Path> paths;
  final Set<String> visited;
  final String? flash;
  final Offset Function(Offset) project;

  _MapPainter({
    required this.data,
    required this.paths,
    required this.visited,
    required this.flash,
    required this.project,
  });

  static const _land = Color(0xFFE4D8BA);
  static const _landLine = Color(0xFFBFAE86);

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = _land;
    final line = Paint()
      ..color = _landLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..strokeJoin = StrokeJoin.round;

    // graticule: faint printed lines
    final grat = Paint()
      ..color = AppColors.ink.withValues(alpha: 0.06)
      ..strokeWidth = 0.5;
    for (var lon = -150.0; lon <= 180; lon += 30) {
      final a = project(Offset(lon, 84)), b = project(Offset(lon, -58));
      canvas.drawLine(a, b, grat);
    }
    for (var lat = -30.0; lat <= 80; lat += 30) {
      canvas.drawLine(project(Offset(-180, lat)), project(Offset(180, lat)), grat);
    }

    final vis = <MapCountry>[];
    for (final c in data.countries) {
      final p = paths[c.code];
      if (p == null) continue;
      if (visited.contains(c.code)) {
        vis.add(c);
        continue;
      }
      canvas.drawPath(p, fill);
      // light hatch on land via clip
      canvas.save();
      canvas.clipPath(p);
      final hb = p.getBounds();
      final hatch = Paint()
        ..color = _landLine.withValues(alpha: 0.35)
        ..strokeWidth = 0.4;
      for (var x = hb.left - hb.height; x < hb.right; x += 3) {
        canvas.drawLine(Offset(x, hb.bottom), Offset(x + hb.height, hb.top), hatch);
      }
      canvas.restore();
      canvas.drawPath(p, line);
      if (c.code == flash) {
        canvas.drawPath(
            p, Paint()..color = AppColors.ink.withValues(alpha: 0.18));
      }
    }

    // visited: misprint offset underlay, then main ink, then outline
    for (final c in vis) {
      final p = paths[c.code]!;
      canvas.drawPath(
          p.shift(const Offset(0.9, 0.7)),
          Paint()
            ..color = AppColors.ink.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9
            ..strokeJoin = StrokeJoin.round);
    }
    for (final c in vis) {
      final p = paths[c.code]!;
      canvas.drawPath(
          p, Paint()..color = AppColors.inkRed.withValues(alpha: 0.82));
      canvas.drawPath(
          p,
          Paint()
            ..color = AppColors.inkRed
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..strokeJoin = StrokeJoin.round);
      if (c.code == flash) {
        canvas.drawPath(p, Paint()..color = Colors.white.withValues(alpha: 0.25));
      }
    }
    for (final c in vis) {
      _star(canvas, project(c.centroid), size.width / 140);
    }
  }

  void _star(Canvas canvas, Offset c, double r) {
    final path = ui.Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = c + Offset(math.cos(a) * rad, math.sin(a) * rad);
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = AppColors.paper);
    canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.4);
  }

  @override
  bool shouldRepaint(_MapPainter old) => true;
}
