import 'package:flutter/material.dart';

class BranchTabsSelector extends StatelessWidget {
  const BranchTabsSelector({
    super.key,
    required this.branches,
    required this.selectedBranch,
    required this.onBranchChanged,
  });

  final List<String> branches;
  final String selectedBranch;
  final ValueChanged<String> onBranchChanged;

  @override
  Widget build(BuildContext context) {
    if (branches.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      color: Colors.transparent,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: List.generate(branches.length, (index) {
            final branchName = branches[index];
          final isSelected = selectedBranch == branchName;

          final Color activeColor = const Color(0xFF22284F);
          final Gradient inactiveGradient = const LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFBED4E3), Color(0xFF97BAD6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () => onBranchChanged(branchName),
                  child: Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? activeColor : null,
                      gradient: isSelected ? null : inactiveGradient,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      branchName,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF22284F),
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w600,
                        fontSize: 13,
                        fontFamily: 'Montserrat',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                SizedBox(
                  height: 12,
                  child: isSelected
                      ? CustomPaint(
                          painter: TabNubPainter(color: activeColor),
                          size: const Size(114, 12),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          );
        }),
      ),
    ),
    );
  }
}

class TabNubPainter extends CustomPainter {
  final Color? color;
  final Gradient? gradient;

  TabNubPainter({this.color, this.gradient});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    if (gradient != null) {
      paint.shader = gradient!.createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      );
    } else if (color != null) {
      paint.color = color!;
    }

    final path = Path();
    double concaveRadius = 12;

    path.moveTo(0, 0);

    path.quadraticBezierTo(concaveRadius, size.height / 2, 0, size.height);

    path.lineTo(size.width, size.height);

    path.quadraticBezierTo(
      size.width - concaveRadius,
      size.height / 2,
      size.width,
      0,
    );

    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
