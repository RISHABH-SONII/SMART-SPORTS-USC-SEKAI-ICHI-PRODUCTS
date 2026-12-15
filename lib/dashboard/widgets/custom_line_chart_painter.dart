import 'dart:math';
import 'package:flutter/material.dart';

class CustomLineChartPainter extends CustomPainter {
  final List<double> percentages;
  final Color lineColor;
  final Color dotColor;

  CustomLineChartPainter({
    required this.percentages,
    required this.lineColor,
    required this.dotColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (percentages.isEmpty) return;

    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final dotPaint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;

    // Use a fixed max Y or dynamic max Y? 
    // Usually percentages max is 100, but if all values are low, maybe we scale up to fit visually.
    // Let's use 100 as the maximum bounds, but if the max value is < 10, we can use 10, etc.
    double maxVal = percentages.reduce(max);
    if (maxVal < 10) {
      maxVal = 10;
    }
    if (maxVal < 50) {
      maxVal = 50;
    } else {
      maxVal = 100;
    }

    final double stepX = size.width / (percentages.length > 1 ? percentages.length - 1 : 1);
    
    final path = Path();
    List<Offset> points = [];

    for (int i = 0; i < percentages.length; i++) {
      final x = i * stepX;
      // Invert Y because canvas Y grows downwards
      final y = size.height - (size.height * (percentages[i] / maxVal));
      points.add(Offset(x, y));

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, linePaint);

    for (final point in points) {
      canvas.drawCircle(point, 4.0, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomLineChartPainter oldDelegate) {
    return oldDelegate.percentages != percentages ||
           oldDelegate.lineColor != lineColor;
  }
}
