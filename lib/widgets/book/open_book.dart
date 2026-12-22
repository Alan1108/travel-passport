import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../theme/tokens.dart';
import '../paper_sheet.dart' show paintDashed;
import 'page_curl.dart';
import '../../l10n/l10n.dart';

/// How a page is being shown, so content can choose to animate.
enum PageMode {
  /// Settled and visible: stamps may thunk in.
  live,

  /// Lying under a turning leaf: show the paper but hold the stamps back.
  reveal,

  /// Rendered off-screen to be snapshotted for the curl: fully inked, static.
  capture,
}

typedef BookPageBuilder = Widget Function(
  BuildContext context,
  int index,
  PageMode mode,
);

/// Remote control + state mirror for an [OpenBook].
class OpenBookController extends ChangeNotifier {
  _OpenBookState? _s;

  bool get canNext => _s?.canNext ?? false;
  bool get canPrev => _s?.canPrev ?? false;
  bool get isOpen => _s?.openDone ?? false;
  int get page => _s?.page ?? 0;

  void next() => _s?.turn(1);
  Future<void> turnNext({int ms = 700}) async => _s?.turn(1, ms: ms);
  void prev() => _s?.turn(-1);
  Future<void> goToPage(int page) async => _s?.goToPage(page);
  Future<void> open() async => _s?.openCover();
  Future<void> close() async => _s?.closeCover();

  void _changed() => notifyListeners();
}

/// A passport that behaves like a real book.
///
/// * Closed: the leather [cover] lies centred. [OpenBookController.open]
///   swings it open on its spine (3D hinge).
/// * Landscape: two-page spread, spine in the middle, dark board edge around.
/// * Portrait: single page held like a booklet, spine hinge on the left.
/// * Turning (drag or arrows) renders the leaf as a bending mesh, see
///   [PageCurl]. The book recentres as it opens.
class OpenBook extends StatefulWidget {
  const OpenBook({
    super.key,
    required this.controller,
    required this.pageCount,
    required this.pageBuilder,
    required this.cover,
    required this.boardColor,
    required this.boardDark,
    this.padding = EdgeInsets.zero,
    this.designWidth = 360,
    this.initialPage = 0,
    this.startOpen = false,
    this.debugTurn,
    this.stickers = true,
  });

  final OpenBookController controller;
  final int pageCount;
  final BookPageBuilder pageBuilder;

  /// Front of the closed book. Gets the exact board size.
  final Widget cover;
  final Color boardColor;
  final Color boardDark;
  final EdgeInsets padding;

  /// Pages are laid out at this logical width and scaled to fit.
  final double designWidth;
  final int initialPage;
  final bool startOpen;

  /// Debug: freeze a forward turn at this progress (0..1) to inspect the curl.
  final double? debugTurn;
  final bool stickers;

  @override
  State<OpenBook> createState() => _OpenBookState();
}

class _Leaf {
  _Leaf(this.front, this.back);
  final ui.Image front, back;
}

class _Geo {
  _Geo(
    this.land,
    this.w,
    this.h,
    this.pageW,
    this.pageH,
    this.spineX,
    this.top,
    this.pageTop,
  );
  final bool land;
  final double w, h; // board size (one half)
  final double pageW, pageH;
  final double spineX, top, pageTop;
  Rect get rightPage => Rect.fromLTWH(spineX, pageTop, pageW, pageH);
  Rect get leftPage => Rect.fromLTWH(spineX - pageW, pageTop, pageW, pageH);
}

const _margin = 8.0;
const _aspect = 0.72;

class _OpenBookState extends State<OpenBook> with TickerProviderStateMixin {
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final AnimationController _turnC = AnimationController(
    vsync: this,
    value: 0,
  );

  final _kFF = GlobalKey(),
      _kFB = GlobalKey(),
      _kBF = GlobalKey(),
      _kBB = GlobalKey();
  final Map<int, _Leaf> _cache = {};
  final List<ui.Image> _trash = [];

  int _page = 0; // canonical: right page of the spread / the single page
  bool _land = false;
  bool openDone = false;
  _Geo? _g;

  int? _leaf; // leaf currently turning
  int _dir = 0;
  bool _busy = false;

  // drag
  bool _dragActive = false, _dragReady = false;
  double _dragDx = 0, _startX = 0;
  int _dragDir = 0;

  int get page => _page;
  int get _n => widget.pageCount;
  int get _pos => _land ? (_page + 1) ~/ 2 : _page;
  int get _leaves => _land ? _n ~/ 2 : math.max(0, _n - 1);
  bool get canNext => openDone && !_busy && _pos < _leaves;
  bool get canPrev => openDone && !_busy && _pos > 0;

  @override
  void initState() {
    super.initState();
    widget.controller._s = this;
    _page = widget.initialPage.clamp(0, math.max(0, _n - 1));
    if (widget.startOpen) {
      _open.value = 1;
      openDone = true;
    }
    _open.addStatusListener((s) {
      if (s == AnimationStatus.completed && !openDone) {
        setState(() => openDone = true);
        _prefetch();
        widget.controller._changed();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _prefetch();
      if (widget.debugTurn != null && mounted) {
        await Future<void>.delayed(const Duration(milliseconds: 1200));
        if (!mounted) return;
        await _prefetch();
        final imgs = await _leafImages(_pos);
        if (imgs != null && mounted) {
          setState(() {
            _leaf = _pos;
            _dir = 1;
            _turnC.value = widget.debugTurn!;
          });
        }
      }
    });
  }

  @override
  void didUpdateWidget(OpenBook old) {
    super.didUpdateWidget(old);
    widget.controller._s = this;
    if (_page > _n - 1) _page = math.max(0, _n - 1);
    _invalidate();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefetch());
  }

  @override
  void dispose() {
    widget.controller._s = null;
    _open.dispose();
    _turnC.dispose();
    for (final l in _cache.values) {
      l.front.dispose();
      l.back.dispose();
    }
    for (final i in _trash) {
      i.dispose();
    }
    super.dispose();
  }

  // ---------------------------------------------------------------- cache

  void _invalidate() {
    for (final l in _cache.values) {
      _trash
        ..add(l.front)
        ..add(l.back);
    }
    _cache.clear();
    _flushTrash();
  }

  void _flushTrash() {
    if (_leaf != null) return; // maybe still painted
    for (final i in _trash) {
      i.dispose();
    }
    _trash.clear();
  }

  Future<ui.Image?> _grab(GlobalKey k) async {
    final ro = k.currentContext?.findRenderObject();
    if (ro is! RenderRepaintBoundary) return null;
    final dpr = math.min(MediaQuery.of(context).devicePixelRatio, 3.0);
    try {
      return await ro.toImage(pixelRatio: dpr);
    } catch (_) {
      return null;
    }
  }

  final Map<int, Future<_Leaf?>> _inflight = {};

  Future<_Leaf?> _leafImages(int k) {
    if (k < 0 || k >= _leaves) return Future.value(null);
    final hit = _cache[k];
    if (hit != null) return Future.value(hit);
    // De-duplicate concurrent requests (prefetch vs. an immediate turn).
    return _inflight[k] ??= _grabLeaf(k).whenComplete(() {
      _inflight.remove(k);
    });
  }

  Future<_Leaf?> _grabLeaf(int k) async {
    final fwd = k == _pos;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return null;
    final f = await _grab(fwd ? _kFF : _kBF);
    final b = await _grab(fwd ? _kFB : _kBB);
    if (f == null || b == null) {
      f?.dispose();
      b?.dispose();
      return null;
    }
    return _cache[k] = _Leaf(f, b);
  }

  Future<void> _prefetch() async {
    if (!mounted || _g == null) return;
    await _leafImages(_pos);
    await _leafImages(_pos - 1);
    // Keep only the two neighbouring leaves.
    final drop = _cache.keys.where((k) => k != _pos && k != _pos - 1).toList();
    for (final k in drop) {
      final l = _cache.remove(k)!;
      _trash
        ..add(l.front)
        ..add(l.back);
    }
    _flushTrash();
  }

  // -------------------------------------------------------------- turning

  Future<void> turn(int dir, {int ms = 700}) async {
    if (!openDone || _busy) return;
    final leaf = dir > 0 ? _pos : _pos - 1;
    if (leaf < 0 || leaf >= _leaves) return;
    _busy = true;
    widget.controller._changed();
    final imgs = await _leafImages(leaf);
    if (imgs == null || !mounted) {
      _busy = false;
      return;
    }
    setState(() {
      _leaf = leaf;
      _dir = dir;
      _turnC.value = dir > 0 ? 0 : 1;
    });
    await _turnC.animateTo(
      dir > 0 ? 1 : 0,
      duration: Duration(milliseconds: ms),
      curve: Curves.easeInOutCubic,
    );
    _finalize();
  }

  void _finalize() {
    if (!mounted) return;
    final p = _turnC.value;
    var pos = _pos;
    if (_dir > 0 && p >= 0.999) pos += 1;
    if (_dir < 0 && p <= 0.001) pos -= 1;
    setState(() {
      _page = _land ? 2 * pos : pos;
      _leaf = null;
      _dir = 0;
      _busy = false;
    });
    widget.controller._changed();
    _flushTrash();
    _prefetch();
  }

  Future<void> goToPage(int target) async {
    target = target.clamp(0, math.max(0, _n - 1));
    if (!openDone) await _open.forward();
    int toPos(int p) => _land ? (p + 1) ~/ 2 : p;
    var guard = 0;
    while (toPos(target) != _pos && mounted && guard++ < 12) {
      final dir = toPos(target) > _pos ? 1 : -1;
      final dist = (toPos(target) - _pos).abs();
      if (dist > 2) {
        // Long jump: skip ahead silently, animate the last two turns.
        setState(() {
          final np = toPos(target) - dir * 2;
          _page = _land ? 2 * np : np;
        });
        await _prefetch();
      }
      while (_busy) {
        await Future<void>.delayed(const Duration(milliseconds: 30));
      }
      await turn(dir, ms: 520);
    }
  }

  // ---------------------------------------------------------------- cover

  Future<void> openCover() async {
    if (_open.value >= 1) return;
    await _open.forward();
  }

  Future<void> closeCover() async {
    if (_leaf != null) return;
    setState(() {
      _page = 0;
      openDone = false;
    });
    widget.controller._changed();
    await _open.reverse();
  }

  // ----------------------------------------------------------------- drag

  void _dragStart(DragStartDetails d) {
    if (!openDone || _busy) return;
    _dragActive = true;
    _dragReady = false;
    _dragDx = 0;
    _dragDir = 0;
    _startX = d.localPosition.dx;
  }

  Future<void> _dragUpdate(DragUpdateDetails d) async {
    if (!_dragActive) return;
    _dragDx += d.delta.dx;
    final g = _g;
    if (g == null) return;
    if (_dragDir == 0) {
      if (_dragDx.abs() < 8) return;
      final dir = _dragDx < 0 ? 1 : -1;
      final sideOk =
          !g.land || (dir > 0 ? _startX > g.spineX : _startX < g.spineX);
      final leaf = dir > 0 ? _pos : _pos - 1;
      if (!sideOk || leaf < 0 || leaf >= _leaves) {
        _dragActive = false;
        return;
      }
      _dragDir = dir;
      _busy = true;
      widget.controller._changed();
      final imgs = await _leafImages(leaf);
      if (imgs == null || !mounted || !_dragActive) {
        _busy = false;
        _dragActive = false;
        return;
      }
      setState(() {
        _leaf = leaf;
        _dir = dir;
        _dragReady = true;
        _turnC.value = _dragP();
      });
      return;
    }
    if (_dragReady) _turnC.value = _dragP();
  }

  double _dragP() {
    final g = _g!;
    final span = g.land ? g.pageW * 1.7 : g.pageW * 1.15;
    final p = _dir > 0 ? -_dragDx / span : 1 - _dragDx / span;
    return p.clamp(0.0, 1.0);
  }

  Future<void> _dragEnd(DragEndDetails d) async {
    if (!_dragActive) return;
    _dragActive = false;
    if (!_dragReady) return;
    _dragReady = false;
    final vx = d.primaryVelocity ?? 0;
    final p = _turnC.value;
    bool complete;
    if (_dir > 0) {
      complete = vx > 700 ? false : (p > 0.4 || vx < -700);
    } else {
      complete = vx < -700 ? false : (p < 0.6 || vx > 700);
    }
    final target = complete ? (_dir > 0 ? 1.0 : 0.0) : (_dir > 0 ? 0.0 : 1.0);
    final ms = (700 * (target - p).abs()).clamp(220, 700).round();
    await _turnC.animateTo(
      target,
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
    );
    _finalize();
  }

  // --------------------------------------------------------------- layout

  _Geo _geometry(BoxConstraints c) {
    final pad = widget.padding;
    final aw = c.maxWidth - pad.horizontal;
    final ah = c.maxHeight - pad.vertical;
    final land = c.maxWidth > c.maxHeight;
    double hB, wB;
    if (land) {
      hB = math.min(ah - 24, aw / 2 / _aspect);
      wB = hB * _aspect;
    } else {
      wB = math.min(aw, (ah - 24) * _aspect);
      hB = wB / _aspect;
    }
    final cx = pad.left + aw / 2, cy = pad.top + ah / 2;
    final spineX = land ? cx : cx - wB / 2;
    final top = cy - hB / 2;
    return _Geo(
      land,
      wB,
      hB,
      wB - _margin,
      hB - 2 * _margin,
      spineX,
      top,
      top + _margin,
    );
  }

  Widget _frame(_Geo g, Widget child, {required bool spineLeft}) {
    final dw = widget.designWidth;
    return SizedBox(
      width: g.pageW,
      height: g.pageH,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: BoxFit.fill,
            child: SizedBox(
              width: dw,
              height: dw * g.pageH / g.pageW,
              child: child,
            ),
          ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: spineLeft
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  end: spineLeft ? Alignment.centerRight : Alignment.centerLeft,
                  colors: [
                    Colors.black.withValues(alpha: 0.10),
                    Colors.black.withValues(alpha: 0.035),
                    Colors.black.withValues(alpha: 0.0),
                  ],
                  stops: const [0, 0.05, 0.16],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(_Geo g, int idx, PageMode mode, {required bool spineLeft}) {
    Widget child;
    if (idx < 0) {
      child = _Endpaper(color: widget.boardDark);
    } else if (idx >= _n) {
      child = ColoredBox(color: widget.boardDark);
    } else {
      child = widget.pageBuilder(context, idx, mode);
    }
    return KeyedSubtree(
      key: ValueKey('pg$idx-${mode.index}-$spineLeft'),
      child: _frame(g, child, spineLeft: spineLeft),
    );
  }

  Widget _paperBack(_Geo g) => _frame(g, const _PaperBack(), spineLeft: false);

  // pages by spread / index
  int _leftIdx(int s) => _land ? 2 * s - 1 : -1;
  int _rightIdx(int s) => _land ? 2 * s : s;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final g = _geometry(c);
        if (g.land != _land) {
          // Orientation changed: map the canonical page across.
          _land = g.land;
          _page = _land ? ((_page + 1) ~/ 2) * 2 : _page;
          if (_page > _n - 1) _page = math.max(0, _n - 1);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _invalidate();
            _prefetch();
            widget.controller._changed();
          });
        }
        _g = g;

        final pos = _pos;
        final turning = _leaf != null;
        final fwd = _dir > 0;
        final sl = turning && !fwd ? pos - 1 : pos;
        final sr = turning && fwd ? pos + 1 : pos;
        final rightMode = (!openDone || (turning && fwd))
            ? PageMode.reveal
            : PageMode.live;
        final leftMode = (turning && !fwd) ? PageMode.reveal : PageMode.live;

        final board = widget.boardColor;
        final dark = widget.boardDark;

        final group = Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            if (widget.stickers) ..._stickers(g),
            // Right board.
            Positioned(
              left: g.spineX,
              top: g.top,
              width: g.w,
              height: g.h,
              child: CustomPaint(
                painter: _BoardPainter(
                  base: board,
                  dark: dark,
                  left: false,
                  seam: g.land,
                ),
              ),
            ),
            // Portrait: the left half of the spread (back cover) continues past the
            // screen edge, exactly like the landscape spread with half hidden.
            Positioned(
              left: g.spineX - g.w,
              top: g.top,
              width: g.w,
              height: g.h,
              child: AnimatedBuilder(
                animation: _open,
                builder: (_, child) =>
                    Opacity(opacity: _leftFade(), child: child),
                child: CustomPaint(
                  painter: _BoardPainter(
                    base: board,
                    dark: dark,
                    left: true,
                    seam: g.land,
                  ),
                ),
              ),
            ),
            // Page-block thickness.
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _BlockPainter(
                    geo: g,
                    leaves: _leaves,
                    basePassed: turning ? (fwd ? pos : pos - 1) : pos,
                    turning: turning,
                    turnAnim: _turnC,
                    openAnim: _open,
                    board: board,
                    boardDark: dark,
                  ),
                ),
              ),
            ),
            // Static pages.
            Positioned.fromRect(
              rect: g.rightPage,
              child: _content(g, _rightIdx(sr), rightMode, spineLeft: true),
            ),
            if (g.land)
              Positioned.fromRect(
                rect: g.leftPage,
                child: AnimatedBuilder(
                  animation: _open,
                  builder: (_, child) =>
                      Opacity(opacity: _leftFade(), child: child),
                  child: _content(g, _leftIdx(sl), leftMode, spineLeft: false),
                ),
              ),
            // The turning leaf.
            if (turning && _cache[_leaf] != null)
              Positioned.fill(
                child: PageCurl(
                  front: _cache[_leaf]!.front,
                  back: _cache[_leaf]!.back,
                  progress: _turnC,
                  spine: Offset(g.spineX, g.pageTop),
                  pageSize: Size(g.pageW, g.pageH),
                  shadowRects: g.land
                      ? [g.leftPage, g.rightPage]
                      : [g.rightPage],
                ),
              ),
            // Cover.
            AnimatedBuilder(
              animation: _open,
              builder: (_, _) {
                final o = Curves.easeInOutSine.transform(_open.value);
                if (o >= 1) return const SizedBox.shrink();
                final angle = o * math.pi;
                final backSide = angle > math.pi / 2;
                final shade = math.sin(angle) * 0.38;
                return Positioned(
                  left: g.spineX,
                  top: g.top,
                  width: g.w,
                  height: g.h,
                  child: IgnorePointer(
                    child: Transform(
                      alignment: Alignment.centerLeft,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0011)
                        ..rotateY(angle),
                      child: backSide
                          ? Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.diagonal3Values(-1, 1, 1),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  CustomPaint(
                                    painter: _BoardPainter(
                                      base: board,
                                      dark: dark,
                                      left: true,
                                    ),
                                  ),
                                  Positioned(
                                    left: _margin,
                                    top: _margin,
                                    width: g.pageW,
                                    height: g.pageH,
                                    child: _frame(
                                      g,
                                      _Endpaper(color: dark),
                                      spineLeft: false,
                                    ),
                                  ),
                                  ColoredBox(
                                    color: Colors.black.withValues(
                                      alpha: shade,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Stack(
                              fit: StackFit.expand,
                              children: [
                                widget.cover,
                                ColoredBox(
                                  color: Colors.black.withValues(alpha: shade),
                                ),
                              ],
                            ),
                    ),
                  ),
                );
              },
            ),
            // Corner tap zones: lower-right = next, lower-left = previous.
            if (openDone && !turning) ...[
              if (_pos < _leaves) _cornerZone(g, g.rightPage, next: true),
              if (_pos > 0)
                _cornerZone(g, g.land ? g.leftPage : g.rightPage, next: false),
            ],
            // Off-screen snapshot stage for the curl.
            Positioned(left: -9000, top: 0, child: _stage(g)),
          ],
        );

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: _dragStart,
          onHorizontalDragUpdate: _dragUpdate,
          onHorizontalDragEnd: _dragEnd,
          child: AnimatedBuilder(
            animation: _open,
            child: group,
            builder: (_, child) {
              final o = Curves.easeInOutSine.transform(_open.value);
              final shift = g.land ? -(g.w / 2) * (1 - o) : 0.0;
              return Transform.translate(
                offset: Offset(shift, 0),
                child: child,
              );
            },
          ),
        );
      },
    );
  }

  Widget _cornerZone(_Geo g, Rect page, {required bool next}) {
    final w = page.width * 0.18, h = page.height * 0.18;
    return Positioned(
      left: next ? page.right - w : page.left,
      top: page.bottom - h,
      width: w,
      height: h,
      child: _CornerTap(
        next: next,
        label: next ? 'Next page' : 'Previous page',
        onTap: () => turn(next ? 1 : -1),
      ),
    );
  }

  double _leftFade() {
    final o = Curves.easeInOutSine.transform(_open.value);
    return ((o - 0.55) / 0.45).clamp(0.0, 1.0);
  }

  Widget _stage(_Geo g) {
    final pos = _pos;
    Widget cap(GlobalKey k, Widget child) =>
        RepaintBoundary(key: k, child: child);
    Widget front(int leaf) =>
        _content(g, _rightIdx(leaf), PageMode.capture, spineLeft: true);
    Widget backOf(int leaf) => _land
        ? _content(g, _leftIdx(leaf + 1), PageMode.capture, spineLeft: false)
        : _paperBack(g);
    final hasF = pos < _leaves;
    final hasB = pos - 1 >= 0 && pos - 1 < _leaves;
    return Column(
      children: [
        if (hasF) cap(_kFF, front(pos)) else SizedBox(key: _kFF),
        if (hasF) cap(_kFB, backOf(pos)) else SizedBox(key: _kFB),
        if (hasB) cap(_kBF, front(pos - 1)) else SizedBox(key: _kBF),
        if (hasB) cap(_kBB, backOf(pos - 1)) else SizedBox(key: _kBB),
      ],
    );
  }

  List<Widget> _stickers(_Geo g) {
    final spineX = g.spineX;
    final bw = g.w;
    return [
      // Boarding ticket tucked behind the top edge.
      Positioned(
        left: spineX + bw * 0.52,
        top: g.top - 15,
        child: Transform.rotate(angle: 0.07, child: const _Ticket()),
      ),
      // Luggage tag tucked behind the bottom edge.
      Positioned(
        left: g.land ? spineX - bw * 0.78 : spineX + bw * 0.14,
        top: g.top + g.h - 19,
        child: Transform.rotate(angle: -0.06, child: const _Tag()),
      ),
    ];
  }
}

// ============================================================================
// Small painters / pieces

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.base,
    required this.dark,
    required this.left,
    this.seam = true,
  });
  final Color base, dark;
  final bool left, seam;

  @override
  void paint(Canvas canvas, Size size) {
    const r = Radius.circular(12);
    final rr = RRect.fromRectAndCorners(
      Offset.zero & size,
      topLeft: left ? r : Radius.zero,
      bottomLeft: left ? r : Radius.zero,
      topRight: left ? Radius.zero : r,
      bottomRight: left ? Radius.zero : r,
    );
    canvas.drawShadow(Path()..addRRect(rr), Colors.black, 6, true);
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base, dark],
        ).createShader(Offset.zero & size),
    );
    // Stitch line.
    final inset = rr.deflate(3.2);
    paintDashed(
      canvas,
      Path()..addRRect(inset),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = Colors.white.withValues(alpha: 0.12),
      3.2,
      2.6,
    );
    // Spine seam.
    if (!seam) return;
    final seamX = left ? size.width : 0.0;
    canvas.drawRect(
      Rect.fromLTWH(left ? size.width - 3 : 0, 0, 3, size.height),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
    canvas.drawLine(
      Offset(seamX, 0),
      Offset(seamX, size.height),
      Paint()..color = Colors.black.withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(_BoardPainter old) =>
      old.base != base ||
      old.dark != dark ||
      old.left != left ||
      old.seam != seam;
}

class _BlockPainter extends CustomPainter {
  _BlockPainter({
    required this.geo,
    required this.leaves,
    required this.basePassed,
    required this.turning,
    required this.turnAnim,
    required this.openAnim,
    required this.board,
    required this.boardDark,
  }) : super(repaint: Listenable.merge([openAnim, turnAnim]));
  final int leaves, basePassed;
  final bool turning;
  final Animation<double> turnAnim;
  // Set at the start of paint: follow the turning leaf so the stacks grow
  // smoothly instead of jumping once the curl ends.
  double rightT = 0, leftT = 0;
  final _Geo geo;
  final Animation<double> openAnim;
  final Color board, boardDark;

  static const _r = AppSpace.pageRadius;

  /// Page-block edge: rounded to match the page corners, soft fore-edge lines.
  void _edge(Canvas canvas, Rect page, bool onRight, double t, double alpha) {
    final thickness = 1.0 + 2.6 * t;
    final bt = 0.8 + 1.4 * t;
    final paper = Paint()..color = AppColors.paperEdge.withValues(alpha: alpha);
    final line = Paint()
      ..strokeWidth = 0.6
      ..color = const Color(0xFFB8A77F).withValues(alpha: 0.32 * alpha);
    final rr = onRight
        ? RRect.fromLTRBAndCorners(
            page.left,
            page.top + 1,
            page.right + thickness,
            page.bottom + bt,
            topRight: const Radius.circular(_r + 1),
            bottomRight: const Radius.circular(_r + 1),
          )
        : RRect.fromLTRBAndCorners(
            page.left - thickness,
            page.top + 1,
            page.right,
            page.bottom + bt,
            topLeft: const Radius.circular(_r + 1),
            bottomLeft: const Radius.circular(_r + 1),
          );
    canvas.drawRRect(rr, paper);
    for (var x = 1.2; x < thickness; x += 1.4) {
      final dx = onRight ? page.right + x : page.left - x;
      canvas.drawLine(
        Offset(dx, page.top + _r),
        Offset(dx, page.bottom - _r),
        line,
      );
    }
  }

  /// Portrait: the left half of the spread is mostly off-screen; a slice of the
  /// left page (plain cream, or the endpaper before the first page) shows to the
  /// left of the spine seam, with the soft gutter shadow, like the landscape spread.
  void _leftPageSlice(Canvas canvas) {
    final o = ((Curves.easeInOutSine.transform(openAnim.value) - 0.55) / 0.45)
        .clamp(0.0, 1.0);
    if (o <= 0) return;
    final page = geo.rightPage;
    final seam = geo.spineX; // meets the right page, hiding the board seam line
    final bottom =
        page.bottom + 2.2; // same height as the right page + its edge strip
    final rect = Rect.fromLTRB(seam - 48, page.top, seam, bottom);
    final atStart = basePassed + (turning ? turnAnim.value : 0.0) <= 0.001;
    canvas.drawRect(
      rect,
      Paint()
        ..color = (atStart ? const Color(0xFFE4D7B6) : AppColors.paperCream)
            .withValues(alpha: o),
    );
    // Endpaper cross-hatch stays on the left page once the book is open
    // (it used to vanish when the cover finished swinging).
    canvas.save();
    canvas.clipRect(rect);
    // Thicker, softer strokes: hairlines shimmer when the book is tilted.
    final hatch = Paint()
      ..strokeWidth = 1.3
      ..isAntiAlias = true
      ..color = boardDark.withValues(alpha: (atStart ? 0.15 : 0.11) * o);
    const step = 14.0;
    for (var d = -rect.height; d < rect.width; d += step) {
      canvas.drawLine(
        Offset(rect.left + d, rect.top),
        Offset(rect.left + d + rect.height, rect.bottom),
        hatch,
      );
      canvas.drawLine(
        Offset(rect.left + d, rect.bottom),
        Offset(rect.left + d + rect.height, rect.top),
        hatch,
      );
    }
    canvas.restore();
    // Gutter: darkest at the seam, fading away from it.
    canvas.drawRect(
      Rect.fromLTRB(seam - 16, page.top, seam, bottom),
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.black.withValues(alpha: 0.0),
            Colors.black.withValues(alpha: 0.16 * o),
          ],
        ).createShader(Rect.fromLTRB(seam - 16, 0, seam, 1)),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final passed = basePassed + (turning ? turnAnim.value : 0.0);
    leftT = leaves == 0 ? 0.5 : (passed / leaves).clamp(0.0, 1.0);
    rightT = 1 - leftT;
    if (!geo.land) _leftPageSlice(canvas);
    _edge(canvas, geo.rightPage, true, rightT, 1);
    if (geo.land) {
      final lo =
          ((Curves.easeInOutSine.transform(openAnim.value) - 0.55) / 0.45)
              .clamp(0.0, 1.0);
      if (lo > 0) _edge(canvas, geo.leftPage, false, leftT, lo);
    }
  }

  @override
  bool shouldRepaint(_BlockPainter old) =>
      old.basePassed != basePassed ||
      old.turning != turning ||
      old.leaves != leaves ||
      old.geo != geo ||
      old.board != board ||
      old.boardDark != boardDark;
}

/// Invisible tap zone in a page corner (no visual, so it never fights the
/// page-turn animation).
class _CornerTap extends StatelessWidget {
  const _CornerTap({
    required this.next,
    required this.label,
    required this.onTap,
  });
  final bool next;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _Endpaper extends StatelessWidget {
  const _Endpaper({required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _EndpaperPainter(color),
    child: const SizedBox.expand(),
  );
}

class _EndpaperPainter extends CustomPainter {
  _EndpaperPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size); // lines used to spill over the page
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFE4D7B6),
    );
    final line = Paint()
      ..strokeWidth = 0.6
      ..color = color.withValues(alpha: 0.22);
    const step = 14.0;
    for (var d = -size.height; d < size.width; d += step) {
      canvas.drawLine(Offset(d, 0), Offset(d + size.height, size.height), line);
      canvas.drawLine(Offset(d, size.height), Offset(d + size.height, 0), line);
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.05)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
  }

  @override
  bool shouldRepaint(_EndpaperPainter old) => old.color != color;
}

class _PaperBack extends StatelessWidget {
  const _PaperBack();
  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFE8DDBF), Color(0xFFDDD0AE)],
      ),
    ),
    child: SizedBox.expand(),
  );
}

class _Ticket extends StatelessWidget {
  const _Ticket();
  @override
  Widget build(BuildContext context) => Container(
    width: 96,
    height: 44,
    padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
    decoration: BoxDecoration(
      color: const Color(0xFFF2C14E),
      borderRadius: BorderRadius.circular(4),
      boxShadow: const [
        BoxShadow(
          color: Color(0x55000000),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Text(
      '${context.tr('book.deco.admit')}  ·  No. 0426',
      style: const TextStyle(
        fontSize: 8,
        letterSpacing: 1.4,
        fontWeight: FontWeight.w800,
        color: Color(0xFF3B2A06),
      ),
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag();
  @override
  Widget build(BuildContext context) => Container(
    width: 74,
    height: 42,
    padding: const EdgeInsets.fromLTRB(8, 6, 6, 0),
    decoration: BoxDecoration(
      color: const Color(0xFFEF6A57),
      borderRadius: BorderRadius.circular(6),
      boxShadow: const [
        BoxShadow(
          color: Color(0x55000000),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Text(
      context.tr('book.deco.luggage'),
      style: const TextStyle(
        fontSize: 7.5,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w800,
        color: Colors.white,
      ),
    ),
  );
}
