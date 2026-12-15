import 'package:flutter/material.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

/// A reusable, premium Coming Soon dialog that can be shown anywhere across the app.
class ComingSoonDialog extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final String buttonText;
  final Gradient gradient;
  final Color accentColor;
  final VoidCallback? onButtonPressed;

  const ComingSoonDialog({
    super.key,
    required this.title,
    this.description =
        'We are actively working on this feature. Stay tuned for upcoming updates!',
    this.icon = Icons.rocket_launch_rounded,
    this.buttonText = 'Got It',
    this.gradient = AppTheme.darkNavyGradient,
    this.accentColor = const Color(0xFF22284F),
    this.onButtonPressed,
  });

  /// Static helper to display the dialog with customized data
  static Future<void> show(
    BuildContext context, {
    required String title,
    String? description,
    IconData? icon,
    String buttonText = 'Got It',
    Gradient? gradient,
    Color? accentColor,
    VoidCallback? onButtonPressed,
    bool barrierDismissible = true,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (BuildContext dialogContext) {
        return ComingSoonDialog(
          title: title,
          description: description ??
              'We are actively working on this feature. Stay tuned for upcoming updates!',
          icon: icon ?? Icons.rocket_launch_rounded,
          buttonText: buttonText,
          gradient: gradient ?? AppTheme.darkNavyGradient,
          accentColor: accentColor ?? const Color(0xFF22284F),
          onButtonPressed:
              onButtonPressed ?? () => Navigator.of(dialogContext).pop(),
        );
      },
    );
  }

  /// Preset helper for "Users" coming soon
  static Future<void> showUsers(
    BuildContext context, {
    String title = 'Users - Coming Soon!',
    String description =
        'We are working on bringing you user management features directly within your dashboard. Stay tuned for upcoming feature releases!',
    IconData icon = Icons.group_outlined,
    Gradient? gradient,
    Color? accentColor,
  }) {
    return show(
      context,
      title: title,
      description: description,
      icon: icon,
      gradient: gradient,
      accentColor: accentColor,
    );
  }

  /// Preset helper for "Sponsorships" coming soon
  static Future<void> showSponsorships(
    BuildContext context, {
    String title = 'Sponsorships - Coming Soon!',
    String description =
        'We are working on bringing you sponsorship opportunities and collaboration management directly within your dashboard. Stay tuned for upcoming feature releases!',
    IconData icon = Icons.handshake_outlined,
    Gradient? gradient,
    Color? accentColor,
  }) {
    return show(
      context,
      title: title,
      description: description,
      icon: icon,
      gradient: gradient,
      accentColor: accentColor,
    );
  }

  /// Preset helper for "Events / Tournaments" coming soon
  static Future<void> showEvents(
    BuildContext context, {
    String title = 'Events & Tournaments - Coming Soon!',
    String description =
        'We are working on bringing you events and tournament management directly within your dashboard. Stay tuned for upcoming feature releases!',
    IconData icon = Icons.emoji_events_outlined,
    Gradient? gradient,
    Color? accentColor,
  }) {
    return show(
      context,
      title: title,
      description: description,
      icon: icon,
      gradient: gradient,
      accentColor: accentColor,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      elevation: 10,
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 26.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Icon Container with Gradient & Glow
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                gradient: gradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: 34,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),

            // Title
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                fontFamily: 'Montserrat',
                color: Color(0xFF1E293B),
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 12),

            // Description Body
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.45,
                fontFamily: 'Poppins',
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 24),

            // Action Button
            Container(
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(
                gradient: gradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: onButtonPressed ?? () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(double.infinity, 48),
                  alignment: Alignment.center,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  buttonText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Montserrat',
                    color: Colors.white,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
