import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/dashboard_provider.dart';
import '../../core/theme/app_theme.dart';
import 'custom_3d_bar_chart.dart';
import 'dashboard_error_widget.dart';

class EventTournamentsWidget extends ConsumerStatefulWidget {
  const EventTournamentsWidget({super.key});

  @override
  ConsumerState<EventTournamentsWidget> createState() => _EventTournamentsWidgetState();
}

class _EventTournamentsWidgetState extends ConsumerState<EventTournamentsWidget> {
  void _showCountriesDropdown(BuildContext context, List<String> currentSelected, List<String> availableCountries) {
    bool isAlphabetical = false;
    List<String> displayList = List.from(availableCountries);

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Select Countries', style: TextStyle(fontSize: 16)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 12),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: displayList.length,
                  itemBuilder: (context, index) {
                    final country = displayList[index];
                    
                    if (country == 'All Countries') {
                      return CheckboxListTile(
                        dense: true,
                        title: const Text('All Countries', style: TextStyle(fontWeight: FontWeight.bold)),
                        value: currentSelected.isEmpty,
                        onChanged: (val) {
                          setState(() {
                            currentSelected.clear();
                          });
                          ref.read(selectedEventCountriesProvider.notifier).state = [];
                        },
                      );
                    }
                    
                    if (country == 'Alphabetical Order') {
                      return CheckboxListTile(
                        dense: true,
                        title: const Text('Alphabetical Order', style: TextStyle(fontWeight: FontWeight.bold)),
                        value: isAlphabetical,
                        onChanged: (val) {
                          setState(() {
                            isAlphabetical = val == true;
                            final normalCountries = availableCountries.where((c) => c != 'All Countries' && c != 'Alphabetical Order').toList();
                            if (isAlphabetical) {
                              normalCountries.sort();
                            }
                            displayList = ['All Countries', 'Alphabetical Order', ...normalCountries];
                          });
                        },
                      );
                    }

                    final isSelected = currentSelected.contains(country);
                    return CheckboxListTile(
                      dense: true,
                      title: Text(country),
                      value: isSelected,
                      onChanged: (bool? value) {
                        setState(() {
                          if (value == true) {
                            if (!currentSelected.contains(country)) currentSelected.add(country);
                          } else {
                            currentSelected.remove(country);
                          }
                          // Copy list to trigger provider update
                          ref.read(selectedEventCountriesProvider.notifier).state = List.from(currentSelected);
                        });
                      },
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // using skipLoadingOnReload so dropdown changes don't flicker the chart
    final eventsAsync = ref.watch(dashboardEventsProvider.select((value) => value.whenData((value) => value)));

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
      child: eventsAsync.when(
        skipLoadingOnReload: true,
        data: (data) {
          if (data == null) {
            return const SizedBox(
              height: 350,
              child: Center(child: Text('No data available')),
            );
          }

          final List<String> fetchedCountries = data.graph.map((c) => c.country).toList();
          
          // Cache the full list if we are in the initial unfiltered state
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final currentCached = ref.read(allEventCountriesListProvider);
            final currentSelected = ref.read(selectedEventCountriesProvider);
            if (currentSelected.isEmpty && currentCached.length < fetchedCountries.length) {
              ref.read(allEventCountriesListProvider.notifier).state = fetchedCountries;
            }
          });

          // Prepare data
          final List<String> labels = data.graph.map((e) => e.country).toList();
          final List<int> values = data.graph.map((e) => e.totalEvents).toList();
          final int maxVal = values.isEmpty ? 0 : values.reduce((curr, next) => curr > next ? curr : next);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    flex: 4,
                    child: Text(
                      'Event/Tournaments',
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
                  // Total Events Chip
                  Flexible(
                    flex: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFF204838), width: 2.5),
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
                              'Total Events ',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2C3E50),
                              ),
                            ),
                            Text(
                              '${data.totalEvents}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF2C3E50),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Countries Dropdown
                  Flexible(
                    flex: 3,
                    child: GestureDetector(
                      onTap: () {
                        var cachedCountries = ref.read(allEventCountriesListProvider);
                        if (cachedCountries.isEmpty) {
                          cachedCountries = data.graph.map((c) => c.country).toList();
                        }
                        final allCountries = ['All Countries', 'Alphabetical Order', ...cachedCountries];
                        _showCountriesDropdown(context, List.from(ref.read(selectedEventCountriesProvider)), allCountries);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: const [
                            Expanded(
                              child: Text(
                                'Countries', 
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11, color: Colors.black87),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(Icons.keyboard_arrow_down_rounded, color: Colors.black54, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              
              // 3D Bar Chart
              SizedBox(
                height: 300,
                width: double.infinity,
                child: Custom3DBarChart(
                  labels: labels,
                  values: values,
                  maxValue: maxVal,
                ),
              ),
            ],
          );
        },
        loading: () => const SizedBox(
          height: 350,
          child: Center(child: CircularProgressIndicator(color: AppTheme.onboardingActiveNavy)),
        ),
        error: (error, stack) => DashboardErrorWidget(
          error: error,
          height: 350,
          title: 'Unable to Load Events',
          onRetry: () => ref.invalidate(dashboardEventsProvider),
        ),
      ),
    );
  }
}
