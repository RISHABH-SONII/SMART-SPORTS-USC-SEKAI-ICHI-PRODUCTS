import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../../onboarding/providers/landing_provider.dart';
import '../../role_specific/common/role_router.dart';
import 'role_sidebar_theme.dart';

class LocationBannerWidget extends ConsumerWidget {
  const LocationBannerWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(locationStateProvider);

    if (state.status == LocationStatus.granted ||
        state.status == LocationStatus.loading) {
      return const SizedBox.shrink();
    }

    final currentUser = ref.watch(currentUserProvider);
    final roleString = currentUser?.role;
    final role = roleString?.toUserRole() ?? UserRole.member;
    final theme = RoleSidebarThemes.of(role);

    // Extract the primary role identifying accent color from the theme's gradient.
    final baseColor = theme.background is LinearGradient
        ? (theme.background as LinearGradient).colors.last
        : const Color(0xFF30BE4C);

    String title;
    String description;
    String actionLabel;
    IconData icon;
    VoidCallback onAction;

    switch (state.status) {
      case LocationStatus.servicesDisabled:
      case LocationStatus.denied:
      case LocationStatus.deniedForever:
      case LocationStatus.error:
      default:
        title = 'Location Not Set';
        description =
            'Your location is not set. Please update your profile to include your address so we can show you the nearest sports clubs.';
        actionLabel = 'Update Profile';
        icon = Icons.location_off_rounded;
        onAction = () {
          // Navigate to profile or just dismiss.
        };
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: 0.05), // Soft accent tint background
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: baseColor.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: baseColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: baseColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF232534),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: Color(0xFF475569),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              // Primary Action
              Expanded(
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: theme.background,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: ElevatedButton.icon(
                    onPressed: onAction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        actionLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Retry / Refresh Check Action
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () => ref
                        .read(locationStateProvider.notifier)
                        .checkAndRequestLocation(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: baseColor,
                      side: BorderSide(color: baseColor, width: 1),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Retry Check',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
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
    );
  }
}
