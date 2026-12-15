import 'package:flutter/material.dart';

class RulerPainter extends CustomPainter {
  final double trackPadding;
  final Color color;
  final Color labelColor;

  RulerPainter({
    required this.trackPadding,
    required this.color,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;

    final trackWidth = size.width - (trackPadding * 2);
    const int divisions = 10;
    const int majorEvery = 2; // every 2nd tick (i.e. 0,10,20...) is major

    for (int i = 0; i <= divisions; i++) {
      final x = trackPadding + (i / divisions) * trackWidth;
      final isMajor = i % majorEvery == 0;
      final tickHeight = isMajor ? 6.0 : 4.0;

      canvas.drawLine(Offset(x, 0), Offset(x, tickHeight), paint);

      if (isMajor) {
        final value = i * 5;
        final tp = TextPainter(
          text: TextSpan(
            text: '$value',
            style: TextStyle(
              fontSize: 10,
              color: labelColor,
              fontWeight: FontWeight.w500,
              fontFamily: 'Poppins',
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        tp.paint(canvas, Offset(x - tp.width / 2, tickHeight + 4));
      }
    }
  }

  @override
  bool shouldRepaint(RulerPainter old) => old.trackPadding != trackPadding;
}
