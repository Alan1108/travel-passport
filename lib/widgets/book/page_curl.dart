import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Geometry of one paper leaf that is hinged on the spine and bends as it is
/// turned. Pure maths so it can be unit tested and reused.
///
/// The leaf is a curve in the (x, z) plane (x along the table, z towards the
/// viewer) parameterised by arc length. The tangent angle grows along the leaf
/// with a "lag": the free edge leads, the part near the spine trails, which
/// gives the cylindrical roll of a real page being lifted and thrown over.
class PageCurlGeometry {
  PageCurlGeometry.compute({
    required this.pageWidth,
    required double progress,
    this.columns = 36,
    double lag = 0.5,
  })  : x = List<double>.filled(columns + 1, 0),
        z = List<double>.filled(columns + 1, 0),
        alpha = List<double>.filled(columns + 1, 0) {
    final ds = pageWidth / columns;
    double ax(double u) {
      final t = progress * (1 + lag) - lag * (1 - u);
      final f = t.clamp(0.0, 1.0);
      final smooth = f * f * (3 - 2 * f);
      return math.pi * (0.55 * f + 0.45 * smooth);
    }

    var px = 0.0, pz = 0.0;
    alpha[0] = ax(0);
    for (var j = 0; j < columns; j++) {
      final a = ax((j + 0.5) / columns);
      px += math.cos(a) * ds;
      pz += math.sin(a) * ds;
      x[j + 1] = px;
      z[j + 1] = pz;
      alpha[j + 1] = ax((j + 1) / columns);
    }
  }

  final double pageWidth;
  final int columns;
  final List<double> x, z, alpha;

  double get maxLift => z.last;
}

/// Paints a turning leaf: front face, back face (mirrored), per-vertex shading
/// and a soft moving shadow cast on the pages below.
///
/// [progress] 0 = leaf flat on the right of the spine, 1 = flat on the left.
/// [spine] is the top of the spine line in canvas coordinates.
class PageCurlPainter extends CustomPainter {
  PageCurlPainter({
    required this.front,
    required this.back,
    required this.progress,
    required this.spine,
    required this.pageSize,
    this.shadowRects = const [],
    this.edgeColor = const Color(0xFFDCCFB0),
  }) : super(repaint: progress);

  final ui.Image front;
  final ui.Image back;
  final ValueListenable<double> progress;
  final Offset spine;
  final Size pageSize;
  final List<Rect> shadowRects;
  final Color edgeColor;

  static const _lx = -0.35, _ly = 0.94; // light from upper left
  static const _flat = 0.94;

  static double _shade(double a, bool isBack) {
    final s = math.sin(a), c = math.cos(a);
    // front normal (-s, c); back normal (s, -c)
    final d = isBack ? (s * _lx + (-c) * _ly) : (-s * _lx + c * _ly);
    final v = d.clamp(0.0, 1.0) / _flat;
    return 0.5 + 0.5 * math.min(1.0, v);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.value.clamp(0.0, 1.0);
    final w = pageSize.width, h = pageSize.height;
    final g = PageCurlGeometry.compute(pageWidth: w, progress: p);
    final n = g.columns;
    final cam = w * 5.0;
    final cy = spine.dy + h / 2;

    final pos = Float32List((n + 1) * 4);
    final sc = List<double>.filled(n + 1, 1);
    for (var j = 0; j <= n; j++) {
      final s = cam / (cam - g.z[j]);
      sc[j] = s;
      final px = spine.dx + g.x[j] * s;
      pos[j * 4] = px;
      pos[j * 4 + 1] = cy - h / 2 * s;
      pos[j * 4 + 2] = px;
      pos[j * 4 + 3] = cy + h / 2 * s;
    }

    // ---- cast shadow on the static pages -------------------------------
    final lift = (g.maxLift / (w * 0.55)).clamp(0.0, 1.0);
    if (lift > 0.01 && shadowRects.isNotEmpty) {
      final path = Path();
      for (var j = 0; j <= n; j++) {
        final sx = spine.dx + (g.x[j] + g.z[j] * 0.42) * sc[j];
        final sy = cy - h / 2 * sc[j] + g.z[j] * 0.10;
        j == 0 ? path.moveTo(sx, sy) : path.lineTo(sx, sy);
      }
      for (var j = n; j >= 0; j--) {
        final sx = spine.dx + (g.x[j] + g.z[j] * 0.42) * sc[j];
        path.lineTo(sx, cy + h / 2 * sc[j] + g.z[j] * 0.14);
      }
      path.close();
      final sp = Paint()
        ..color = Colors.black.withValues(alpha: 0.38 * lift)
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, 5 + g.maxLift * 0.07);
      for (final r in shadowRects) {
        canvas.save();
        canvas.clipRect(r);
        canvas.drawPath(path, sp);
        canvas.restore();
      }
    }

    // ---- leaf faces ------------------------------------------------------
    final frontCols = <int>[], backCols = <int>[];
    for (var j = 0; j < n; j++) {
      final mid = (g.alpha[j] + g.alpha[j + 1]) / 2;
      (mid < math.pi / 2 ? frontCols : backCols).add(j);
    }
    _drawFace(canvas, g, pos, frontCols, front, false);
    _drawFace(canvas, g, pos, backCols, back, true);

    // Thin paper edge on the free side.
    final edge = Paint()
      ..color = edgeColor.withValues(alpha: 0.9)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(pos[n * 4], pos[n * 4 + 1]),
        Offset(pos[n * 4 + 2], pos[n * 4 + 3]), edge);
  }

  void _drawFace(Canvas canvas, PageCurlGeometry g, Float32List pos,
      List<int> cols, ui.Image img, bool isBack) {
    if (cols.isEmpty) return;
    final n = g.columns;
    final iw = img.width.toDouble(), ih = img.height.toDouble();
    final tex = Float32List((n + 1) * 4);
    final col = Int32List((n + 1) * 2);
    for (var j = 0; j <= n; j++) {
      final u = j / n;
      final tx = (isBack ? 1 - u : u) * iw;
      tex[j * 4] = tx;
      tex[j * 4 + 1] = 0;
      tex[j * 4 + 2] = tx;
      tex[j * 4 + 3] = ih;
      var s = _shade(g.alpha[j], isBack);
      if (isBack) s *= 1 - 0.06 * math.sin(g.alpha[j]);
      final c = (s.clamp(0.0, 1.0) * 255).round();
      final argb = 0xFF000000 | (c << 16) | (c << 8) | c;
      col[j * 2] = argb;
      col[j * 2 + 1] = argb;
    }
    final idx = Uint16List(cols.length * 6);
    var k = 0;
    for (final j in cols) {
      final a = j * 2, b = j * 2 + 1, c = j * 2 + 2, d = j * 2 + 3;
      idx[k++] = a;
      idx[k++] = b;
      idx[k++] = c;
      idx[k++] = b;
      idx[k++] = d;
      idx[k++] = c;
    }
    final verts = ui.Vertices.raw(ui.VertexMode.triangles, pos,
        textureCoordinates: tex, colors: col, indices: idx);
    final shader = ui.ImageShader(
        img, TileMode.clamp, TileMode.clamp, Matrix4.identity().storage,
        filterQuality: FilterQuality.medium);
    canvas.drawVertices(verts, BlendMode.modulate, Paint()..shader = shader);
    shader.dispose();
    verts.dispose();
  }

  @override
  bool shouldRepaint(PageCurlPainter old) =>
      old.front != front ||
      old.back != back ||
      old.spine != spine ||
      old.pageSize != pageSize ||
      old.progress != progress;
}

/// Reusable page-turn view: paints the leaf for the given [progress].
/// Drive [progress] with an AnimationController or a drag; only the painter
/// repaints per frame, no widget rebuilds.
class PageCurl extends StatelessWidget {
  const PageCurl({
    super.key,
    required this.front,
    required this.back,
    required this.progress,
    required this.spine,
    required this.pageSize,
    this.shadowRects = const [],
  });

  final ui.Image front;
  final ui.Image back;
  final ValueListenable<double> progress;
  final Offset spine;
  final Size pageSize;
  final List<Rect> shadowRects;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: PageCurlPainter(
          front: front,
          back: back,
          progress: progress,
          spine: spine,
          pageSize: pageSize,
          shadowRects: shadowRects,
        ),
      ),
    );
  }
}
