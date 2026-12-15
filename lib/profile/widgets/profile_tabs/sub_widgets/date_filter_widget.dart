import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';

class DateFilterWidget extends ConsumerWidget {
  final String selectedFilter;
  final ValueChanged<String> onFilterChanged;
  final String startMonth;
  final String startYear;
  final String endMonth;
  final String endYear;
  final ValueChanged<String> onStartMonthChanged;
  final ValueChanged<String> onStartYearChanged;
  final ValueChanged<String> onEndMonthChanged;
  final ValueChanged<String> onEndYearChanged;
  final bool showFlexibleDuration;
  final DateTime? flexibleStartDate;
  final DateTime? flexibleEndDate;
  final ValueChanged<DateTime>? onFlexibleStartDateChanged;
  final ValueChanged<DateTime>? onFlexibleEndDateChanged;

  const DateFilterWidget({
    super.key,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.startMonth,
    required this.startYear,
    required this.endMonth,
    required this.endYear,
    required this.onStartMonthChanged,
    required this.onStartYearChanged,
    required this.onEndMonthChanged,
    required this.onEndYearChanged,
    this.showFlexibleDuration = false,
    this.flexibleStartDate,
    this.flexibleEndDate,
    this.onFlexibleStartDateChanged,
    this.onFlexibleEndDateChanged,
  });

  static const List<String> _months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  List<String> get _years {
    final currentYear = DateTime.now().year;
    final startYearInt = int.tryParse(startYear) ?? currentYear;
    final endYearInt = int.tryParse(endYear) ?? currentYear;
    final minYear = [startYearInt, endYearInt, 2020].reduce(
      (a, b) => a < b ? a : b,
    );
    final maxYear = [
      startYearInt,
      endYearInt,
      currentYear + 10,
    ].reduce((a, b) => a > b ? a : b);
    return List.generate(
      maxYear - minYear + 1,
      (index) => (minYear + index).toString(),
    );
  }



  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final options = [
      'All',
      'Financial Year',
      if (showFlexibleDuration) 'Flexible Duration',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Filter Buttons (Segmented control matching theme)
        Row(
          children: options.map((option) {
            final isSelected = selectedFilter == option;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: option != options.last ? 8.0 : 0.0,
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onFilterChanged(option),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF22284F) : null,
                      gradient: isSelected
                          ? null
                          : const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFFDCEBF7),
                                Color(0xFFA5C5E0),
                              ],
                            ),
                      borderRadius: BorderRadius.circular(10),
                      border: isSelected
                          ? Border.all(color: Colors.white.withValues(alpha: 0.5), width: 1)
                          : Border.all(color: Colors.white, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4.0),
                        child: Text(
                          option,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white : const Color(0xFF22284F),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        if (selectedFilter != 'All') const SizedBox(height: 12),

        // Date Selection
        if (selectedFilter == 'Financial Year')
          _buildFinancialYearSelector(context)
        else if (selectedFilter == 'Flexible Duration' && showFlexibleDuration)
          _buildFlexibleDurationSelector(context, ref),
      ],
    );
  }

  Widget _buildFinancialYearSelector(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Start Month',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF2D3748),
                ),
              ),
              const SizedBox(height: 6),
              _buildMonthYearBox(
                month: startMonth,
                monthItems: _months,
                onMonthChanged: onStartMonthChanged,
                year: startYear,
                yearItems: _years,
                onYearChanged: onStartYearChanged,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'End Month',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF2D3748),
                ),
              ),
              const SizedBox(height: 6),
              _buildMonthYearBox(
                month: endMonth,
                monthItems: _months,
                onMonthChanged: onEndMonthChanged,
                year: endYear,
                yearItems: _years,
                onYearChanged: onEndYearChanged,
                readOnly: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFlexibleDurationSelector(BuildContext context, WidgetRef ref) {
    final effectiveFlexStart = flexibleStartDate ?? DateTime(2021, 10, 9);
    final effectiveFlexEnd = flexibleEndDate ?? DateTime(2021, 12, 9);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Start Month',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF2D3748),
                ),
              ),
              const SizedBox(height: 6),
              _buildFlexibleDatePicker(
                context,
                ref,
                value: effectiveFlexStart,
                onChanged: onFlexibleStartDateChanged ?? (date) {},
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'End Month',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF2D3748),
                ),
              ),
              const SizedBox(height: 6),
              _buildFlexibleDatePicker(
                context,
                ref,
                value: effectiveFlexEnd,
                onChanged: onFlexibleEndDateChanged ?? (date) {},
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMonthYearBox({
    required String month,
    required List<String> monthItems,
    required ValueChanged<String> onMonthChanged,
    required String year,
    required List<String> yearItems,
    required ValueChanged<String> onYearChanged,
    bool readOnly = false,
  }) {
    return Container(
      height: 37,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: _buildDropdownItem(
              value: month,
              items: monthItems,
              onChanged: onMonthChanged,
              showIcon: !readOnly,
              readOnly: readOnly,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 2,
            child: _buildDropdownItem(
              value: year,
              items: yearItems,
              onChanged: onYearChanged,
              showIcon: false,
              readOnly: readOnly,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownItem({
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
    bool showIcon = true,
    bool readOnly = false,
  }) {
    final upperVal = value.toUpperCase();
    final safeVal = items.contains(upperVal)
        ? upperVal
        : (items.contains(value) ? value : items.first);

    return Container(
      height: 27,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: const Color(0xFF4A5568),
          width: 0.8,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        child: readOnly
            ? Text(
                upperVal,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF2D3748),
                ),
              )
            : DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: safeVal,
                  isExpanded: false,
                  isDense: true,
                  padding: EdgeInsets.zero,
                  alignment: Alignment.center,
                  icon: showIcon
                      ? const Padding(
                          padding: EdgeInsets.only(left: 3),
                          child: Icon(
                            Icons.keyboard_arrow_down,
                            size: 16,
                            color: Color(0xFF2D3748),
                          ),
                        )
                      : const SizedBox.shrink(),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF2D3748),
                  ),
                  onChanged: (v) {
                    if (v != null) onChanged(v);
                  },
                  items: items
                      .map(
                        (e) => DropdownMenuItem(
                          value: e,
                          alignment: Alignment.center,
                          child: Text(e),
                        ),
                      )
                      .toList(),
                ),
              ),
      ),
    );
  }

  Widget _buildFlexibleDatePicker(
    BuildContext context,
    WidgetRef ref, {
    required DateTime value,
    required ValueChanged<DateTime> onChanged,
  }) {
    return InkWell(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: value,
          firstDate: DateTime(2019),
          lastDate: DateTime(2100),
        );
        if (date != null) {
          onChanged(date);
        }
      },
      child: Container(
        height: 37,
        width: 120.w,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color: const Color(0xFF718096),
            width: 0.8,
          ),
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Text(
              AppDateUtils.defaultFormatDate(value),
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF2D3748),
              ),
            ),
            const Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: Color(0xFF4A5568),
            ),
          ],
        ),
      ),
    );
  }
}
