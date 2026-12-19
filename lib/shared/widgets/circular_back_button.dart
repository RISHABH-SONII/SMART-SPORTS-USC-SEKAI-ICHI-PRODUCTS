import 'package:flutter/material.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

class CircularBackButton extends StatelessWidget {
  final VoidCallback? onTap;
  final IconData icon;
  final double size;
  final double iconSize;
  final double borderWidth;

  const CircularBackButton({
    super.key,
    this.onTap,
    this.icon = Icons.chevron_left,
    this.size = 32,
    this.iconSize = 18,
    this.borderWidth = 2,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? () => Navigator.of(context).pop(),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppTheme.collapseArrowGradient,
          border: Border.all(
            color: Colors.white,
            width: borderWidth,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Icon(
            icon,
            color: Colors.black,
            size: iconSize,
          ),
        ),
      ),
    );
  }
}
