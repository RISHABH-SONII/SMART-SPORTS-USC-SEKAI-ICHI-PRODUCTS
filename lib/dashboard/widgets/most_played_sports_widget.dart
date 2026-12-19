import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/dashboard_provider.dart';
import '../../core/theme/app_theme.dart';
import 'custom_horizontal_3d_bar_chart.dart';
import 'dashboard_error_widget.dart';

class MostPlayedSportsWidget extends ConsumerStatefulWidget {
  const MostPlayedSportsWidget({super.key});

  @override
  ConsumerState<MostPlayedSportsWidget> createState() =>
      _MostPlayedSportsWidgetState();
}

class _MostPlayedSportsWidgetState
    extends ConsumerState<MostPlayedSportsWidget> {
  final List<String> _ranges = [
    'All',
    '90%~100%',
    '80%~90%',
    '70%~80%',
    '60%~70%',
    '50%~60%',
    '40%~50%',
    '30%~40%',
    '20%~30%',
    '10%~20%',
    '0%~10%',
  ];

  void _showRangeDropdown(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          contentPadding: EdgeInsets.zero,
          content: SizedBox(
            width: 200,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _ranges.length,
              itemBuilder: (context, index) {
                final range = _ranges[index];
                return InkWell(
                  onTap: () {
                    ref.read(selectedSportsRangeProvider.notifier).state =
                        range;
                    Navigator.pop(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: Colors.grey.withValues(alpha: 0.2),
                        ),
                      ),
                    ),
                    child: Text(
                      range,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _showYearPicker(BuildContext context, int currentYear) {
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
                  primary:
                      AppTheme.onboardingActiveNavy, // Selected year background
                  onPrimary: Colors.white, // Selected year text
                  onSurface: Colors.black87, // Normal year text
                ),
              ),
              child: YearPicker(
                firstDate: DateTime(2000, 1),
                lastDate: DateTime(DateTime.now().year + 5, 1),
                selectedDate: DateTime(currentYear, 1),
                onChanged: (DateTime dateTime) {
                  ref.read(selectedSportsYearProvider.notifier).state =
                      dateTime.year;
                  Navigator.pop(context);
                },
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final sportsAsync = ref.watch(mostPlayedSportsProvider);
    final currentRange = ref.watch(selectedSportsRangeProvider);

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
              const Expanded(
                child: Text(
                  'Most Played Sports',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2C3E50),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              // Range Dropdown
              GestureDetector(
                onTap: () => _showRangeDropdown(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: Colors.grey.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        currentRange,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Colors.black54,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),

          // Chart Area
          SizedBox(
            height:
                350, // Enough height for standard view, can scroll internally if more
            width: double.infinity,
            child: sportsAsync.when(
              skipLoadingOnReload: true,
              data: (data) {
                if (data.data.isEmpty) {
                  return const Center(
                    child: Text('No sports found for this filter.'),
                  );
                }

                final List<String> labels = data.data
                    .map((e) => e.sportName)
                    .toList();
                final List<double> values = data.data
                    .map((e) => e.percentage)
                    .toList();

                return CustomHorizontal3DBarChart(
                  labels: labels,
                  values: values,
                );
              },
              loading: () => const Center(
                child: CircularProgressIndicator(
                  color: AppTheme.onboardingActiveNavy,
                ),
              ),
              error: (error, stack) => DashboardErrorWidget(
                error: error,
                height: 280,
                title: 'Unable to Load Sports Data',
                onRetry: () => ref.invalidate(mostPlayedSportsProvider),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Bottom Year Pager
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              sportsAsync.maybeWhen(
                skipLoadingOnReload: true,
                data: (data) {
                  final prevYear = data.previousYear;
                  return InkWell(
                    onTap: prevYear != null
                        ? () {
                            ref
                                    .read(selectedSportsYearProvider.notifier)
                                    .state =
                                prevYear;
                          }
                        : null,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppTheme.onboardingActiveNavy,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.chevron_left,
                        color: prevYear != null ? Colors.white : Colors.grey,
                        size: 24,
                      ),
                    ),
                  );
                },
                orElse: () => Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppTheme.onboardingActiveNavy,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.chevron_left,
                    color: Colors.grey,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              GestureDetector(
                onTap: () {
                  final parsedYear = sportsAsync.value?.year;
                  final int currentYear = parsedYear != null
                      ? int.tryParse(parsedYear) ?? DateTime.now().year
                      : DateTime.now().year;
                  _showYearPicker(context, currentYear);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.onboardingInactiveBlue,
                    border: Border.all(
                      color: AppTheme.onboardingActiveNavy,
                      width: 2,
                    ),
                  ),
                  child: sportsAsync.maybeWhen(
                    skipLoadingOnReload: true,
                    data: (data) => Text(
                      data.year ?? DateTime.now().year.toString(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Colors.black,
                      ),
                    ),
                    orElse: () => Text(
                      DateTime.now().year.toString(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              sportsAsync.maybeWhen(
                skipLoadingOnReload: true,
                data: (data) {
                  final nextYear = data.nextYear;
                  return InkWell(
                    onTap: nextYear != null
                        ? () {
                            ref
                                    .read(selectedSportsYearProvider.notifier)
                                    .state =
                                nextYear;
                          }
                        : null,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppTheme.onboardingActiveNavy,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.chevron_right,
                        color: nextYear != null ? Colors.white : Colors.grey,
                        size: 24,
                      ),
                    ),
                  );
                },
                orElse: () => Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppTheme.onboardingActiveNavy,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.chevron_right,
                    color: Colors.grey,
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
}
