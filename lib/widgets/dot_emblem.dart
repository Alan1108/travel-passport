import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Halftone globe built from a grid of dots: continents are dense/large dots,
/// oceans are sparse/small, the gradient runs deep blue to white.
class DotEmblem extends StatelessWidget {
  final double? size;
  const DotEmblem({super.key, this.size});

  @override
  Widget build(BuildContext context) {
    final child = RepaintBoundary(
      child: CustomPaint(painter: _EmblemPainter(), isComplex: true),
    );
    if (size == null) return AspectRatio(aspectRatio: 1, child: child);
    return SizedBox(width: size, height: size, child: child);
  }
}

class _EmblemPainter extends CustomPainter {
  static const _n = 34;

  // Cheap pseudo-continent field from layered sines.
  double _land(double lon, double lat) {
    final v = math.sin(lon * 2.1 + 0.6) * math.cos(lat * 2.6) +
        0.6 * math.sin(lon * 4.3 - lat * 1.7 + 1.2) +
        0.35 * math.cos(lon * 7.0 + lat * 5.0);
    return v;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final d = math.min(size.width, size.height);
    final cell = d / _n;
    final c = Offset(size.width / 2, size.height / 2);
    final R = d / 2 - cell * 0.5;
    final p = Paint();
    const light = Offset(-0.5, -0.6);
    for (var iy = 0; iy < _n; iy++) {
      for (var ix = 0; ix < _n; ix++) {
        final x = (ix + 0.5) * cell - d / 2;
        final y = (iy + 0.5) * cell - d / 2;
        final nx = x / R, ny = y / R;
        final r2 = nx * nx + ny * ny;
        if (r2 > 1) {
          // faint orbit ring of dots
          final r = math.sqrt(r2);
          if (r > 1.0 && r < 1.0 + 1.1 * cell / R * 0.55 &&
              ((ix + iy) % 2 == 0)) {
            p.color = Colors.white.withValues(alpha: 0.35);
            canvas.drawCircle(c + Offset(x, y), cell * 0.13, p);
          }
          continue;
        }
        final nz = math.sqrt(1 - r2);
        final lat = math.asin(ny);
        final lon = math.atan2(nx, nz);
        final land = _land(lon + 0.4, lat) > 0.35;
        final lit = ((nx * light.dx + ny * light.dy) * -1 * 0.5 + 0.5 + nz * 0.25)
            .clamp(0.0, 1.0);
        final t = (lit * 0.8 + (land ? 0.25 : 0.0)).clamp(0.0, 1.0);
        final col = Color.lerp(
            const Color(0xFF2F57D8), const Color(0xFFF4F7FF), t * t)!;
        // Dot radius shrinks toward the limb (foreshortening) and in ocean.
        final base = land ? 0.46 : 0.22;
        final rad = cell * base * (0.35 + 0.65 * nz) * (0.7 + 0.3 * lit);
        p.color = col.withValues(alpha: land ? 1 : 0.7);
        canvas.drawCircle(c + Offset(x, y), rad, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
