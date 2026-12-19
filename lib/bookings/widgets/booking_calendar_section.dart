import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

class BookingCalendarSection extends StatelessWidget {
  final DateTime currentDate;
  final DateTime selectedDate;
  final Set<DateTime>? selectedDates; // New for multi-select
  final List<dynamic>? apiCalendar;
  final int pageMonth; // 0 = current month, 1–5 = future months
  final bool isLoading;

  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<DateTime> onDateSelected;

  const BookingCalendarSection({
    super.key,
    required this.currentDate,
    required this.selectedDate,
    this.selectedDates,
    required this.apiCalendar,
    required this.pageMonth,
    this.isLoading = false,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onDateSelected,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,

      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;

        // Swipe left means next month
        if (velocity < -300) {
          if (_canGoNext()) {
            onNextMonth();
          }
          return;
        }

        // Swipe right means previous month
        if (velocity > 300) {
          if (_canGoPrev()) {
            onPreviousMonth();
          }
          return;
        }
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: BoxDecoration(
          gradient: AppTheme.selectionGradient,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: AppTheme.white),
          boxShadow: [
            BoxShadow(
              color: AppTheme.black.withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 0),
            ),
          ],
        ),
        child: Column(
          children: [
            _buildMonthNavigation(),
            SizedBox(height: 12.h),
            _buildCalendarGrid(context),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthNavigation() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                DateFormat('MMMM yyyy').format(currentDate),
                style: GoogleFonts.poppins(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
                maxLines: 1,
              ),
            ),
          ),
          Row(
            children: [
              IconButton(
                onPressed: _canGoPrev() ? onPreviousMonth : null,
                icon: Icon(
                  Icons.chevron_left,
                  size: 24.sp,
                  color: _canGoPrev() ? Colors.black87 : Colors.grey.shade400,
                ),
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
              ),
              SizedBox(width: 20.w),
              IconButton(
                onPressed: _canGoNext() ? onNextMonth : null,
                icon: Icon(
                  Icons.chevron_right,
                  size: 24.sp,
                  color: _canGoNext() ? Colors.black87 : Colors.grey.shade400,
                ),
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarGrid(BuildContext context) {
    final firstDayOfMonth = DateTime(currentDate.year, currentDate.month, 1);

    // Sunday start calendar
    final int startOffset = firstDayOfMonth.weekday % 7;
    final firstDayOfGrid = firstDayOfMonth.subtract(Duration(days: startOffset));

    final lastDayOfMonth = DateTime(currentDate.year, currentDate.month + 1, 0);
    final int totalDaysInGrid = startOffset + lastDayOfMonth.day;
    final int totalRows = (totalDaysInGrid / 7).ceil();

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          child: Row(
            children:
                [
                      AppStrings.su,
                      AppStrings.mo,
                      AppStrings.tu,
                      AppStrings.we,
                      AppStrings.th,
                      AppStrings.fr,
                      AppStrings.sa,
                    ]
                    .map(
                      (day) => Expanded(
                        child: Center(
                          child: Text(
                            day,
                            style: GoogleFonts.poppins(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
          ),
        ),

        ...List.generate(totalRows, (week) {
          return Row(
            children: List.generate(7, (day) {
              final currentDayDate = firstDayOfGrid.add(Duration(days: week * 7 + day));

              final normalizedCurrentDay = DateTime(
                currentDayDate.year,
                currentDayDate.month,
                currentDayDate.day,
              );

              final isCurrentMonth =
                  normalizedCurrentDay.month == currentDate.month &&
                  normalizedCurrentDay.year == currentDate.year;

              final isSelected = selectedDates != null
                  ? selectedDates!.any(
                      (d) =>
                          d.year == normalizedCurrentDay.year &&
                          d.month == normalizedCurrentDay.month &&
                          d.day == normalizedCurrentDay.day,
                    )
                  : selectedDate.year == normalizedCurrentDay.year &&
                        selectedDate.month == normalizedCurrentDay.month &&
                        selectedDate.day == normalizedCurrentDay.day;

              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);

              final bool isToday =
                  normalizedCurrentDay.year == today.year &&
                  normalizedCurrentDay.month == today.month &&
                  normalizedCurrentDay.day == today.day;

              final bool isPastDate = normalizedCurrentDay.isBefore(today) && !isToday;

              if (isLoading && isCurrentMonth) {
                return Expanded(
                  child: Shimmer.fromColors(
                    baseColor: Colors.grey[300]!,
                    highlightColor: Colors.grey[100]!,
                    child: Container(
                      height: 34.h,
                      margin: EdgeInsets.all(3.r),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                  ),
                );
              }

              final apiData = _findCalendarData(normalizedCurrentDay);

              // IMPORTANT:
              // Earlier condition used isCurrentMonth, so previous/next month
              // filler dates were always blank.
              //
              // New logic:
              // 1. Show date if API has data, even if it belongs to previous/next month.
              // 2. Show past current-month dates as grey.
              // 3. Keep dates blank only when there is no API data.
              final bool isVisible = apiData != null || (isCurrentMonth && isPastDate);

              Color dayColor = Colors.transparent;
              Color textColor = Colors.black87;

              if (isVisible) {
                if (apiData != null) {
                  dayColor = _getApiDateColor(apiData);
                  if (dayColor == Colors.transparent) {
                    textColor = Colors.black87;
                  } else if (_isYellowOrLightColor(dayColor)) {
                    textColor = Colors.black;
                  } else {
                    textColor = Colors.white;
                  }
                  if (dayColor == Colors.transparent && isPastDate) {
                    dayColor = const Color(0xFFB0B0B0);
                    textColor = Colors.black54;
                  }
                } else {
                  dayColor = const Color(0xFFB0B0B0);
                  textColor = Colors.white;
                }
              }

              final bool isClickable = apiData != null && !isPastDate;

              return Expanded(
                child: GestureDetector(
                  onTap: isClickable
                      ? () {
                          onDateSelected(normalizedCurrentDay);
                        }
                      : (isVisible && isPastDate)
                      ? () {
                          _showInvalidDatePopup(context);
                        }
                      : null,
                  child: Container(
                    height: 34.h,
                    margin: EdgeInsets.all(3.r),
                    decoration: BoxDecoration(
                      color: isVisible ? dayColor : Colors.transparent,
                      borderRadius: BorderRadius.circular(4.r),
                      border: isSelected && isVisible
                          ? Border.all(color: const Color(0xFF007BFF), width: 2.w)
                          : null,
                      boxShadow: isSelected && isVisible
                          ? [
                              BoxShadow(
                                color: const Color(0xFF007BFF).withValues(alpha: 0.4),
                                blurRadius: 6,
                                spreadRadius: 0.5,
                              ),
                            ]
                          : null,
                    ),
                    child: isVisible
                        ? Center(
                            child: Text(
                              normalizedCurrentDay.day.toString().padLeft(2, '0'),
                              textAlign: TextAlign.center,
                              style: GoogleFonts.montserrat(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0,
                                color: textColor,
                              ),
                            ),
                          )
                        : null,
                  ),
                ),
              );
            }),
          );
        }),
      ],
    );
  }

  Color _getApiDateColor(Map<String, dynamic> apiData) {
    final colorCode =
        apiData['color_code']?.toString().trim() ??
        apiData['colorCode']?.toString().trim();

    if (colorCode == null || colorCode.isEmpty) {
      return Colors.transparent;
    }

    if (colorCode.startsWith('#')) {
      return _parseHexColor(colorCode);
    }

    switch (colorCode.toLowerCase()) {
      case 'orange':
        return Colors.orange;

      case 'red':
        return Colors.red;

      case 'green':
        return const Color(0xFF008000);

      case 'blue':
        return const Color(0xFF007BFF);

      case 'grey':
      case 'gray':
        return const Color(0xFFB0B0B0);

      case 'yellow':
        return const Color(0xFFFFFF00);

      default:
        return Colors.transparent;
    }
  }

  bool _isYellowOrLightColor(Color color) {
    if (color == Colors.transparent) return false;
    // Check for yellow/amber tones (high red & green, low blue)
    final bool isYellow = color.r > 0.7 && color.g > 0.6 && color.b < 0.45;
    // Check luminance (> 0.55 means a light background where white text has poor contrast)
    return isYellow || color.computeLuminance() > 0.55;
  }

  // Widget _buildCalendarGrid(BuildContext context) {
  //   final firstDayOfMonth = DateTime(currentDate.year, currentDate.month, 1);
  //   final int startOffset = firstDayOfMonth.weekday % 7;
  //   final firstDayOfGrid = firstDayOfMonth.subtract(Duration(days: startOffset));
  //   final lastDayOfMonth = DateTime(currentDate.year, currentDate.month + 1, 0);
  //   final int totalDaysInGrid = startOffset + lastDayOfMonth.day;
  //   final int totalRows = (totalDaysInGrid / 7).ceil();
  //
  //   return Column(
  //     children: [
  //       Padding(
  //         padding: EdgeInsets.symmetric(vertical: 8.h),
  //         child: Row(
  //           children: [
  //             AppStrings.su,
  //             AppStrings.mo,
  //             AppStrings.tu,
  //             AppStrings.we,
  //             AppStrings.th,
  //             AppStrings.fr,
  //             AppStrings.sa,
  //           ]
  //               .map(
  //                 (day) => Expanded(
  //                   child: Center(
  //                     child: Text(
  //                       day,
  //                       style: GoogleFonts.poppins(
  //                         fontSize: 13.sp,
  //                         fontWeight: FontWeight.w500,
  //                         color: Colors.grey.shade600,
  //                       ),
  //                     ),
  //                   ),
  //                 ),
  //               )
  //               .toList(),
  //         ),
  //       ),
  //       ...List.generate(totalRows, (week) {
  //         return Row(
  //           children: List.generate(7, (day) {
  //             final currentDayDate =
  //                 firstDayOfGrid.add(Duration(days: week * 7 + day));
  //             final isCurrentMonth = currentDayDate.month == currentDate.month;
  //
  //             final isSelected = selectedDates != null
  //                 ? selectedDates!.contains(currentDayDate)
  //                 : (selectedDate.day == currentDayDate.day &&
  //                     selectedDate.month == currentDayDate.month &&
  //                     selectedDate.year == currentDayDate.year);
  //
  //             final now = DateTime.now();
  //             final today = DateTime(now.year, now.month, now.day);
  //             final bool isToday = currentDayDate.year == today.year &&
  //                 currentDayDate.month == today.month &&
  //                 currentDayDate.day == today.day;
  //             final isPastDate = currentDayDate.isBefore(today) && !isToday;
  //
  //             if (isLoading && isCurrentMonth) {
  //               return Expanded(
  //                 child: Shimmer.fromColors(
  //                   baseColor: Colors.grey[300]!,
  //                   highlightColor: Colors.grey[100]!,
  //                   child: Container(
  //                     height: 34.h,
  //                     margin: EdgeInsets.all(3.r),
  //                     decoration: BoxDecoration(
  //                       color: Colors.white,
  //                       borderRadius: BorderRadius.circular(4.r),
  //                     ),
  //                   ),
  //                 ),
  //               );
  //             }
  //
  //             final apiData = _findCalendarData(currentDayDate);
  //
  //             // Show a cell if it belongs to the current month being viewed AND:
  //             //  • the API returned data for this date (upcoming/today), OR
  //             //  • it is a past date of the current month (shown greyed-out)
  //             // Filler dates (prev/next month) always stay blank.
  //             final bool isVisible =
  //                 isCurrentMonth && (apiData != null || isPastDate);
  //
  //             Color dayColor = Colors.transparent;
  //             Color textColor = Colors.black87;
  //
  //             if (isVisible) {
  //               if (apiData != null) {
  //                 // Use the colour returned by the API.
  //                 final colorCode = apiData['color_code'] as String?;
  //                 Color baseColor = Colors.transparent;
  //                 if (colorCode != null && colorCode.isNotEmpty) {
  //                   if (colorCode.startsWith('#')) {
  //                     baseColor = _parseHexColor(colorCode);
  //                   } else {
  //                     switch (colorCode.toLowerCase()) {
  //                       case 'orange':
  //                         baseColor = Colors.orange;
  //                         break;
  //                       case 'red':
  //                         baseColor = Colors.red;
  //                         break;
  //                       case 'green':
  //                         baseColor = const Color(0xFF008000);
  //                         break;
  //                     }
  //                   }
  //                 }
  //                 dayColor = baseColor;
  //                 textColor = Colors.white;
  //               } else {
  //                 // Past date with no API data → grey/disabled style.
  //                 dayColor = const Color(0xFFB0B0B0);
  //                 textColor = Colors.white;
  //               }
  //             }
  //
  //             // Clickable only if the API returned data, it is in the current
  //             // month, and it is not a past date (past dates show popup).
  //             final bool isClickable =
  //                 isVisible && isCurrentMonth && !isPastDate;
  //
  //             return Expanded(
  //               child: GestureDetector(
  //                 onTap: isClickable
  //                     ? () {
  //                         onDateSelected(currentDayDate);
  //                       }
  //                     : (isVisible && isCurrentMonth && isPastDate)
  //                         ? () {
  //                             _showInvalidDatePopup(context);
  //                           }
  //                         : null,
  //                 child: Container(
  //                   height: 34.h,
  //                   margin: EdgeInsets.all(3.r),
  //                   decoration: BoxDecoration(
  //                     color: isVisible ? dayColor : Colors.transparent,
  //                     borderRadius: BorderRadius.circular(4.r),
  //                     border: isSelected && isVisible
  //                         ? Border.all(color: const Color(0xFF007BFF), width: 2.w)
  //                         : null,
  //                     boxShadow: isSelected && isVisible
  //                         ? [
  //                             BoxShadow(
  //                               color: const Color(0xFF007BFF).withValues(alpha: 0.4),
  //                               blurRadius: 6,
  //                               spreadRadius: 0.5,
  //                             )
  //                           ]
  //                         : null,
  //                   ),
  //                   child: isVisible
  //                       ? Center(
  //                           child: Text(
  //                             currentDayDate.day.toString().padLeft(2, '0'),
  //                             style: GoogleFonts.poppins(
  //                               fontSize: 14.sp,
  //                               fontWeight: FontWeight.w600,
  //                               color: textColor,
  //                             ),
  //                           ),
  //                         )
  //                       : null,
  //                 ),
  //               ),
  //             );
  //           }),
  //         );
  //       }),
  //     ],
  //   );
  // }

  void _showInvalidDatePopup(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.4),
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
        elevation: 0,
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24.r),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1A6FE8).withOpacity(0.15),
                blurRadius: 30,
                spreadRadius: 0,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon header
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 24.h),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFF8ED), Color(0xFFFFEDD0)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24.r),
                    topRight: Radius.circular(24.r),
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 56.w,
                    height: 56.w,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF9500).withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.calendar_today_rounded,
                      color: const Color(0xFFFF9500),
                      size: 26.sp,
                    ),
                  ),
                ),
              ),
              // Body
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 20.h, 24.w, 24.h),
                child: Column(
                  children: [
                    Text(
                      'Invalid Date',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 17.sp,
                        color: Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      'Please select the valid dates\n(current or upcoming).',
                      style: GoogleFonts.poppins(
                        fontSize: 13.sp,
                        color: Colors.grey.shade600,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 24.h),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1A6FE8),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.symmetric(vertical: 13.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        child: Text(
                          'Got it',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            fontSize: 14.sp,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Map<String, dynamic>? _findCalendarData(DateTime date) {
    if (apiCalendar == null) return null;
    final dateStr = DateFormat('yyyy-MM-dd').format(date);

    try {
      final match = apiCalendar!.firstWhere((item) {
        final itemDate = item is Map ? item['date'] : item.date;
        return itemDate == dateStr;
      });

      if (match is Map) return Map<String, dynamic>.from(match);
      return match.toJson();
    } catch (_) {
      return null;
    }
  }

  /// Next is enabled as long as we haven't reached 5 months ahead.
  bool _canGoNext() => pageMonth < 5;

  /// Prev is enabled only when we are NOT on the current month (pageMonth > 0).
  bool _canGoPrev() => pageMonth > 0;

  Color _parseHexColor(String hex) {
    hex = hex.replaceAll('#', '');
    if (hex.length == 6) {
      hex = 'FF$hex';
    }
    return Color(int.parse(hex, radix: 16));
  }
}
