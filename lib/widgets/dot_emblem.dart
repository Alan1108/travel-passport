import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'world_map.dart';

/// Halftone globe built from a grid of dots: land is cream and large, ocean
/// small and indigo. Orthographic, centred on ([lat], [lon]) (default: the
/// Americas). When [lat]/[lon] are given the centre is marked with a coral
/// "home" dot. Used on the leather cover and as the holder-page origin globe.
class DotEmblem extends StatefulWidget {
  final double? size;
  final double? lat, lon;
  /// More dots (cover size) or fewer (tiny badge).
  final bool dense;
  const DotEmblem({super.key, this.size, this.lat, this.lon, this.dense = true});

  @override
  State<DotEmblem> createState() => _DotEmblemState();
}

class _DotEmblemState extends State<DotEmblem> {
  static WorldData? _world;
  static List<_Ring>? _rings;
  List<_Dot>? _dots;
  int _dotsKey = 0;

  @override
  void initState() {
    super.initState();
    if (_world == null) {
      WorldData.load().then((w) {
        _world = w;
        _rings = [
          for (final c in w.countries)
            for (final r in c.rings) _Ring(r)
        ];
        if (mounted) setState(() => _dotsKey = 0);
      });
    }
  }

  int get _n => widget.dense ? 30 : 16;

  List<_Dot> _compute() {
    final lat0 = (widget.lat ?? 8) * math.pi / 180;
    final lon0 = (widget.lon ?? -62) * math.pi / 180;
    final key = Object.hash(_n, lat0, lon0, _rings != null);
    if (_dots != null && _dotsKey == key) return _dots!;
    final n = _n;
    final out = <_Dot>[];
    final sl = math.sin(lat0), cl = math.cos(lat0);
    for (var iy = 0; iy < n; iy++) {
      for (var ix = 0; ix < n; ix++) {
        final x = ((ix + 0.5) / n) * 2 - 1;
        final y = 1 - ((iy + 0.5) / n) * 2;
        final r2 = x * x + y * y;
        if (r2 > 1) continue;
        final z = math.sqrt(1 - r2);
        // inverse orthographic
        final la = math.asin((z * sl + y * cl).clamp(-1.0, 1.0));
        final lo = lon0 + math.atan2(x, z * cl - y * sl);
        final latD = la * 180 / math.pi;
        var lonD = lo * 180 / math.pi;
        while (lonD > 180) {
          lonD -= 360;
        }
        while (lonD < -180) {
          lonD += 360;
        }
        out.add(_Dot(x, y, z, _isLand(lonD, latD)));
      }
    }
    _dots = out;
    _dotsKey = key;
    return out;
  }

  static bool _isLand(double lon, double lat) {
    final rings = _rings;
    if (rings == null) return false;
    final pt = Offset(lon, lat);
    for (final r in rings) {
      if (lon < r.minX || lon > r.maxX || lat < r.minY || lat > r.maxY) continue;
      if (WorldData.contains(r.pts, pt)) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final dots = _compute();
    final child = RepaintBoundary(
      child: CustomPaint(
        painter: _EmblemPainter(dots, _n, widget.lat != null && widget.lon != null),
        isComplex: true,
      ),
    );
    if (widget.size == null) return AspectRatio(aspectRatio: 1, child: child);
    return SizedBox(width: widget.size, height: widget.size, child: child);
  }
}

class _Ring {
  final List<Offset> pts;
  late final double minX, maxX, minY, maxY;
  _Ring(this.pts) {
    var a = double.infinity, b = -double.infinity, c = double.infinity, d = -double.infinity;
    for (final p in pts) {
      a = math.min(a, p.dx);
      b = math.max(b, p.dx);
      c = math.min(c, p.dy);
      d = math.max(d, p.dy);
    }
    minX = a;
    maxX = b;
    minY = c;
    maxY = d;
  }
}

class _Dot {
  final double x, y, z;
  final bool land;
  const _Dot(this.x, this.y, this.z, this.land);
}

class _EmblemPainter extends CustomPainter {
  final List<_Dot> dots;
  final int n;
  final bool marked;
  _EmblemPainter(this.dots, this.n, this.marked);

  @override
  void paint(Canvas canvas, Size size) {
    final d = math.min(size.width, size.height);
    final c = Offset(size.width / 2, size.height / 2);
    final half = d / 2;
    final cell = d / n;
    final p = Paint();
    for (final dot in dots) {
      final o = c + Offset(dot.x * half, -dot.y * half);
      final fore = 0.4 + 0.6 * dot.z;
      if (dot.land) {
        p.color = AppColors.paperCream.withValues(alpha: 0.55 + 0.45 * dot.z);
        canvas.drawCircle(o, cell * 0.42 * fore, p);
      } else {
        p.color = AppColors.indigoSoft.withValues(alpha: 0.5 + 0.5 * dot.z);
        canvas.drawCircle(o, cell * 0.17 * fore, p);
      }
    }
    if (marked) {
      p.color = AppColors.coral.withValues(alpha: 0.28);
      canvas.drawCircle(c, cell * 1.5, p);
      p.color = AppColors.coral;
      canvas.drawCircle(c, cell * 0.62, p);
    }
  }

  @override
  bool shouldRepaint(covariant _EmblemPainter old) =>
      old.dots != dots || old.marked != marked;
}
