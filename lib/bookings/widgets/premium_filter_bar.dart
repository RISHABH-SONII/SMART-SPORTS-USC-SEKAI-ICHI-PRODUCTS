import 'dart:math' as math;
import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_date_utils.dart';
import '../../role_specific/common/role_router.dart';
import '../../shared/widgets/role_sidebar_theme.dart';

class PremiumFilterBar extends ConsumerStatefulWidget {
  final Function(String eventName) onEventNameChanged;
  final Function(DateTimeRange? dateRange) onDateRangeChanged;
  final Function(TimeOfDay? startTime, TimeOfDay? endTime) onTimeRangeChanged;
  final Function(String days) onDaysChanged;
  final Function(String status) onStatusChanged;
  final UserRole? role;
  final List<String> sports;

  const PremiumFilterBar({
    super.key,
    required this.onEventNameChanged,
    required this.onDateRangeChanged,
    required this.onTimeRangeChanged,
    required this.onDaysChanged,
    required this.onStatusChanged,
    this.role,
    required this.sports,
  });

  @override
  ConsumerState<PremiumFilterBar> createState() => _PremiumFilterBarState();
}

class _PremiumFilterBarState extends ConsumerState<PremiumFilterBar> {
  String _selectedEventName = AppStrings.selectEvent;
  DateTimeRange? _selectedDateRange;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  String _selectedDays = AppStrings.select;
  String _selectedStatus = AppStrings.select;

  final Color _navyColor = const Color(0xFF232534);
  final Color _borderColor = Colors.white.withOpacity(0.1);

  LinearGradient _getBackgroundGradient() {
    if (widget.role != null) {
      final theme = RoleSidebarThemes.of(widget.role!);
      if (theme.background is LinearGradient) {
        return LinearGradient(
          colors: (theme.background as LinearGradient).colors,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        );
      }
    }
    return const LinearGradient(colors: [Color(0xFF232534), Color(0xFF232534)]);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Threshold for desktop/web layout
        if (constraints.maxWidth > 900) {
          return _buildDesktopLayout();
        } else {
          return _buildMobileLayout();
        }
      },
    );
  }

  // --- Desktop Layout (Matches Figma Image 1) ---
  Widget _buildDesktopLayout() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
      padding: EdgeInsets.symmetric(vertical: 8.h),
      decoration: BoxDecoration(
        gradient: _getBackgroundGradient(),
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // 1. Filter Section
            _buildSection(
              label: AppStrings.filter,
              flex: 3,
              child: _buildDropdownField(
                value: _selectedEventName,
                hint: AppStrings.selectEvent,
                items: [
                  AppStrings.selectEvent,
                  ...widget.sports,
                ],
                onChanged: (val) {
                  setState(() => _selectedEventName = val!);
                  widget.onEventNameChanged(val!);
                },
              ),
            ),
            _buildVerticalDivider(),

            // 2. Date Range Section
            _buildSection(
              label: AppStrings.dateRange,
              flex: 6,
              child: Row(
                children: [
                  Expanded(
                    child: _buildInputField(
                      text: _selectedDateRange != null
                          ? AppDateUtils.formatGlobalDate(
                              ref,
                              _selectedDateRange!.start,
                            )
                          : AppStrings.startDate,
                      icon: Icons.calendar_today_outlined,
                      onTap: () => _selectDateRange(context),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: _buildInputField(
                      text: _selectedDateRange != null
                          ? AppDateUtils.formatGlobalDate(
                              ref,
                              _selectedDateRange!.end,
                            )
                          : 'Wed, March 5, 2025',
                      icon: Icons.calendar_today_outlined,
                      onTap: () => _selectDateRange(context),
                    ),
                  ),
                ],
              ),
            ),
            _buildVerticalDivider(),

            // 3. Time Section
            _buildSection(
              label: AppStrings.time,
              flex: 5,
              child: Row(
                children: [
                  Expanded(
                    child: _buildInputField(
                      text: _startTime != null ? _startTime!.format(context) : 'HH:MM',
                      icon: Icons.access_time,
                      onTap: () => _selectTime(context, true),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: _buildInputField(
                      text: _endTime != null ? _endTime!.format(context) : 'HH:MM',
                      icon: Icons.access_time,
                      onTap: () => _selectTime(context, false),
                    ),
                  ),
                ],
              ),
            ),
            _buildVerticalDivider(),

            // 4. Days Section
            _buildSection(
              label: AppStrings.days,
              flex: 3,
              child: _buildDropdownField(
                value: _selectedDays,
                hint: AppStrings.selectDays,
                items: [AppStrings.select, 'Weekdays', 'Weekends', 'All Days'],
                onChanged: (val) {
                  setState(() => _selectedDays = val!);
                  widget.onDaysChanged(val!);
                },
              ),
            ),
            _buildVerticalDivider(),

            // 5. Status Section
            _buildSection(
              label: AppStrings.status,
              flex: 3,
              child: _buildDropdownField(
                value: _selectedStatus,
                hint: AppStrings.selectStatus,
                items: [AppStrings.select, 'Waiting', 'Confirmed', 'Cancelled'],
                onChanged: (val) {
                  setState(() => _selectedStatus = val!);
                  widget.onStatusChanged(val!);
                },
              ),
            ),
            _buildVerticalDivider(),

            // 6. Reset Section
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              child: IconButton(
                onPressed: () {
                  setState(() {
                    _selectedEventName = AppStrings.selectEvent;
                    _selectedDateRange = null;
                    _startTime = null;
                    _endTime = null;
                    _selectedDays = AppStrings.select;
                    _selectedStatus = AppStrings.select;
                  });
                  // Trigger callbacks with defaults
                  widget.onEventNameChanged(_selectedEventName);
                  widget.onDateRangeChanged(_selectedDateRange);
                  widget.onTimeRangeChanged(_startTime, _endTime);
                  widget.onDaysChanged(_selectedDays);
                  widget.onStatusChanged(_selectedStatus);
                },
                icon: Icon(Icons.refresh, color: Colors.white70, size: 24.sp),
                tooltip: 'Reset Filters',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Mobile Layout (Matches Image 2 Style) ---
  Widget _buildMobileLayout() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        gradient: _getBackgroundGradient(),
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _showMobileFilterModal(context),
        child: Row(
          children: [
            Text(
              AppStrings.filter,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 18.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              AppStrings.dateRange,
              style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14.sp),
            ),
            SizedBox(width: 8.w),
            Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 24.sp),
          ],
        ),
      ),
    );
  }

  // --- Helper Build Methods ---

  Widget _buildSection({
    required String label,
    required int flex,
    required Widget child,
  }) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12.w),
        child: Column(
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 14.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 8.h),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      width: 1,
      margin: EdgeInsets.symmetric(vertical: 10.h),
      color: _borderColor,
    );
  }

  Widget _buildInputField({
    required String text,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 42.h,
        padding: EdgeInsets.symmetric(horizontal: 12.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: GoogleFonts.poppins(
                  fontSize: 12.sp,
                  color: const Color(0xFFAAAAAA),
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(icon, size: 18.sp, color: const Color(0xFF666666)),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required String value,
    required String hint,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      height: 42.h,
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : null,
          dropdownColor: _navyColor,
          menuMaxHeight: 300,
          hint: Text(
            hint,
            style: GoogleFonts.poppins(
              fontSize: 12.sp,
              color: const Color(0xFFAAAAAA),
              fontWeight: FontWeight.w500,
            ),
          ),
          isExpanded: true,
          icon: Icon(
            Icons.keyboard_arrow_down,
            size: 20.sp,
            color: const Color(0xFF666666),
          ),
          items: items.map((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 4.h),
                child: Text(
                  item,
                  style: GoogleFonts.poppins(fontSize: 13.sp, color: Colors.white),
                ),
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  // --- Logic & Pickers ---

  bool _isPickerOpen = false;

  Future<void> _selectDateRange(BuildContext context) async {
    if (_isPickerOpen) return;
    _isPickerOpen = true;

    try {
      final DateTimeRange? picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime.now().subtract(const Duration(days: 365)),
        lastDate: DateTime.now().add(const Duration(days: 365)),
        initialDateRange: _selectedDateRange,
        initialEntryMode: DatePickerEntryMode.calendarOnly,
        builder: (context, child) {
          return Theme(
            data: ThemeData.light(useMaterial3: true).copyWith(
              colorScheme: ColorScheme.light(
                primary: _navyColor,
                onPrimary: AppTheme.white,
                surface: AppTheme.white,
                onSurface: _navyColor,
              ),
              datePickerTheme: DatePickerThemeData(
                backgroundColor: AppTheme.white,
                headerBackgroundColor: _navyColor,
                headerForegroundColor: AppTheme.white,
                rangePickerHeaderBackgroundColor: _navyColor,
                rangePickerHeaderForegroundColor: AppTheme.white,
                rangeSelectionBackgroundColor: _navyColor.withOpacity(0.1),
                dayStyle: GoogleFonts.montserrat(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
                yearStyle: GoogleFonts.poppins(),
                headerHeadlineStyle: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                headerHelpStyle: GoogleFonts.poppins(),
              ),
              textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme),
            ),
            child: child!,
          );
        },
      );
      if (picked != null) {
        setState(() => _selectedDateRange = picked);
        widget.onDateRangeChanged(picked);
      }
    } finally {
      _isPickerOpen = false;
    }
  }

  Future<void> _selectTime(BuildContext context, bool isStart) async {
    if (_isPickerOpen) return;
    _isPickerOpen = true;

    try {
      final TimeOfDay? picked = await showTimePicker(
        context: context,
        initialTime: isStart
            ? (_startTime ?? TimeOfDay.now())
            : (_endTime ?? TimeOfDay.now()),
        builder: (context, child) {
          return Theme(
            data: ThemeData.light(useMaterial3: true).copyWith(
              colorScheme: ColorScheme.light(
                primary: _navyColor,
                onPrimary: Colors.white,
                surface: Colors.white,
                onSurface: _navyColor,
              ),
              timePickerTheme: TimePickerThemeData(
                backgroundColor: Colors.white,
                hourMinuteTextColor: _navyColor,
                hourMinuteColor: _navyColor.withOpacity(0.12),
                dayPeriodTextColor: _navyColor,
                dayPeriodColor: _navyColor.withOpacity(0.12),
                dayPeriodBorderSide: BorderSide(color: _navyColor.withOpacity(0.1)),
                dialHandColor: _navyColor,
                dialTextColor: WidgetStateColor.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) return Colors.white;
                  return _navyColor;
                }),
                dialBackgroundColor: Colors.grey.shade100,
                helpTextStyle: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  color: _navyColor,
                ),
                entryModeIconColor: _navyColor,
              ),
              textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme),
            ),
            child: child!,
          );
        },
      );
      if (picked != null) {
        setState(() {
          if (isStart) {
            _startTime = picked;
          } else {
            _endTime = picked;
          }
        });
        widget.onTimeRangeChanged(_startTime, _endTime);
      }
    } finally {
      _isPickerOpen = false;
    }
  }

  // --- Mobile Modal ---

  void _showMobileFilterModal(BuildContext context) {
    String? modalError;
    bool isApplying = false;
    bool shouldShake = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return IgnorePointer(
            ignoring: isApplying,
            child: Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: BoxDecoration(
                gradient: _getBackgroundGradient(),
                borderRadius: BorderRadius.vertical(top: Radius.circular(30.r)),
              ),
              padding: EdgeInsets.all(24.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2.r),
                      ),
                    ),
                  ),
                  SizedBox(height: 24.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Search Filters',
                        style: GoogleFonts.poppins(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      TextButton(
                        onPressed: isApplying
                            ? null
                            : () {
                                setModalState(() {
                                  _selectedEventName = AppStrings.selectEvent;
                                  _selectedDateRange = null;
                                  _startTime = null;
                                  _endTime = null;
                                  _selectedDays = AppStrings.select;
                                  _selectedStatus = AppStrings.select;
                                  modalError = null;
                                  shouldShake = false;
                                });
                                setState(() {
                                  _selectedEventName = AppStrings.selectEvent;
                                  _selectedDateRange = null;
                                  _startTime = null;
                                  _endTime = null;
                                  _selectedDays = AppStrings.select;
                                  _selectedStatus = AppStrings.select;
                                });
                                // Trigger callbacks with defaults to clear filters in parent
                                widget.onEventNameChanged(_selectedEventName);
                                widget.onDateRangeChanged(_selectedDateRange);
                                widget.onTimeRangeChanged(_startTime, _endTime);
                                widget.onDaysChanged(_selectedDays);
                                widget.onStatusChanged(_selectedStatus);
                              },
                        child: Text(
                          'Reset',
                          style: GoogleFonts.poppins(
                            color: Colors.white70,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w500,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 24.h),

                  // Mobile Fields
                  _mobileLabel('Event Name'),
                  _mobileDropdown(
                    value: _selectedEventName,
                    hint: AppStrings.selectEvent,
                    items: [
                      AppStrings.selectEvent,
                      ...widget.sports,
                    ],
                    onChanged: (val) {
                      setModalState(() {
                        _selectedEventName = val!;
                        modalError = null;
                        shouldShake = false;
                      });
                      setState(() => _selectedEventName = val!);
                      widget.onEventNameChanged(val!);
                    },
                    menuWidth: 310.w,
                  ),

                  SizedBox(height: 16.h),
                  _mobileLabel('Date Range'),
                  Row(
                    children: [
                      Expanded(
                        child: _mobileInput(
                          text: _selectedDateRange != null
                              ? AppDateUtils.formatGlobalDate(
                                  ref,
                                  _selectedDateRange!.start,
                                )
                              : AppStrings.startDate,
                          onTap: () async {
                            await _selectDateRange(context);
                            setModalState(() {
                              modalError = null;
                              shouldShake = false;
                            });
                          },
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: _mobileInput(
                          text: _selectedDateRange != null
                              ? AppDateUtils.formatGlobalDate(
                                  ref,
                                  _selectedDateRange!.end,
                                )
                              : AppStrings.endDate,
                          onTap: () async {
                            await _selectDateRange(context);
                            setModalState(() {
                              modalError = null;
                              shouldShake = false;
                            });
                          },
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 16.h),
                  _mobileLabel(AppStrings.timeRange),
                  Row(
                    children: [
                      Expanded(
                        child: _mobileInput(
                          text: _startTime != null
                              ? _startTime!.format(context)
                              : AppStrings.startTime,
                          icon: Icons.access_time,
                          onTap: () async {
                            await _selectTime(context, true);
                            setModalState(() {
                              modalError = null;
                              shouldShake = false;
                            });
                          },
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: _mobileInput(
                          text: _endTime != null ? _endTime!.format(context) : 'End Time',
                          icon: Icons.access_time,
                          onTap: () async {
                            await _selectTime(context, false);
                            setModalState(() {
                              modalError = null;
                              shouldShake = false;
                            });
                          },
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 16.h),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _mobileLabel(AppStrings.days),
                            _mobileDropdown(
                              value: _selectedDays,
                              hint: AppStrings.selectDays,
                              items: [
                                AppStrings.select,
                                'Weekdays',
                                'Weekends',
                                'All Days',
                              ],
                              onChanged: (val) {
                                setModalState(() {
                                  _selectedDays = val!;
                                  modalError = null;
                                  shouldShake = false;
                                });
                                setState(() => _selectedDays = val!);
                                widget.onDaysChanged(val!);
                              },
                              menuWidth: 148.w,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _mobileLabel(AppStrings.status),
                            _mobileDropdown(
                              value: _selectedStatus,
                              hint: AppStrings.selectStatus,
                              items: [
                                AppStrings.select,
                                AppStrings.waiting,
                                AppStrings.confirmed,
                                AppStrings.cancelled,
                              ],
                              onChanged: (val) {
                                setModalState(() {
                                  _selectedStatus = val!;
                                  modalError = null;
                                  shouldShake = false;
                                });
                                setState(() => _selectedStatus = val!);
                                widget.onStatusChanged(val!);
                              },
                              menuWidth: 148.w,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const Spacer(),

                  if (modalError != null)
                    FadeInUp(
                      duration: const Duration(milliseconds: 300),
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 12.h),
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8.r),
                            border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: Colors.redAccent,
                                size: 18.sp,
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: Text(
                                  modalError!,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  SizedBox(
                    width: double.infinity,
                    height: 52.h,
                    child: SmoothShake(
                      trigger: shouldShake,
                      duration: const Duration(milliseconds: 500),
                      child: ElevatedButton(
                        onPressed: (isApplying)
                            ? null
                            : () async {
                                setModalState(() => modalError = null);
                                final bool isAnyFilterSelected =
                                    _selectedEventName != AppStrings.selectEvent ||
                                    _selectedDateRange != null ||
                                    _startTime != null ||
                                    _endTime != null ||
                                    (_selectedDays != AppStrings.select &&
                                        _selectedDays != AppStrings.selectDays) ||
                                    (_selectedStatus != AppStrings.select &&
                                        _selectedStatus != AppStrings.selectStatus);

                                if (!isAnyFilterSelected) {
                                  setModalState(() {
                                    modalError =
                                        'Please select at least one filter to apply';
                                    shouldShake = true;
                                  });

                                  // Reset shake after animation completes
                                  Future.delayed(const Duration(milliseconds: 500), () {
                                    if (context.mounted) {
                                      setModalState(() => shouldShake = false);
                                    }
                                  });

                                  Future.delayed(const Duration(seconds: 3), () {
                                    if (context.mounted) {
                                      setModalState(() => modalError = null);
                                    }
                                  });
                                } else {
                                  setModalState(() {
                                    modalError = null;
                                    shouldShake = false;
                                    isApplying = true;
                                  });

                                  // Visual feedback for applying
                                  await Future.delayed(const Duration(milliseconds: 600));

                                  if (context.mounted) {
                                    Navigator.pop(context);
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: _navyColor,
                          disabledBackgroundColor: Colors.white,
                          disabledForegroundColor: _navyColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16.r),
                          ),
                          elevation: 4,
                          shadowColor: Colors.black26,
                        ),
                        child: isApplying
                            ? SizedBox(
                                height: 20.h,
                                width: 20.h,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(_navyColor),
                                ),
                              )
                            : Text(
                                AppStrings.applyFilters,
                                style: GoogleFonts.poppins(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _mobileLabel(String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          color: Colors.white70,
        ),
      ),
    );
  }

  Widget _mobileDropdown({
    required String value,
    required String hint,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    required double menuWidth,
  }) {
    return Container(
      height: 42.h,
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: Colors.white10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          alignment: Alignment.center,
          borderRadius: BorderRadius.circular(12.r),
          elevation: 0,
          menuWidth: menuWidth,
          value: items.contains(value) ? value : null,
          hint: Text(
            hint,
            style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14.sp),
          ),
          dropdownColor: _navyColor,
          menuMaxHeight: 300,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 14.sp),
          isExpanded: true,
          icon: Icon(Icons.keyboard_arrow_down, color: Colors.white70),
          items: items
              .map(
                (e) => DropdownMenuItem(
                  value: e,
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 6.h),
                    child: Text(
                      e,
                      style: GoogleFonts.poppins(color: Colors.white, fontSize: 14.sp),
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _mobileInput({
    required String text,
    IconData? icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 42.h,
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: GoogleFonts.poppins(fontSize: 14.sp, color: Colors.white),
              ),
            ),
            if (icon != null) Icon(icon, size: 18.sp, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}

class SmoothShake extends StatefulWidget {
  final Widget child;
  final bool trigger;
  final Duration duration;
  final double offset;

  const SmoothShake({
    super.key,
    required this.child,
    required this.trigger,
    this.duration = const Duration(milliseconds: 500),
    this.offset = 12.0,
  });

  @override
  State<SmoothShake> createState() => _SmoothShakeState();
}

class _SmoothShakeState extends State<SmoothShake> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didUpdateWidget(covariant SmoothShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger && !oldWidget.trigger) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double progress = _controller.value;
        if (progress == 0.0 || progress == 1.0) {
          return child ?? widget.child;
        }
        // Damped sine wave shake animation:
        // amplitude * sin(progress * cycles * 2 * pi) * (1 - progress)
        // 3 cycles gives 3 clean back-and-forth oscillations.
        final double radians = progress * 3 * 2 * math.pi;
        final double translation = widget.offset * math.sin(radians) * (1.0 - progress);
        return Transform.translate(
          offset: Offset(translation, 0),
          child: child ?? widget.child,
        );
      },
      child: widget.child,
    );
  }
}

