// Renders the app icon set. Run: flutter test tool/render_app_icon_test.dart
// Writes assets/icon/*.png, iOS AppIcon.appiconset and Android mipmaps.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as m;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

const _navyHi = ui.Color(0xFF2E3E94);
const _navyLo = ui.Color(0xFF18215E);
const _spine = ui.Color(0xFF111848);
const _cream = ui.Color(0xFFE8E2D0);
const _coral = ui.Color(0xFFE8604C);
const _sea = ui.Color(0xFF6C7BC4);
const double S = 1024;

late List<List<List<double>>> _rings; // lon,lat
late List<List<double>> _bbox;

bool _inRing(List<List<double>> r, double x, double y) {
  var c = false;
  for (var i = 0, j = r.length - 1; i < r.length; j = i++) {
    final a = r[i], b = r[j];
    if ((a[1] > y) != (b[1] > y) &&
        x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]) {
      c = !c;
    }
  }
  return c;
}

bool _isLand(double lon, double lat) {
  if (lat < -58) return false; // skip Antarctica strip
  for (var i = 0; i < _rings.length; i++) {
    final b = _bbox[i];
    if (lon < b[0] || lon > b[1] || lat < b[2] || lat > b[3]) continue;
    if (_inRing(_rings[i], lon, lat)) return true;
  }
  return false;
}

const _lat0 = -9.0, _lon0 = -62.0;
double _rad(double d) => d * m.pi / 180;

// Inverse orthographic: screen (x,y in unit disc, y up) -> lon/lat.
List<double>? _inv(double x, double y) {
  final rho = m.sqrt(x * x + y * y);
  if (rho > 1) return null;
  final c = m.asin(rho);
  if (rho == 0) return [_lon0, _lat0];
  final p0 = _rad(_lat0);
  final lat = m.asin(m.cos(c) * m.sin(p0) + y * m.sin(c) * m.cos(p0) / rho);
  final lon = _rad(_lon0) +
      m.atan2(x * m.sin(c),
          rho * m.cos(p0) * m.cos(c) - y * m.sin(p0) * m.sin(c));
  return [lon * 180 / m.pi, lat * 180 / m.pi];
}

List<double> _fwd(double lon, double lat) {
  final p = _rad(lat), l = _rad(lon), p0 = _rad(_lat0), l0 = _rad(_lon0);
  final x = m.cos(p) * m.sin(l - l0);
  final y = m.cos(p0) * m.sin(p) - m.sin(p0) * m.cos(p) * m.cos(l - l0);
  return [x, y];
}

/// mode: 0 full colour, 1 monochrome (white land only)
void _globe(ui.Canvas c, double cx, double cy, double R, int mode) {
  final d = R * 2 / 33; // dot pitch
  final paint = ui.Paint()..isAntiAlias = true;
  if (mode == 0) {
    // soft glow
    paint.shader = ui.Gradient.radial(ui.Offset(cx, cy), R * 1.25, [
      const ui.Color(0x40788CE0),
      const ui.Color(0x00788CE0),
    ], [0.55, 1]);
    c.drawCircle(ui.Offset(cx, cy), R * 1.25, paint);
    paint.shader = null;
    paint
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = S * 0.004
      ..color = const ui.Color(0x55B4C0F0);
    c.drawCircle(ui.Offset(cx, cy), R + d * 0.9, paint);
    paint.style = ui.PaintingStyle.fill;
  }
  final n = 40;
  for (var j = -n; j <= n; j++) {
    for (var i = -n; i <= n; i++) {
      // hex-ish offset rows
      final px = (i + (j.isOdd ? 0.5 : 0)) * d;
      final py = j * d * 0.866 * 1.0;
      final ux = px / R, uy = -py / R;
      final ll = _inv(ux, uy);
      if (ll == null || m.sqrt(ux * ux + uy * uy) > 0.985) continue;
      final rho = m.sqrt(ux * ux + uy * uy);
      final facing = m.sqrt(1 - rho * rho); // foreshortening
      final land = _isLand(ll[0], ll[1]);
      final pos = ui.Offset(cx + px, cy + py);
      if (land) {
        paint.color = mode == 1 ? const ui.Color(0xFFFFFFFF) : _cream;
        c.drawCircle(pos, d * (0.27 + 0.16 * m.pow(facing, 0.5)), paint);
      } else if (mode == 0) {
        paint.color = _sea.withValues(alpha: 0.55 * (0.35 + 0.65 * facing));
        c.drawCircle(pos, d * (0.10 + 0.07 * facing), paint);
      }
    }
  }
  // Quito marker
  final q = _fwd(-78.47, -0.18);
  final qp = ui.Offset(cx + q[0] * R, cy - q[1] * R);
  if (mode == 0) {
    paint
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = S * 0.0065
      ..color = _coral;
    c.drawCircle(qp, d * 0.95, paint);
    paint
      ..style = ui.PaintingStyle.fill
      ..color = _coral;
    c.drawCircle(qp, d * 0.5, paint);
  } else {
    paint
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = S * 0.0065
      ..color = const ui.Color(0xFFFFFFFF);
    c.drawCircle(qp, d * 0.95, paint);
  }
}

void _leather(ui.Canvas c, ui.Rect r) {
  final p = ui.Paint()
    ..shader = ui.Gradient.linear(r.topLeft, r.bottomRight, [_navyHi, _navyLo]);
  c.drawRect(r, p);
  // pebble grain: deterministic speckle
  final rnd = m.Random(7);
  final g = ui.Paint();
  for (var i = 0; i < 9000; i++) {
    final x = rnd.nextDouble() * r.width + r.left;
    final y = rnd.nextDouble() * r.height + r.top;
    final rad = 1.6 + rnd.nextDouble() * 2.6;
    g.color = (rnd.nextBool() ? const ui.Color(0xFFFFFFFF) : const ui.Color(0xFF000000))
        .withValues(alpha: 0.028 + rnd.nextDouble() * 0.03);
    c.drawCircle(ui.Offset(x, y), rad, g);
  }
  // vignette
  p.shader = ui.Gradient.radial(r.center, r.width * 0.75, [
    const ui.Color(0x00000000),
    const ui.Color(0x44000000),
  ], [0.6, 1]);
  c.drawRect(r, p);
}

void _stitch(ui.Canvas c, ui.Rect r, double radius) {
  final path = ui.Path()..addRRect(ui.RRect.fromRectAndRadius(r, ui.Radius.circular(radius)));
  final p = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 9
    ..strokeCap = ui.StrokeCap.round
    ..color = const ui.Color(0x99C9D2F5);
  for (final mtr in path.computeMetrics()) {
    const dash = 30.0, gap = 20.0;
    for (var o = 0.0; o < mtr.length; o += dash + gap) {
      c.drawPath(mtr.extractPath(o, m.min(o + dash, mtr.length)), p);
    }
  }
}

Future<ui.Image> _render(void Function(ui.Canvas) draw) {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec, const ui.Rect.fromLTWH(0, 0, S, S));
  draw(c);
  return rec.endRecording().toImage(S.toInt(), S.toInt());
}

void _master(ui.Canvas c) {
  const full = ui.Rect.fromLTWH(0, 0, S, S);
  _leather(c, full);
  // spine
  const spineW = 118.0;
  final sp = ui.Paint()
    ..shader = ui.Gradient.linear(const ui.Offset(0, 0), const ui.Offset(spineW, 0),
        [const ui.Color(0xFF0C1240), _spine, const ui.Color(0xFF1A2260)], [0, .7, 1]);
  c.drawRect(const ui.Rect.fromLTWH(0, 0, spineW, S), sp);
  c.drawRect(const ui.Rect.fromLTWH(spineW, 0, 10, S),
      ui.Paint()..shader = ui.Gradient.linear(const ui.Offset(spineW, 0), const ui.Offset(spineW + 10, 0),
          [const ui.Color(0x66000000), const ui.Color(0x00000000)]));
  _stitch(c, const ui.Rect.fromLTWH(spineW + 44, 56, S - spineW - 44 - 56, S - 112), 120);
  _globe(c, spineW + (S - spineW) / 2, S / 2 + 6, 318, 0);
}

void _fg(ui.Canvas c, int mode) {
  // Adaptive foreground: 66% safe zone. Globe diameter ~ 58% of canvas.
  _globe(c, S / 2, S / 2, 292, mode);
}

int _crc32(List<int> b) {
  var c = 0xFFFFFFFF;
  for (final x in b) {
    c ^= x;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? (c >> 1) ^ 0xEDB88320 : c >> 1;
    }
  }
  return c ^ 0xFFFFFFFF;
}

Uint8List _png(Uint8List rgba, int w, int h, bool alpha) {
  final ch = alpha ? 4 : 3;
  final raw = BytesBuilder();
  for (var y = 0; y < h; y++) {
    raw.addByte(0);
    for (var x = 0; x < w; x++) {
      final o = (y * w + x) * 4;
      raw.add([rgba[o], rgba[o + 1], rgba[o + 2], if (alpha) rgba[o + 3]]);
    }
  }
  final out = BytesBuilder()..add([137, 80, 78, 71, 13, 10, 26, 10]);
  void chunk(String t, List<int> d) {
    final bd = ByteData(4)..setUint32(0, d.length);
    out.add(bd.buffer.asUint8List());
    final td = [...t.codeUnits, ...d];
    out.add(td);
    final cd = ByteData(4)..setUint32(0, _crc32(td));
    out.add(cd.buffer.asUint8List());
  }

  final ih = ByteData(13)
    ..setUint32(0, w)
    ..setUint32(4, h)
    ..setUint8(8, 8)
    ..setUint8(9, alpha ? 6 : 2);
  chunk('IHDR', ih.buffer.asUint8List());
  chunk('IDAT', ZLibCodec(level: 9).encode(raw.toBytes()));
  chunk('IEND', []);
  assert(ch > 0);
  return out.toBytes();
}

// Area-average downscale with premultiplied alpha.
Uint8List _scale(Uint8List src, int sw, int dw) {
  final out = Uint8List(dw * dw * 4);
  final f = sw / dw;
  for (var y = 0; y < dw; y++) {
    for (var x = 0; x < dw; x++) {
      double r = 0, g = 0, b = 0, a = 0, wsum = 0;
      final y0 = y * f, y1 = (y + 1) * f, x0 = x * f, x1 = (x + 1) * f;
      for (var yy = y0.floor(); yy < y1.ceil() && yy < sw; yy++) {
        final wy = m.min(yy + 1, y1) - m.max(yy.toDouble(), y0);
        for (var xx = x0.floor(); xx < x1.ceil() && xx < sw; xx++) {
          final wx = m.min(xx + 1, x1) - m.max(xx.toDouble(), x0);
          final w = wx * wy;
          final o = (yy * sw + xx) * 4;
          final al = src[o + 3] / 255;
          r += src[o] * al * w;
          g += src[o + 1] * al * w;
          b += src[o + 2] * al * w;
          a += al * w;
          wsum += w;
        }
      }
      final o = (y * dw + x) * 4;
      if (a > 0) {
        out[o] = (r / a).round();
        out[o + 1] = (g / a).round();
        out[o + 2] = (b / a).round();
      }
      out[o + 3] = (a / wsum * 255).round();
    }
  }
  return out;
}

void _write(String path, Uint8List rgba1024, int size, {bool alpha = true}) {
  final px = size == 1024 ? rgba1024 : _scale(rgba1024, 1024, size);
  final f = File(path)..createSync(recursive: true);
  f.writeAsBytesSync(_png(px, size, size, alpha));
}

Future<Uint8List> _bytes(ui.Image i) async =>
    (await i.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!.buffer.asUint8List();

void main() {
  testWidgets('render app icon', (tester) async {
    await tester.runAsync(() async {
      final world = jsonDecode(File('assets/data/world.json').readAsStringSync());
      _rings = [];
      _bbox = [];
      for (final co in world['countries']) {
        for (final r in co['rings']) {
          final ring = [for (final p in r) [(p[0] as num).toDouble(), (p[1] as num).toDouble()]];
          _rings.add(ring);
          var a = 999.0, b = -999.0, c = 999.0, d = -999.0;
          for (final p in ring) {
            a = m.min(a, p[0]); b = m.max(b, p[0]); c = m.min(c, p[1]); d = m.max(d, p[1]);
          }
          _bbox.add([a, b, c, d]);
        }
      }

      final master = await _bytes(await _render(_master));
      final fg = await _bytes(await _render((c) => _fg(c, 0)));
      final mono = await _bytes(await _render((c) => _fg(c, 1)));
      // legacy (pre-8) icon: rounded square with transparent corners
      final legacy = await _bytes(await _render((c) {
        c.clipRRect(ui.RRect.fromRectAndRadius(
            const ui.Rect.fromLTWH(0, 0, S, S), const ui.Radius.circular(S * 0.22)));
        _master(c);
      }));
      // adaptive foreground over navy, for preview only
      final bg = Uint8List(1024 * 1024 * 4);
      for (var i = 0; i < bg.length; i += 4) {
        bg[i] = 0x0b; bg[i + 1] = 0x10; bg[i + 2] = 0x30; bg[i + 3] = 255;
      }

      _write('assets/icon/app_icon.png', master, 1024, alpha: false);
      _write('assets/icon/app_icon_foreground.png', fg, 1024);
      _write('assets/icon/app_icon_monochrome.png', mono, 1024);

      // iOS
      const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
      final specs = <List<Object>>[
        ['20x20', 1], ['20x20', 2], ['20x20', 3], ['29x29', 1], ['29x29', 2], ['29x29', 3],
        ['40x40', 1], ['40x40', 2], ['40x40', 3], ['60x60', 2], ['60x60', 3],
        ['76x76', 1], ['76x76', 2], ['83.5x83.5', 2], ['1024x1024', 1],
      ];
      for (final s in specs) {
        final base = double.parse((s[0] as String).split('x').first);
        final px = (base * (s[1] as int)).round();
        _write('$ios/Icon-App-${s[0]}@${s[1]}x.png', master, px, alpha: false);
      }

      // Android legacy + adaptive layers
      const res = 'android/app/src/main/res';
      const legacySizes = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192};
      const fgSizes = {'mdpi': 108, 'hdpi': 162, 'xhdpi': 216, 'xxhdpi': 324, 'xxxhdpi': 432};
      legacySizes.forEach((k, v) => _write('$res/mipmap-$k/ic_launcher.png', legacy, v));
      fgSizes.forEach((k, v) {
        _write('$res/mipmap-$k/ic_launcher_foreground.png', fg, v);
        _write('$res/mipmap-$k/ic_launcher_monochrome.png', mono, v);
      });
      // scratch previews
      _write('/private/tmp/claude-501/s/511012661219/scratchpad/icon_60.png', master, 60, alpha: false);
      _write('/private/tmp/claude-501/s/511012661219/scratchpad/icon_legacy.png', legacy, 512);
      _write('/private/tmp/claude-501/s/511012661219/scratchpad/icon_fg.png', fg, 512);
      _write('/private/tmp/claude-501/s/511012661219/scratchpad/icon_mono.png', mono, 512);
    });
  });
}
