import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/dashboard_provider.dart';
import '../../core/theme/app_theme.dart';
import 'custom_3d_bar_chart.dart';
import 'dashboard_error_widget.dart';
import '../models/revenue_response.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart';

class RevenueWidget extends ConsumerStatefulWidget {
  const RevenueWidget({super.key});

  @override
  ConsumerState<RevenueWidget> createState() => _RevenueWidgetState();
}

class _RevenueWidgetState extends ConsumerState<RevenueWidget> {
  final NumberFormat _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 0,
  );

  void _showYearPicker(
    BuildContext context,
    int currentYear,
    bool isFreelancer,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppTheme.onboardingBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(
              color: AppTheme.onboardingActiveNavy,
              width: 2,
            ),
          ),
          title: const Text(
            'Select Year',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: AppTheme.onboardingActiveNavy,
            ),
          ),
          content: SizedBox(
            width: 300,
            height: 300,
            child: Theme(
              data: Theme.of(context).copyWith(
                colorScheme: const ColorScheme.light(
                  primary: AppTheme.onboardingActiveNavy,
                  onPrimary: Colors.white,
                  onSurface: Colors.black87,
                ),
              ),
              child: YearPicker(
                firstDate: DateTime(2000, 1),
                lastDate: DateTime(DateTime.now().year + 5, 1),
                selectedDate: DateTime(currentYear, 1),
                onChanged: (DateTime dateTime) {
                  if (isFreelancer) {
                    ref.read(freelancerRevenueYearProvider.notifier).state =
                        dateTime.year;
                  } else {
                    ref.read(merchandiserRevenueYearProvider.notifier).state =
                        dateTime.year;
                  }
                  Navigator.pop(context);
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChartSection({
    required String title,
    required RevenueData? data,
    required bool isFreelancer,
    required Color frontColor,
    required Color sideColor,
    required Color topColor,
  }) {
    if (data == null) {
      return Container(
        height: 350,
        decoration: BoxDecoration(
          gradient: AppTheme.dashboardWidgetGradient,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white, width: 3),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    final List<String> labels = data.monthly.map((e) => e.month).toList();
    final List<int> values = data.monthly.map((e) => e.total.toInt()).toList();
    final int maxVal = values.isEmpty
        ? 0
        : values.reduce((curr, next) => curr > next ? curr : next);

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2C3E50),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFF2C3E50), width: 2),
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
                        'Absolute Total  ',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2C3E50),
                        ),
                      ),
                      Text(
                        _currencyFormat.format(data.absoluteTotal),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF2C3E50),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),

          // 3D Bar Chart
          SizedBox(
            height: 250,
            width: double.infinity,
            child: Custom3DBarChart(
              labels: labels,
              values: values,
              maxValue: maxVal,
              yAxisPrefix: '\$',
              yAxisTitle: '',
              xAxisLabelRotation: -math.pi / 4,
              frontColor: frontColor,
              sideColor: sideColor,
              topColor: topColor,
            ),
          ),

          const SizedBox(height: 20),

          // Bottom Year Pager
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              InkWell(
                onTap: () {
                  if (isFreelancer) {
                    ref.read(freelancerRevenueYearProvider.notifier).state =
                        data.previousYear;
                  } else {
                    ref.read(merchandiserRevenueYearProvider.notifier).state =
                        data.previousYear;
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Color(0xFF2C3E50),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.chevron_left,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: GestureDetector(
                  onTap: () => _showYearPicker(context, data.year, isFreelancer),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${data.year} Total Revenues = ${_currencyFormat.format(data.yearTotal)}',
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: () {
                  if (isFreelancer) {
                    ref.read(freelancerRevenueYearProvider.notifier).state =
                        data.nextYear;
                  } else {
                    ref.read(merchandiserRevenueYearProvider.notifier).state =
                        data.nextYear;
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Color(0xFF2C3E50),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.chevron_right,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final revenueAsync = ref.watch(revenueProvider);

    return revenueAsync.when(
      skipLoadingOnReload: true,
      data: (response) {
        return Column(
          children: [
            _buildChartSection(
              title: 'Merchandisers Revenue',
              data: response.merchandiserRevenue,
              isFreelancer: false,
              frontColor: const Color(0xFF70CF99), // Greenish
              sideColor: const Color(0xFF4DB076),
              topColor: const Color(0xFF278A50),
            ),
            const SizedBox(height: 20),
            _buildChartSection(
              title: 'Freelancers Revenue',
              data: response.freelancerRevenue,
              isFreelancer: true,
              frontColor: const Color(0xFF67B5E8), // Blueish
              sideColor: const Color(0xFF4291C8),
              topColor: const Color(0xFF0F5A8F),
            ),
          ],
        );
      },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: CircularProgressIndicator(
            color: AppTheme.onboardingActiveNavy,
          ),
        ),
      ),
      error: (error, stack) => DashboardErrorWidget(
        error: error,
        height: 320,
        title: 'Unable to Load Revenue',
        onRetry: () => ref.invalidate(revenueProvider),
      ),
    );
  }
}
