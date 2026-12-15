import 'dart:math';
import 'package:flutter/material.dart';

class CustomRadialGaugePainter extends CustomPainter {
  final double percentage;
  final Color startColor;
  final Color endColor;
  final Color trackColor;

  CustomRadialGaugePainter({
    required this.percentage,
    required this.startColor,
    required this.endColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2;
    
    final strokeWidth = 16.0;

    final startAngle = pi * 0.85;
    final sweepAngle = pi * 1.3;

    // Draw the empty track with soft shadow/emboss
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius - (strokeWidth / 2));

    // Outer shadow for 3D effect
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    
    canvas.drawArc(
      rect.translate(2, 4),
      startAngle,
      sweepAngle,
      false,
      shadowPaint,
    );

    // Track
    canvas.drawArc(rect, startAngle, sweepAngle, false, trackPaint);

    // Draw the filled progress with gradient
    if (percentage > 0) {
      final progressSweep = sweepAngle * (percentage / 100);
      
      final gradientPaint = Paint()
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + sweepAngle,
          colors: [startColor, endColor],
          stops: const [0.0, 1.0],
          transform: GradientRotation(startAngle - pi/2),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      // The gradient has a glow or shadow
      final glowPaint = Paint()
        ..color = endColor.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
        
      canvas.drawArc(
        rect.translate(0, 2),
        startAngle,
        progressSweep,
        false,
        glowPaint,
      );

      canvas.drawArc(rect, startAngle, progressSweep, false, gradientPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomRadialGaugePainter oldDelegate) {
    return oldDelegate.percentage != percentage ||
           oldDelegate.startColor != startColor ||
           oldDelegate.endColor != endColor;
  }
}
