import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../models/dashboard_countries_response.dart';
import '../providers/dashboard_provider.dart';
import 'dashboard_error_widget.dart';
import 'stacked_bar_chart.dart';

class CountriesReachWidget extends ConsumerStatefulWidget {
  const CountriesReachWidget({super.key});

  @override
  ConsumerState<CountriesReachWidget> createState() => _CountriesReachWidgetState();
}

class _CountriesReachWidgetState extends ConsumerState<CountriesReachWidget> {
  // Role configurations
  final List<Map<String, dynamic>> _roleConfigs = [
    {'key': 'club', 'label': '# Clubs', 'color': const Color(0xFFF87171)},
    {'key': 'corporate', 'label': '# Corporates', 'color': const Color(0xFF34D399)},
    {'key': 'member', 'label': '# Members', 'color': const Color(0xFFEC4899)},
    {'key': 'freelancer', 'label': '# Freelancers', 'color': const Color(0xFFFBBF24)},
    {'key': 'coach', 'label': '# Coaches', 'color': const Color(0xFF38BDF8)},
    {'key': 'merchandizer', 'label': '# Merchandisers', 'color': const Color(0xFF6366F1)},
    {'key': 'superadmin', 'label': '# Superadmins', 'color': const Color(0xFF94A3B8)},
    {'key': 'players', 'label': '# Players', 'color': const Color(0xFF8B5CF6)},
  ];

  @override
  void initState() {
    super.initState();
    // Ensure default roles are set if state is empty
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(selectedRolesProvider).isEmpty) {
        ref.read(selectedRolesProvider.notifier).state = 
            _roleConfigs.map((e) => e['key'] as String).toList();
      }
    });
  }

  void _toggleRole(String roleKey, bool? isSelected) {
    final currentRoles = List<String>.from(ref.read(selectedRolesProvider));
    if (isSelected == true) {
      if (!currentRoles.contains(roleKey)) currentRoles.add(roleKey);
    } else {
      currentRoles.remove(roleKey);
    }
    ref.read(selectedRolesProvider.notifier).state = currentRoles;
  }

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
                          ref.read(selectedCountriesProvider.notifier).state = [];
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
                        });
                        ref.read(selectedCountriesProvider.notifier).state = List.from(currentSelected);
                      },
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Done'),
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
    final dashboardAsync = ref.watch(dashboardCountriesProvider);
    final selectedRoles = ref.watch(selectedRolesProvider);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.dashboardWidgetGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: dashboardAsync.when(
        skipLoadingOnReload: true,
        data: (dashboardData) {
          if (dashboardData == null) {
            return const Center(child: Text('No data found'));
          }

          final List<String> fetchedCountries = dashboardData.countries.map((c) => c.country).toList();
          
          // Cache the full list if we are in the initial unfiltered state
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final currentCached = ref.read(allCountriesListProvider);
            final currentSelected = ref.read(selectedCountriesProvider);
            if (currentSelected.isEmpty && currentCached.length < fetchedCountries.length) {
              ref.read(allCountriesListProvider.notifier).state = fetchedCountries;
            }
          });

          // Prepare chart data using graph labels order if available
          final List<String> labels = dashboardData.graph?.labels.isNotEmpty == true 
              ? dashboardData.graph!.labels 
              : dashboardData.countries.map((c) => c.country).toList();
              
          final List<Map<String, int>> dataPoints = labels.map((label) {
            final country = dashboardData.countries.firstWhere(
              (c) => c.country == label, 
              orElse: () => CountryData(country: label, roles: {})
            );
            return country.roles;
          }).toList();
          final Map<String, Color> roleColors = {
            for (var c in _roleConfigs) c['key'] as String: c['color'] as Color
          };

          // Calculate max Y based on current active roles
          double maxY = 0;
          for (var dp in dataPoints) {
            double sum = 0;
            for (var role in selectedRoles) {
              sum += (dp[role] ?? 0);
            }
            if (sum > maxY) maxY = sum;
          }
          // Round up to nearest 50 or 100 for better chart scaling
          maxY = ((maxY / 100).ceil() * 100.0);
          if (maxY < 500) maxY = 500; // Minimum scale as per image

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              // Left Column: Filters
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Countries Reach',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87),
                    ),
                    const SizedBox(height: 16),
                    // Countries Dropdown
                    GestureDetector(
                      onTap: () {
                        // Extract all country names from cache, fallback to current fetched if empty
                        var cachedCountries = ref.read(allCountriesListProvider);
                        if (cachedCountries.isEmpty) {
                          cachedCountries = dashboardData.countries.map((c) => c.country).toList();
                        }
                        final allCountries = ['All Countries', 'Alphabetical Order', ...cachedCountries];
                        _showCountriesDropdown(context, List.from(ref.read(selectedCountriesProvider)), allCountries);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Countries',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 2),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: Colors.black54,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    Text(
                      'Total Subscribers = ${dashboardData.totalSubscribers}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.black87),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Total Countries = ${dashboardData.totalCountries}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.black87),
                    ),
                    const SizedBox(height: 16),
                    
                    // Role Checkboxes
                    ..._roleConfigs.map((role) {
                      final isSelected = selectedRoles.contains(role['key']);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10.0),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () => _toggleRole(role['key'], !isSelected),
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.black87, width: 1.5),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: isSelected 
                                    ? const Icon(Icons.check, size: 14, color: Colors.black87) 
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: role['color'] as Color,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                role['label'] as String,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.black87),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              
              const SizedBox(width: 20),
              
              // Right Column: Graph
              Expanded(
                flex: 5,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SizedBox(
                      height: 320,
                      child: StackedBarChart(
                        labels: labels,
                        dataPoints: dataPoints,
                        activeRoles: selectedRoles,
                        roleColors: roleColors,
                        maxY: maxY,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
        },
        loading: () => const SizedBox(
          height: 350,
          child: Center(child: CircularProgressIndicator(color: AppTheme.onboardingActiveNavy)),
        ),
        error: (error, stack) => DashboardErrorWidget(
          error: error,
          height: 350,
          onRetry: () => ref.invalidate(dashboardCountriesProvider),
        ),
      ),
    );
  }
}
