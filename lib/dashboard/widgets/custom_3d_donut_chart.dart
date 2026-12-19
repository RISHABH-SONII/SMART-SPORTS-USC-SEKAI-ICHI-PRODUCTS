import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/global_subscribers_response.dart';

class Custom3DDonutChart extends StatelessWidget {
  final List<GlobalSubscriberRole> roles;
  final Map<String, Color> colors;
  final int totalSubscribers;

  const Custom3DDonutChart({
    super.key,
    required this.roles,
    required this.colors,
    required this.totalSubscribers,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DonutChartPainter(
        roles: roles,
        colors: colors,
        totalSubscribers: totalSubscribers,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final List<GlobalSubscriberRole> roles;
  final Map<String, Color> colors;
  final int totalSubscribers;

  _DonutChartPainter({
    required this.roles,
    required this.colors,
    required this.totalSubscribers,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (roles.isEmpty) return;

    final double width = size.width;
    final double height = size.height;

    // Scale for 3D perspective (closer to 1.0 means more circular)
    final double perspective = 0.85; // Increased from 0.65

    final double outerRadius = math.min(width, height) / 2 * 0.95;
    final double innerRadius = outerRadius * 0.45;
    final double thickness = 25.0; // The 3D depth

    final Offset center = Offset(width / 2, height / 2 - thickness / 2);

    double startAngle = -math.pi / 2; // Start at top

    // Calculate total percentage for safe iteration (should be close to 100)
    double totalPercentage = roles.fold(
      0,
      (sum, role) => sum + role.percentage,
    );
    if (totalPercentage == 0) totalPercentage = 1;

    // 1. Draw the bottom rim (3D depth)
    for (var i = 0; i < roles.length; i++) {
      final role = roles[i];
      final sweepAngle = (role.percentage / totalPercentage) * 2 * math.pi;
      final Color baseColor = colors[role.role.toLowerCase()] ?? Colors.grey;

      // Make rim color slightly darker
      final Color rimColor = HSLColor.fromColor(baseColor)
          .withLightness(
            math.max(0, HSLColor.fromColor(baseColor).lightness - 0.15),
          )
          .toColor();

      _draw3DSliceRim(
        canvas: canvas,
        center: center,
        radius: outerRadius,
        innerRadius: innerRadius,
        startAngle: startAngle,
        sweepAngle: sweepAngle,
        perspective: perspective,
        thickness: thickness,
        color: rimColor,
      );

      startAngle += sweepAngle;
    }

    // Reset start angle for top layer
    startAngle = -math.pi / 2;

    // 2. Draw the top flat slices and labels
    for (var i = 0; i < roles.length; i++) {
      final role = roles[i];
      final sweepAngle = (role.percentage / totalPercentage) * 2 * math.pi;
      final Color color = colors[role.role.toLowerCase()] ?? Colors.grey;

      // Draw top slice
      _drawTopSlice(
        canvas: canvas,
        center: center,
        radius: outerRadius,
        innerRadius: innerRadius,
        startAngle: startAngle,
        sweepAngle: sweepAngle,
        perspective: perspective,
        color: color,
      );

      // Draw Labels
      _drawSliceLabel(
        canvas: canvas,
        center: center,
        radius: outerRadius,
        innerRadius: innerRadius,
        startAngle: startAngle,
        sweepAngle: sweepAngle,
        perspective: perspective,
        role: role,
      );

      startAngle += sweepAngle;
    }

    // 3. Draw Inner Hole shadow for depth
    final Path innerHolePath = Path();
    innerHolePath.addOval(
      Rect.fromCenter(
        center: center,
        width: innerRadius * 2,
        height: innerRadius * 2 * perspective,
      ),
    );
    // Fill inner hole with the background green to cover the rims passing underneath
    final Paint innerHolePaint = Paint()
      ..color = const Color(0xFFC7EBC6)
      ..style = PaintingStyle.fill;
    canvas.drawPath(innerHolePath, innerHolePaint);

    // Draw the 3D depth of the inner hole
    final Path innerRimPath = Path();
    innerRimPath.addArc(
      Rect.fromCenter(
        center: center,
        width: innerRadius * 2,
        height: innerRadius * 2 * perspective,
      ),
      0,
      math.pi, // Top half
    );
    innerRimPath.lineTo(center.dx - innerRadius, center.dy + thickness);
    innerRimPath.addArc(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + thickness),
        width: innerRadius * 2,
        height: innerRadius * 2 * perspective,
      ),
      math.pi,
      -math.pi,
    );
    innerRimPath.close();

    final Paint innerRimPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;

    canvas.drawPath(innerRimPath, innerRimPaint);

    // 4. Draw central total subscribers text
    final TextPainter totalPainter = TextPainter(
      text: TextSpan(
        text: '$totalSubscribers',
        style: const TextStyle(
          fontSize: 40,
          fontWeight: FontWeight.w800,
          color: Color(0xFF1E293B),
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    totalPainter.layout();

    // Draw in the center, slightly shifted down by thickness to look anchored in the hole
    final Offset totalPos = Offset(
      center.dx - totalPainter.width / 2,
      center.dy + (thickness / 2) - totalPainter.height / 2,
    );
    totalPainter.paint(canvas, totalPos);
  }

  void _draw3DSliceRim({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required double innerRadius,
    required double startAngle,
    required double sweepAngle,
    required double perspective,
    required double thickness,
    required Color color,
  }) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // We only need to draw rims for angles that are visible in the bottom half.
    // To simplify and avoid gaps, we can draw a cylindrical section for each slice.

    final Path path = Path();

    // Top arc outer
    path.addArc(
      Rect.fromCenter(
        center: center,
        width: radius * 2,
        height: radius * 2 * perspective,
      ),
      startAngle,
      sweepAngle,
    );

    // Line down from end angle outer
    final double endAngle = startAngle + sweepAngle;
    final double endX = center.dx + radius * math.cos(endAngle);
    final double endY = center.dy + radius * math.sin(endAngle) * perspective;
    path.lineTo(endX, endY + thickness);

    // Bottom arc outer
    path.arcTo(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + thickness),
        width: radius * 2,
        height: radius * 2 * perspective,
      ),
      endAngle,
      -sweepAngle,
      false,
    );

    // Line up from start angle outer
    final double startX = center.dx + radius * math.cos(startAngle);
    final double startY =
        center.dy + radius * math.sin(startAngle) * perspective;
    path.lineTo(startX, startY);

    canvas.drawPath(path, paint);
  }

  void _drawTopSlice({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required double innerRadius,
    required double startAngle,
    required double sweepAngle,
    required double perspective,
    required Color color,
  }) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final Path path = Path();

    // Outer arc
    path.addArc(
      Rect.fromCenter(
        center: center,
        width: radius * 2,
        height: radius * 2 * perspective,
      ),
      startAngle,
      sweepAngle,
    );

    // Line to inner arc
    final double endAngle = startAngle + sweepAngle;
    final double innerEndX = center.dx + innerRadius * math.cos(endAngle);
    final double innerEndY =
        center.dy + innerRadius * math.sin(endAngle) * perspective;
    path.lineTo(innerEndX, innerEndY);

    // Inner arc
    path.arcTo(
      Rect.fromCenter(
        center: center,
        width: innerRadius * 2,
        height: innerRadius * 2 * perspective,
      ),
      endAngle,
      -sweepAngle,
      false,
    );

    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawSliceLabel({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required double innerRadius,
    required double startAngle,
    required double sweepAngle,
    required double perspective,
    required GlobalSubscriberRole role,
  }) {
    final double midAngle = startAngle + (sweepAngle / 2);
    // Radius position for text (between inner and outer)
    final double labelRadius = innerRadius + (radius - innerRadius) * 0.55;

    final double lx = center.dx + labelRadius * math.cos(midAngle);
    final double ly =
        center.dy + labelRadius * math.sin(midAngle) * perspective;

    String labelName = role.role;
    if (labelName.toLowerCase() == 'corporates') {
      labelName = 'Corporate Providing\nHealth Benefits';
    } else {
      labelName = labelName[0].toUpperCase() + labelName.substring(1);
    }

    final int percentInt = role.percentage.round();

    final TextSpan span = TextSpan(
      children: [
        TextSpan(
          text: '$labelName\n',
          style: const TextStyle(
            fontSize: 11, // Increased from 7.5
            fontWeight: FontWeight.w700,
            color: Colors.black87,
            height: 1.1,
          ),
        ),
        TextSpan(
          text: '${role.count}      ($percentInt%)',
          style: const TextStyle(
            fontSize: 10, // Increased from 9
            fontWeight: FontWeight.w800,
            color: Colors.black87,
          ),
        ),
      ],
    );

    final TextPainter tp = TextPainter(
      text: span,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );
    tp.layout(maxWidth: (radius - innerRadius) * 1.5);

    final Offset textPos = Offset(lx - tp.width / 2, ly - tp.height / 2);
    tp.paint(canvas, textPos);
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.totalSubscribers != totalSubscribers ||
        oldDelegate.roles != roles ||
        oldDelegate.colors != colors;
  }
}
