import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

class ListFieldsHeader extends StatelessWidget {
  final String leftTitle;
  final String rightTitle;
  final Color? backgroundColor;
  final Gradient? gradient;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  const ListFieldsHeader({
    super.key,
    this.leftTitle = 'Fields',
    this.rightTitle = 'Details',
    this.backgroundColor,
    this.gradient = AppTheme.darkNavyGradient,
    this.margin = const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
    this.padding = const EdgeInsets.symmetric(vertical: 7.0),
    this.borderRadius = 8.0,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Container(
        decoration: BoxDecoration(
          color: gradient == null
              ? (backgroundColor ?? AppTheme.changePasswordBtn)
              : null,
          gradient: gradient,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: AppTheme.white, width: 1),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: padding,
                  child: Text(
                    leftTitle,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              Container(width: 1, color: Colors.white.withOpacity(0.6)),
              Expanded(
                child: Padding(
                  padding: padding,
                  child: Text(
                    rightTitle,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
