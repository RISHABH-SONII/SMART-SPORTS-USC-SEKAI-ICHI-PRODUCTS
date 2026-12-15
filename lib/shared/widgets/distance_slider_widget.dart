import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

class DistanceSliderWidget extends StatefulWidget {
  final RangeValues distanceRange;
  final ValueChanged<RangeValues> onChanged;
  final ValueChanged<RangeValues>? onChangeEnd;
  final double min;
  final double max;
  final int divisions;

  const DistanceSliderWidget({
    super.key,
    required this.distanceRange,
    required this.onChanged,
    this.onChangeEnd,
    this.min = 0,
    this.max = 500,
    this.divisions = 500,
  });

  @override
  State<DistanceSliderWidget> createState() => _DistanceSliderWidgetState();
}

class _DistanceSliderWidgetState extends State<DistanceSliderWidget> {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0),
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: 'Distance Range ',
                  style: GoogleFonts.poppins(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                TextSpan(
                  text: '(In Miles)',
                  style: GoogleFonts.poppins(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 8.h),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF1E2E43), width: 0.8),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final double rangeSpan = widget.max - widget.min;
              final double startFraction = rangeSpan > 0
                  ? (widget.distanceRange.start - widget.min) / rangeSpan
                  : 0.0;
              final double endFraction = rangeSpan > 0
                  ? (widget.distanceRange.end - widget.min) / rangeSpan
                  : 0.0;

              final double trackWidth = width - 40;
              final double startX = 20 + startFraction * trackWidth;
              final double endX = 20 + endFraction * trackWidth;

              return Column(
                children: [
                  SizedBox(
                    height: 25,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: startX - 16,
                          top: 0,
                          child: _SliderTooltip(
                            label: '${widget.distanceRange.start.round()}',
                          ),
                        ),
                        Positioned(
                          left: endX - 16,
                          top: 0,
                          child: _SliderTooltip(
                            label: '${widget.distanceRange.end.round()}',
                          ),
                        ),
                      ],
                    ),
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: const Color(0xFF007BFF),
                      inactiveTrackColor: const Color(0xFFE1F0FF),
                      activeTickMarkColor: Colors.transparent,
                      inactiveTickMarkColor: Colors.transparent,
                      trackHeight: 3.0,
                      thumbColor: Colors.white,
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 16.0),
                      rangeThumbShape: const RoundRangeSliderThumbShape(
                        enabledThumbRadius: 8.0,
                        elevation: 2,
                        pressedElevation: 4,
                      ),
                      overlayColor: const Color(0xFF007BFF).withValues(alpha: 0.1),
                      showValueIndicator: ShowValueIndicator.never,
                    ),
                    child: RangeSlider(
                      values: widget.distanceRange,
                      min: widget.min,
                      max: widget.max,
                      divisions: widget.divisions,
                      onChanged: widget.onChanged,
                      onChangeEnd: widget.onChangeEnd,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(11, (index) {
                        final isLabel = index % 2 == 0;
                        final double fraction = index / 10;
                        final double val = widget.min + fraction * rangeSpan;
                        final labelValue = val.round();
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 0.8,
                              height: 4,
                              color: const Color(0xFF94A3B8),
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              height: 12,
                              child: isLabel
                                  ? Text(
                                      '$labelValue',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        color: Color(0xFF64748B),
                                      ),
                                    )
                                  : const SizedBox(width: 4),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SliderTooltip extends StatelessWidget {
  final String label;
  const _SliderTooltip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFF007BFF),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        CustomPaint(
          size: const Size(6, 4),
          painter: _TrianglePainter(color: const Color(0xFF007BFF)),
        ),
      ],
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final Color color;
  _TrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width / 2, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
