import 'package:flutter/material.dart';

/// Generic background widget using [imagePath] as a full-cover background.
/// Drop it anywhere — full-screen pages, rounded-top sheets, or inner sections.
///
/// Usage (full-screen, e.g. clubs / court pages):
/// ```dart
/// AppBackground(child: myScrollView)
/// ```
///
/// Usage (rounded-top card, e.g. onboarding sheet):
/// ```dart
/// AppBackground(
///   borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
///   boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -5))],
///   child: myContent,
/// )
/// ```
class AppBackground extends StatelessWidget {
  const AppBackground({
    super.key,
    required this.child,
    this.imagePath = 'assets/images/landing_bg.jpg',
    this.imageOpacity = 0.5,
    this.overlayColor,
    this.borderRadius,
    this.boxShadow,
  });

  final Widget child;

  /// Asset path for the background image.
  final String imagePath;

  /// Opacity applied to the background image (0.0 – 1.0).
  final double imageOpacity;

  /// Optional translucent colour layered between the image and [child].
  /// Useful for darkening/lightening the image for contrast.
  final Color? overlayColor;

  /// Optional border radius (e.g. rounded-top-only for sheet-style usage).
  final BorderRadius? borderRadius;

  /// Optional shadows drawn around the container.
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.zero,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: boxShadow,
          image: DecorationImage(
            image: AssetImage(imagePath),
            fit: BoxFit.cover,
            opacity: imageOpacity,
          ),
        ),
        child: overlayColor != null
            ? Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(color: overlayColor),
                    ),
                  ),
                  child,
                ],
              )
            : child,
      ),
    );
  }
}