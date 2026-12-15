import 'dart:math' as math;
import 'package:flutter/material.dart';

class Custom3DBarChart extends StatelessWidget {
  final List<String> labels;
  final List<int> values;
  final int maxValue;
  final Color? frontColor;
  final Color? sideColor;
  final Color? topColor;
  final String yAxisPrefix;
  final String yAxisTitle;
  final double xAxisLabelRotation;

  const Custom3DBarChart({
    super.key,
    required this.labels,
    required this.values,
    required this.maxValue,
    this.frontColor,
    this.sideColor,
    this.topColor,
    this.yAxisPrefix = '',
    this.yAxisTitle = 'Events',
    this.xAxisLabelRotation = -math.pi / 2,
  });

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty || values.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final double effectiveMaxY = maxValue > 0 ? ((maxValue / 100).ceil() * 100.0) : 500.0;
    if (effectiveMaxY < 50) return const Center(child: Text('Insufficient scale'));
    
    final int step = (effectiveMaxY / 5).ceil();
    final List<int> yAxisLabels = List.generate(
      6,
      (index) => index * step,
    ).reversed.toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final double chartHeight = constraints.maxHeight - 80; // 80px for X labels
        
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Y Axis title
            SizedBox(
              height: chartHeight,
              width: 20,
              child: RotatedBox(
                quarterTurns: 3,
                child: Center(
                  child: Text(
                    yAxisTitle,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
            ),
            // Y Axis Labels
            SizedBox(
              width: 45,
              height: chartHeight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: yAxisLabels
                    .map(
                      (label) => Text(
                        '$yAxisPrefix$label',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.visible,
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(width: 8),
            // Chart Area
            Expanded(
              child: LayoutBuilder(
                builder: (context, chartConstraints) {
                  final int count = labels.length;
                  final double minWidthPerItem = 40.0;
                  final double calculatedWidth = count * minWidthPerItem;
                  final double finalWidth = math.max(chartConstraints.maxWidth, calculatedWidth);

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: finalWidth,
                      height: constraints.maxHeight,
                      child: CustomPaint(
                        painter: _BarChartPainter(
                          labels: labels,
                          values: values,
                          maxY: effectiveMaxY,
                          yAxisSteps: 5,
                          chartHeight: chartHeight,
                          frontColor: frontColor,
                          sideColor: sideColor,
                          topColor: topColor,
                          xAxisLabelRotation: xAxisLabelRotation,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BarChartPainter extends CustomPainter {
  final List<String> labels;
  final List<int> values;
  final double maxY;
  final int yAxisSteps;
  final double chartHeight;
  final Color? frontColor;
  final Color? sideColor;
  final Color? topColor;
  final double xAxisLabelRotation;

  _BarChartPainter({
    required this.labels,
    required this.values,
    required this.maxY,
    required this.yAxisSteps,
    required this.chartHeight,
    this.frontColor,
    this.sideColor,
    this.topColor,
    this.xAxisLabelRotation = -math.pi / 2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (labels.isEmpty) return;

    final double width = size.width;
    
    // Draw horizontal dashed grid lines
    final Paint gridPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final double stepHeight = chartHeight / yAxisSteps;
    for (int i = 0; i <= yAxisSteps; i++) {
      final double y = i * stepHeight;
      _drawDashedLine(canvas, Offset(0, y), Offset(width, y), gridPaint);
    }

    // Determine bar sizing
    // Each bar group needs some space. We use an offset logic to align labels correctly.
    final int count = labels.length;
    // Limit bar width
    double totalAvailableWidth = width - 20; // 20px padding at end
    double barWidth = (totalAvailableWidth / count) * 0.4; // 40% of allocated space
    if (barWidth > 24.0) barWidth = 24.0; // Max width
    if (barWidth < 10.0) barWidth = 10.0; // Min width

    final double spacing = (totalAvailableWidth - (barWidth * count)) / count;

    // Define Colors
    final Color fColor = frontColor ?? const Color(0xFF67B5E8); // Base blue
    final Color sColor = sideColor ?? const Color(0xFF4291C8); // Darker blue
    final Color tColor = topColor ?? const Color(0xFF0F5A8F); // Top face darkest blue

    // Empty container colors
    final Color emptyFrontColor = Colors.white.withValues(alpha: 0.35);
    final Color emptySideColor = Colors.white.withValues(alpha: 0.45);
    final Color emptyTopColor = Colors.white.withValues(alpha: 0.6);

    // Precalculate depth for 3D
    final double depthX = barWidth * 0.4;
    final double depthY = barWidth * 0.4;

    for (int i = 0; i < count; i++) {
      final double value = values[i].toDouble();
      
      // Prevent completely flat bars
      double scaledHeight = (value / maxY) * chartHeight;
      if (scaledHeight < 5 && value > 0) scaledHeight = 5;
      
      final double startX = (spacing / 2) + i * (barWidth + spacing);
      final double startY = chartHeight - scaledHeight;
      final double bottomY = chartHeight;
      
      // To ensure the 3D top face doesn't cross the 0.0 (max line),
      // we must start topY at depthY so the back edge of the top face touches 0.0.
      final double topY = depthY;

      // 0. Draw Empty Container First
      // Empty Side Face
      final Path emptySidePath = Path();
      emptySidePath.moveTo(startX + barWidth, topY);
      emptySidePath.lineTo(startX + barWidth + depthX, topY - depthY);
      emptySidePath.lineTo(startX + barWidth + depthX, bottomY - depthY);
      emptySidePath.lineTo(startX + barWidth, bottomY);
      emptySidePath.close();
      canvas.drawPath(emptySidePath, Paint()..color = emptySideColor..style = PaintingStyle.fill);

      // Empty Top Face
      final Path emptyTopPath = Path();
      emptyTopPath.moveTo(startX, topY);
      emptyTopPath.lineTo(startX + depthX, topY - depthY);
      emptyTopPath.lineTo(startX + barWidth + depthX, topY - depthY);
      emptyTopPath.lineTo(startX + barWidth, topY);
      emptyTopPath.close();
      canvas.drawPath(emptyTopPath, Paint()..color = emptyTopColor..style = PaintingStyle.fill);

      // Empty Front Face
      final Rect emptyFrontRect = Rect.fromLTRB(startX, topY, startX + barWidth, bottomY);
      canvas.drawRect(emptyFrontRect, Paint()..color = emptyFrontColor..style = PaintingStyle.fill);

      if (value > 0) {
        // 1. Draw Side Face (Right)
        final Path sidePath = Path();
        sidePath.moveTo(startX + barWidth, startY);
        sidePath.lineTo(startX + barWidth + depthX, startY - depthY);
        sidePath.lineTo(startX + barWidth + depthX, bottomY - depthY);
        sidePath.lineTo(startX + barWidth, bottomY);
        sidePath.close();
        
        final Paint sidePaint = Paint()
          ..color = sColor
          ..style = PaintingStyle.fill;
        canvas.drawPath(sidePath, sidePaint);

        // 2. Draw Top Face
        final Path topPath = Path();
        topPath.moveTo(startX, startY);
        topPath.lineTo(startX + depthX, startY - depthY);
        topPath.lineTo(startX + barWidth + depthX, startY - depthY);
        topPath.lineTo(startX + barWidth, startY);
        topPath.close();

        final Paint topPaint = Paint()
          ..color = tColor
          ..style = PaintingStyle.fill;
        canvas.drawPath(topPath, topPaint);

        // 3. Draw Front Face
        final Rect frontRect = Rect.fromLTRB(startX, startY, startX + barWidth, bottomY);
        final Paint frontPaint = Paint()
          ..color = fColor
          ..style = PaintingStyle.fill;
        canvas.drawRect(frontRect, frontPaint);
      }

      // Draw Label
      _drawRotatedLabel(
        canvas: canvas,
        text: labels[i],
        // Align label center horizontally with the bar
        x: startX + barWidth / 2,
        y: chartHeight + 10, // 10px below chart
        maxWidth: 70,
      );
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const double dashWidth = 4.0;
    const double dashSpace = 4.0;
    double startX = p1.dx;
    while (startX < p2.dx) {
      canvas.drawLine(
        Offset(startX, p1.dy),
        Offset(startX + dashWidth, p1.dy),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  void _drawRotatedLabel({
    required Canvas canvas,
    required String text,
    required double x,
    required double y,
    required double maxWidth,
  }) {
    final TextSpan span = TextSpan(
      text: text,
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
      maxLines: 1,
      ellipsis: '...',
    );

    tp.layout(maxWidth: maxWidth);

    canvas.save();
    // Translate to center point below the bar
    canvas.translate(x, y);
    // Rotate by provided angle
    canvas.rotate(xAxisLabelRotation);
    // Offset the text so it aligns neatly
    // Since it's rotated, the text draws along the new X axis.
    // We want the end of the text to be near the bar, so we offset by -tp.width
    // and horizontally center it relative to the bar by offsetting by -tp.height / 2
    canvas.translate(-tp.width, -tp.height / 2);
    tp.paint(canvas, Offset.zero);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) {
    return oldDelegate.labels != labels ||
        oldDelegate.values != values ||
        oldDelegate.maxY != maxY;
  }
}
