import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bookings/services/reservation_timer_manager.dart';

import '../../core/services/deep_link_service.dart';

import '../../core/services/permission_service.dart';
import '../../core/services/storage_service.dart';
import '../../onboarding/providers/onboarding_provider.dart';
import '../../onboarding/screens/onboarding_screen.dart';
import '../providers/auth_provider.dart';
import '../utils/role_registration_router.dart';
import 'auth_shell/auth_shell.dart';



/// Splash screen that checks authentication status and navigates accordingly.
///
/// Navigation logic:
/// - Not authenticated → AuthShell (sign-in)
/// - Authenticated, registration incomplete → AuthShell (sign-in)
///   After sign-in, SignInPage handles resume routing to the correct step.
/// - Authenticated, registration complete → Dashboard
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Request location & notification permission asynchronously without blocking startup flow
      _requestInitialPermissions();
      _checkAuthAndNavigate();
    });
  }

  Future<void> _requestInitialPermissions() async {
    try {
      await PermissionService().requestAppPermissions();
    } catch (e) {
      debugPrint('SplashScreen: Error in initial permission request: $e');
    }
  }

  Future<void> _checkAuthAndNavigate({bool bypassDelay = false}) async {
    // Release any slots from a previous session that crashed or was killed before payment
    ReservationTimerManager().checkAndReleasePendingReservations();

    if (!bypassDelay) {
      await Future.delayed(const Duration(milliseconds: 3000));
    }
    if (!mounted) return;

    final hasSeenOnboarding =
        await StorageService().getBool(onboardingStorageKey) ?? false;

    final authState = ref.read(authStateProvider);

    // Auth state still initialising — retry
    if (authState.isLoading) {
      await Future.delayed(const Duration(milliseconds: 1000));
      if (!mounted) return;
      _checkAuthAndNavigate(bypassDelay: true);
      return;
    }

    // Server is down / undergoing maintenance - block navigation
    if (authState.isServerError) {
      return;
    }

    // If they haven't seen onboarding and are not authenticated
    if (!hasSeenOnboarding && (!authState.isAuthenticated || authState.user == null)) {
      _goToOnboarding();
      return;
    }

    // Not authenticated → sign-in
    if (!authState.isAuthenticated || authState.user == null) {
      _goToSignIn();
      return;
    }

    final user = authState.user!;

    // Resolve destination screen based on user role and step requirements:
    // - 3-step roles (corporate, coach, freelancer): step 2 -> CommonMembershipPlan, step >= 3 -> OnboardingScreen
    // - 4-step roles (club, member, merchandiser): step 2 -> sub-details, step 3 -> CommonMembershipPlan, step >= 4 -> OnboardingScreen
    final targetRoute = await RoleRegistrationRouter.resolveRoute(user: user);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => targetRoute),
    );
    DeepLinkService().markSplashCompleted();
  }


  void _goToSignIn() {
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const AuthShell()));
    DeepLinkService().markSplashCompleted();
  }

  void _goToOnboarding() {
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const OnboardingScreen(initialCategoryIndex: 1)));
    DeepLinkService().markSplashCompleted();
  }


  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isServerError = authState.isServerError;

    ref.listen(authStateProvider, (previous, next) {
      if (!next.isLoading && !next.isServerError && previous?.isServerError == true) {
        _checkAuthAndNavigate(bypassDelay: true);
      }
    });

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E293B), Color(0xFF334155)],
          ),
        ),
        child: Center(
          child: isServerError
              ? _buildServerErrorOverlay(context)
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5E6C0),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(4.0),
                        child: Image.asset(
                          'assets/images/app_icon.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Universal Sport Connect (USC)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Match, Play, Repeat',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: 48),
                    const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      strokeWidth: 3,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildServerErrorOverlay(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isChecking = authState.isLoading;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.dns_rounded, size: 64, color: Colors.amber),
            ),
            const SizedBox(height: 24),
            const Text(
              'Server Unavailable',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'We are unable to connect to the server. It might be undergoing maintenance or temporarily down.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Colors.white.withValues(alpha: 0.7),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: isChecking
                    ? null
                    : () async {
                        ref.read(authStateProvider.notifier).state = AuthState.loading();
                        await ref.read(authStateProvider.notifier).checkAuthStatus();
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF5E6C0),
                  foregroundColor: const Color(0xFF1E293B),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  elevation: 2,
                  padding: EdgeInsets.symmetric(vertical: 0.0),
                ),
                child: isChecking
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1E293B)),
                        ),
                      )
                    : const Text(
                        'Retry Connection',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
