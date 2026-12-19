import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/dashboard_provider.dart';
import '../../core/theme/app_theme.dart';
import '../models/utilisation_response.dart';
import 'custom_radial_gauge_painter.dart';
import 'custom_line_chart_painter.dart';
import 'dashboard_error_widget.dart';

class UtilisationWidget extends ConsumerWidget {
  const UtilisationWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final utilisationAsync = ref.watch(utilisationProvider);

    return utilisationAsync.when(
      data: (data) {
        final courtCard = _buildCard(
          context: context,
          title: 'Courts',
          data: data.courtUtilisation,
          isCourt: true,
          ref: ref,
        );

        final coachCard = _buildCard(
          context: context,
          title: 'Coach',
          data: data.coachUtilisation,
          isCourt: false,
          ref: ref,
        );

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: courtCard),
            const SizedBox(width: 8),
            Expanded(child: coachCard),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.onboardingActiveNavy)),
      error: (e, s) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: AppTheme.dashboardWidgetGradient,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white, width: 3),
        ),
        child: DashboardErrorWidget(
          error: e,
          height: 220,
          title: 'Unable to Load Utilisation',
          onRetry: () => ref.invalidate(utilisationProvider),
        ),
      ),
    );
  }

  Widget _buildCard({
    required BuildContext context,
    required String title,
    required UtilisationData? data,
    required bool isCourt,
    required WidgetRef ref,
  }) {
    final average = data?.averageUtilisation ?? 0.0;
    final graphData = data?.graph ?? [];
    final percentages = graphData.map((e) => e.percentage).toList();

    final currentFilter = isCourt 
        ? ref.watch(utilisationCourtFilterProvider) 
        : ref.watch(utilisationCoachFilterProvider);

    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.dashboardWidgetGradient,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 3),
      ),
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2C4336),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _buildDropdown(context, currentFilter, isCourt, ref),
            ],
          ),
          const SizedBox(height: 16),
          Center(
            child: AspectRatio(
              aspectRatio: 1.5,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  CustomPaint(
                    size: Size.infinite,
                    painter: CustomRadialGaugePainter(
                      percentage: average,
                      startColor: isCourt ? const Color(0xFF1A2A3A) : const Color(0xFF1A1A3A),
                      endColor: isCourt ? const Color(0xFF2D6A4F) : const Color(0xFF3A40C4),
                      trackColor: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${average.round()}%',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: isCourt ? const Color(0xFF2D6A4F) : const Color(0xFF3A40C4),
                          ),
                        ),
                        const Text(
                          'Average',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 40,
            width: double.infinity,
            child: CustomPaint(
              painter: CustomLineChartPainter(
                percentages: percentages,
                lineColor: isCourt ? const Color(0xFF2D6A4F) : const Color(0xFF3A40C4),
                dotColor: isCourt ? const Color(0xFF2D6A4F) : const Color(0xFF3A40C4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown(BuildContext context, String currentVal, bool isCourt, WidgetRef ref) {
    // Dropdown UI that looks like the mockup
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentVal,
          icon: const Icon(Icons.keyboard_arrow_down, size: 14, color: Colors.black54),
          isDense: true,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
          onChanged: (String? newValue) {
            if (newValue != null) {
              if (isCourt) {
                ref.read(utilisationCourtFilterProvider.notifier).state = newValue;
              } else {
                ref.read(utilisationCoachFilterProvider.notifier).state = newValue;
              }
            }
          },
          items: const [
            DropdownMenuItem(value: '7_days', child: Text('Last 7 Days')),
            DropdownMenuItem(value: '1_month', child: Text('1 Month')),
            DropdownMenuItem(value: '6_month', child: Text('6 Month')),
            DropdownMenuItem(value: '1_year', child: Text('1 Year')),
          ],
        ),
      ),
    );
  }
}
