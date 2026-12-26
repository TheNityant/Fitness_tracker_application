import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'design.dart';

/// A slow, subtle drift that pauses when motion is reduced or the app is hidden.
class AmbientStars extends StatefulWidget {
  const AmbientStars({super.key});
  @override
  State<AmbientStars> createState() => _AmbientStarsState();
}

class _AmbientStarsState extends State<AmbientStars>
    with WidgetsBindingObserver {
  Timer? timer;
  bool reduced = false, active = true;
  int ticks = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduced = MediaQuery.disableAnimationsOf(context);
    _update();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    active = state == AppLifecycleState.resumed;
    _update();
  }

  void _update() {
    if (reduced || !active) {
      timer?.cancel();
      timer = null;
      return;
    }
    timer ??= Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (mounted) setState(() => ticks++);
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _Stars(reduced ? 0 : ticks / 10, accent(context)),
        ),
      ),
    ),
  );
}

class _Stars extends CustomPainter {
  final double time;
  final Color color;
  _Stars(this.time, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);
    for (var i = 0; i < 16; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = .6 + random.nextDouble() * .7;
      final alpha = .09 + random.nextDouble() * .08;
      final drift = math.sin(time * .18 + i) * 3;
      final shimmer = .75 + .25 * math.sin(time * .5 + i);
      canvas.drawCircle(
        Offset(x, y + drift),
        radius,
        Paint()..color = color.withValues(alpha: alpha * shimmer),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Stars old) =>
      old.time != time || old.color != color;
}
