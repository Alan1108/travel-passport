import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/passport_stats.dart';
import '../models/avatar.dart';
import '../models/models.dart';
import 'avatar/avatar_view.dart';
import 'dot_emblem.dart';
import 'globe.dart';
import 'leather_cover.dart';
import 'stamp_widget.dart';
import 'ui/ui.dart';
import 'world_map.dart';

/// Share cards (Round 7 redesign). Every card is laid out at a fixed logical
/// size ([kShareCardWidth] wide) and exported at pixelRatio 3 = 1080 px wide,
/// so the picture never depends on the phone it was made on. Text goes through
/// context.tr, so the cards must be built inside the screen's localisation
/// scope (they are: the preview IS the exported widget).

const double kShareCardWidth = 360;

enum ShareDesign { globe, stamps, cover }

enum ShareFormat {
  story(640, 'story', '9:16'),
  square(360, 'square', '1:1');

  final double height;
  final String slug;
  final String ratio;
  const ShareFormat(this.height, this.slug, this.ratio);
}

const _coral = AppColors.coral;
const _indigo = AppColors.indigo;
const _cream = AppColors.paperCream;

TextStyle _anton(double size, Color c, {double ls = 0, double h = 1}) =>
    AppType.display(size, color: c, spacing: ls, height: h);

TextStyle _label(
  double size,
  Color c, {
  double ls = 2,
  FontWeight w = FontWeight.w700,
  double h = 1.15,
}) => AppType.label(size, color: c, spacing: ls, weight: w, height: h);

TextStyle _typed(double size, Color c) =>
    AppType.typed(size, color: c, height: 1.2);

TextStyle _mono(double size, Color c, {double ls = 1.5}) =>
    AppType.mono(size, color: c, spacing: ls);

// ---------------------------------------------------------------------------
// Data

/// What a card shows. Privacy toggles are applied here, so no card can leak a
/// field that is switched off. Photos and notes are never part of it.
class ShareCardData {
  final PassportProfile profile;
  final List<Trip> trips; // oldest first
  final Set<String> visited;
  final bool showName;
  final bool showHome;

  /// (lat, lon) the globe card opens on.
  final (double, double)? focus;

  ShareCardData({
    required this.profile,
    required this.trips,
    required this.visited,
    required this.showName,
    required this.showHome,
    this.focus,
  });

  ShareCardData copyWith({
    bool? showName,
    bool? showHome,
    (double, double)? focus,
  }) => ShareCardData(
    profile: profile,
    trips: trips,
    visited: visited,
    showName: showName ?? this.showName,
    showHome: showHome ?? this.showHome,
    focus: focus ?? this.focus,
  );

  String? get name {
    if (!showName) return null;
    final n = profile.ownerName.trim();
    if (n.isEmpty || n.toUpperCase() == 'YOUR NAME') return null;
    return n;
  }

  /// The avatar follows the name toggle (it is a picture of the holder).
  AvatarConfig? get avatar =>
      showName && profile.photoMode == 0 ? profile.avatar : null;

  /// Holder picture follows the info-page setting: avatar or origin globe.
  bool get showGlobe => showName && profile.photoMode == 1;

  bool get hasPicture => avatar != null || showGlobe;

  Widget picture(double size) => showGlobe
      ? Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.ink,
          ),
          child: ClipOval(
            child: DotEmblem(
              lat: profile.homeLat,
              lon: profile.homeLon,
              size: size,
              dense: false,
            ),
          ),
        )
      : AvatarView(config: avatar!, size: size, passportPhoto: true);

  String? get home =>
      showHome && profile.hasHome ? profile.homeCity!.trim() : null;
  (double, double)? get homePoint =>
      showHome && profile.hasHome ? (profile.homeLat!, profile.homeLon!) : null;

  late final PassportStats _stats = PassportStats.fromData(trips, profile);

  /// Year the "my year in stamps" numbers are about: the passport year when it
  /// has stamps, otherwise the latest year that does.
  int get statsYear {
    if (trips.isEmpty) return profile.year;
    final years = {for (final t in trips) t.date.year};
    return years.contains(profile.year) ? profile.year : years.reduce(math.max);
  }

  List<Trip> get yearTrips => [
    for (final t in trips)
      if (t.date.year == statsYear) t,
  ];
  Set<String> get yearVisited => {
    for (final t in yearTrips)
      if (t.countryCode != null) t.countryCode!,
  };
  int get yearStamps => yearTrips.length;
  double get yearKm => _stats.kmFlown(statsYear);

  bool get isEmpty => trips.isEmpty;
  int get stamps => trips.length;

  /// Headline number: countries, or stamps when only free-text places exist.
  int get headlineCount => visited.isNotEmpty ? visited.length : trips.length;

  Trip? get first => trips.isEmpty ? null : trips.first;
  Trip? get last => trips.isEmpty ? null : trips.last;
  int get yearSpan =>
      trips.isEmpty ? 0 : last!.date.year - first!.date.year + 1;
  int get year => profile.year;

  /// Best-rated first, then most recent.
  List<Trip> bestTrips(int n) {
    final l = [...trips]
      ..sort((a, b) {
        final r = b.rating.compareTo(a.rating);
        return r != 0 ? r : b.date.compareTo(a.date);
      });
    return l.take(n).toList();
  }

  /// Centre of the visited countries (mean direction on the sphere).
  static Future<(double, double)?> computeFocus(
    Set<String> visited,
    List<Trip> trips,
  ) async {
    if (visited.isEmpty) return null;
    final world = await WorldData.load();
    final pts = <Offset>[];
    for (final c in world.countries) {
      if (visited.contains(c.code)) pts.add(c.centroid);
    }
    if (pts.isEmpty) return null;
    const d = math.pi / 180;
    var x = 0.0, y = 0.0, z = 0.0;
    for (final p in pts) {
      final la = p.dy * d, lo = p.dx * d;
      x += math.cos(la) * math.cos(lo);
      y += math.cos(la) * math.sin(lo);
      z += math.sin(la);
    }
    final len = math.sqrt(x * x + y * y + z * z) / pts.length;
    if (len < 0.35) {
      // Spread over the whole planet: open on the latest destination.
      for (final t in trips.reversed) {
        final code = t.countryCode;
        for (final c in world.countries) {
          if (c.code == code) return (c.centroid.dy, c.centroid.dx);
        }
      }
      return (pts.last.dy, pts.last.dx);
    }
    final lat = math.atan2(z, math.sqrt(x * x + y * y)) / d;
    final lon = math.atan2(y, x) / d;
    return (lat.clamp(-55.0, 55.0), lon);
  }
}

// ---------------------------------------------------------------------------
// Card shell

class ShareCard extends StatelessWidget {
  final ShareDesign design;
  final ShareFormat format;
  final ShareCardData data;
  const ShareCard({
    super.key,
    required this.design,
    required this.format,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final Widget body = switch (design) {
      ShareDesign.globe => _GlobeCard(data: data, format: format),
      ShareDesign.stamps => _StampWallCard(data: data, format: format),
      ShareDesign.cover => _CoverCard(data: data, format: format),
    };
    return SizedBox(
      width: kShareCardWidth,
      height: format.height,
      child: Material(
        type: MaterialType.transparency,
        child: ClipRect(child: body),
      ),
    );
  }
}

/// Subtle "made with" line.
class _Watermark extends StatelessWidget {
  final Color color;
  const _Watermark({required this.color});

  @override
  Widget build(BuildContext context) {
    final rule = Expanded(
      child: Container(height: 0.6, color: color.withValues(alpha: 0.35)),
    );
    return Row(
      children: [
        rule,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            context.tr('share.card.madeWith'),
            style: _label(
              7.5,
              color.withValues(alpha: 0.7),
              ls: 2.2,
              w: FontWeight.w600,
            ),
          ),
        ),
        rule,
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// A. GLOBE: coral card "MI AÑO EN SELLOS" (mock 08)

class _GlobeCard extends StatelessWidget {
  final ShareCardData data;
  final ShareFormat format;
  const _GlobeCard({required this.data, required this.format});

  static String _km(double km) =>
      km >= 1000 ? '${(km / 1000).round()}K' : '${km.round()}';

  Widget _globe(double d) {
    // Orthographic globe on the navy disc. B's dotted Globe paints inside.
    final visited = data.yearVisited.isEmpty ? data.visited : data.yearVisited;
    return Container(
      width: d,
      height: d,
      decoration: const BoxDecoration(
        color: AppColors.ink,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: OverflowBox(
        maxWidth: d,
        maxHeight: d,
        child: Globe(
          visited: visited,
          interactive: false,
          autoRotate: false,
          initialLatLon: data.focus ?? const (18.0, -30.0),
          homePoint: data.homePoint,
          style: const GlobeStyle(
            showRing: false,
            showShadow: false,
            showGlow: false,
          ),
        ),
      ),
    );
  }

  Widget _stat(
    BuildContext context,
    String v,
    String key,
    double vs,
    double ls,
  ) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(v, style: _anton(vs, AppColors.ink, h: 1.0)),
      const SizedBox(height: 4),
      Text(
        context.tr(key).toUpperCase(),
        style: _mono(ls, AppColors.ink, ls: 1.2),
      ),
    ],
  );

  Widget _bottom(BuildContext context, {required double nameSize}) {
    final name = data.name;
    final home = data.home;
    final hasPic = data.hasPicture;
    if (name == null && home == null && !hasPic) {
      return Align(
        alignment: Alignment.centerRight,
        child: const _Barcode(width: 82),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (hasPic) ...[data.picture(34), const SizedBox(width: 10)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (name != null)
                Text(
                  name.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _label(nameSize, AppColors.ink, ls: 2),
                ),
              if (home != null)
                Padding(
                  padding: EdgeInsets.only(top: name != null ? 3 : 0),
                  child: Text(
                    context.tr(
                      'share.card.from',
                      args: {'city': home.toUpperCase()},
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _mono(9, AppColors.ink, ls: 1.5),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        const _Barcode(width: 82),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = format == ShareFormat.story;
    final stats = [
      (data.yearVisited.length.toString(), 'share.stat.countries'),
      (data.yearStamps.toString(), 'share.stat.stamps'),
      (_km(data.yearKm), 'share.stat.km'),
    ];
    final header = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'TRAVEL PASSPORT',
          style: _mono(story ? 11 : 10, AppColors.ink, ls: 2),
        ),
        Text(
          '${data.statsYear}',
          style: _mono(story ? 11 : 10, AppColors.ink, ls: 2),
        ),
      ],
    );
    return ColoredBox(
      color: _coral,
      child: story
          ? Padding(
              padding: const EdgeInsets.fromLTRB(26, 26, 26, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  const SizedBox(height: 18),
                  Text(
                    '${context.tr('share.card.title1')}\n${context.tr('share.card.title2')}',
                    style: _anton(56, AppColors.ink, h: 0.95),
                  ),
                  const Spacer(),
                  Center(child: _globe(250)),
                  const Spacer(),
                  Row(
                    children: [
                      for (final s in stats)
                        Expanded(child: _stat(context, s.$1, s.$2, 46, 11)),
                    ],
                  ),
                  const SizedBox(height: 26),
                  _bottom(context, nameSize: 17),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  const SizedBox(height: 14),
                  Expanded(
                    child: Row(
                      children: [
                        SizedBox(
                          width: 128,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '${context.tr('share.card.title1')}\n${context.tr('share.card.title2')}',
                                  style: _anton(34, AppColors.ink, h: 0.95),
                                ),
                              ),
                              const Spacer(),
                              for (final s in stats)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        s.$1,
                                        style: _anton(
                                          28,
                                          AppColors.ink,
                                          h: 1.0,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 3,
                                        ),
                                        child: Text(
                                          context.tr(s.$2).toUpperCase(),
                                          style: _mono(8, AppColors.ink, ls: 1),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Expanded(child: Center(child: _globe(176))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _bottom(context, nameSize: 13),
                ],
              ),
            ),
    );
  }
}

/// Decorative barcode from the mock (50 x 16 design box).
class _Barcode extends StatelessWidget {
  final double width;
  const _Barcode({required this.width});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, width * 16 / 50),
    painter: const _BarcodePainter(),
  );
}

class _BarcodePainter extends CustomPainter {
  const _BarcodePainter();
  static const _bars = [
    (0.0, 1.0),
    (4.0, 1.0),
    (6.5, 3.0),
    (12.5, 2.0),
    (16.5, 1.0),
    (18.5, 1.0),
    (22.5, 2.0),
    (25.5, 1.0),
    (28.0, 1.5),
    (31.0, 1.0),
    (33.0, 3.0),
    (37.5, 1.0),
    (39.5, 1.0),
    (43.5, 2.0),
    (46.5, 1.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 50;
    final p = Paint()..color = AppColors.ink;
    for (final (x, w) in _bars) {
      canvas.drawRect(Rect.fromLTWH(x * k, 0, w * k, size.height), p);
    }
  }

  @override
  bool shouldRepaint(_BarcodePainter o) => false;
}

// ---------------------------------------------------------------------------
// B. STAMP WALL

class _Slot {
  final double cx, cy, size; // fractions of the field width
  const _Slot(this.cx, this.cy, this.size);
}

const _storySlots = <int, List<_Slot>>{
  1: [_Slot(0.5, 0.46, 0.84)],
  2: [_Slot(0.36, 0.28, 0.62), _Slot(0.64, 0.70, 0.62)],
  3: [
    _Slot(0.30, 0.20, 0.54),
    _Slot(0.70, 0.50, 0.54),
    _Slot(0.32, 0.80, 0.54),
  ],
  5: [
    _Slot(0.26, 0.16, 0.46),
    _Slot(0.74, 0.28, 0.44),
    _Slot(0.34, 0.50, 0.46),
    _Slot(0.78, 0.68, 0.44),
    _Slot(0.30, 0.84, 0.46),
  ],
  9: [
    _Slot(0.22, 0.12, 0.40),
    _Slot(0.68, 0.10, 0.36),
    _Slot(0.46, 0.31, 0.40),
    _Slot(0.86, 0.34, 0.32),
    _Slot(0.16, 0.48, 0.34),
    _Slot(0.64, 0.57, 0.38),
    _Slot(0.28, 0.76, 0.40),
    _Slot(0.80, 0.82, 0.34),
    _Slot(0.54, 0.91, 0.30),
  ],
};

const _squareSlots = <int, List<_Slot>>{
  1: [_Slot(0.5, 0.5, 0.5)],
  2: [_Slot(0.3, 0.5, 0.44), _Slot(0.7, 0.5, 0.44)],
  3: [_Slot(0.2, 0.5, 0.38), _Slot(0.5, 0.48, 0.40), _Slot(0.8, 0.5, 0.38)],
  5: [
    _Slot(0.16, 0.27, 0.29),
    _Slot(0.50, 0.29, 0.29),
    _Slot(0.84, 0.27, 0.29),
    _Slot(0.33, 0.75, 0.29),
    _Slot(0.68, 0.73, 0.29),
  ],
};

class _StampWallCard extends StatelessWidget {
  final ShareCardData data;
  final ShareFormat format;
  const _StampWallCard({required this.data, required this.format});

  List<_Slot> _slots(int n) {
    final table = format == ShareFormat.story ? _storySlots : _squareSlots;
    final keys = table.keys.toList()..sort();
    final k = keys.firstWhere((k) => k >= n, orElse: () => keys.last);
    return table[k]!;
  }

  @override
  Widget build(BuildContext context) {
    final story = format == ShareFormat.story;
    final maxN = story ? 9 : 5;
    final shown = data.bestTrips(maxN);
    final slots = _slots(shown.length);
    final pad = story ? 22.0 : 18.0;

    final fieldTop = story ? 128.0 : 74.0;
    final fieldH = story ? 372.0 : 168.0;
    const fieldW = kShareCardWidth - 44.0;

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.paperCream),
        const RepaintBoundary(
          child: CustomPaint(painter: PaperTexturePainter()),
        ),
        // Page frame with corner ticks.
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.all(story ? 14 : 10),
            child: CustomPaint(painter: _FramePainter()),
          ),
        ),
        // Header
        Positioned(
          left: pad + 6,
          right: pad + 6,
          top: story ? 36 : 22,
          child: Row(
            children: [
              Text(
                'TRAVEL PASSPORT',
                style: _label(9.5, AppColors.ink, ls: 3.4),
              ),
              const Spacer(),
              Text(
                context.tr('share.wall.kicker', args: {'year': data.statsYear}),
                style: _label(9.5, AppColors.inkRed, ls: 3),
              ),
            ],
          ),
        ),
        Positioned(
          left: pad + 6,
          right: pad + 6,
          top: story ? 58 : 36,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              context.tr('share.wall.title'),
              style: _anton(story ? 52 : 30, _indigo, ls: 1.2, h: 1.0),
            ),
          ),
        ),
        if (data.hasPicture)
          Positioned(
            right: pad + 6,
            top: story ? 56 : 40,
            child: Transform.rotate(
              angle: 0.045,
              child: data.picture(story ? 58 : 44),
            ),
          ),
        if (data.name != null)
          Positioned(
            left: pad + 6,
            right: pad + 6,
            top: story ? 112 : 70,
            child: Text(
              '${context.tr('share.wall.holder')}  ${data.name!.toUpperCase()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _typed(story ? 11.5 : 10, AppColors.ink),
            ),
          ),
        // Stamp field
        Positioned(
          left: 22,
          top: fieldTop + (data.name != null ? (story ? 14 : 16) : 0),
          width: fieldW,
          height: fieldH - (data.name != null ? (story ? 14 : 16) : 0),
          child: shown.isEmpty
              ? _EmptyWall(story: story)
              : LayoutBuilder(
                  builder: (context, c) {
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (var i = 0; i < shown.length; i++)
                          Positioned(
                            left:
                                slots[i].cx * c.maxWidth -
                                slots[i].size * c.maxWidth / 2,
                            top:
                                slots[i].cy * c.maxHeight -
                                slots[i].size * c.maxWidth / 2,
                            child: StampWidget(
                              trip: shown[i],
                              size: slots[i].size * c.maxWidth,
                            ),
                          ),
                      ],
                    );
                  },
                ),
        ),
        // Totals + MRZ
        Positioned(
          left: pad + 6,
          right: pad + 6,
          top: story ? fieldTop + fieldH + 10 : 250,
          child: _Totals(data: data, story: story),
        ),
        Positioned(
          left: pad + 6,
          right: pad + 6,
          bottom: story ? 40 : 28,
          child: _MrzStrip(data: data, story: story),
        ),
        Positioned(
          left: pad + 6,
          right: pad + 6,
          bottom: story ? 22 : 11,
          child: _Watermark(color: AppColors.ink),
        ),
      ],
    );
  }
}

class _FramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.ink.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawRect(Offset.zero & size, p);
    final q = Paint()
      ..color = AppColors.inkRed.withValues(alpha: 0.55)
      ..strokeWidth = 1.6;
    const t = 12.0;
    for (final c in [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ]) {
      final sx = c.dx == 0 ? 1.0 : -1.0, sy = c.dy == 0 ? 1.0 : -1.0;
      canvas.drawLine(c, c + Offset(t * sx, 0), q);
      canvas.drawLine(c, c + Offset(0, t * sy), q);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _Totals extends StatelessWidget {
  final ShareCardData data;
  final bool story;
  const _Totals({required this.data, required this.story});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();
    Widget cell(String v, String l, Color c) => Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(v, style: _anton(story ? 34 : 24, c, h: 1.0)),
          const SizedBox(width: 6),
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(
              l.toUpperCase(),
              style: _mono(8.5, AppColors.ink.withValues(alpha: 0.75), ls: 1.5),
            ),
          ),
        ],
      ),
    );
    return Row(
      children: [
        if (data.visited.isNotEmpty)
          cell(
            '${data.visited.length}',
            context.tr('share.stat.countries'),
            _coral,
          ),
        cell('${data.stamps}', context.tr('share.stat.stamps'), _indigo),
        if (story || data.visited.isEmpty)
          cell(
            '${data.yearSpan}',
            context.tr('share.stat.years'),
            AppColors.inkGreen,
          ),
      ],
    );
  }
}

class _MrzStrip extends StatelessWidget {
  final ShareCardData data;
  final bool story;
  const _MrzStrip({required this.data, required this.story});

  String _pad(String s) =>
      s.length >= 44 ? s.substring(0, 44) : s.padRight(44, '<');

  @override
  Widget build(BuildContext context) {
    final raw = _ascii(data.name ?? 'TRAVELER')
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z ]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '<<');
    final l1 = _pad('P<TRV${raw.isEmpty ? 'TRAVELER' : raw}');
    final l2 = _pad(
      'TP${data.year}<${data.visited.length.toString().padLeft(3, '0')}C'
      '${data.stamps.toString().padLeft(3, '0')}T<<',
    );
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: story ? 8 : 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        border: Border.symmetric(
          horizontal: BorderSide(
            color: AppColors.ink.withValues(alpha: 0.35),
            width: 0.8,
          ),
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l1, style: AppType.mono(14, spacing: 0)),
            Text(l2, style: AppType.mono(14, spacing: 0)),
          ],
        ),
      ),
    );
  }
}

class _EmptyWall extends StatelessWidget {
  final bool story;
  const _EmptyWall({required this.story});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _GhostStampsPainter(count: story ? 5 : 3, story: story),
          ),
        ),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.paper.withValues(alpha: 0.92),
              border: Border.all(color: AppColors.ink.withValues(alpha: 0.4)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.tr('share.wall.emptyTitle'),
                  style: _label(story ? 13 : 11, _coral, ls: 3),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr('share.wall.emptyBody'),
                  style: _typed(story ? 12 : 10.5, AppColors.ink),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GhostStampsPainter extends CustomPainter {
  final int count;
  final bool story;
  const _GhostStampsPainter({required this.count, required this.story});

  @override
  void paint(Canvas canvas, Size size) {
    final slots = story ? _storySlots[5]! : _squareSlots[3]!;
    final p = Paint()
      ..color = AppColors.ink.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 0; i < math.min(count, slots.length); i++) {
      final s = slots[i];
      final c = Offset(s.cx * size.width, s.cy * size.height);
      final r = s.size * size.width / 2 * 0.9;
      final path = Path()..addOval(Rect.fromCircle(center: c, radius: r));
      for (final m in path.computeMetrics()) {
        var d = 0.0;
        while (d < m.length) {
          canvas.drawPath(m.extractPath(d, math.min(d + 6, m.length)), p);
          d += 11;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ---------------------------------------------------------------------------
// C. COVER

class _CoverCard extends StatelessWidget {
  final ShareCardData data;
  final ShareFormat format;
  const _CoverCard({required this.data, required this.format});

  @override
  Widget build(BuildContext context) {
    final story = format == ShareFormat.story;
    final profile = data.profile.copyWith(ownerName: data.name ?? '');
    final coverH = story ? 500.0 : 290.0;
    final coverTop = story ? 40.0 : 4.0;
    final ribbonTop = coverTop + coverH * 0.92 - 4;
    final home = data.home;
    return Stack(
      fit: StackFit.expand,
      children: [
        const NightBackdrop(animate: false),
        Positioned(
          left: 0,
          right: 0,
          top: coverTop,
          height: coverH,
          child: Transform.rotate(
            angle: -0.025,
            child: LeatherCover(profile: profile),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: ribbonTop,
          child: Center(
            child: Transform.rotate(
              angle: 0.04,
              child: _Ribbon(
                width: story ? 332 : 300,
                text: data.isEmpty
                    ? context.tr('share.cover.ready')
                    : context.tr(
                        data.visited.isNotEmpty
                            ? 'share.cover.countries'
                            : 'share.cover.stamps',
                        count: data.headlineCount,
                      ),
              ),
            ),
          ),
        ),
        if (story && home != null)
          Positioned(
            left: 24,
            right: 24,
            top: 556,
            child: Center(
              child: Text(
                context.tr(
                  'share.cover.issuedIn',
                  args: {'city': home.toUpperCase()},
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _label(
                  11,
                  Colors.white.withValues(alpha: 0.85),
                  ls: 3.4,
                ),
              ),
            ),
          ),
        Positioned(
          left: 24,
          right: 24,
          bottom: story ? 14 : 8,
          child: const _Watermark(color: Colors.white),
        ),
      ],
    );
  }
}

class _Ribbon extends StatelessWidget {
  final double width;
  final String text;
  const _Ribbon({required this.width, required this.text});

  @override
  Widget build(BuildContext context) {
    const h = 54.0;
    return SizedBox(
      width: width,
      height: h,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _RibbonPainter()),
          Padding(
            padding: const EdgeInsets.only(left: 40, right: 40, bottom: 11),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  maxLines: 1,
                  style: _anton(21, _cream, ls: 2.2, h: 1.0).copyWith(
                    shadows: const [
                      Shadow(
                        color: Color(0x66000000),
                        offset: Offset(0, 1),
                        blurRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RibbonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final tail = 34.0;
    final bodyH = h * 0.8;
    const dark = Color(0xFF7E1E1A);
    // Drop shadow
    canvas.drawRect(
      Rect.fromLTWH(tail, 5, w - tail * 2, bodyH),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    // Tails behind
    final left = Path()
      ..moveTo(0, h * 0.2)
      ..lineTo(tail + 6, h * 0.2)
      ..lineTo(tail + 6, h)
      ..lineTo(0, h)
      ..lineTo(tail * 0.45, h * 0.6)
      ..close();
    final right = Path()
      ..moveTo(w, h * 0.2)
      ..lineTo(w - tail - 6, h * 0.2)
      ..lineTo(w - tail - 6, h)
      ..lineTo(w, h)
      ..lineTo(w - tail * 0.45, h * 0.6)
      ..close();
    final tailPaint = Paint()..color = dark;
    canvas.drawPath(left, tailPaint);
    canvas.drawPath(right, tailPaint);
    // Folds
    final foldPaint = Paint()..color = const Color(0xFF4A100F);
    canvas.drawPath(
      Path()
        ..moveTo(tail, bodyH)
        ..lineTo(tail + 8, bodyH)
        ..lineTo(tail + 8, h)
        ..close(),
      foldPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - tail, bodyH)
        ..lineTo(w - tail - 8, bodyH)
        ..lineTo(w - tail - 8, h)
        ..close(),
      foldPaint,
    );
    // Body
    final body = Rect.fromLTWH(tail, 0, w - tail * 2, bodyH);
    canvas.drawRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD8473B), Color(0xFFB02A2A), Color(0xFF8E1F1F)],
        ).createShader(body),
    );
    // Satin sheen
    canvas.drawRect(
      Rect.fromLTWH(tail, bodyH * 0.12, body.width, bodyH * 0.16),
      Paint()..color = Colors.white.withValues(alpha: 0.12),
    );
    // Stitching
    final st = Paint()
      ..color = _cream.withValues(alpha: 0.65)
      ..strokeWidth = 0.9;
    for (final y in [4.5, bodyH - 4.5]) {
      var x = tail + 6;
      while (x < w - tail - 6) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), st);
        x += 8;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Strips accents so names are MRZ-safe (BERMÚDEZ -> BERMUDEZ).
String _ascii(String s) {
  const from = 'ÁÀÄÂÉÈËÊÍÌÏÎÓÒÖÔÚÙÜÛÑÇáàäâéèëêíìïîóòöôúùüûñç';
  const to = 'AAAAEEEEIIIIOOOOUUUUNCaaaaeeeeiiiioooouuuunc';
  return s.split('').map((c) {
    final i = from.indexOf(c);
    return i < 0 ? c : to[i];
  }).join();
}
