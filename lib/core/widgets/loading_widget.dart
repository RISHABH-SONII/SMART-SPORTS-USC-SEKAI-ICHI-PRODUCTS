import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

class _GradientRingPainter extends CustomPainter {
  final Color baseColor;
  final double strokeWidth;

  _GradientRingPainter(this.baseColor, {this.strokeWidth = 6.0});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0.0, 0.0, size.width, size.height);

    // 2. Draw the sweeping gradient arc
    final gradient = SweepGradient(
      colors: [
        baseColor.withOpacity(0.0), // Pure alpha transparent, no black tint!
        baseColor.withOpacity(0.5),
        baseColor,
      ],
      stops: const [0.0, 0.5, 1.0],
    );

    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    // Draw almost full circle so the rounded cap covers the transparent start seamlessly
    canvas.drawArc(rect, 0.0, math.pi * 1.95, false, paint);
  }

  @override
  bool shouldRepaint(covariant _GradientRingPainter oldDelegate) {
    return oldDelegate.baseColor != baseColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class ThemeRotatingLoader extends StatefulWidget {
  final double size;
  final double strokeWidth;

  const ThemeRotatingLoader({
    super.key,
    this.size = 60,
    this.strokeWidth = 6.0,
  });

  @override
  State<ThemeRotatingLoader> createState() => _ThemeRotatingLoaderState();
}

class _ThemeRotatingLoaderState extends State<ThemeRotatingLoader>
    with TickerProviderStateMixin {
  late AnimationController _rotationController;
  late AnimationController _colorController;
  late Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1), // Fast, energetic rotation
    )..repeat();

    _colorController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3), // Smooth color cycle
    )..repeat();

    _colorAnimation = TweenSequence<Color?>([
      TweenSequenceItem(
        weight: 1.0,
        tween: ColorTween(
          begin: AppTheme.onboardingActiveNavy,
          end: AppTheme.courtLinkBlue,
        ),
      ),
      TweenSequenceItem(
        weight: 1.0,
        tween: ColorTween(
          begin: AppTheme.courtLinkBlue,
          end: AppTheme.courtActiveTrack,
        ),
      ),
      TweenSequenceItem(
        weight: 1.0,
        tween: ColorTween(
          begin: AppTheme.courtActiveTrack,
          end: AppTheme.onboardingActiveNavy,
        ),
      ),
    ]).animate(_colorController);
  }

  @override
  void dispose() {
    _rotationController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_rotationController, _colorController]),
      builder: (context, child) {
        final currentColor = _colorAnimation.value ?? AppTheme.courtLinkBlue;

        return RotationTransition(
          turns: _rotationController,
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(
              painter: _GradientRingPainter(
                currentColor,
                strokeWidth: widget.strokeWidth,
              ),
            ),
          ),
        );
      },
    );
  }
}

typedef LoadingWidget = ThemeRotatingLoader;
typedef _ThemeRotatingLoader = ThemeRotatingLoader;

class AppLoader {
  /// Call this before starting a backend process.
  static void show(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      barrierColor: Colors.black.withOpacity(0.3), // Standard dimming
      builder: (BuildContext context) {
        return PopScope(
          canPop: false, // Prevents closing the loader with the back button
          child: Center(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient:
                    AppTheme.onboardingCardGradient, // Restore theme background
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withAlpha(150),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const ThemeRotatingLoader(),
            ),
          ),
        );
      },
    );
  }

  /// Call this when the backend process is complete.
  static void hide(BuildContext context) {
    Navigator.of(context, rootNavigator: true).pop();
  }
}
