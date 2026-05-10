import 'package:flutter/material.dart';
import 'dart:math';
import '../core/constants.dart';

class ProgressCircle extends StatelessWidget {
  final int dayCount;
  final double size;

  const ProgressCircle({super.key, required this.dayCount, this.size = 240});

  /// Progress fills after every 30-day milestone, cycling within 0-30 range
  double get _progress {
    final mod = dayCount % 30;
    return mod == 0 ? 1.0 : mod / 30.0;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: _progress,
          trackColor: Theme.of(context).brightness == Brightness.dark
              ? kBgCardLightDark
              : kBgCardLight,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$dayCount',
                style: TextStyle(
                  fontSize: size * 0.28,
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onSurface,
                  height: 1,
                  letterSpacing: -2,
                ),
              ),
              Text(
                'HARI',
                style: TextStyle(
                  fontSize: size * 0.07,
                  fontWeight: FontWeight.w700,
                  color: kAccentBlue,
                  letterSpacing: 4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  _RingPainter({required this.progress, required this.trackColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 16;
    const strokeWidth = 14.0;

    // Background track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    // Gradient arc
    final rect = Rect.fromCircle(center: center, radius: radius);
    final gradient = SweepGradient(
      colors: kRingGradient,
      startAngle: -pi / 2,
      endAngle: -pi / 2 + 2 * pi,
      tileMode: TileMode.clamp,
    );

    final arcPaint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * pi * progress;

    canvas.drawArc(rect, -pi / 2, sweepAngle, false, arcPaint);

    // Glow dot at end of arc
    if (progress > 0.01) {
      final endAngle = -pi / 2 + sweepAngle;
      final dotX = center.dx + radius * cos(endAngle);
      final dotY = center.dy + radius * sin(endAngle);

      final glowPaint = Paint()
        ..color = kAccentPurple.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(Offset(dotX, dotY), 10, glowPaint);

      final dotPaint = Paint()..color = kAccentPurple;
      canvas.drawCircle(Offset(dotX, dotY), 6, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}
