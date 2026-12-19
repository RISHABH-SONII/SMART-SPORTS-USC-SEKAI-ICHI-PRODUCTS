import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SectionHeaderWithLine extends StatelessWidget {
  final String title;
  final Color? lineColor;
  final Gradient? pillGradient;
  final Color? textColor;
  final EdgeInsetsGeometry padding;
  final double leftOffset;

  const SectionHeaderWithLine({
    super.key,
    required this.title,
    this.lineColor,
    this.pillGradient,
    this.textColor,
    this.padding = const EdgeInsets.only(top: 8, bottom: 12),
    this.leftOffset = 16.0,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveLineColor = lineColor ?? const Color(0xFF091638);
    final effectiveTextColor = textColor ?? const Color(0xFF091638);
    final effectiveGradient = pillGradient ??
        const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFC7E3F7),
            Color(0xFF90BEDE),
          ],
        );

    return Padding(
      padding: padding,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.centerLeft,
        children: [
          // Forces Stack to span full parent width
          const SizedBox(width: double.infinity, height: 34),

          // Full Width Edge-to-Edge Continuous Line
          Positioned(
            left: -24,
            right: -24,
            top: 0,
            bottom: 0,
            child: Center(
              child: Container(
                height: 2.5,
                color: effectiveLineColor,
              ),
            ),
          ),

          // Pill Header Button
          Positioned(
            left: leftOffset,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  children: [
                    Container(
                       padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        gradient: effectiveGradient,
                      ),
                      child: Text(
                        title,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: effectiveTextColor,
                        ),
                      ),
                    ),
                    // Inset Shadow Overlay (Inside 3D Shadow Effect)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFF4A7696).withValues(alpha: 0.5),
                              width: 1.2,
                            ),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.22),
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.10),
                              ],
                              stops: const [0.0, 0.45, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
