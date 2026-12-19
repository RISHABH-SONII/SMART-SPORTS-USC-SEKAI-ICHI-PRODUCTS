import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/exceptions/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../club/screens/settings/models/business_days_model.dart';
import '../../club/screens/settings/provider/business_days_provider.dart';
import 'common_settings_shimmer.dart';

class CommonBusinessDaysSettingCard extends ConsumerStatefulWidget {
  const CommonBusinessDaysSettingCard({super.key});

  @override
  ConsumerState<CommonBusinessDaysSettingCard> createState() =>
      _CommonBusinessDaysSettingCardState();
}

class _CommonBusinessDaysSettingCardState
    extends ConsumerState<CommonBusinessDaysSettingCard> {
  static const List<String> _defaultDaysList = [
    "Sunday",
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
    "National Holiday",
  ];

  List<String> selectWeekdays = [];
  List<String> selectWeekends = [];
  List<String> daysList = List<String>.from(_defaultDaysList);

  List<NationalHolidayItem> listOfNationalHolidays = [];

  List<Map<String, dynamic>> courtClosed = [];

  DateTime? _selectedHolidayDate;
  BusinessDaysModel? _latestApiData;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final current = ref.read(businessDaysProvider).value;
      if (current != null) {
        ref.read(businessDaysControllerProvider.notifier).syncFromApi(current);
      }
    });
  }

  void _applyModelToView(BusinessDaysModel data) {
    final parsedDays = data.allDays.isNotEmpty
        ? List<String>.from(data.allDays)
        : List<String>.from(_defaultDaysList);
    for (final item in data.courtClosed) {
      if (!parsedDays.contains(item.dayName)) {
        parsedDays.add(item.dayName);
      }
    }
    if (!parsedDays.contains('National Holiday')) {
      parsedDays.add('National Holiday');
    }

    daysList = parsedDays;
    selectWeekdays = List<String>.from(data.weekdays);
    selectWeekends = List<String>.from(data.weekends);
    listOfNationalHolidays = List<NationalHolidayItem>.from(
      data.listOfNationalHolidays,
    );
    courtClosed = data.courtClosed
        .map<Map<String, dynamic>>(
          (c) => <String, dynamic>{
            'day_name': c.dayName,
            'is_closed': c.isClosed,
          },
        )
        .toList();
  }


  bool isDaySelected(String day, List<String> selectedDays) {
    return selectedDays.contains(day);
  }

  String _formatApiDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  void _showSnackMessage(
    String message, {
    Color? backgroundColor,
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.poppins(
            fontSize: 12.sp,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
        backgroundColor: backgroundColor ?? AppTheme.onboardingActiveNavy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10.r),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleDeleteHoliday(
    int index,
    NationalHolidayItem holiday,
  ) async {
    final displayDate = AppDateUtils.formatGlobalDateString(
      ref,
      holiday.holidayDate,
    );
    final label = holiday.holidayName.trim().isNotEmpty
        ? '"${holiday.holidayName.trim()}" ($displayDate)'
        : displayDate;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 340.w),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              color: const Color(0xFFE3F0FB),
              borderRadius: BorderRadius.circular(24.r),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: 18.w,
                    vertical: 20.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD7EBFC).withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: const Color(0xFFB5DAF6),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Delete Holiday',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.onboardingActiveNavy,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        'Are you sure you want to delete the holiday $label?',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 13.sp,
                          height: 1.4,
                          color: const Color(0xFF1F2D3D),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 20.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    InkWell(
                      onTap: () => Navigator.of(dialogContext).pop(false),
                      borderRadius: BorderRadius.circular(25.r),
                      child: Container(
                        width: 108.w,
                        height: 40.h,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(25.r),
                          border: Border.all(color: Colors.white, width: 1.5),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFF6FAFE), Color(0xFFD6E4F0)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.poppins(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.onboardingActiveNavy,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 14.w),
                    InkWell(
                      onTap: () => Navigator.of(dialogContext).pop(true),
                      borderRadius: BorderRadius.circular(25.r),
                      child: Container(
                        width: 108.w,
                        height: 40.h,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(25.r),
                          border: Border.all(color: Colors.white, width: 1.5),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFF684E), Color(0xFFEB4127)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.14),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          'Delete',
                          style: GoogleFonts.poppins(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final response = await ref
          .read(businessDaysControllerProvider.notifier)
          .deleteHoliday(index, fallback: _latestApiData);
      if (response == null || !mounted) return;

      final isSuccess = response.success;
      final apiMessage = response.message.trim().isNotEmpty
          ? response.message
          : (isSuccess
              ? 'Holiday deleted successfully.'
              : 'Failed to delete holiday.');
      _showSnackMessage(
        apiMessage,
        backgroundColor: isSuccess
            ? const Color(0xFF2E7D32)
            : (response.statusCode == 422
                ? const Color(0xFFE65100)
                : const Color(0xFFD32F2F)),
      );
    } on ApiException catch (e) {
      final errorMsg = e.message.trim().isNotEmpty
          ? e.message
          : 'Failed to delete holiday.';
      _showSnackMessage(
        errorMsg,
        backgroundColor: e.statusCode == 422
            ? const Color(0xFFE65100)
            : const Color(0xFFD32F2F),
      );
    } catch (e) {
      final errorMsg = e.toString().replaceAll('Exception: ', '').trim();
      _showSnackMessage(
        errorMsg.isNotEmpty ? errorMsg : 'Failed to delete holiday.',
        backgroundColor: const Color(0xFFD32F2F),
      );
    }
  }

  Future<DateTime?> _pickDate(
    DateTime initialDate, {
    BuildContext? pickerContext,
  }) async {
    final primaryNavy = AppTheme.onboardingActiveNavy;

    return showDatePicker(
      context: pickerContext ?? context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryNavy,
              onPrimary: AppTheme.white,
              surface: AppTheme.white,
              onSurface: primaryNavy,
            ),
            datePickerTheme: DatePickerThemeData(
              headerBackgroundColor: primaryNavy,
              headerForegroundColor: AppTheme.white,
              backgroundColor: AppTheme.white,
              dayStyle: GoogleFonts.montserrat(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: primaryNavy,
                textStyle: GoogleFonts.poppins(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
  }

  Future<void> _selectHolidayDate() async {
    final DateTime? picked = await _pickDate(
      _selectedHolidayDate ?? DateTime.now(),
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedHolidayDate = picked;
      });
    }
  }

  void _handleAddHoliday() {
    if (_selectedHolidayDate == null) {
      _showSnackMessage('Please select a holiday date.');
      return;
    }

    final formattedDate = _formatApiDate(_selectedHolidayDate!);
    final alreadyExists = listOfNationalHolidays.any(
      (item) => item.holidayDate == formattedDate,
    );
    if (alreadyExists) {
      _showSnackMessage('Holiday already added for this date.');
      return;
    }

    ref.read(businessDaysControllerProvider.notifier).addHoliday(
      NationalHolidayItem(
        holidayDate: formattedDate,
        holidayName: '',
      ),
      fallback: _latestApiData,
    );

    setState(() {
      _selectedHolidayDate = null;
    });
  }

  Future<void> _showEditHolidayDialog(
    int index,
    NationalHolidayItem holiday,
  ) async {
    final existingOtherDates = listOfNationalHolidays
        .asMap()
        .entries
        .where((entry) => entry.key != index)
        .map((entry) => NationalHolidayItem.normalizeApiDate(entry.value.holidayDate))
        .toSet();

    final result = await showDialog<NationalHolidayItem>(
      context: context,
      builder: (_) => _EditHolidayDialog(
        initialName: holiday.holidayName,
        initialDate:
            AppDateUtils.parseDate(holiday.holidayDate) ?? DateTime.now(),
        existingOtherDates: existingOtherDates,
        onPickDate: (dialogCtx, initial) =>
            _pickDate(initial, pickerContext: dialogCtx),
        onDuplicateDate: () =>
            _showSnackMessage('Holiday already exists for this date.'),
        formatApiDate: _formatApiDate,
      ),
    );

    if (result != null && mounted) {
      ref.read(businessDaysControllerProvider.notifier).updateHoliday(
            index,
            result,
            fallback: _latestApiData,
          );
    }
  }



  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<BusinessDaysModel>>(
      businessDaysProvider,
      (_, next) {
        if (next.hasValue) {
          ref
              .read(businessDaysControllerProvider.notifier)
              .syncFromApi(next.requireValue);
        }
      },
    );

    final businessDaysAsync = ref.watch(businessDaysProvider);
    final controllerState = ref.watch(businessDaysControllerProvider);

    return businessDaysAsync.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => const CommonBusinessDaysSettingsShimmer(),
      error: (err, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 32.0, horizontal: 16.0),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                err.toString().replaceFirst('ApiException: ', ''),
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 13.sp,
                  color: Colors.red.shade700,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  ref.invalidate(businessDaysProvider);
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (data) {
        _latestApiData = data;
        _applyModelToView(controllerState.draft ?? data);
        return Column(
          children: [
            _buildWeekdaysANDWeekends(),
            SizedBox(height: 15),
            _buildNationalHolidays(),
            SizedBox(height: 15),
            _buildCourtClosedDays(),
          ],
        );
      },
    );
  }

  Widget _buildWeekdaysANDWeekends() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 10.3),
      decoration: BoxDecoration(
        gradient: AppTheme.userCardGradient,
        borderRadius: BorderRadius.circular(15.r),
        border: Border.all(color: Colors.white, width: 1.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.14),
            blurRadius: 8,
            spreadRadius: 1,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHearRow(
            'Weekdays & Weekends',
            true,
            'Select which days are considered weekdays and which are weekends for your club.',
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.025),
          _buildHearRow(
            'Select Weekdays',
            false,
            'Weekdays are used to match and display club schedules',
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.03),
          _buildDaysRow(
            selectWeekdays,
            null,
            onToggle: (day, selected) {
              ref.read(businessDaysControllerProvider.notifier).toggleWeekday(
                    day,
                    selected,
                    fallback: _latestApiData,
                  );
            },
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.027),
          _buildHearRow('Select Weekends', false, ''),
          SizedBox(height: MediaQuery.of(context).size.height * 0.02),
          _buildDaysRow(
            selectWeekends,
            null,
            onToggle: (day, selected) {
              ref.read(businessDaysControllerProvider.notifier).toggleWeekend(
                    day,
                    selected,
                    fallback: _latestApiData,
                  );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNationalHolidays() {
    final deletingHolidayDate = ref.watch(
      businessDaysControllerProvider.select((s) => s.deletingHolidayDate),
    );
    final newlyAddedHolidayDates = ref.watch(
      businessDaysControllerProvider.select((s) => s.newlyAddedHolidayDates),
    );
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 10.3),
      decoration: BoxDecoration(
        gradient: AppTheme.userCardGradient,
        borderRadius: BorderRadius.circular(15.r),
        border: Border.all(color: Colors.white, width: 1.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.14),
            blurRadius: 8,
            spreadRadius: 1,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _buildHearRow('National Holidays', true, 'Add and Manage National Holiday specific court schedule as needed for following National Holidays observed in your location.',),
          SizedBox(height: MediaQuery.of(context).size.height * 0.025),
          _buildHearRow('Add New Holiday', false, '',),
          SizedBox(height: MediaQuery.of(context).size.height * 0.013),
          _buildAddHolidaySection(),
          SizedBox(height: MediaQuery.of(context).size.height * 0.025),
          _buildHearRow('Holiday List', false, '',),
          SizedBox(height: MediaQuery.of(context).size.height * 0.015),
          if (listOfNationalHolidays.isEmpty)
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 12.w),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.event_busy_outlined,
                    size: 17.sp,
                    color: AppTheme.onboardingActiveNavy.withValues(alpha: 0.75),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    'No holidays found.',
                    style: GoogleFonts.poppins(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.onboardingActiveNavy.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            )
          else
            ListView.builder(
              itemCount: listOfNationalHolidays.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                final holiday = listOfNationalHolidays[index];
                final holidayName = holiday.holidayName;
                final holidayDate = holiday.holidayDate;
                final normalizedDate =
                    NationalHolidayItem.normalizeApiDate(holidayDate);
                final isNameEditable =
                    newlyAddedHolidayDates.contains(normalizedDate);
                return Column(
                  children: [
                    _buildHolidayListRow(
                      () => _showEditHolidayDialog(index, holiday),
                      () => _handleDeleteHoliday(index, holiday),
                      holidayName,
                      holidayDate,
                      isDeleting: deletingHolidayDate == normalizedDate,
                      isNameEditable: isNameEditable,
                      onNameChanged: isNameEditable
                          ? (val) {
                              ref
                                  .read(businessDaysControllerProvider.notifier)
                                  .updateHoliday(
                                    index,
                                    holiday.copyWith(holidayName: val),
                                    fallback: _latestApiData,
                                  );
                            }
                          : null,
                      rowKey: ValueKey('holiday_row_${holidayDate}_$index'),
                    ),
                    if (index != listOfNationalHolidays.length - 1)
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.015,
                      ),
                  ],
                );
              },
            ),

        ]),
      ),

    );
  }

  Widget _buildCourtClosedDays() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 10.3),
      decoration: BoxDecoration(
        gradient: AppTheme.userCardGradient,
        borderRadius: BorderRadius.circular(15.r),
        border: Border.all(color: Colors.white, width: 1.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.14),
            blurRadius: 8,
            spreadRadius: 1,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHearRow(
            'Court Closed Days',
            true,
            'If you define court schedule for Court closed days, then this setting of closed days and National holidays will be overwritten.',
          ),
          SizedBox(height: MediaQuery.of(context).size.height * 0.025),
          _buildDaysRow(
            courtClosed,
            'Court Closed Days',
            onToggle: (day, isClosed) {
              ref.read(businessDaysControllerProvider.notifier).toggleCourtClosed(
                    day,
                    isClosed,
                    fallback: _latestApiData,
                  );
            },
          ),
        ],
      ),
    );
  }


  Widget _buildFieldTooltip({
    required String message,
    required Widget child,
  }) {
    return Tooltip(
      message: message,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 3),
      preferBelow: false,
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: AppTheme.onboardingActiveNavy,
        borderRadius: BorderRadius.circular(8.r),
      ),
      textStyle: GoogleFonts.poppins(
        fontSize: 12.sp,
        fontWeight: FontWeight.w500,
        color: Colors.white,
      ),
      child: child,
    );
  }

  Widget _buildHolidayListRow(
      VoidCallback onEdit,
      VoidCallback onDelete,
      String holidayName,
      String holidayDate, {
      bool isDeleting = false,
      bool isNameEditable = false,
      ValueChanged<String>? onNameChanged,
      Key? rowKey,
      }) {


    final mediaQuery = MediaQuery.of(context).size;
    final rowHeight = mediaQuery.height * 0.036;
    final rowFontSize = mediaQuery.width * 0.027;
    final nameField = _HolidayNameField(
      key: ValueKey('name_${holidayDate}_$rowKey'),
      value: holidayName,
      readOnly: !isNameEditable,
      height: rowHeight,
      fontSize: rowFontSize,
      contentPadding: EdgeInsets.symmetric(
        horizontal: mediaQuery.width * 0.018,
      ),
      borderRadius: 6.r,
      onChanged: onNameChanged,
    );

    return Row(
      key: rowKey,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Holiday Name
        Expanded(
          flex: 3,
          child: !isNameEditable && holidayName.trim().isNotEmpty
              ? _buildFieldTooltip(
                  message: holidayName.trim(),
                  child: IgnorePointer(child: nameField),
                )
              : nameField,
        ),

        SizedBox(width: mediaQuery.width*0.01),

        // Holiday Date
        Expanded(
          flex: 5,
          child: _buildFieldTooltip(
            message: AppDateUtils.formatGlobalDateString(ref, holidayDate),
            child: Container(
              height: rowHeight,
              padding: EdgeInsets.symmetric(horizontal: mediaQuery.width*0.01),
              decoration: BoxDecoration(
                color: AppTheme.white,
                borderRadius: BorderRadius.circular(6.r),
                border: Border.all(
                  color: Colors.grey.shade300,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_month,
                    size: mediaQuery.width * 0.042,
                    color: const Color(0xFF333333),
                  ),
                  SizedBox(width: mediaQuery.width * 0.015),
                  Expanded(
                    child: Text(
                      AppDateUtils.formatGlobalDateString(ref, holidayDate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: rowFontSize,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF555555),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        SizedBox(width: mediaQuery.width*0.01),

        // Edit Button
        _buildHolidayActionButton(
          isEdit: true,
          icon: 'assets/icons/edit.svg',
          backgroundColor: const Color(0xFF17243D),
          onTap: onEdit,
        ),

        SizedBox(width: mediaQuery.width*0.01),

        // Delete Button
        _buildHolidayActionButton(
          isEdit: false,
          icon: 'assets/icons/delete_svg.svg',
          backgroundColor: const Color(0xFFB8DDF2),
          onTap: onDelete,
          isLoading: isDeleting,
        ),
      ],
    );
  }





  Widget _buildHolidayActionButton({
    required String icon,
    required Color backgroundColor,
    required VoidCallback onTap,
    required bool isEdit,
    bool isLoading = false,
  }) {

    final mediaQuery = MediaQuery.of(context).size;

    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(50.r),
      child: Container(
        width: mediaQuery.width * 0.072,
        height: mediaQuery.height * 0.036,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(50.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
          gradient:isEdit? AppTheme.darkNavyGradient: LinearGradient(
            colors: [const Color(0xFFB8DDF2), const Color(0xFFB8DDF2)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: 12.w,
                height: 12.w,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.onboardingActiveNavy,
                ),
              )
            : SizedBox(
                width: mediaQuery.width * 0.042,
                child: SvgPicture.asset(
                  icon,
                  fit: BoxFit.contain,
                  width: 12.w,
                  height: 12.h,
                ),
              ),
      ),
    );
  }




  Widget _buildAddHolidaySection() {
    final mediaQuery = MediaQuery.of(context).size;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Date Picker + Add Button
        Row(
          children: [
            // Date Picker
            Expanded(
              child: InkWell(
                onTap: _selectHolidayDate,
                borderRadius: BorderRadius.circular(7.r),
                child: Container(
                  height: mediaQuery.height*0.045,
                  padding: EdgeInsets.symmetric(horizontal: 12.w),
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(7.r),
                    border: Border.all(
                      color: const Color(0xFFE0E0E0),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _selectedHolidayDate != null
                              ? AppDateUtils.formatGlobalDate(
                                  ref,
                                  _selectedHolidayDate!,
                                )
                              : 'Select A Date',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w400,
                            color: _selectedHolidayDate != null
                                ? const Color(0xFF333333)
                                : const Color(0xFF999999),
                          ),
                        ),
                      ),

                      Icon(
                        Icons.calendar_month,
                        size: 23.sp,
                        color: const Color(0xFF333333),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SizedBox(width: 12.w),

            // Add Holiday Button
            InkWell(
              onTap: _handleAddHoliday,
              borderRadius: BorderRadius.circular(30.r),
              child: Container(
                height: mediaQuery.height*0.045,
                padding: EdgeInsets.symmetric(horizontal:mediaQuery.width*0.02,),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                  gradient: AppTheme.darkNavyGradient
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add,
                      size: 17.sp,
                      color: Colors.white,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      'Add Holiday',
                      style: GoogleFonts.poppins(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }


  Widget _buildHearRow(String title, bool fontWBold, String subTitle) {
    final mediaQuery = MediaQuery.of(context).size;

    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: mediaQuery.width * 0.04,
            fontWeight: fontWBold ? FontWeight.w600 : FontWeight.w500,
            height: 1.0,
            letterSpacing: 0,
            color: Color(0xFF333333),
          ),
        ),
        SizedBox(height: 6),
        subTitle.isEmpty
            ? SizedBox.shrink()
            : Text(
                subTitle,
                style: GoogleFonts.poppins(
                  fontSize: mediaQuery.width * 0.028,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                  letterSpacing: 0,
                  color: Color(0xFF333333),
                ),
              ),
      ],
    );
  }

  Widget _buildDaysRow(
    List selectedDays,
    String? title, {
    required void Function(String day, bool isSelected) onToggle,
  }) {
    final mediaQuery = MediaQuery.of(context).size;

    return Wrap(
      spacing: mediaQuery.width*0.02,
      runSpacing: mediaQuery.height*0.02,
      children: daysList.map((day) {

        final bool isCourtClosed = title == 'Court Closed Days';

        // National Holiday hide only when title is null
        if (day == "National Holiday" && title == null) {
          return const SizedBox.shrink();
        }

        // Get API/local list selection
        final Map<String, dynamic> courtDay = isCourtClosed
            ? courtClosed.firstWhere(
                (item) => item['day_name'] == day,
                orElse: () => <String, dynamic>{
                  "day_name": day,
                  "is_closed": 0,
                },
              )
            : const <String, dynamic>{};

        final bool isSelected = isCourtClosed
            ? courtDay['is_closed'] == 1
            : selectedDays.contains(day);

        return Container(
          width: mediaQuery.width *
              (isCourtClosed && day == "National Holiday" ? 0.29 : 0.19),
          height: mediaQuery.height * 0.07,
          alignment: Alignment.center,
          padding:  EdgeInsets.all(mediaQuery.width*0.01),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.white.withValues(alpha: 0.4)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(5.r),
            border: Border.all(
              color: AppTheme.white,
              width: 1.w,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              SizedBox(
                height: mediaQuery.height*0.032,
                width:  mediaQuery.width*0.03,
                child: Checkbox(
                  value: isSelected,
                  fillColor: WidgetStateProperty.resolveWith<Color>((states) {
                    if (states.contains(WidgetState.selected)) {
                      return AppTheme.actionBlue;
                    }
                    return Colors.transparent;
                  }),
                  side: const BorderSide(
                    color: Color(0xFF121619),
                    width: 1,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(2),
                  ),
                  onChanged: (value) {
                    onToggle(day, value == true);
                  },
                ),
              ),
              SizedBox(height:  mediaQuery.height*0.003),
              Text(
                day,
                style: GoogleFonts.poppins(
                  fontSize: mediaQuery.width * 0.025,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0,
                  color: const Color(0xFF333333),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // Widget _buildDaysRow(List selectedDays, String? title) {
  //   final mediaQuery = MediaQuery.of(context).size;
  //
  //   return Wrap(
  //     spacing: 8.w,
  //     runSpacing: 8.h,
  //     children: daysList.map((day) {
  //       final bool isSelected = selectedDays.contains(day);
  //       final bool nationalHoliday =
  //           title != 'Court Closed Days' && day == "National Holiday";
  //       print(nationalHoliday);
  //       if (nationalHoliday) {
  //         return SizedBox.shrink(child: Text("$nationalHoliday"));
  //       }
  //
  //       return Container(
  //         width:
  //             mediaQuery.width *
  //             (title == 'Court Closed Days' && day == "National Holiday"
  //                 ? 0.29
  //                 : 0.19),
  //         height: mediaQuery.height * 0.07,
  //         alignment: Alignment.center,
  //         padding: EdgeInsets.all(5),
  //         decoration: BoxDecoration(
  //           color: isSelected
  //               ? AppTheme.white.withValues(alpha: 0.4)
  //               : Colors.transparent,
  //           borderRadius: BorderRadius.circular(5.r),
  //           border: Border.all(color: AppTheme.white, width: 1.w),
  //         ),
  //         child: Center(
  //           child: Column(
  //             mainAxisAlignment: MainAxisAlignment.start,
  //             children: [
  //               SizedBox(
  //                 height: 24.h,
  //                 width: 24.w,
  //                 child: Checkbox(
  //                   value: isSelected,
  //                   fillColor: WidgetStateProperty.resolveWith<Color>((states) {
  //                     if (states.contains(WidgetState.selected)) {
  //                       return AppTheme.actionBlue;
  //                     }
  //                     return Colors.transparent;
  //                   }),
  //                   side: const BorderSide(color: Color(0xFF121619), width: 1),
  //                   shape: RoundedRectangleBorder(
  //                     borderRadius: BorderRadius.circular(2),
  //                   ),
  //                   onChanged: (value) {
  //                     setState(() {
  //                       if (value == true) {
  //                         selectedDays.add(day);
  //                       } else {
  //                         selectedDays.remove(day);
  //                       }
  //                     });
  //                   },
  //                 ),
  //               ),
  //               SizedBox(height: 2.h),
  //               Text(
  //                 day,
  //                 style: GoogleFonts.poppins(
  //                   fontSize: mediaQuery.width * 0.025,
  //                   fontWeight: FontWeight.w500,
  //                   letterSpacing: 0,
  //                   color: Color(0xFF333333),
  //                 ),
  //               ),
  //             ],
  //           ),
  //         ),
  //       );
  //     }).toList(),
  //   );
  // }
}

class _HolidayNameField extends StatefulWidget {
  final String value;
  final bool readOnly;
  final double height;
  final double fontSize;
  final EdgeInsetsGeometry contentPadding;
  final double borderRadius;
  final ValueChanged<String>? onChanged;

  const _HolidayNameField({
    super.key,
    required this.value,
    required this.readOnly,
    required this.height,
    required this.fontSize,
    required this.contentPadding,
    required this.borderRadius,
    this.onChanged,
  });

  @override
  State<_HolidayNameField> createState() => _HolidayNameFieldState();
}

class _HolidayNameFieldState extends State<_HolidayNameField> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  void _onFocusChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _focusNode = FocusNode()..addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant _HolidayNameField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.readOnly && _focusNode.hasFocus) {
      _focusNode.unfocus();
    }
    if (widget.value != _controller.text && !_focusNode.hasFocus) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = (!widget.readOnly && _focusNode.hasFocus)
        ? AppTheme.onboardingActiveNavy
        : Colors.grey.shade300;

    return Container(
      height: widget.height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: borderColor),
      ),
      child: TextFormField(
        controller: _controller,
        focusNode: _focusNode,
        readOnly: widget.readOnly,
        canRequestFocus: !widget.readOnly,
        maxLines: 1,
        textAlignVertical: TextAlignVertical.center,
        onChanged: widget.onChanged,
        style: TextStyle(fontSize: widget.fontSize),
        decoration: InputDecoration(
          hintText: 'Event Name',
          isDense: true,
          isCollapsed: true,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: widget.contentPadding,
        ),
      ),
    );
  }
}

class _EditHolidayDialog extends ConsumerStatefulWidget {
  final String initialName;
  final DateTime initialDate;
  final Set<String> existingOtherDates;
  final Future<DateTime?> Function(
    BuildContext dialogContext,
    DateTime initialDate,
  ) onPickDate;
  final VoidCallback onDuplicateDate;
  final String Function(DateTime date) formatApiDate;

  const _EditHolidayDialog({
    required this.initialName,
    required this.initialDate,
    required this.existingOtherDates,
    required this.onPickDate,
    required this.onDuplicateDate,
    required this.formatApiDate,
  });

  @override
  ConsumerState<_EditHolidayDialog> createState() => _EditHolidayDialogState();
}

class _EditHolidayDialogState extends ConsumerState<_EditHolidayDialog> {
  late final TextEditingController _nameController;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _selectedDate = widget.initialDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 340.w),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(20.w),
          decoration: BoxDecoration(
            color: const Color(0xFFE3F0FB),
            borderRadius: BorderRadius.circular(24.r),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 18.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD7EBFC).withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: const Color(0xFFB5DAF6),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Text(
                          'Edit Holiday',
                          style: GoogleFonts.poppins(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.onboardingActiveNavy,
                          ),
                        ),
                      ),
                      SizedBox(height: 14.h),
                      Text(
                        'Event Name',
                        style: GoogleFonts.poppins(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.onboardingActiveNavy,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      TextFormField(
                        controller: _nameController,
                        style: GoogleFonts.poppins(
                          fontSize: 12.sp,
                          color: const Color(0xFF333333),
                        ),
                        decoration: InputDecoration(
                          hintText: 'Event Name',
                          filled: true,
                          fillColor: AppTheme.white,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 11.h,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10.r),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10.r),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10.r),
                            borderSide: BorderSide(
                              color: AppTheme.onboardingActiveNavy,
                              width: 1.2,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 12.h),
                      Text(
                        'Holiday Date',
                        style: GoogleFonts.poppins(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.onboardingActiveNavy,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      InkWell(
                        onTap: () async {
                          final picked = await widget.onPickDate(
                            context,
                            _selectedDate,
                          );
                          if (picked != null && mounted) {
                            setState(() {
                              _selectedDate = picked;
                            });
                          }
                        },
                        borderRadius: BorderRadius.circular(10.r),
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 10.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.white,
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  AppDateUtils.formatGlobalDate(
                                    ref,
                                    _selectedDate,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12.sp,
                                    color: const Color(0xFF333333),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Icon(
                                Icons.calendar_month,
                                size: 20.sp,
                                color: AppTheme.onboardingActiveNavy,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 18.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(25.r),
                      child: Container(
                        width: 108.w,
                        height: 40.h,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(25.r),
                          border: Border.all(color: Colors.white, width: 1.5),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFF6FAFE), Color(0xFFD6E4F0)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.poppins(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.onboardingActiveNavy,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 14.w),
                    InkWell(
                      onTap: () {
                        final formattedDate = widget.formatApiDate(
                          _selectedDate,
                        );
                        if (widget.existingOtherDates.contains(formattedDate)) {
                          widget.onDuplicateDate();
                          return;
                        }
                        Navigator.of(context).pop(
                          NationalHolidayItem(
                            holidayDate: formattedDate,
                            holidayName: _nameController.text.trim(),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(25.r),
                      child: Container(
                        width: 108.w,
                        height: 40.h,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(25.r),
                          border: Border.all(color: Colors.white, width: 1.5),
                          gradient: AppTheme.darkNavyGradient,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.14),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          'Update',
                          style: GoogleFonts.poppins(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
