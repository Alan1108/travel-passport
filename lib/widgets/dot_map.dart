import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'world_map.dart';

/// Coarse land/sea raster of the world (0.5 degree cells), built once from
/// the bundled world.json. Used by the dotted globe / dotted map in the
/// onboarding mock style.
class LandMask {
  static const _w = 720, _h = 360;
  final Uint8List _a;
  const LandMask._(this._a);

  static LandMask? _instance;
  static Future<LandMask>? _loading;
  static LandMask? get instance => _instance;

  static Future<LandMask> load() => _loading ??= _build();

  static Future<LandMask> _build() async {
    final world = await WorldData.load();
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    final p = Path();
    for (final c in world.countries) {
      for (final ring in c.rings) {
        for (var i = 0; i < ring.length; i++) {
          final x = (ring[i].dx + 180) * 2, y = (90 - ring[i].dy) * 2;
          i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
        }
        p.close();
      }
    }
    canvas.drawPath(p, Paint()..color = const Color(0xFFFFFFFF));
    final img = await rec.endRecording().toImage(_w, _h);
    final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    img.dispose();
    final out = Uint8List(_w * _h);
    if (bd != null) {
      for (var i = 0; i < out.length; i++) {
        out[i] = bd.getUint8(i * 4 + 3);
      }
    }
    return _instance = LandMask._(out);
  }

  bool land(double lat, double lon) {
    var l = lon;
    while (l < -180) {
      l += 360;
    }
    while (l >= 180) {
      l -= 360;
    }
    final x = ((l + 180) * 2).floor().clamp(0, _w - 1);
    final y = ((90 - lat) * 2).floor().clamp(0, _h - 1);
    return _a[y * _w + x] > 127;
  }
}

/// Orthographic dotted globe in the mock style: dense light dots on land,
/// sparse faint dots on the ocean. Optional coral pin.
class DotGlobe extends StatefulWidget {
  final double size;
  final double lat, lon;
  final Color landColor, oceanColor;
  final (double, double)? pin;
  final int columns;
  const DotGlobe({
    super.key,
    required this.size,
    this.lat = -12,
    this.lon = -62,
    this.landColor = const Color(0xFFC9CFF5),
    this.oceanColor = const Color(0xFF5B67B5),
    this.pin,
    this.columns = 21,
  });

  @override
  State<DotGlobe> createState() => _DotGlobeState();
}

class _DotGlobeState extends State<DotGlobe> {
  LandMask? _mask = LandMask.instance;

  @override
  void initState() {
    super.initState();
    if (_mask == null) {
      LandMask.load().then((m) {
        if (mounted) setState(() => _mask = m);
      }, onError: (_) {});
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.size,
        height: widget.size,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _DotGlobePainter(_mask, widget.lat, widget.lon,
                widget.landColor, widget.oceanColor, widget.pin, widget.columns),
          ),
        ),
      );
}

class _DotGlobePainter extends CustomPainter {
  final LandMask? mask;
  final double lat0, lon0;
  final Color land, ocean;
  final (double, double)? pin;
  final int n;
  _DotGlobePainter(
      this.mask, this.lat0, this.lon0, this.land, this.ocean, this.pin, this.n);

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.width;
    final cell = d / n;
    final R = d / 2 - cell * 0.3;
    final c = Offset(d / 2, d / 2);
    final phi0 = lat0 * math.pi / 180, lam0 = lon0 * math.pi / 180;
    final sp = math.sin(phi0), cp = math.cos(phi0);
    final paint = Paint();
    for (var iy = 0; iy < n; iy++) {
      for (var ix = 0; ix < n; ix++) {
        final x = ((ix + 0.5) * cell - d / 2) / R;
        final y = ((iy + 0.5) * cell - d / 2) / R;
        final r2 = x * x + y * y;
        if (r2 > 1) continue;
        final z = math.sqrt(1 - r2);
        // inverse orthographic (screen y is down)
        final yy = -y;
        final phi = math.asin((z * sp + yy * cp).clamp(-1.0, 1.0));
        final lam = lam0 + math.atan2(x, z * cp - yy * sp);
        final isLand = mask?.land(phi * 180 / math.pi, lam * 180 / math.pi) ?? false;
        final shade = 0.55 + 0.45 * z;
        paint.color = isLand ? land : ocean;
        final r = isLand ? cell * 0.4 * shade : cell * 0.2 * (0.6 + 0.4 * z);
        canvas.drawCircle(c + Offset(x * R, y * R), r, paint);
      }
    }
    final pn = pin;
    if (pn != null) {
      final phi = pn.$1 * math.pi / 180, lam = pn.$2 * math.pi / 180 - lam0;
      final z = sp * math.sin(phi) + cp * math.cos(phi) * math.cos(lam);
      if (z > 0) {
        final x = math.cos(phi) * math.sin(lam);
        final y = -(cp * math.sin(phi) - sp * math.cos(phi) * math.cos(lam));
        final o = c + Offset(x * R, y * R);
        canvas.drawCircle(o, cell * 0.9, paint..color = AppColors.coral.withValues(alpha: 0.3));
        canvas.drawCircle(o, cell * 0.38, paint..color = AppColors.coral);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGlobePainter o) =>
      o.mask != mask || o.lat0 != lat0 || o.lon0 != lon0 || o.pin != pin || o.n != n;
}

/// Flat dotted equirectangular window centred on [lat]/[lon] (tweened), with a
/// coral pin in the middle. Mock 03 mini map: land = light dots, sea = faint.
class DotMap extends StatefulWidget {
  final double? lat, lon;
  final double height;
  final double lonSpan;
  const DotMap({super.key, this.lat, this.lon, this.height = 126, this.lonSpan = 78});

  @override
  State<DotMap> createState() => _DotMapState();
}

class _DotMapState extends State<DotMap> {
  LandMask? _mask = LandMask.instance;

  @override
  void initState() {
    super.initState();
    if (_mask == null) {
      LandMask.load().then((m) {
        if (mounted) setState(() => _mask = m);
      }, onError: (_) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final has = widget.lat != null && widget.lon != null;
    final lat = widget.lat ?? 5, lon = widget.lon ?? -40;
    return TweenAnimationBuilder<Offset>(
      tween: Tween(end: Offset(lon, lat)),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, c, _) => SizedBox(
        height: widget.height,
        width: double.infinity,
        child: RepaintBoundary(
          child: CustomPaint(
              painter: _DotMapPainter(_mask, c.dy, c.dx, widget.lonSpan, has)),
        ),
      ),
    );
  }
}

class _DotMapPainter extends CustomPainter {
  final LandMask? mask;
  final double lat, lon, span;
  final bool pin;
  _DotMapPainter(this.mask, this.lat, this.lon, this.span, this.pin);

  @override
  void paint(Canvas canvas, Size size) {
    const pitch = 6.0;
    final cols = (size.width / pitch).floor();
    final rows = (size.height / pitch).floor();
    final degPer = span / cols;
    final ox = (size.width - cols * pitch) / 2, oy = (size.height - rows * pitch) / 2;
    final p = Paint();
    for (var iy = 0; iy < rows; iy++) {
      for (var ix = 0; ix < cols; ix++) {
        final la = lat + (rows / 2 - iy - 0.5) * degPer;
        final lo = lon + (ix + 0.5 - cols / 2) * degPer;
        final land = mask?.land(la, lo) ?? false;
        p.color = land ? const Color(0xFFC9CFF5) : const Color(0x335B67B5);
        if (!land) p.color = const Color(0xFF3B4690);
        canvas.drawCircle(Offset(ox + (ix + 0.5) * pitch, oy + (iy + 0.5) * pitch),
            land ? 2.1 : 0.8, p);
      }
    }
    if (pin) {
      final o = Offset(size.width / 2, size.height / 2);
      canvas.drawCircle(o, 10, p..color = AppColors.coral.withValues(alpha: 0.28));
      canvas.drawCircle(o, 4.2, p..color = AppColors.coral);
      canvas.drawCircle(
          o,
          4.2,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = AppColors.paperCream);
    }
  }

  @override
  bool shouldRepaint(_DotMapPainter o) =>
      o.mask != mask || o.lat != lat || o.lon != lon || o.pin != pin;
}
