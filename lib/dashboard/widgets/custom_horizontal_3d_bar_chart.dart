import 'dart:math' as math;
import 'package:flutter/material.dart';

class CustomHorizontal3DBarChart extends StatelessWidget {
  final List<String> labels;
  final List<double> values; // percentages 0-100

  const CustomHorizontal3DBarChart({
    super.key,
    required this.labels,
    required this.values,
  });

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty || values.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    // X Axis Labels (0, 20, 40, 60, 80, 100)
    final List<int> xAxisLabels = [0, 20, 40, 60, 80, 100];

    return LayoutBuilder(
      builder: (context, constraints) {
        final double chartWidth = constraints.maxWidth - 80; // 80px left padding for Y labels
        final int count = labels.length;
        
        // Calculate dynamic height based on number of items
        final double minHeightPerItem = 45.0;
        final double calculatedHeight = count * minHeightPerItem;
        // Make sure we add room for X-axis labels at the top (e.g. 30px)
        final double finalHeight = math.max(constraints.maxHeight, calculatedHeight + 40);

        return SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: SizedBox(
            height: finalHeight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // X Axis Labels Row (Top)
                Padding(
                  padding: const EdgeInsets.only(left: 100, bottom: 8),
                  child: SizedBox(
                    height: 20,
                    width: constraints.maxWidth - 100 - 40, // 100 left padding, 40 text padding on right
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: xAxisLabels
                          .map(
                            (label) => Text(
                              label.toString(),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
                
                // Chart Area & Y Axis Labels
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Y Axis Labels
                      SizedBox(
                        width: 90,
                        height: finalHeight - 30, // subtract top X-axis header
                        child: CustomPaint(
                          painter: _YAxisLabelsPainter(
                            labels: labels,
                            itemHeight: (finalHeight - 30) / count,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Chart Area
                      Expanded(
                        child: SizedBox(
                          height: finalHeight - 30, // Explicitly provide height
                          child: CustomPaint(
                            painter: _HorizontalBarChartPainter(
                              labels: labels,
                              values: values,
                              chartWidth: chartWidth,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _YAxisLabelsPainter extends CustomPainter {
  final List<String> labels;
  final double itemHeight;

  _YAxisLabelsPainter({
    required this.labels,
    required this.itemHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < labels.length; i++) {
      final double y = i * itemHeight + (itemHeight / 2);
      
      final TextSpan span = TextSpan(
        text: labels[i],
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.black87,
        ),
      );

      final TextPainter tp = TextPainter(
        text: span,
        textAlign: TextAlign.right,
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '...',
      );

      tp.layout(maxWidth: size.width);
      
      // Right align text
      final double x = size.width - tp.width;
      tp.paint(canvas, Offset(x, y - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _YAxisLabelsPainter oldDelegate) {
    return oldDelegate.labels != labels || oldDelegate.itemHeight != itemHeight;
  }
}

class _HorizontalBarChartPainter extends CustomPainter {
  final List<String> labels;
  final List<double> values;
  final double chartWidth;

  // Rich distinct colors for sports
  static const List<Color> _palette = [
    Color(0xFF328B78), // Deep Green
    Color(0xFFC74C7A), // Deep Pink
    Color(0xFF4A5FC1), // Royal Blue
    Color(0xFFB58032), // Golden Brown
    Color(0xFF47A5A0), // Teal
    Color(0xFF6B55CA), // Purple
    Color(0xFFD6736A), // Coral
    Color(0xFF237DB6), // Cerulean
    Color(0xFF277242), // Forest Green
    Color(0xFF7A4A25), // Brown
  ];

  _HorizontalBarChartPainter({
    required this.labels,
    required this.values,
    required this.chartWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (labels.isEmpty) return;

    final double width = size.width;
    final double height = size.height;
    final int count = labels.length;
    final double itemHeight = height / count;
    
    // Bar thickness constraints
    double barHeight = itemHeight * 0.45; 
    if (barHeight > 24.0) barHeight = 24.0;
    if (barHeight < 12.0) barHeight = 12.0;

    // Draw alternating horizontal stripes
    for (int i = 0; i < count; i++) {
      final Color stripeColor = i % 2 == 0 ? Colors.white.withValues(alpha: 0.1) : Colors.transparent;
      final Rect stripeRect = Rect.fromLTRB(0, i * itemHeight, width, (i + 1) * itemHeight);
      canvas.drawRect(stripeRect, Paint()..color = stripeColor..style = PaintingStyle.fill);
    }

    // Reserve 40px of width for the text so it never clips off the screen
    final double graphWidth = width - 40;

    // Draw vertical dashed grid lines (0, 20, 40, 60, 80, 100)
    final Paint gridPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    for (int i = 0; i <= 5; i++) {
      final double x = (graphWidth / 5) * i;
      _drawDashedLine(canvas, Offset(x, 0), Offset(x, height), gridPaint);
    }

    for (int i = 0; i < count; i++) {
      final double value = values[i];
      // Cap at 100% just in case
      final double percentage = value > 100 ? 100 : value;
      
      final double startY = (i * itemHeight) + (itemHeight / 2) - (barHeight / 2);
      final double bottomY = startY + barHeight;
      
      final double startX = 0.0;
      
      // Calculate filled width
      double endXFilled = graphWidth * (percentage / 100.0);
      if (endXFilled < 10.0 && percentage > 0) endXFilled = 10.0;

      // 0. Draw Empty White Blur Background (0 to 100%)
      final RRect emptyRRect = RRect.fromLTRBR(
        startX, startY, startX + graphWidth, bottomY,
        Radius.circular(barHeight / 2)
      );
      final Paint emptyPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.4)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(emptyRRect, emptyPaint);

      final Color baseColor = _palette[i % _palette.length];
      final Color topColor = HSLColor.fromColor(baseColor).withLightness(
        math.min(1.0, HSLColor.fromColor(baseColor).lightness + 0.15)
      ).toColor(); // Lighter top reflection
      final Color shadowColor = HSLColor.fromColor(baseColor).withLightness(
        math.max(0, HSLColor.fromColor(baseColor).lightness - 0.20)
      ).toColor(); // Darker bottom

      if (percentage > 0) {
        // Draw Drop Shadow
        final RRect shadowRRect = RRect.fromLTRBR(
          startX, startY + 5, endXFilled, bottomY + 5,
          Radius.circular(barHeight / 2)
        );
        canvas.drawRRect(shadowRRect, Paint()..color = Colors.black.withValues(alpha: 0.2)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));

        // Draw Capsule
        final RRect barRRect = RRect.fromLTRBR(
          startX, startY, endXFilled, bottomY,
          Radius.circular(barHeight / 2)
        );

        final Paint barPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [topColor, baseColor, shadowColor],
            stops: const [0.0, 0.4, 1.0],
          ).createShader(Rect.fromLTRB(startX, startY, endXFilled, bottomY))
          ..style = PaintingStyle.fill;
        
        canvas.drawRRect(barRRect, barPaint);
      }

      // 2. Draw Percentage Text
      final String percentStr = '${percentage.toStringAsFixed(0)}%';
      final TextSpan span = TextSpan(
        text: percentStr,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
      );

      final TextPainter tp = TextPainter(
        text: span,
        textAlign: TextAlign.left,
        textDirection: TextDirection.ltr,
      );

      tp.layout();
      
      // Position right after the filled bar
      final double textX = percentage > 0 ? endXFilled + 6 : startX + 6;
      final double textY = startY + (barHeight / 2) - (tp.height / 2);
      tp.paint(canvas, Offset(textX, textY));
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const double dashWidth = 4.0;
    const double dashSpace = 4.0;
    double startY = p1.dy;
    while (startY < p2.dy) {
      canvas.drawLine(
        Offset(p1.dx, startY),
        Offset(p1.dx, startY + dashWidth),
        paint,
      );
      startY += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _HorizontalBarChartPainter oldDelegate) {
    return oldDelegate.labels != labels ||
        oldDelegate.values != values ||
        oldDelegate.chartWidth != chartWidth;
  }
}
