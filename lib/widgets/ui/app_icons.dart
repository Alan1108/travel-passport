import 'package:flutter/material.dart';
import 'package:path_drawing/path_drawing.dart';

import '../../theme/tokens.dart';
import '../../theme/type.dart';
import 'app_icons_data.dart';

/// The 34 monoline icons (24 grid, 2px stroke, square caps, miter joins, no fills).
/// SVG sources: assets/icons/*.svg -> tool/extract_icons.py -> app_icons_data.dart.
enum AppIconName {
  back, forward, chevronLeft, chevronRight, close, add, check, passport, stamp,
  addStamp, globe, map, pin, home, compass, trip, ticket, flag, calendar, star,
  tag, note, camera, addPhoto, edit, delete, search, share, settings, table,
  stats, rotate, lock, photos,
}

/// A monoline icon. Stroke scales with [size] (strokeWidth is in 24-grid units,
/// like the SVG). Colour defaults to the ambient [IconTheme] colour.
///
///   AppIcon(AppIconName.globe)                                 // 24px
///   AppIcon(AppIconName.close, size: 20, color: AppColors.onNight)
///   AppIcon(AppIconName.star, size: 24, color: AppColors.stampRed, strokeWidth: 2)
class AppIcon extends StatelessWidget {
  final AppIconName name;
  final double size;
  final Color? color;
  final double strokeWidth;
  const AppIcon(this.name,
      {super.key, this.size = 24, this.color, this.strokeWidth = 2});

  static final Map<AppIconName, Path> _cache = {};

  static Path pathFor(AppIconName n) => _cache.putIfAbsent(n, () {
        final p = Path();
        for (final d in kAppIconPaths[n.name]!) {
          p.addPath(parseSvgPathData(d), Offset.zero);
        }
        return p;
      });

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? AppColors.onNight;
    return Semantics(
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _IconPainter(name, c, strokeWidth)),
      ),
    );
  }
}

class _IconPainter extends CustomPainter {
  final AppIconName name;
  final Color color;
  final double stroke;
  _IconPainter(this.name, this.color, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 24;
    final path = AppIcon.pathFor(name).transform(
        (Matrix4.identity()..scaleByDouble(k, k, 1, 1)).storage);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * k
        ..strokeCap = StrokeCap.square
        ..strokeJoin = StrokeJoin.miter
        ..strokeMiterLimit = 4
        ..color = color
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_IconPainter o) =>
      o.name != name || o.color != color || o.stroke != stroke;
}

/// Debug-only gallery of every icon at 16/20/24/32/48 (not routed).
/// `Navigator.push(context, MaterialPageRoute(builder: (_) => const IconGallery()))`
class IconGallery extends StatelessWidget {
  const IconGallery({super.key});

  @override
  Widget build(BuildContext context) {
    const sizes = [16.0, 20.0, 24.0, 32.0, 48.0];
    return ColoredBox(
      color: AppColors.paperCream,
      child: SafeArea(
        child: ListView(padding: const EdgeInsets.all(12), children: [
          for (final n in AppIconName.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                SizedBox(
                    width: 92,
                    child: Text(n.name,
                        style: AppType.mono(10, color: AppColors.ink,
                            spacing: 0.5))),
                for (final s in sizes)
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: AppIcon(n, size: s, color: AppColors.ink),
                  ),
              ]),
            ),
        ]),
      ),
    );
  }
}
