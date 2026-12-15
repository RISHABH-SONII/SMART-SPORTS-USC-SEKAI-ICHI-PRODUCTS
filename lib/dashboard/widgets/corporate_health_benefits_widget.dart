import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/config/api_config.dart';
import '../providers/dashboard_provider.dart';
import '../models/corporate_health_benefits_response.dart';
import '../../core/theme/app_theme.dart';
import 'corporate_health_chart_painter.dart';
import 'dashboard_error_widget.dart';

class CorporateHealthBenefitsWidget extends ConsumerStatefulWidget {
  const CorporateHealthBenefitsWidget({super.key});

  @override
  ConsumerState<CorporateHealthBenefitsWidget> createState() =>
      _CorporateHealthBenefitsWidgetState();
}

class _CorporateHealthBenefitsWidgetState
    extends ConsumerState<CorporateHealthBenefitsWidget> {
  List<String> _selectedCompanies = [];
  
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
        final initialRanges = ref.read(selectedCorporateHealthFilterProvider);
        List<String> tempSelected = List.from(initialRanges);

        return StatefulBuilder(
          builder: (context, setDialogState) {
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
                'Select Range',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppTheme.onboardingActiveNavy,
                  fontSize: 18,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              content: SizedBox(
                width: 300,
                height: MediaQuery.of(context).size.height * 0.4,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _ranges.length,
                  itemBuilder: (context, index) {
                    final range = _ranges[index];
                    final isSelected = range == 'All'
                        ? tempSelected.contains('All') || tempSelected.isEmpty
                        : tempSelected.contains(range);

                    return InkWell(
                      onTap: () {
                        setDialogState(() {
                          if (range == 'All') {
                            tempSelected = ['All'];
                          } else {
                            tempSelected.remove('All');
                            if (tempSelected.contains(range)) {
                              tempSelected.remove(range);
                            } else {
                              tempSelected.add(range);
                            }
                            if (tempSelected.isEmpty) {
                              tempSelected = ['All'];
                            }
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.onboardingActiveNavy.withValues(alpha: 0.1)
                              : Colors.transparent,
                          border: Border(
                            bottom: BorderSide(
                              color: Colors.grey.withValues(alpha: 0.15),
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Icon(
                              isSelected ? Icons.check_box : Icons.check_box_outline_blank,
                              color: isSelected ? AppTheme.onboardingActiveNavy : Colors.grey,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              range,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                color: isSelected
                                    ? AppTheme.onboardingActiveNavy
                                    : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: () {
                    ref.read(selectedCorporateHealthFilterProvider.notifier).state = tempSelected;
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.onboardingActiveNavy,
                    minimumSize: const Size(64, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Apply', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showCompanyDropdown(BuildContext context, List<String> companies) {
    // Instead of a dummy 'Company Name', we use 'All' for selecting everything
    final List<String> options = ['All', ...companies];
    
    // We create a temporary list to manage selections within the dialog before applying
    List<String> tempSelected = List.from(_selectedCompanies);

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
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
                'Select Company',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppTheme.onboardingActiveNavy,
                  fontSize: 18,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              content: SizedBox(
                width: 300,
                height: MediaQuery.of(context).size.height * 0.4,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (context, index) {
                    final company = options[index];
                    final isSelected = company == 'All' 
                        ? tempSelected.isEmpty 
                        : tempSelected.contains(company);
                        
                    return InkWell(
                      onTap: () {
                        setDialogState(() {
                          if (company == 'All') {
                            tempSelected.clear();
                          } else {
                            if (tempSelected.contains(company)) {
                              tempSelected.remove(company);
                            } else {
                              tempSelected.add(company);
                            }
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.onboardingActiveNavy.withValues(alpha: 0.1)
                              : Colors.transparent,
                          border: Border(
                            bottom: BorderSide(
                              color: Colors.grey.withValues(alpha: 0.15),
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Icon(
                              isSelected ? Icons.check_box : Icons.check_box_outline_blank,
                              color: isSelected ? AppTheme.onboardingActiveNavy : Colors.grey,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                company,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                  color: isSelected
                                      ? AppTheme.onboardingActiveNavy
                                      : Colors.black87,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _selectedCompanies = List.from(tempSelected);
                    });
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.onboardingActiveNavy,
                    minimumSize: const Size(64, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Apply', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          }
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
                  ref.read(selectedCorporateHealthYearProvider.notifier).state =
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
  Widget build(BuildContext context) {
    final asyncData = ref.watch(corporateHealthBenefitsProvider);
    final currentRanges = ref.watch(selectedCorporateHealthFilterProvider);
    
    final String companyLabel = _selectedCompanies.isEmpty 
        ? 'Company Name' 
        : (_selectedCompanies.length == 1 ? _selectedCompanies.first : 'Company Name');
        
    final String rangeLabel = currentRanges.isEmpty || currentRanges.contains('All')
        ? 'All'
        : (currentRanges.length == 1 ? currentRanges.first : 'Select Range');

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
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  '% Utilization Of Corporate Health Benefits.',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2C3E50),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFF1B3D2B),
                    width: 1.5,
                  ),
                ),
                child: asyncData.maybeWhen(
                  data: (data) => Text(
                    'Companies Engaged: ${data.companiesEngaged ?? 0}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  orElse: () => const Text(
                    'Companies Engaged: ...',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Legend and Dropdown
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Company Name Dropdown
              Flexible(
                child: GestureDetector(
                  onTap: () {
                    final List<String> companies = asyncData.maybeWhen(
                      data: (data) => data.data
                          .map((e) => e.companyName.trim())
                          .where((name) => name.isNotEmpty && name.toLowerCase() != 'company name')
                          .toSet()
                          .toList(),
                      orElse: () => [],
                    );
                    if (companies.isNotEmpty) {
                      _showCompanyDropdown(context, companies);
                    }
                  },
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
                        Flexible(
                          child: Text(
                            companyLabel,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Colors.black54,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  _buildLegendItem(const Color(0xFF0D6EFD), 'Bookings'),
                  const SizedBox(width: 8),
                  _buildLegendItem(const Color(0xFF00B4D8), 'Events'),
                ],
              ),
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
                        rangeLabel,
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
          const SizedBox(height: 24),

          // Chart Area
          SizedBox(
            height: 350,
            child: asyncData.when(
              skipLoadingOnReload: false,
              data: (data) {
                // Filter data locally based on the selected company
                final filteredData = data.data.where((company) {
                  final name = company.companyName.trim();
                  // Skip completely empty names or placeholder names if any
                  if (name.isEmpty || name.toLowerCase() == 'company name') return false;
                  
                  if (_selectedCompanies.isNotEmpty) {
                    return _selectedCompanies.contains(name);
                  }
                  return true;
                }).toList();

                if (filteredData.isEmpty) {
                  return const Center(
                    child: Text('No companies found for this filter.'),
                  );
                }

                return Column(
                  children: [
                    // X Axis Labels
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 125,
                        right: 45,
                      ), // Offset for logo/name width + text space
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: const [
                          Text(
                            '0',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '20',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '40',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '60',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '80',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '100',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Grid and Bars
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            left: 125,
                            right: 45, // Align grid with X Axis Labels
                            child: CustomPaint(
                              painter: CorporateHealthChartGridPainter(
                                lineColor:
                                    Colors.white, // Fully white for visibility
                              ),
                            ),
                          ),
                          ListView.builder(
                            itemCount: filteredData.length,
                            itemBuilder: (context, index) {
                              return _buildCompanyRow(filteredData[index]);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
              loading: () => const Center(
                child: CircularProgressIndicator(
                  color: AppTheme.onboardingActiveNavy,
                ),
              ),
              error: (error, stack) => DashboardErrorWidget(
                error: error,
                height: 320,
                title: 'Unable to Load Health Benefits',
                onRetry: () => ref.invalidate(corporateHealthBenefitsProvider),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Bottom Year Pager
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              asyncData.maybeWhen(
                skipLoadingOnReload: false,
                data: (data) {
                  final prevYear = data.previousYear;
                  return InkWell(
                    onTap: prevYear != null
                        ? () {
                            ref
                                    .read(
                                      selectedCorporateHealthYearProvider
                                          .notifier,
                                    )
                                    .state =
                                prevYear;
                          }
                        : null,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppTheme.onboardingActiveNavy,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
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
                  decoration: BoxDecoration(
                    color: AppTheme.onboardingActiveNavy,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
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
                  final int currentYear =
                      asyncData.value?.year ?? DateTime.now().year;
                  _showYearPicker(context, currentYear);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: asyncData.maybeWhen(
                    skipLoadingOnReload: false,
                    data: (data) => Text(
                      data.year?.toString() ?? DateTime.now().year.toString(),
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
              asyncData.maybeWhen(
                skipLoadingOnReload: false,
                data: (data) {
                  final nextYear = data.nextYear;
                  return InkWell(
                    onTap: nextYear != null
                        ? () {
                            ref
                                    .read(
                                      selectedCorporateHealthYearProvider
                                          .notifier,
                                    )
                                    .state =
                                nextYear;
                          }
                        : null,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppTheme.onboardingActiveNavy,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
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
                  decoration: BoxDecoration(
                    color: AppTheme.onboardingActiveNavy,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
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

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildCompanyRow(CorporateHealthBenefitData company) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Logo & Name
              SizedBox(
                width:
                    115, // Provide margin by making it slightly less than 125
                child: Row(
                  children: [
                    _buildLogo(company.companyLogo),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        company.companyName,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(
                width: 10,
              ), // Explicit margin between name and 0 line
              // Chart Bars
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Leave 45px for the percentage text at the end to prevent overflow
                    final double maxBarWidth = constraints.maxWidth - 45;
                    if (maxBarWidth <= 0) return const SizedBox();

                    final bookingP = company.bookingPercentage ?? 0.0;
                    final eventP = company.eventPercentage ?? 0.0;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildBar(
                          bookingP,
                          maxBarWidth,
                          const Color(0xFF0D6EFD),
                        ),
                        const SizedBox(height: 8), // More space between bars
                        _buildBar(eventP, maxBarWidth, const Color(0xFF00B4D8)),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        // Horizontal Dashed Line below the row
        Padding(
          padding: const EdgeInsets.only(left: 125, right: 45),
          child: CustomPaint(
            size: const Size(double.infinity, 1),
            painter: _DashedHorizontalLinePainter(),
          ),
        ),
      ],
    );
  }

  Widget _buildLogo(String? logo) {
    if (logo == null || logo.isEmpty) {
      return const CircleAvatar(
        radius: 12,
        backgroundColor: Colors.white,
        child: Icon(Icons.business, size: 14, color: Colors.grey),
      );
    }

    String imageUrl = logo;
    if (!logo.startsWith('http')) {
      imageUrl = '${ApiConfig.baseUrl}/storage/$logo';
    }

    return CircleAvatar(
      radius: 12,
      backgroundColor: Colors.white,
      backgroundImage: CachedNetworkImageProvider(imageUrl),
      onBackgroundImageError: (e, s) {},
      child: const Icon(
        Icons.business,
        size: 14,
        color: Colors.transparent,
      ), // fallback trick
    );
  }

  Widget _buildBar(double percentage, double maxW, Color color) {
    // Ensure bar has at least a small width if percentage is > 0
    double width = (percentage / 100) * maxW;
    if (percentage > 0 && width < 4) width = 4;

    return Row(
      children: [
        Container(
          width: width,
          height: 12, // Thicker bars
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6), // More rounded
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '${percentage.round()}%',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _DashedHorizontalLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const double dashWidth = 6.0;
    const double dashSpace = 4.0;
    double startX = 0;

    while (startX < size.width) {
      canvas.drawLine(Offset(startX, 0), Offset(startX + dashWidth, 0), paint);
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
