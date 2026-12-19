import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Centralized utility for showing consistent SnackBars across the entire application.
class SnackBarUtils {
  /// Default Navy Blue background color for success and info messages across the app
  static const Color navyColor = AppTheme.onboardingActiveNavy;

  static OverlayEntry? _activeOverlayEntry;
  static Timer? _overlayTimer;

  static void _removeOverlayEntry() {
    _overlayTimer?.cancel();
    _overlayTimer = null;
    if (_activeOverlayEntry?.mounted ?? false) {
      _activeOverlayEntry?.remove();
    }
    _activeOverlayEntry = null;
  }

  static void _showOverlayBanner(
    BuildContext context, {
    required String message,
    required Duration duration,
    required Color backgroundColor,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _removeOverlayEntry();

    final entry = OverlayEntry(
      builder: (overlayCtx) {
        final mediaQuery = MediaQuery.of(overlayCtx);
        final bottomOffset =
            mediaQuery.viewInsets.bottom + mediaQuery.padding.bottom + 16;
        return Positioned(
          left: 16,
          right: 16,
          bottom: bottomOffset,
          child: SafeArea(
            top: false,
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  message,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ),
          ),
        );
      },
    );

    _activeOverlayEntry = entry;
    overlay.insert(entry);
    _overlayTimer = Timer(duration, () {
      if (_activeOverlayEntry == entry) {
        _removeOverlayEntry();
      } else if (entry.mounted) {
        entry.remove();
      }
    });
  }

  static void _showSnackBar(
    BuildContext context, {
    required String message,
    required Duration duration,
    required Color backgroundColor,
  }) {
    if (!context.mounted) return;

    // Dialog/popup routes sit above the screen Scaffold; fall back to root Overlay
    // when the popup does not host its own Scaffold.
    final currentRoute = ModalRoute.of(context);
    final scaffoldState = Scaffold.maybeOf(context);
    final scaffoldRoute =
        scaffoldState != null ? ModalRoute.of(scaffoldState.context) : null;
    final bool isBehindPopup = currentRoute is PopupRoute &&
        (scaffoldRoute == null || scaffoldRoute != currentRoute);

    if (isBehindPopup) {
      _showOverlayBanner(
        context,
        message: message,
        duration: duration,
        backgroundColor: backgroundColor,
      );
      return;
    }

    _removeOverlayEntry();
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        duration: duration,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  /// Show success SnackBar with Navy Blue background color by default
  static void showSuccess(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
    Color? backgroundColor,
  }) {
    _showSnackBar(
      context,
      message: message,
      duration: duration,
      backgroundColor: backgroundColor ?? navyColor,
    );
  }

  /// Show error SnackBar with Red background color by default
  static void showError(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
    Color? backgroundColor,
  }) {
    _showSnackBar(
      context,
      message: message,
      duration: duration,
      backgroundColor: backgroundColor ?? Colors.red,
    );
  }

  /// Show warning/validation SnackBar with Orange background color by default
  static void showWarning(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
    Color? backgroundColor,
  }) {
    _showSnackBar(
      context,
      message: message,
      duration: duration,
      backgroundColor: backgroundColor ?? Colors.orange,
    );
  }

  /// Show info SnackBar with Navy Blue background color by default
  static void showInfo(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
    Color? backgroundColor,
  }) {
    _showSnackBar(
      context,
      message: message,
      duration: duration,
      backgroundColor: backgroundColor ?? navyColor,
    );
  }
}
