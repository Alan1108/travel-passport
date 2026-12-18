import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Phone tilt from the accelerometer, shared by every [TiltBuilder].
///
/// The value is relative to how the phone is usually held: a slow-moving
/// baseline follows the resting angle, so only *changes* in angle move things.
/// `dx` > 0 when the right edge goes down, `dy` > 0 when the top goes away from
/// you (both clamped to -1..1). Without a sensor (simulator, desktop) it stays 0.
class Tilt {
  Tilt._();

  static final ValueNotifier<Offset> value = ValueNotifier(Offset.zero);

  static int _users = 0;
  static StreamSubscription<AccelerometerEvent>? _sub;
  static double _bx = 0, _by = 0, _sx = 0, _sy = 0;
  static bool _primed = false;

  static void attach() {
    if (_users++ > 0) return;
    _primed = false;
    try {
      _sub = accelerometerEventStream(
        samplingPeriod: SensorInterval.gameInterval,
      ).listen(_onEvent, onError: (_) {}, cancelOnError: false);
    } catch (_) {
      _sub = null;
    }
  }

  static void detach() {
    if (--_users > 0) return;
    _users = 0;
    _sub?.cancel();
    _sub = null;
    value.value = Offset.zero;
  }

  static void _onEvent(AccelerometerEvent e) {
    // Normalised gravity components (x: right, y: up the screen).
    final x = (-e.x / 9.81).clamp(-1.0, 1.0);
    final y = (e.y / 9.81).clamp(-1.0, 1.0);
    if (!_primed) {
      _bx = _sx = x;
      _by = _sy = y;
      _primed = true;
    }
    // Low-pass for smoothness, slow baseline for the resting angle.
    _sx += (x - _sx) * 0.14;
    _sy += (y - _sy) * 0.14;
    _bx += (x - _bx) * 0.004;
    _by += (y - _by) * 0.004;
    final dx = ((_sx - _bx) * 2.4).clamp(-1.0, 1.0);
    final dy = ((_sy - _by) * 2.4).clamp(-1.0, 1.0);
    value.value = Offset(dx, dy);
  }
}

/// Rebuilds [builder] with the current tilt while mounted. Does nothing (tilt
/// stays zero) when the system asks to reduce motion.
class TiltBuilder extends StatefulWidget {
  final Widget Function(BuildContext context, Offset tilt, Widget? child)
  builder;
  final Widget? child;
  const TiltBuilder({super.key, required this.builder, this.child});

  @override
  State<TiltBuilder> createState() => _TiltBuilderState();
}

class _TiltBuilderState extends State<TiltBuilder> {
  @override
  void initState() {
    super.initState();
    Tilt.attach();
  }

  @override
  void dispose() {
    Tilt.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    return ValueListenableBuilder<Offset>(
      valueListenable: Tilt.value,
      child: widget.child,
      builder: (context, t, child) =>
          widget.builder(context, still ? Offset.zero : t, child),
    );
  }
}
