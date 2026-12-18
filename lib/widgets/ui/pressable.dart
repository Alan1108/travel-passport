import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Tap target with a subtle scale-down press feedback (no Material ripple).
/// Internal helper of the ui kit; usable anywhere.
///
///   Pressable(onTap: () {}, child: Text('hi'))
class Pressable extends StatefulWidget {
  final VoidCallback? onTap;
  final Widget child;
  final String? semanticLabel;
  final bool haptic;
  const Pressable(
      {super.key,
      required this.onTap,
      required this.child,
      this.semanticLabel,
      this.haptic = false});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: enabled
            ? () {
                if (widget.haptic) HapticFeedback.selectionClick();
                widget.onTap!();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? 0.96 : 1,
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}
