import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/passport_store.dart';
import '../theme/tokens.dart';
import 'table/table_painters.dart';
import 'ui/night_backdrop.dart';

/// Optional dev override: --dart-define=TABLE_THEME=0|1|2
const int _themeOverride = int.fromEnvironment('TABLE_THEME', defaultValue: -1);

/// The table surface behind every screen. Reads the selected theme
/// (walnut desk / night flight / cutting mat) from the store and cross-fades
/// between themes. [theme] forces a theme (used for live previews).
class MatBackground extends StatelessWidget {
  final Widget? child;
  final bool leafShadows;
  final int? theme;
  const MatBackground({super.key, this.child, this.leafShadows = true, this.theme});

  static int _selected(BuildContext context) {
    if (_themeOverride >= 0) return _themeOverride.clamp(0, 2);
    try {
      return context.select<PassportStore, int>((s) => s.profile.tableTheme);
    } catch (_) {
      return TableThemes.defaultTheme;
    }
  }

  static Widget _fade(Widget child, int current) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 700),
      switchInCurve: Curves.easeInOut,
      layoutBuilder: (cur, prev) =>
          Stack(fit: StackFit.expand, children: [...prev, ?cur]),
      transitionBuilder: (c, a) => c.key == ValueKey(current)
          ? FadeTransition(opacity: a, child: c)
          : c,
      child: KeyedSubtree(key: ValueKey(current), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = (theme ?? _selected(context)).clamp(0, 2);
    return Stack(
      fit: StackFit.expand,
      children: [
        _fade(TableBackdrop(theme: t), t),
        ?child,
        if (leafShadows)
          IgnorePointer(child: _fade(TableLights(theme: t), t)),
      ],
    );
  }
}

Widget _oversize(Widget child) => FractionallySizedBox(
    widthFactor: 1.3, heightFactor: 1.2, child: child);

Widget _paintLayer(CustomPainter p) => RepaintBoundary(
    child: CustomPaint(painter: p, isComplex: true, size: Size.infinite));

/// Static-plus-slowly-moving surface layer under the content.
class TableBackdrop extends StatelessWidget {
  final int theme;
  final bool animate;
  const TableBackdrop({super.key, required this.theme, this.animate = true});

  @override
  Widget build(BuildContext context) {
    switch (theme) {
      case TableThemes.night:
        // Redesign (Round 7): navy glow + blueprint grid + sparse stars.
        return NightBackdrop(animate: animate);
      case TableThemes.mat:
        return _paintLayer(const _MatPainter());
      default:
        return _paintLayer(const WalnutPainter());
    }
  }
}

/// Light and shadow laid over the content (blind light, cloud shadows,
/// leaf shadows).
class TableLights extends StatelessWidget {
  final int theme;
  final bool animate;
  const TableLights({super.key, required this.theme, this.animate = true});

  @override
  Widget build(BuildContext context) {
    switch (theme) {
      case TableThemes.night:
        return const SizedBox.shrink(); // clean night: no cloud shadows over content
      case TableThemes.mat:
        return const LeafShadowOverlay();
      default:
        return Stack(fit: StackFit.expand, children: [
          _Drift(
            animate: animate,
            seconds: 26,
            builder: (c, t, ch) => Transform.translate(
                offset: Offset((t - 0.5) * 44, (t - 0.5) * -34), child: ch),
            child: _oversize(_paintLayer(const BlindLightPainter())),
          ),
          _Drift(
            animate: animate,
            seconds: 19,
            builder: (c, t, ch) => DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.lerp(
                      const Alignment(0.55, 0.15), const Alignment(0.1, 0.55), t)!,
                  radius: 0.85,
                  colors: [
                    const Color(0xFFFFD9A0).withValues(alpha: 0.13),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ]);
    }
  }
}

/// Owns a slow looping controller and feeds t in 0..1 (eased) to a builder.
class _Drift extends StatefulWidget {
  final bool animate;
  final int seconds;
  final Widget Function(BuildContext, double, Widget?) builder;
  final Widget? child;
  const _Drift(
      {required this.animate,
      required this.seconds,
      required this.builder,
      this.child});

  @override
  State<_Drift> createState() => _DriftState();
}

class _DriftState extends State<_Drift> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: Duration(seconds: widget.seconds), value: 0.5);

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (c, child) => widget.builder(
          c, Curves.easeInOut.transform(_c.value), child),
    );
  }
}

/// Soft dark leaf shadows, like sunlight through foliage. Place on top of
/// content with IgnorePointer.
class LeafShadowOverlay extends StatelessWidget {
  final double opacity;
  const LeafShadowOverlay({super.key, this.opacity = 1});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _LeafPainter(opacity),
        isComplex: true,
        size: Size.infinite,
      ),
    );
  }
}


class _MatPainter extends CustomPainter {
  const _MatPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final sc = size.shortestSide < 220 ? 0.4 : 1.0;
    final cellSz = 26 * sc;
    final rulerSz = 20 * sc;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.2, -0.3),
          radius: 1.2,
          colors: [AppColors.mat, Color(0xFF2E8A5D), AppColors.matDeep],
          stops: [0, 0.55, 1],
        ).createShader(rect),
    );

    // Grain
    final rnd = math.Random(7);
    final grain = Paint();
    final n = (size.width * size.height / 38).round();
    for (var i = 0; i < n; i++) {
      grain.color = (i.isEven ? Colors.white : Colors.black)
          .withValues(alpha: 0.025 + rnd.nextDouble() * 0.03);
      canvas.drawRect(
          Rect.fromLTWH(rnd.nextDouble() * size.width,
              rnd.nextDouble() * size.height, 1.2, 1.2),
          grain);
    }

    // Grid
    final minor = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 0.8;
    final major = Paint()
      ..color = Colors.white.withValues(alpha: 0.34)
      ..strokeWidth = 1.2;
    var i = 0;
    for (var x = rulerSz; x < size.width; x += cellSz, i++) {
      canvas.drawLine(Offset(x, rulerSz), Offset(x, size.height),
          i % 5 == 0 ? major : minor);
    }
    i = 0;
    for (var y = rulerSz; y < size.height; y += cellSz, i++) {
      canvas.drawLine(Offset(rulerSz, y), Offset(size.width, y),
          i % 5 == 0 ? major : minor);
    }

    // Rulers
    final band = Paint()..color = AppColors.matDeep.withValues(alpha: 0.55);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, rulerSz), band);
    canvas.drawRect(Rect.fromLTWH(0, 0, rulerSz, size.height), band);
    final tick = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 1;
    final style = TextStyle(
      color: Colors.white.withValues(alpha: 0.8),
      fontSize: 8 * sc,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    i = 0;
    for (var x = rulerSz; x < size.width; x += cellSz, i++) {
      final long = i % 5 == 0;
      canvas.drawLine(Offset(x, rulerSz), Offset(x, rulerSz - (long ? 9 : 5)), tick);
      if (long) _text(canvas, '${i * 2}', Offset(x + 2, 2), style);
    }
    i = 0;
    for (var y = rulerSz; y < size.height; y += cellSz, i++) {
      final long = i % 5 == 0;
      canvas.drawLine(Offset(rulerSz, y), Offset(rulerSz - (long ? 9 : 5), y), tick);
      if (long && i > 0) {
        canvas.save();
        canvas.translate(2, y + 2);
        canvas.rotate(0);
        _text(canvas, '${i * 2}', Offset.zero, style);
        canvas.restore();
      }
    }
  }

  void _text(Canvas c, String s, Offset o, TextStyle st) {
    final tp = TextPainter(
        text: TextSpan(text: s, style: st), textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(c, o);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _LeafPainter extends CustomPainter {
  final double opacity;
  const _LeafPainter(this.opacity);

  void _leaf(Canvas c, Offset at, double angle, double len, Paint p) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(angle);
    final w = len * 0.34;
    final path = Path()
      ..moveTo(0, 0)
      ..cubicTo(w * 1.3, -len * 0.25, w, -len * 0.8, 0, -len)
      ..cubicTo(-w, -len * 0.8, -w * 1.3, -len * 0.25, 0, 0)
      ..close();
    c.drawPath(path, p);
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rnd = math.Random(23);
    final s = math.min(size.width, size.height);
    final p = Paint()
      ..color = const Color(0xFF0B2A1C).withValues(alpha: 0.30 * opacity)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.022);
    final stem = Paint()
      ..color = const Color(0xFF0B2A1C).withValues(alpha: 0.26 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.012
      ..strokeCap = StrokeCap.round
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.018);

    // Branches enter from the top-right and bottom-left corners.
    final origins = <(Offset, double)>[
      (Offset(size.width * 1.05, -size.height * 0.02), 2.3),
      (Offset(size.width * 0.72, -size.height * 0.05), 2.7),
      (Offset(-size.width * 0.05, size.height * 1.02), -0.8),
      (Offset(size.width * 0.25, size.height * 1.06), -0.3),
    ];
    for (final (o, dir) in origins) {
      var pos = o;
      var a = dir;
      final steps = 7;
      final stepLen = s * 0.17;
      for (var i = 0; i < steps; i++) {
        final np = pos + Offset(math.cos(a), math.sin(a)) * stepLen;
        canvas.drawLine(pos, np, stem);
        final leafLen = s * (0.14 + rnd.nextDouble() * 0.08);
        for (final side in [-1, 1]) {
          if (rnd.nextDouble() < 0.78) {
            // leaf geometry points along -y, so rotate by heading + 90deg
            _leaf(canvas, np,
                a + math.pi / 2 + side * (0.7 + rnd.nextDouble() * 0.7),
                leafLen, p);
          }
        }
        pos = np;
        a += (rnd.nextDouble() - 0.5) * 0.35;
      }
      _leaf(canvas, pos, a + math.pi / 2, s * 0.18, p);
    }
  }

  @override
  bool shouldRepaint(covariant _LeafPainter old) => old.opacity != opacity;
}
