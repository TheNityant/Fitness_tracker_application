import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'design.dart';

/// Sparse entrance motion; settles to a static field and never handles input.
class AmbientStars extends StatelessWidget {
  const AmbientStars({super.key});
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 1800),
          curve: Curves.easeOutCubic,
          builder: (context, phase, _) =>
              CustomPaint(painter: _Stars(phase, accent(context))),
        ),
      ),
    ),
  );
}

class _Stars extends CustomPainter {
  final double phase;
  final Color color;
  _Stars(this.phase, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);
    for (var i = 0; i < 16; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = .6 + random.nextDouble() * .7;
      final point = Offset(x, y + (1 - phase) * (4 + i % 4));
      canvas.drawCircle(
        point,
        radius,
        Paint()
          ..color = color.withValues(alpha: .09 + random.nextDouble() * .08),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Stars old) =>
      old.phase != phase || old.color != color;
}
