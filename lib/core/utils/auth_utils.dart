import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../../auth/screens/auth_shell/auth_shell.dart';
import '../../courts/providers/branch_sports_provider.dart';
import '../../courts/providers/club_courts_provider.dart';
import '../../courts/providers/court_schedule_provider.dart';
import '../widgets/loading_widget.dart';

/// Utility class for authentication-related operations
class AuthUtils {
  static bool _isLoggingOut = false;

  static Future<bool?> _showLogoutConfirmation(BuildContext context) async {
    if (_isLoggingOut) return false;
    _isLoggingOut = true;
    
    try {
      final result = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) {
          final size = MediaQuery.of(dialogContext).size;
          final dialogWidth = size.width * 0.85;
          final buttonWidth = size.width * 0.32;
          final buttonHeight = size.height * 0.055 > 45.0 ? size.height * 0.055 : 45.0;

          return Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: dialogWidth,
              constraints: const BoxConstraints(maxWidth: 400),
              padding: EdgeInsets.symmetric(
                horizontal: size.width * 0.05, 
                vertical: size.height * 0.03,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFCBDDF0), Color(0xFFC3F3F7)],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withAlpha(150), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(40),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Inner Content Box
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(100),
                      border: Border.all(color: Colors.black.withAlpha(30), width: 0.5),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Are you sure you want to log out\nof your account?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                        height: 1.4,
                      ),
                    ),
                  ),
                  SizedBox(height: size.height * 0.03),
                  
                  // Buttons Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Cancel Button
                      Container(
                        width: buttonWidth,
                        height: buttonHeight,
                        constraints: const BoxConstraints(maxWidth: 140),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.white, Color(0xFFACC2DA)],
                          ),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(40),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(30),
                            onTap: () => Navigator.of(dialogContext).pop(false),
                            child: const Center(
                              child: Text(
                                'Cancel',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: size.width * 0.04),
                      // Confirm Button
                      Container(
                        width: buttonWidth,
                        height: buttonHeight,
                        constraints: const BoxConstraints(maxWidth: 140),
                        decoration: BoxDecoration(
                          color: const Color(0xFF22284F), // Dark Navy
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(40),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(30),
                            onTap: () => Navigator.of(dialogContext).pop(true),
                            child: const Center(
                              child: Text(
                                'Log Out',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
      
      return result;
    } finally {
      _isLoggingOut = false;
    }
  }

  /// Handle logout when WidgetRef is available
  static Future<void> handleLogout(BuildContext context, WidgetRef ref) async {
    final shouldLogout = await _showLogoutConfirmation(context);
    if (shouldLogout != true) return;

    if (context.mounted) AppLoader.show(context);
    try {
      // Logout API + clear token
      await ref.read(authStateProvider.notifier).signOut();

      // 🔴 Clear Riverpod providers
      ref.invalidate(branchSportsProvider);
      ref.invalidate(clubCourtsProvider);
      ref.invalidate(courtScheduleProvider);
    } catch (_) {
      // Ignore API errors, proceed to clear local screen
    } finally {
      if (context.mounted) {
        AppLoader.hide(context);
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthShell()),
          (route) => false,
        );
      }
    }
  }

  /// Handle logout when only context is available
  static Future<void> handleLogoutFromContext(BuildContext context) async {
    final shouldLogout = await _showLogoutConfirmation(context);
    if (shouldLogout != true) return;

    if (context.mounted) AppLoader.show(context);
    try {
      final container = ProviderScope.containerOf(context);

      await container.read(authStateProvider.notifier).signOut();

      // 🔴 Clear Riverpod providers
      container.invalidate(branchSportsProvider);
      container.invalidate(clubCourtsProvider);
      container.invalidate(courtScheduleProvider);
    } catch (_) {
      // Ignore API errors, proceed to clear local screen
    } finally {
      if (context.mounted) {
        AppLoader.hide(context);
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthShell()),
          (route) => false,
        );
      }
    }
  }
}
