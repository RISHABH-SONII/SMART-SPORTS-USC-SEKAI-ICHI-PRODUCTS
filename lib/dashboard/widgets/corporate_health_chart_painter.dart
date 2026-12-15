import 'package:flutter/material.dart';

class CorporateHealthChartGridPainter extends CustomPainter {
  final Color lineColor;

  CorporateHealthChartGridPainter({
    required this.lineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0; // Thicker lines

    // Draw 6 vertical dashed lines at 0%, 20%, 40%, 60%, 80%, 100%
    final int lineCount = 6;
    final double stepX = size.width / (lineCount - 1);
    
    const double dashWidth = 6.0;
    const double dashSpace = 4.0;

    for (int i = 0; i < lineCount; i++) {
      final double x = i * stepX;
      double startY = 0.0;
      while (startY < size.height) {
        canvas.drawLine(
          Offset(x, startY),
          Offset(x, startY + dashWidth),
          paint,
        );
        startY += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CorporateHealthChartGridPainter oldDelegate) {
    return oldDelegate.lineColor != lineColor;
  }
}
