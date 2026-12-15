import 'package:flutter/material.dart';

import '../../core/images/images.dart';

class SocialRow extends StatelessWidget {
  const SocialRow({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final buttonGap = totalWidth < 280 ? 4.0 : 6.0;
        final iconTextGap = totalWidth < 320 ? 4.0 : 5.0;
        final fontSize = totalWidth < 290 ? 11.0 : (totalWidth < 340 ? 11.5 : 12.0);
        final iconSize = totalWidth < 290 ? 15.0 : 16.0;

        Widget btn(Widget iconWidget, String label) => Expanded(
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFD6E4F0),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  iconWidget,
                  SizedBox(width: iconTextGap),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF233547),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        return Row(
          children: [
            btn(Image.asset(Images.googleIcon, width: iconSize, height: iconSize), 'Google'),
            SizedBox(width: buttonGap),
            btn(Icon(Icons.apple, color: Colors.black, size: iconSize), 'Apple'),
            SizedBox(width: buttonGap),
            btn(Image.asset(Images.facebookIcon, height: iconSize, fit: BoxFit.contain), 'Facebook'),
          ],
        );
      },
    );
  }
}
