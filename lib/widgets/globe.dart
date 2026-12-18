import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'world_map.dart';

// ---------------------------------------------------------------------------
// Style
// ---------------------------------------------------------------------------

/// Palette + options for the dotted night globe: halftone land dots on a navy
/// ocean, visited countries in coral dots, a brass ring around it.
class GlobeStyle {
  final Color oceanLit;
  final Color oceanDeep;
  final Color land;
  final Color visited;
  final Color selected;
  final Color atmosphere;
  final bool showRing;
  final bool showShadow;

  /// Soft blue halo around the limb (clipped by the widget bounds).
  final bool showGlow;

  const GlobeStyle({
    this.oceanLit = const Color(0xFF17246E),
    this.oceanDeep = const Color(0xFF0A1040),
    this.land = const Color(0xFFF3EBD8),
    this.visited = AppColors.coral,
    this.selected = AppColors.gold,
    this.atmosphere = const Color(0xFF8FB4FF),
    this.showRing = true,
    this.showShadow = false,
    this.showGlow = true,
  });

  /// Compact variant: no brass ring (tight spaces).
  const GlobeStyle.compact() : this(showRing: false, showShadow: false);
}

// ---------------------------------------------------------------------------
// Geometry (built once from world.json)
// ---------------------------------------------------------------------------

class _Ring {
  final Float32List xyz; // densified unit vectors
  final int n;
  final double cx, cy, cz, cap; // bounding cap
  final int dir; // +1: interior on the left seen from outside
  final double minLon, maxLon, minLat, maxLat;
  final List<Offset> lonLat;
  _Ring(this.xyz, this.n, this.cx, this.cy, this.cz, this.cap, this.dir,
      this.minLon, this.maxLon, this.minLat, this.maxLat, this.lonLat);
}

class _GCountry {
  final String code;
  final String name;
  final double lonDeg, latDeg;
  final List<_Ring> rings;
  final bool green;
  _GCountry(this.code, this.name, this.lonDeg, this.latDeg, this.rings)
      : green = (code.codeUnitAt(0) + code.codeUnitAt(code.length - 1)) % 3 == 0;
}

class _Geometry {
  final List<_GCountry> countries;
  final Map<String, _GCountry> byCode;
  final int maxRing;

  /// Land dots (unit vectors) on a ~2.2 degree lattice + owning country index.
  final Float32List dots;
  final Int16List dotCountry;

  /// Countries too small to own a dot (drawn as solid marks when inked).
  final List<_GCountry> dotless;
  _Geometry(this.countries, this.byCode, this.maxRing, this.dots,
      this.dotCountry, this.dotless);

  static _Geometry? cached;
  static Future<_Geometry>? _future;

  static Future<_Geometry> load() => _future ??= _build();

  static (Float32List, Int16List) _landDots(List<_GCountry> list) {
    const deg = math.pi / 180;
    const step = 2.2;
    final xyz = <double>[];
    final owner = <int>[];
    var row = 0;
    for (var lat = -86.0; lat <= 86.0; lat += step, row++) {
      final cl = math.cos(lat * deg);
      final n = math.max(1, (360 * cl / step).round());
      for (var i = 0; i < n; i++) {
        final lon = -180 + (i + (row.isOdd ? 0.5 : 0.0)) * 360 / n;
        final pt = Offset(lon, lat);
        var best = -1;
        var bestArea = double.infinity;
        for (var ci = 0; ci < list.length; ci++) {
          for (final ring in list[ci].rings) {
            if (lon < ring.minLon ||
                lon > ring.maxLon ||
                lat < ring.minLat ||
                lat > ring.maxLat) {
              continue;
            }
            final area = (ring.maxLon - ring.minLon) * (ring.maxLat - ring.minLat);
            if (area < bestArea && WorldData.contains(ring.lonLat, pt)) {
              best = ci;
              bestArea = area;
            }
          }
        }
        if (best < 0) continue;
        final la = lat * deg, lo = lon * deg;
        xyz
          ..add(math.cos(la) * math.cos(lo))
          ..add(math.cos(la) * math.sin(lo))
          ..add(math.sin(la));
        owner.add(best);
      }
    }
    return (Float32List.fromList(xyz), Int16List.fromList(owner));
  }

  static Future<_Geometry> _build() async {
    final world = await WorldData.load();
    const deg = math.pi / 180;
    const maxStep = 3.0 * deg;
    var maxRing = 0;
    final list = <_GCountry>[];
    for (final c in world.countries) {
      final rings = <_Ring>[];
      for (final r in c.rings) {
        if (r.length < 3) continue;
        final m = r.length;
        final ox = Float64List(m), oy = Float64List(m), oz = Float64List(m);
        var minLon = 999.0, maxLon = -999.0, minLat = 999.0, maxLat = -999.0;
        var sx = 0.0, sy = 0.0, sz = 0.0;
        for (var i = 0; i < m; i++) {
          final lon = r[i].dx, lat = r[i].dy;
          minLon = math.min(minLon, lon);
          maxLon = math.max(maxLon, lon);
          minLat = math.min(minLat, lat);
          maxLat = math.max(maxLat, lat);
          final la = lat * deg, lo = lon * deg;
          ox[i] = math.cos(la) * math.cos(lo);
          oy[i] = math.cos(la) * math.sin(lo);
          oz[i] = math.sin(la);
          sx += ox[i];
          sy += oy[i];
          sz += oz[i];
        }
        final len = math.sqrt(sx * sx + sy * sy + sz * sz);
        double cx, cy, cz, cap;
        if (len < 1e-6) {
          cx = 0;
          cy = 0;
          cz = 1;
          cap = math.pi;
        } else {
          cx = sx / len;
          cy = sy / len;
          cz = sz / len;
          var minDot = 1.0;
          for (var i = 0; i < m; i++) {
            minDot = math.min(minDot, ox[i] * cx + oy[i] * cy + oz[i] * cz);
          }
          cap = math.acos(minDot.clamp(-1.0, 1.0)) + 0.02;
        }
        // Densify along great circles so edges bow correctly.
        final out = <double>[];
        for (var i = 0; i < m; i++) {
          final j = (i + 1) % m;
          final ax = ox[i], ay = oy[i], az = oz[i];
          final bx = ox[j], by = oy[j], bz = oz[j];
          out..add(ax)..add(ay)..add(az);
          final ang = math.acos((ax * bx + ay * by + az * bz).clamp(-1.0, 1.0));
          final steps = (ang / maxStep).ceil();
          for (var s = 1; s < steps; s++) {
            final t = s / steps;
            var x = ax + (bx - ax) * t,
                y = ay + (by - ay) * t,
                z = az + (bz - az) * t;
            final l = math.sqrt(x * x + y * y + z * z);
            if (l < 1e-9) continue;
            out..add(x / l)..add(y / l)..add(z / l);
          }
        }
        final n = out.length ~/ 3;
        var area = 0.0;
        for (var i = 0; i < n; i++) {
          final j = (i + 1) % n;
          final px = out[i * 3], py = out[i * 3 + 1], pz = out[i * 3 + 2];
          final qx = out[j * 3], qy = out[j * 3 + 1], qz = out[j * 3 + 2];
          final crx = py * qz - pz * qy;
          final cry = pz * qx - px * qz;
          final crz = px * qy - py * qx;
          area += crx * cx + cry * cy + crz * cz;
        }
        maxRing = math.max(maxRing, n);
        rings.add(_Ring(Float32List.fromList(out), n, cx, cy, cz, cap,
            area >= 0 ? 1 : -1, minLon, maxLon, minLat, maxLat, r));
      }
      if (rings.isEmpty) continue;
      list.add(_GCountry(c.code, c.name, c.centroid.dx, c.centroid.dy, rings));
    }

    final dd = _landDots(list);
    final used = <int>{...dd.$2};
    final dotless = [
      for (var i = 0; i < list.length; i++)
        if (!used.contains(i)) list[i]
    ];
    final g = _Geometry(list, {for (final c in list) c.code: c}, maxRing,
        dd.$1, dd.$2, dotless);
    cached = g;
    return g;
  }
}

// ---------------------------------------------------------------------------
// Controller
// ---------------------------------------------------------------------------

/// Drives a [Globe] from outside: animated rotation and auto-rotate toggle.
class GlobeController {
  GlobeController({this._autoRotate = true});

  _GlobeState? _state;
  String? _pendingCode;
  double? _pendingZoom;
  (double, double)? _pendingLatLon;
  bool _autoRotate;

  bool get autoRotate => _autoRotate;
  set autoRotate(bool v) {
    _autoRotate = v;
    _state?._wake();
  }

  /// Loads the outlines (idempotent) so [hasShape] is reliable.
  static Future<void> preload() => _Geometry.load();

  /// Whether an outline exists for [code] (microstates have none).
  static bool hasShape(String code) =>
      _Geometry.cached?.byCode.containsKey(code.toUpperCase()) ?? false;

  /// Smoothly turns the globe so [code] faces the viewer.
  void rotateTo(String code, {double? zoom}) {
    final s = _state;
    if (s == null) {
      _pendingCode = code;
      _pendingZoom = zoom;
      return;
    }
    s._rotateToCode(code, zoom: zoom);
  }

  /// Smoothly turns the globe so the given coordinates (degrees) face the viewer.
  void rotateToLatLon(double lat, double lon, {double? zoom}) {
    final s = _state;
    if (s == null) {
      _pendingLatLon = (lat, lon);
      _pendingZoom = zoom;
      return;
    }
    s._rotateToLatLon(lat, lon, zoom: zoom);
  }
}

// ---------------------------------------------------------------------------
// Widget
// ---------------------------------------------------------------------------

class Globe extends StatefulWidget {
  final Set<String> visited;
  final String? selected;
  final String? focusCode;
  final void Function(String code)? onTap;
  final GlobeStyle style;
  final GlobeController? controller;
  final bool autoRotate;

  /// Optional home location (latitude, longitude in degrees). Drawn as a
  /// pulsing house pin, only while on the near side of the globe.
  final (double, double)? homePoint;
  final String? homeLabel;

  /// When false the globe ignores touches and never animates (used for
  /// share cards). Pair with [autoRotate] false and [initialLatLon].
  final bool interactive;

  /// Optional starting view (latitude, longitude in degrees).
  final (double, double)? initialLatLon;

  const Globe({
    super.key,
    required this.visited,
    this.selected,
    this.focusCode,
    this.onTap,
    this.style = const GlobeStyle(),
    this.controller,
    this.autoRotate = true,
    this.homePoint,
    this.homeLabel,
    this.interactive = true,
    this.initialLatLon,
  });

  @override
  State<Globe> createState() => _GlobeState();
}

class _GlobeState extends State<Globe> with SingleTickerProviderStateMixin {
  late final _Model _model = _Model();
  late final Ticker _ticker = createTicker(_onTick);
  final Stopwatch _clock = Stopwatch()..start();

  _Geometry? _geo;
  double _lastT = 0;
  double _lastInteract = -10;
  bool _touching = false;
  double _vLon = 0, _vLat = 0; // rad/s inertia
  double _baseZoom = 1;

  // animated rotateTo
  double _aT0 = 0;
  double _aDur = 0.9;
  double _aLon0 = 0, _aLat0 = 0, _aZoom0 = 1;
  double _aLon1 = 0, _aLat1 = 0, _aZoom1 = 1;
  bool _animating = false;

  double get _now => _clock.elapsedMicroseconds / 1e6;

  GlobeController? get _ctl => widget.controller;
  bool get _auto => _ctl?.autoRotate ?? widget.autoRotate;

  @override
  void initState() {
    super.initState();
    _model.lon = -20 * math.pi / 180;
    _model.lat = 22 * math.pi / 180;
    final il = widget.initialLatLon;
    if (il != null) {
      _model.lat = (il.$1 * math.pi / 180).clamp(-1.05, 1.05);
      _model.lon = il.$2 * math.pi / 180;
    }
    _model.style = widget.style;
    _model.visited = widget.visited;
    _model.setHome(widget.homePoint, widget.homeLabel);
    _attach();
    _geo = _Geometry.cached;
    _model.geo = _geo;
    _model.selected = _lookup(widget.selected);
    if (_geo != null) {
      _applyInitialFocus();
    } else {
      _Geometry.load().then((g) {
        if (!mounted) return;
        _geo = g;
        _model.geo = g;
        _model.selected = _lookup(widget.selected);
        _applyInitialFocus();
        _model.dirty();
        _wake();
      });
    }
    _wake();
  }

  void _attach() {
    final c = _ctl;
    if (c == null) return;
    c._state = this;
    final ll = c._pendingLatLon;
    if (ll != null) {
      final z = c._pendingZoom;
      c._pendingLatLon = null;
      c._pendingZoom = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _rotateToLatLon(ll.$1, ll.$2, zoom: z);
      });
    }
    final p = c._pendingCode;
    if (p != null) {
      final z = c._pendingZoom;
      c._pendingCode = null;
      c._pendingZoom = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _rotateToCode(p, zoom: z, animate: _geo == null ? false : true);
      });
    }
  }

  _GCountry? _lookup(String? code) =>
      code == null ? null : _geo?.byCode[code.toUpperCase()];

  void _applyInitialFocus() {
    final f = _lookup(widget.focusCode);
    if (f != null) {
      _model.lon = f.lonDeg * math.pi / 180;
      _model.lat = (f.latDeg * math.pi / 180).clamp(-1.05, 1.05);
      _model.dirty();
    }
  }

  @override
  void didUpdateWidget(Globe old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      if (old.controller?._state == this) old.controller!._state = null;
      _attach();
    }
    _model.style = widget.style;
    _model.visited = widget.visited;
    _model.setHome(widget.homePoint, widget.homeLabel);
    _model.selected = _lookup(widget.selected);
    _model.dirty();
    if (widget.focusCode != old.focusCode && widget.focusCode != null) {
      _rotateToCode(widget.focusCode!);
    }
    _wake();
  }

  @override
  void dispose() {
    if (_ctl?._state == this) _ctl!._state = null;
    _ticker.dispose();
    _model.dispose();
    super.dispose();
  }

  // -- animation ------------------------------------------------------------

  void _wake() {
    if (!_ticker.isActive && mounted) {
      _lastT = _now;
      _ticker.start();
    }
  }

  void _rotateToCode(String code, {double? zoom, bool animate = true}) {
    final c = _lookup(code);
    if (c == null) return;
    _rotateToRad(c.lonDeg * math.pi / 180, c.latDeg * math.pi / 180,
        zoom: zoom, animate: animate);
  }

  void _rotateToLatLon(double lat, double lon,
      {double? zoom, bool animate = true}) {
    _rotateToRad(lon * math.pi / 180, lat * math.pi / 180,
        zoom: zoom, animate: animate);
  }

  void _rotateToRad(double lon1, double latRad,
      {double? zoom, bool animate = true}) {
    final lat1 = latRad.clamp(-1.05, 1.05);
    if (!animate) {
      _model.lon = lon1;
      _model.lat = lat1;
      if (zoom != null) _model.zoom = zoom;
      _model.dirty();
      return;
    }
    _vLon = _vLat = 0;
    _aLon0 = _model.lon;
    _aLat0 = _model.lat;
    _aZoom0 = _model.zoom;
    var d = (lon1 - _aLon0) % (2 * math.pi);
    if (d > math.pi) d -= 2 * math.pi;
    if (d < -math.pi) d += 2 * math.pi;
    _aLon1 = _aLon0 + d;
    _aLat1 = lat1;
    _aZoom1 = zoom ?? _model.zoom;
    final dist = math.sqrt(d * d + (lat1 - _aLat0) * (lat1 - _aLat0));
    _aDur = (0.55 + dist * 0.35).clamp(0.55, 1.3);
    _aT0 = _now;
    _animating = true;
    _lastInteract = _now;
    _wake();
  }

  void _onTick(Duration _) {
    final t = _now;
    final dt = (t - _lastT).clamp(0.0, 0.05);
    _lastT = t;
    var active = false;

    if (_animating) {
      final p = ((t - _aT0) / _aDur).clamp(0.0, 1.0);
      final e = Curves.easeInOutCubic.transform(p);
      _model.lon = _aLon0 + (_aLon1 - _aLon0) * e;
      _model.lat = _aLat0 + (_aLat1 - _aLat0) * e;
      _model.zoom = _aZoom0 + (_aZoom1 - _aZoom0) * e;
      if (p >= 1) _animating = false;
      _model.dirty();
      active = true;
    } else if (!_touching) {
      if (_vLon.abs() > 0.01 || _vLat.abs() > 0.01) {
        _model.lon += _vLon * dt;
        _model.lat = (_model.lat + _vLat * dt).clamp(-1.35, 1.35);
        final k = math.exp(-dt * 3.0);
        _vLon *= k;
        _vLat *= k;
        _model.dirty();
        active = true;
        _lastInteract = t;
      } else if (_auto &&
          _model.selected == null &&
          t - _lastInteract > 2.0) {
        _model.lon += dt * 0.11;
        _model.dirty();
        active = true;
      } else if (_auto) {
        active = true; // keep waiting for the idle delay
      }
    } else {
      active = true;
    }

    if (_model.selected != null) {
      _model.pulse = 0.5 + 0.5 * math.sin(t * 3.4);
      active = true;
    }
    if (_model.homeOnNearSide) {
      _model.homePhase = (t * 0.7) % 1.0;
      active = true; // keep the home ring pulsing while visible
    }
    if (_model.lon > math.pi) _model.lon -= 2 * math.pi;
    if (_model.lon < -math.pi) _model.lon += 2 * math.pi;
    _model.repaint();
    if (!active) _ticker.stop();
  }

  // -- gestures -------------------------------------------------------------

  void _onScaleStart(ScaleStartDetails d) {
    _touching = true;
    _animating = false;
    _vLon = _vLat = 0;
    _baseZoom = _model.zoom;
    _wake();
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    final r = _model.radius;
    if (r <= 0) return;
    final cosLat = math.max(0.35, math.cos(_model.lat));
    _model.lon -= d.focalPointDelta.dx / (r * cosLat);
    _model.lat = (_model.lat + d.focalPointDelta.dy / r).clamp(-1.35, 1.35);
    if (d.pointerCount > 1) {
      _model.zoom = (_baseZoom * d.scale).clamp(1.0, 2.8);
    }
    _model.dirty();
    _model.repaint();
  }

  void _onScaleEnd(ScaleEndDetails d) {
    _touching = false;
    _lastInteract = _now;
    final r = _model.radius;
    if (r > 0 && d.pointerCount == 0) {
      final cosLat = math.max(0.35, math.cos(_model.lat));
      _vLon = (-d.velocity.pixelsPerSecond.dx / (r * cosLat)).clamp(-3.5, 3.5);
      _vLat = (d.velocity.pixelsPerSecond.dy / r).clamp(-3.5, 3.5);
    }
    _wake();
  }

  void _onTapUp(TapUpDetails d) {
    final code = _model.hitTest(d.localPosition);
    _lastInteract = _now;
    if (code != null) widget.onTap?.call(code);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.tr('globe.semantics'),
      child: LayoutBuilder(builder: (context, c) {
        final w = c.hasBoundedWidth ? c.maxWidth : 320.0;
        final h = c.hasBoundedHeight ? c.maxHeight : w;
        _model.size = Size(w, h);
        if (!widget.interactive) {
          return RepaintBoundary(
            child: CustomPaint(
              size: Size(w, h),
              painter: _GlobePainter(_model),
              isComplex: true,
            ),
          );
        }
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: _onScaleStart,
          onScaleUpdate: _onScaleUpdate,
          onScaleEnd: _onScaleEnd,
          onTapUp: _onTapUp,
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size(w, h),
              painter: _GlobePainter(_model),
              isComplex: true,
            ),
          ),
        );
      }),
    );
  }
}

// ---------------------------------------------------------------------------
// Model: view state + cached projection
// ---------------------------------------------------------------------------

const _kSizeScale = [0.5, 0.78, 1.0]; // dot size by foreshortening bucket

class _Model extends ChangeNotifier {
  double lon = 0, lat = 0, zoom = 1, pulse = 0;
  Size size = Size.zero;
  GlobeStyle style = const GlobeStyle();
  _GCountry? selected;
  _Geometry? _geo;

  Set<String> _visited = const {};
  Uint8List _mask = Uint8List(0); // per dot: 1 visited
  Uint8List _countryVisited = Uint8List(0); // per country index
  bool _maskDirty = true;

  Set<String> get visited => _visited;
  set visited(Set<String> v) {
    if (_visited.length == v.length && _visited.containsAll(v)) return;
    _visited = v;
    _maskDirty = true;
    _version++;
  }

  _Geometry? get geo => _geo;
  set geo(_Geometry? g) {
    _geo = g;
    _maskDirty = true;
  }

  // Home marker
  double? homeLatR, homeLonR;
  double homePhase = 0;
  void setHome((double, double)? p, String? label) {
    homeLatR = p == null ? null : p.$1 * math.pi / 180;
    homeLonR = p == null ? null : p.$2 * math.pi / 180;
  }

  /// Dot product of the home point with the view direction (>0 = near side).
  double get homeFacing {
    final la = homeLatR, lo = homeLonR;
    if (la == null || lo == null) return -1;
    return math.sin(lat) * math.sin(la) +
        math.cos(lat) * math.cos(la) * math.cos(lon - lo);
  }

  bool get homeOnNearSide => homeFacing > 0;

  int _version = 1;
  void dirty() => _version++;
  void repaint() => notifyListeners();

  double get radius {
    final base = math.min(size.width, size.height) / 2 / (style.showRing ? 1.16 : 1.1);
    return base * zoom;
  }

  Offset get center => Offset(size.width / 2, size.height / 2);

  // Projection cache
  int _pVersion = 0;
  double _pLon = 1e9, _pLat = 1e9, _pR = -1;
  Size _pSize = Size.zero;

  final Path sel = Path();
  final Path tiny = Path(); // visited/selected countries too small for dots

  // basis
  double fx = 0, fy = 0, fz = 1, rx = 0, ry = 1, ux = 0, uy = 0, uz = 1;

  Float64List _vx = Float64List(0), _vy = Float64List(0), _vz = Float64List(0);

  // Dot buckets: [group*3 + sizeBucket]; groups: 0 land, 1 visited, 2 selected.
  final List<Float32List> _buf = [];
  final List<int> counts = List.filled(9, 0);
  double dotDiameter = 3;

  // shader cache
  double _sR = -1;
  Size _sSize = Size.zero;
  ui.Shader? oceanShader, shadeShader, specShader, glowShader, shadowShader, brassShader;

  Float32List bucket(int i) => Float32List.sublistView(_buf[i], 0, counts[i] * 2);

  void ensure() {
    final g = geo;
    final r = radius;
    if (g == null || r <= 0) return;
    if (_pVersion == _version &&
        _pLon == lon &&
        _pLat == lat &&
        _pR == r &&
        _pSize == size) {
      return;
    }
    _pVersion = _version;
    _pLon = lon;
    _pLat = lat;
    _pR = r;
    _pSize = size;
    _project(g, r);
    _ensureShaders(r);
  }

  void _refreshMask(_Geometry g) {
    _countryVisited = Uint8List(g.countries.length);
    for (var i = 0; i < g.countries.length; i++) {
      if (_visited.contains(g.countries[i].code)) _countryVisited[i] = 1;
    }
    _mask = Uint8List(g.dotCountry.length);
    for (var i = 0; i < _mask.length; i++) {
      _mask[i] = _countryVisited[g.dotCountry[i]];
    }
    _maskDirty = false;
  }

  void _project(_Geometry g, double r) {
    if (_maskDirty || _mask.length != g.dotCountry.length) _refreshMask(g);
    final cl = math.cos(lat), sl = math.sin(lat);
    final co = math.cos(lon), so = math.sin(lon);
    fx = cl * co;
    fy = cl * so;
    fz = sl;
    rx = -so;
    ry = co;
    ux = -sl * co;
    uy = -sl * so;
    uz = cl;
    final c = center;
    final cx = c.dx, cy = c.dy;

    final n = g.dotCountry.length;
    if (_buf.isEmpty || _buf[0].length < n * 2) {
      _buf
        ..clear()
        ..addAll(List.generate(9, (_) => Float32List(n * 2)));
    }
    counts.fillRange(0, 9, 0);
    dotDiameter = r * 0.0235;
    final selIdx = selected == null ? -1 : g.countries.indexOf(selected!);
    final xyz = g.dots;
    final dc = g.dotCountry;
    for (var i = 0; i < n; i++) {
      final x = xyz[i * 3], y = xyz[i * 3 + 1], z = xyz[i * 3 + 2];
      final zz = x * fx + y * fy + z * fz;
      if (zz < 0.03) continue;
      final px = cx + r * (x * rx + y * ry);
      final py = cy - r * (x * ux + y * uy + z * uz);
      if (px < -4 || py < -4 || px > size.width + 4 || py > size.height + 4) continue;
      final sb = zz < 0.28 ? 0 : (zz < 0.6 ? 1 : 2);
      final grp = dc[i] == selIdx ? 2 : (_mask[i] == 1 ? 1 : 0);
      final b = grp * 3 + sb;
      final k = counts[b]++;
      final buf = _buf[b];
      buf[k * 2] = px;
      buf[k * 2 + 1] = py;
    }

    sel.reset();
    tiny.reset();
    if (_vx.length < g.maxRing) {
      _vx = Float64List(g.maxRing);
      _vy = Float64List(g.maxRing);
      _vz = Float64List(g.maxRing);
    }
    final s = selected;
    if (s != null) {
      for (final ring in s.rings) {
        if (_cull(ring)) _addRing(sel, ring, c, r);
      }
    }
    for (final dl in g.dotless) {
      if (!(_visited.contains(dl.code) || identical(dl, selected))) continue;
      for (final ring in dl.rings) {
        if (_cull(ring)) _addRing(tiny, ring, c, r);
      }
    }
  }

  bool _cull(_Ring ring) {
    if (ring.cap > 1.4) return true;
    return ring.cx * fx + ring.cy * fy + ring.cz * fz >= -math.sin(ring.cap);
  }

  void _addRing(Path path, _Ring ring, Offset c, double r) {
    final xyz = ring.xyz;
    final n = ring.n;
    final vx = _vx, vy = _vy, vz = _vz;
    var start = -1;
    for (var i = 0; i < n; i++) {
      final x = xyz[i * 3], y = xyz[i * 3 + 1], z = xyz[i * 3 + 2];
      vx[i] = x * rx + y * ry;
      vy[i] = x * ux + y * uy + z * uz;
      final zz = x * fx + y * fy + z * fz;
      vz[i] = zz;
      if (start < 0 && zz >= 0) start = i;
    }
    if (start < 0) return;
    final cx = c.dx, cy = c.dy;
    path.moveTo(cx + r * vx[start], cy - r * vy[start]);
    var exitAng = 0.0;
    Rect? circle;
    for (var k = 0; k < n; k++) {
      final a = (start + k) % n;
      final b = (a + 1) % n;
      final za = vz[a], zb = vz[b];
      final aVis = za >= 0, bVis = zb >= 0;
      if (aVis && bVis) {
        path.lineTo(cx + r * vx[b], cy - r * vy[b]);
      } else if (aVis) {
        final t = za / (za - zb);
        var ex = vx[a] + t * (vx[b] - vx[a]);
        var ey = vy[a] + t * (vy[b] - vy[a]);
        final l = math.sqrt(ex * ex + ey * ey);
        if (l > 1e-9) {
          ex /= l;
          ey /= l;
        }
        path.lineTo(cx + r * ex, cy - r * ey);
        exitAng = math.atan2(ey, ex);
      } else if (bVis) {
        final t = za / (za - zb);
        var ex = vx[a] + t * (vx[b] - vx[a]);
        var ey = vy[a] + t * (vy[b] - vy[a]);
        final l = math.sqrt(ex * ex + ey * ey);
        if (l > 1e-9) {
          ex /= l;
          ey /= l;
        }
        final ent = math.atan2(ey, ex);
        const tau = 2 * math.pi;
        double sweep;
        if (ring.dir > 0) {
          sweep = (ent - exitAng) % tau;
        } else {
          sweep = -((exitAng - ent) % tau);
        }
        if (ring.cap < 1.3 && sweep.abs() > 1.6 * math.pi) {
          sweep += sweep > 0 ? -tau : tau;
        }
        circle ??= Rect.fromCircle(center: c, radius: r);
        path.arcTo(circle, -exitAng, -sweep, false);
        path.lineTo(cx + r * vx[b], cy - r * vy[b]);
      }
    }
    path.close();
  }

  void _ensureShaders(double r) {
    if (_sR == r && _sSize == size && oceanShader != null) return;
    _sR = r;
    _sSize = size;
    final c = center;
    oceanShader = ui.Gradient.radial(
      Offset(c.dx - 0.3 * r, c.dy - 0.35 * r),
      r * 1.45,
      [style.oceanLit, Color.lerp(style.oceanLit, style.oceanDeep, 0.55)!, style.oceanDeep],
      const [0.0, 0.5, 1.0],
    );
    shadeShader = ui.Gradient.radial(
      Offset(c.dx - 0.3 * r, c.dy - 0.35 * r),
      r * 1.6,
      const [Color(0x00000000), Color(0x00000000), Color(0x40040A1C), Color(0xA0040A1C)],
      const [0.0, 0.55, 0.85, 1.0],
    );
    glowShader = ui.Gradient.radial(
      c,
      r * 1.28,
      [
        const Color(0x00000000),
        const Color(0x00000000),
        style.atmosphere.withValues(alpha: 0.22),
        style.atmosphere.withValues(alpha: 0.0),
      ],
      const [0.0, 0.8, 0.84, 1.0],
    );
    shadowShader = ui.Gradient.radial(
      Offset.zero,
      r * 0.95,
      const [Color(0x66000000), Color(0x00000000)],
    );
    brassShader = ui.Gradient.sweep(
      c,
      const [
        Color(0xFFD9B26A),
        Color(0xFFA9803A),
        Color(0xFFC49A52),
        Color(0xFFE7C682),
        Color(0xFFD9B26A),
      ],
      const [0.0, 0.3, 0.55, 0.8, 1.0],
      TileMode.clamp,
      0,
      math.pi * 2,
    );
  }

  /// Inverse orthographic projection + point-in-polygon.
  String? hitTest(Offset p) {
    final g = geo;
    final r = radius;
    if (g == null || r <= 0) return null;
    final c = center;
    final x = (p.dx - c.dx) / r;
    final y = -(p.dy - c.dy) / r;
    final d2 = x * x + y * y;
    if (d2 > 1) return null;
    final z = math.sqrt(1 - d2);
    final wx = x * rx + y * ux + z * fx;
    final wy = x * ry + y * uy + z * fy;
    final wz = y * uz + z * fz;
    final latD = math.asin(wz.clamp(-1.0, 1.0)) * 180 / math.pi;
    final lonD = math.atan2(wy, wx) * 180 / math.pi;
    final pt = Offset(lonD, latD);
    for (final country in g.countries) {
      for (final ring in country.rings) {
        if (lonD < ring.minLon ||
            lonD > ring.maxLon ||
            latD < ring.minLat ||
            latD > ring.maxLat) {
          continue;
        }
        if (WorldData.contains(ring.lonLat, pt)) return country.code;
      }
    }
    return null;
  }
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _GlobePainter extends CustomPainter {
  final _Model m;
  _GlobePainter(this.m) : super(repaint: m);

  final Paint _fill = Paint()..isAntiAlias = true;
  final Paint _stroke = Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round;
  final Paint _dot = Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    m.size = size;
    m.ensure();
    final g = m.geo;
    final r = m.radius;
    final c = m.center;
    final st = m.style;
    if (g == null || r <= 0 || m.oceanShader == null) {
      canvas.drawCircle(c, math.min(size.width, size.height) / 2 / 1.16,
          Paint()..color = st.oceanDeep);
      return;
    }
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    if (st.showShadow) {
      canvas.save();
      canvas.translate(c.dx, c.dy + r * 1.2);
      canvas.scale(1.0, 0.16);
      canvas.drawCircle(Offset.zero, r * 0.95, _fill..shader = m.shadowShader);
      canvas.restore();
      _fill.shader = null;
    }
    if (st.showGlow) {
      canvas.drawCircle(c, r * 1.28, _fill..shader = m.glowShader);
      _fill.shader = null;
    }

    // ocean disc
    canvas.drawCircle(c, r, _fill..shader = m.oceanShader);
    _fill.shader = null;

    // halftone land: bucket 0..2 land, 3..5 visited, 6..8 selected
    final d = m.dotDiameter;
    final pulse = m.pulse;
    for (var b = 0; b < 9; b++) {
      if (m.counts[b] == 0) continue;
      final grp = b ~/ 3;
      var w = d * _kSizeScale[b % 3];
      switch (grp) {
        case 0:
          _dot.color = st.land.withValues(alpha: 0.9);
        case 1:
          _dot.color = st.visited;
          w *= 1.1;
        default:
          _dot.color = Color.lerp(st.selected, Colors.white, pulse * 0.5)!;
          w *= 1.25 + 0.2 * pulse;
      }
      _dot.strokeWidth = w;
      canvas.drawRawPoints(ui.PointMode.points, m.bucket(b), _dot);
    }

    // tiny countries (no dots land on them): small solid marks
    if (!m.tiny.getBounds().isEmpty) {
      canvas.drawPath(m.tiny, _fill..color = st.visited);
      _stroke
        ..strokeWidth = 1.2
        ..color = st.visited;
      canvas.drawPath(m.tiny, _stroke);
    }

    // selection outline
    if (m.selected != null) {
      final p = pulse;
      _stroke
        ..strokeWidth = 4 + 4 * p
        ..color = st.selected.withValues(alpha: 0.14 + 0.1 * p);
      canvas.drawPath(m.sel, _stroke);
      _stroke
        ..strokeWidth = 1.3 + 0.8 * p
        ..color = st.selected.withValues(alpha: 0.9);
      canvas.drawPath(m.sel, _stroke);
    }

    // sphere shading over the dots
    canvas.drawCircle(c, r, _fill..shader = m.shadeShader);
    _fill.shader = null;

    _home(canvas, c, r);

    if (st.showRing) _ring(canvas, c, r);

    canvas.restore();
  }

  void _home(Canvas canvas, Offset c, double r) {
    final la = m.homeLatR, lo = m.homeLonR;
    if (la == null || lo == null) return;
    final z = m.homeFacing;
    if (z <= 0.04) return;
    final cl = math.cos(la), sl = math.sin(la);
    final px = cl * math.cos(lo), py = cl * math.sin(lo), pz = sl;
    final p = Offset(c.dx + r * (px * m.rx + py * m.ry),
        c.dy - r * (px * m.ux + py * m.uy + pz * m.uz));
    final vis = (z / 0.22).clamp(0.0, 1.0);
    final squash = 0.4 + 0.6 * z;
    final gold = AppColors.gold;

    // pulsing ground ring
    final ph = m.homePhase;
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(1.0, squash);
    _stroke
      ..strokeWidth = 1.6 * (1 - ph) + 0.5
      ..color = gold.withValues(alpha: 0.7 * (1 - ph) * vis);
    canvas.drawCircle(Offset.zero, 6 + 16 * ph, _stroke);
    // marker: dark core, gold ring
    _fill.color = AppColors.nightDeep.withValues(alpha: 0.85 * vis);
    canvas.drawCircle(Offset.zero, 5.5, _fill);
    _stroke
      ..strokeWidth = 2.4
      ..color = gold.withValues(alpha: vis);
    canvas.drawCircle(Offset.zero, 5.5, _stroke);
    _fill.color = gold.withValues(alpha: vis);
    canvas.drawCircle(Offset.zero, 1.8, _fill);
    canvas.restore();
  }

  void _ring(Canvas canvas, Offset c, double r) {
    final rr = r * 1.06;
    final w = math.max(3.0, r * 0.036);
    _stroke
      ..shader = null
      ..strokeWidth = w + 3
      ..color = const Color(0x55000000);
    canvas.drawCircle(c + const Offset(0, 1.5), rr, _stroke);
    _stroke
      ..shader = m.brassShader
      ..strokeWidth = w
      ..color = Colors.white;
    canvas.drawCircle(c, rr, _stroke);
    _stroke.shader = null;
    _stroke
      ..strokeWidth = 0.8
      ..color = const Color(0x55FFF1CC);
    canvas.drawCircle(c, rr - w / 2 + 0.4, _stroke);
  }

  @override
  bool shouldRepaint(covariant _GlobePainter old) => old.m != m;
}
