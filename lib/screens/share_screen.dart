import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/passport_store.dart';
import '../widgets/globe.dart';
import '../widgets/share_cards.dart';
import '../widgets/ui/ui.dart';

/// Compartir (mock 08): night backdrop, tilted live card on top, cream panel
/// with design / format / privacy options and the coral share pill. Builds a
/// PNG of the card (1080 px wide) and hands it to the system share sheet.
/// Everything happens on this device: the PNG goes to the temp folder and is
/// passed to the OS, nothing is uploaded.
class ShareScreen extends StatefulWidget {
  const ShareScreen({super.key});

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  final GlobalKey _cardKey = GlobalKey();
  ShareDesign _design = ShareDesign.globe;
  ShareFormat _format = ShareFormat.story;
  bool _name = true;
  bool _home = false; // privacy first: opt in to showing the home city
  bool _ready = false;
  bool _busy = false;
  String? _errorKey; // l10n key
  (double, double)? _focus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
  }

  Future<void> _prepare() async {
    try {
      final store = context.read<PassportStore>();
      final focus = await ShareCardData.computeFocus(
          store.visitedCodes, store.trips);
      await GlobeController.preload();
      if (!mounted) return;
      setState(() {
        _focus = focus;
        _ready = true;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _errorKey = 'share.error.prepare');
      }
    }
  }

  ShareCardData _data(PassportStore s) => ShareCardData(
        profile: s.profile,
        trips: s.trips,
        visited: s.visitedCodes,
        showName: _name,
        showHome: _home && s.profile.hasHome,
        focus: _focus,
      );

  /// Renders the card boundary to PNG bytes at 1080 px wide.
  Future<Uint8List> _render() async {
    await GoogleFonts.pendingFonts();
    await GlobeController.preload();
    // Let late font loads relayout, then wait for a settled, painted frame.
    for (var i = 0; i < 3; i++) {
      await WidgetsBinding.instance.endOfFrame;
    }
    RenderRepaintBoundary? b;
    for (var i = 0; i < 6; i++) {
      b = _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (b != null && !b.debugNeedsPaint) break;
      await WidgetsBinding.instance.endOfFrame;
    }
    if (b == null) throw StateError('card not mounted');
    final ratio = 1080 / kShareCardWidth; // 3.0
    final ui.Image img = await b.toImage(pixelRatio: ratio);
    try {
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      if (bd == null) throw StateError('png encode failed');
      return bd.buffer.asUint8List();
    } finally {
      img.dispose();
    }
  }

  Future<File> _writeTemp(Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    // Remove earlier exports so the temp folder doesn't fill up.
    try {
      for (final f in dir.listSync()) {
        if (f is File && f.path.contains('travel-passport-')) f.deleteSync();
      }
    } catch (_) {}
    final f = File(
        '${dir.path}/travel-passport-${_design.name}-${_format.slug}-${DateTime.now().millisecondsSinceEpoch}.png');
    return f.writeAsBytes(bytes, flush: true);
  }

  Future<void> _share(BuildContext buttonContext) async {
    if (_busy) return;
    final box = buttonContext.findRenderObject() as RenderBox?;
    Rect? origin;
    if (box != null && box.hasSize) {
      origin = box.localToGlobal(Offset.zero) & box.size;
    }
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    try {
      final bytes = await _render();
      final file = await _writeTemp(bytes);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        sharePositionOrigin: origin,
      ));
    } catch (e) {
      debugPrint('share failed: $e');
      if (mounted) {
        setState(() => _errorKey = 'share.error.share');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PassportStore>();
    final data = _data(store);
    return Scaffold(
      backgroundColor: AppColors.night,
      body: NightBackdrop(
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(builder: (context, c) {
            final compact = c.maxHeight < 640;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      RoundIconButton(AppIconName.back,
                          semanticLabel: context.tr('common.back'),
                          onPressed: () => Navigator.of(context).maybePop()),
                      Semantics(
                        header: true,
                        child: Text(context.tr('share.title'),
                            style: AppType.display(22, color: AppColors.paperCream, spacing: 2)),
                      ),
                      const SizedBox(width: 44),
                    ],
                  ),
                ),
                Expanded(child: _preview(data)),
                _panel(store, compact),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _preview(ShareCardData data) {
    final w = kShareCardWidth, h = _format.height;
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 10, 40, 16),
      child: Center(
        child: !_ready
            ? Text(
                context.tr(_errorKey ?? 'share.preparing').toUpperCase(),
                textAlign: TextAlign.center,
                style: AppType.mono(11, color: AppColors.onNightMuted, spacing: 2),
              )
            : Transform.rotate(
                angle: -0.025,
                child: AspectRatio(
                  aspectRatio: w / h,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: const [
                        BoxShadow(color: Color(0xAA000000), blurRadius: 40, offset: Offset(0, 20)),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: SizedBox(
                          width: w,
                          height: h,
                          child: RepaintBoundary(
                            key: _cardKey,
                            child: ShareCard(design: _design, format: _format, data: data),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _panel(PassportStore store, bool compact) {
    final hasHome = store.profile.hasHome;
    final gap = compact ? 10.0 : 14.0;
    final rowH = compact ? 40.0 : 44.0;
    final bottom = MediaQuery.of(context).padding.bottom;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.paperCream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, -6))],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        child: Stack(children: [
          const Positioned.fill(
              child: RepaintBoundary(child: CustomPaint(painter: PaperTexturePainter()))),
          Padding(
            padding: EdgeInsets.fromLTRB(20, compact ? 14 : 18, 20, bottom > 0 ? bottom : 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionLabel(context.tr('share.design')),
                const SizedBox(height: 8),
                Row(children: [
                  for (final (d, icon, key) in const [
                    (ShareDesign.globe, AppIconName.globe, 'share.design.globe'),
                    (ShareDesign.stamps, AppIconName.stamp, 'share.design.stamps'),
                    (ShareDesign.cover, AppIconName.passport, 'share.design.cover'),
                  ]) ...[
                    Expanded(
                      child: _DesignButton(
                        icon: icon,
                        label: context.tr(key),
                        selected: _design == d,
                        height: rowH,
                        onTap: () => setState(() => _design = d),
                      ),
                    ),
                    if (d != ShareDesign.cover) const SizedBox(width: 8),
                  ],
                ]),
                SizedBox(height: gap),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SectionLabel(context.tr('share.format')),
                    Flexible(
                      child: SegmentedPill<ShareFormat>(
                        options: [
                          (ShareFormat.story, context.tr('share.format.story')),
                          (ShareFormat.square, context.tr('share.format.square')),
                        ],
                        value: _format,
                        onChanged: (v) => setState(() => _format = v),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: gap - 4),
                _CheckRow(
                  label: context.tr('share.showName'),
                  checked: _name,
                  height: rowH,
                  onTap: () => setState(() => _name = !_name),
                ),
                _CheckRow(
                  label: context.tr('share.showHome'),
                  checked: _home && hasHome,
                  enabled: hasHome,
                  height: rowH,
                  onTap: () => setState(() => _home = !_home),
                ),
                Container(
                  padding: const EdgeInsets.only(top: 10),
                  decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: Color(0x1A1E2447)))),
                  child: Row(children: [
                    const AppIcon(AppIconName.lock, size: 16, color: AppColors.labelInk),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(context.tr('share.privacy'),
                          style: AppType.body(13,
                              color: AppColors.labelInk, weight: FontWeight.w500)),
                    ),
                  ]),
                ),
                SizedBox(height: gap),
                if (_errorKey != null && _ready)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(context.tr(_errorKey!),
                        style: AppType.body(12.5, color: AppColors.stampRed)),
                  ),
                Builder(
                  builder: (btnCtx) => PillButton(
                    _busy
                        ? context.tr('share.busy')
                        : (_errorKey != null && _ready
                            ? context.tr('common.retry')
                            : context.tr('share.cta')),
                    leadingIcon: AppIconName.share,
                    onPressed: (_ready && !_busy) ? () => _share(btnCtx) : null,
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _DesignButton extends StatelessWidget {
  final AppIconName icon;
  final String label;
  final bool selected;
  final double height;
  final VoidCallback onTap;
  const _DesignButton(
      {required this.icon,
      required this.label,
      required this.selected,
      required this.height,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.paperCream : AppColors.ink;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: height,
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: selected ? null : Border.all(color: const Color(0x331E2447), width: 1.5),
        ),
        alignment: Alignment.center,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          AppIcon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(label,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.label(13, color: fg, spacing: 0)),
          ),
        ]),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  final String label;
  final bool checked;
  final bool enabled;
  final double height;
  final VoidCallback onTap;
  const _CheckRow(
      {required this.label,
      required this.checked,
      required this.onTap,
      required this.height,
      this.enabled = true});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: checked,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onTap();
              }
            : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: Container(
            height: height,
            decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0x1A1E2447)))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: ExcludeSemantics(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.body(15)),
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: checked ? AppColors.ink : Colors.transparent,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: AppColors.ink, width: 1.8),
                  ),
                  child: checked
                      ? const Center(
                          child: AppIcon(AppIconName.check,
                              size: 14, color: AppColors.paperCream, strokeWidth: 2.6))
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
