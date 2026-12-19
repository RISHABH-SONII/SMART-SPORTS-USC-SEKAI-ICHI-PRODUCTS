import 'package:flutter/material.dart';
import 'package:smart_sports/role_specific/club/utils/filter_format_helper.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/form/time_picker_helper.dart';

// import '../../../../../utils/filter_format_helper.dart';

class MobileFilterSection extends StatelessWidget {
  final String selectedSport;
  final List<String> sports;
  final String selectedDays;
  final String selectedStatus;
  final DateTime? fromDate;
  final DateTime? toDate;
  final TimeOfDay? fromTime;
  final TimeOfDay? toTime;

  final ValueChanged<String?> onSportChanged;
  final ValueChanged<String?> onDaysChanged;
  final ValueChanged<String?> onStatusChanged;
  final Function(bool isFrom, DateTime date) onDateSelected;
  final Function(bool isFrom, TimeOfDay time) onTimeSelected;
  final VoidCallback onSearchFilter;
  final VoidCallback onClearFilter;

  const MobileFilterSection({
    super.key,
    required this.selectedSport,
    required this.sports,
    required this.selectedDays,
    required this.selectedStatus,
    required this.fromDate,
    required this.toDate,
    required this.fromTime,
    required this.toTime,
    required this.onSportChanged,
    required this.onDaysChanged,
    required this.onStatusChanged,
    required this.onDateSelected,
    required this.onTimeSelected,
    required this.onSearchFilter,
    required this.onClearFilter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FilterHeader(),
          const SizedBox(height: 18),

          _FilterRow(
            label: 'Sport',
            child: _DropdownField(
              value: selectedSport.isEmpty ? 'Sport' : selectedSport,
              items: ['Sport', ...sports],
              onChanged: onSportChanged,
            ),
          ),

          const SizedBox(height: 14),

          _FilterRow(
            label: 'Date Range',
            child: Row(
              children: [
                Expanded(
                  child: _FilterPickerButton(
                    text: fromDate == null
                        ? 'From Date'
                        : FilterFormatHelper.formatDisplayDate(fromDate!),
                    icon: Icons.calendar_month_rounded,
                    onTap: () => _selectDate(context, true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FilterPickerButton(
                    text: toDate == null
                        ? 'To Date'
                        : FilterFormatHelper.formatDisplayDate(toDate!),
                    icon: Icons.event_available_rounded,
                    onTap: () => _selectDate(context, false),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          _FilterRow(
            label: 'Time Range',
            child: Row(
              children: [
                Expanded(
                  child: _FilterPickerButton(
                    text: fromTime == null
                        ? 'From Time'
                        : _formatTime(context, fromTime!),
                    icon: Icons.access_time_rounded,
                    onTap: () => _selectTime(context, true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FilterPickerButton(
                    text: toTime == null ? 'To Time' : _formatTime(context, toTime!),
                    icon: Icons.schedule_rounded,
                    onTap: () => _selectTime(context, false),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: _FilterRow(
                  label: 'Days',
                  child: _DropdownField(
                    value: selectedDays.isEmpty ? 'Select' : selectedDays,
                    items: const [
                      'Select',
                      'Monday',
                      'Tuesday',
                      'Wednesday',
                      'Thursday',
                      'Friday',
                      'Saturday',
                      'Sunday',
                    ],
                    onChanged: onDaysChanged,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _FilterRow(
                  label: 'Status',
                  child: DropdownButtonFormField<String>(
                    initialValue: selectedStatus.isEmpty ? 'Select' : selectedStatus,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                    decoration: _inputDecoration(),
                    items: const [
                      DropdownMenuItem(value: 'Select', child: Text('Select')),
                      DropdownMenuItem(value: 'active', child: Text('Active')),
                      DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                    ],
                    onChanged: onStatusChanged,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          _FilterActionButtons(
            onClearFilter: onClearFilter,
            onSearchFilter: onSearchFilter,
          ),
        ],
      ),
    );
  }

  Future<void> _selectDate(BuildContext context, bool isFrom) async {
    final initialDate = isFrom
        ? (fromDate ?? DateTime.now())
        : (toDate ?? DateTime.now());

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (context, child) {
        final primaryNavy = AppTheme.onboardingActiveNavy;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryNavy,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: primaryNavy,
              secondaryContainer: const Color(0xFFE2E8F0),
              onSecondaryContainer: primaryNavy,
              tertiaryContainer: const Color(0xFFE2E8F0),
              onTertiaryContainer: primaryNavy,
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: Colors.white,
              headerBackgroundColor: primaryNavy,
              headerForegroundColor: Colors.white,
              dayStyle: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          child: child!,
        );
      },
    );

    if (date != null) {
      onDateSelected(isFrom, date);
    }
  }

  Future<void> _selectTime(BuildContext context, bool isFrom) async {
    final initialTime = isFrom
        ? (fromTime ?? TimeOfDay.now())
        : (toTime ?? TimeOfDay.now());

    final time = await showAppTimePicker(context: context, initialTime: initialTime);

    if (time != null) {
      onTimeSelected(isFrom, time);
    }
  }

  String _formatTime(BuildContext context, TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');

    // API-friendly visual format: 09:00
    return '$hour:$minute';
  }
}

class _FilterHeader extends StatelessWidget {
  const _FilterHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 38,
          width: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.tune_rounded, color: Color(0xFF2563EB), size: 20),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Filters',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Refine clubs by sport, date, time, day and status',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterRow extends StatelessWidget {
  final String label;
  final Widget child;

  const _FilterRow({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

class _DropdownField extends StatelessWidget {
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const _DropdownField({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final safeValue = items.contains(value) ? value : items.first;

    return DropdownButtonFormField<String>(
      initialValue: safeValue,
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      decoration: _inputDecoration(),
      items: items.map((item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(item, overflow: TextOverflow.ellipsis),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }
}

class _FilterPickerButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback onTap;

  const _FilterPickerButton({
    required this.text,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isPlaceholder =
        text == 'From Date' ||
        text == 'To Date' ||
        text == 'From Time' ||
        text == 'To Time';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: isPlaceholder ? const Color(0xFF94A3B8) : const Color(0xFF2563EB),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 13,
                    color: isPlaceholder
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF0F172A),
                    fontWeight: isPlaceholder ? FontWeight.w600 : FontWeight.w800,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterActionButtons extends StatelessWidget {
  final VoidCallback onSearchFilter;
  final VoidCallback onClearFilter;

  const _FilterActionButtons({required this.onSearchFilter, required this.onClearFilter});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onClearFilter,
            icon: const Icon(Icons.close_rounded, size: 18),
            label: const Text('Clear'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
              side: const BorderSide(color: Color(0xFFFCA5A5)),
              backgroundColor: const Color(0xFFFFF1F2),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: onSearchFilter,
            icon: const Icon(Icons.search_rounded, size: 18),
            label: const Text('Search'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}

InputDecoration _inputDecoration() {
  return InputDecoration(
    filled: true,
    fillColor: const Color(0xFFF8FAFC),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.4),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFDC2626)),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFDC2626)),
    ),
  );
}
