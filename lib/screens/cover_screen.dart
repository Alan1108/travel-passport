import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/passport_store.dart';
import '../widgets/leather_cover.dart';
import '../widgets/mat_background.dart';
import 'cover_editor_screen.dart';

class CoverScreen extends StatefulWidget {
  final VoidCallback onOpen;
  const CoverScreen({super.key, required this.onOpen});

  @override
  State<CoverScreen> createState() => _CoverScreenState();
}

class _CoverScreenState extends State<CoverScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
      vsync: this, duration: const Duration(seconds: 6))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PassportStore>();
    return Scaffold(
      backgroundColor: Colors.black,
      body: MatBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 28, 12, 56),
                  child: AnimatedBuilder(
                    animation: _idle,
                    builder: (context, child) {
                      final t = Curves.easeInOut.transform(_idle.value) * 2 - 1;
                      return Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0008)
                          ..translateByDouble(0, t * -6, 0, 1)
                          ..rotateX(t * 0.025)
                          ..rotateY(t * 0.035)
                          ..rotateZ(math.sin(t) * 0.006),
                        child: child,
                      );
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onOpen,
                      child: Semantics(
                        button: true,
                        label: 'Open passport',
                        child: Hero(
                          tag: 'passport-book',
                          child: LeatherCover(profile: store.profile),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 12,
                bottom: 8,
                child: _RoundButton(
                  icon: Icons.edit_outlined,
                  tooltip: 'Edit cover',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const CoverEditorScreen()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  const _RoundButton(
      {required this.icon, required this.tooltip, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.35),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white, size: 22),
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      ),
    );
  }
}
