import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/dashboard_provider.dart';
import '../../core/theme/app_theme.dart';
import 'custom_3d_donut_chart.dart';
import 'dashboard_error_widget.dart';

class GlobalSubscribersWidget extends ConsumerWidget {
  const GlobalSubscribersWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscribersAsync = ref.watch(globalSubscribersProvider);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.dashboardWidgetGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: subscribersAsync.when(
        data: (data) {
          if (data == null || data.roles.isEmpty) {
            return const SizedBox(
              height: 350,
              child: Center(child: Text('No data available')),
            );
          }

          // Define exact colors for roles matching the design
          final Map<String, Color> roleColors = {
            'members': const Color(0xFF9172F4), // Purple
            'clubs': const Color(0xFFF98E8E), // Pink/Red
            'coaches': const Color(0xFF38C5E4), // Light Blue
            'freelancers': const Color(0xFFFDB441), // Orange
            'merchandisers': const Color(0xFF6785F8), // Blue
            'corporates': const Color(0xFF7DDE9C), // Green
          };

          // Filter out roles with 0 count
          final activeRoles = data.roles.where((r) => r.count > 0).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    child: Text(
                      'Global Subscribers',
                      style: TextStyle(
                        fontSize: 16, // Reduced from 20
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2C3E50),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ), // Reduced padding
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFF204838),
                          width: 2.5,
                        ), // Added green border matching image
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Total Subscribers ',
                              style: TextStyle(
                                fontSize: 11, // Reduced from 14
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2C3E50),
                              ),
                            ),
                            Text(
                              '${data.totalSubscribers}',
                              style: const TextStyle(
                                fontSize: 13, // Reduced from 16
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF2C3E50),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              // Content Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 3D Donut Chart
                  Expanded(
                    flex: 18, // Make pie chart even bigger
                    child: SizedBox(
                      height: 350, // Increased from 300
                      child: Custom3DDonutChart(
                        roles: activeRoles,
                        colors: roleColors,
                        totalSubscribers: data.totalSubscribers,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Legend
                  Expanded(
                    flex: 8, // Make legend smaller
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: activeRoles.map((roleData) {
                        String label = roleData.role;
                        // Format label capitalization
                        if (label.toLowerCase() == 'corporates') {
                          label = 'Corporate\nProviding Health\nBenefits';
                        } else {
                          label = label[0].toUpperCase() + label.substring(1);
                        }

                        // Default color if missing
                        final Color color =
                            roleColors[roleData.role.toLowerCase()] ??
                            Colors.grey;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 10, // Reduced from 14
                                height: 10, // Reduced from 14
                                margin: const EdgeInsets.only(top: 2),
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1.0,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.1,
                                      ),
                                      blurRadius: 2,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  label,
                                  style: const TextStyle(
                                    fontSize: 10, // Reduced from 11
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black87,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          );
        },
        loading: () => const SizedBox(
          height: 350,
          child: Center(
            child: CircularProgressIndicator(color: AppTheme.onboardingActiveNavy),
          ),
        ),
        error: (error, stack) => DashboardErrorWidget(
          error: error,
          height: 350,
          title: 'Unable to Load Subscribers',
          onRetry: () => ref.invalidate(globalSubscribersProvider),
        ),
      ),
    );
  }
}
