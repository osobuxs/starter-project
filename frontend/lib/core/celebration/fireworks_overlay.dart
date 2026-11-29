import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A few minimalist firework bursts drawn over the screen once. Ignores
/// touches so the page stays usable while it plays.
class FireworksOverlay extends StatefulWidget {
  static const duration = Duration(seconds: 5);

  const FireworksOverlay({super.key});

  @override
  State<FireworksOverlay> createState() => _FireworksOverlayState();
}

class _FireworksOverlayState extends State<FireworksOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Burst> _bursts;

  @override
  void initState() {
    super.initState();
    final random = math.Random(7);
    const colors = [
      Color(0xFFFFC107),
      Color(0xFFE53935),
      Color(0xFF1E88E5),
      Color(0xFF43A047),
      Color(0xFF8E24AA),
    ];
    _bursts = List.generate(7, (i) {
      return _Burst(
        center: Offset(
          0.15 + random.nextDouble() * 0.7,
          0.12 + random.nextDouble() * 0.45,
        ),
        // Staggered so bursts keep popping during the whole celebration.
        start: i / 9,
        color: colors[i % colors.length],
        rays: 12 + random.nextInt(6),
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: FireworksOverlay.duration,
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _FireworksPainter(_bursts, _controller.value),
        ),
      ),
    );
  }
}

class _Burst {
  final Offset center; // Fraction of the screen size.
  final double start; // Fraction of the animation.
  final Color color;
  final int rays;

  const _Burst({
    required this.center,
    required this.start,
    required this.color,
    required this.rays,
  });
}

class _FireworksPainter extends CustomPainter {
  static const _burstLength = 0.3; // Fraction of the animation.

  final List<_Burst> bursts;
  final double progress;

  _FireworksPainter(this.bursts, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final maxRadius = size.shortestSide * 0.18;
    for (final burst in bursts) {
      final t = (progress - burst.start) / _burstLength;
      if (t <= 0 || t >= 1) continue;

      final eased = Curves.easeOutCubic.transform(t);
      final opacity = (1 - t).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = burst.color.withValues(alpha: opacity)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      final center = Offset(
        burst.center.dx * size.width,
        burst.center.dy * size.height,
      );

      for (var i = 0; i < burst.rays; i++) {
        final angle = 2 * math.pi * i / burst.rays;
        final direction = Offset(math.cos(angle), math.sin(angle));
        // Short streak trailing behind each spark, with a little gravity.
        final drop = Offset(0, maxRadius * 0.25 * t * t);
        final tip = center + direction * (maxRadius * eased) + drop;
        final tail =
            center + direction * (maxRadius * eased * 0.7) + drop * 0.8;
        canvas.drawLine(tail, tip, paint);
        canvas.drawCircle(tip, 2.2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_FireworksPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
