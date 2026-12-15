import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

/// MultiColor Google-style Add Icon Widget
class MultiColorAddIcon extends StatelessWidget {
  final double size;
  const MultiColorAddIcon({super.key, this.size = 18});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size.r,
      height: size.r,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Vertical line (Red top, Green bottom)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 2.2.r,
                height: (size / 2).r,
                color: const Color(0xFFEA4335),
              ),
              Container(
                width: 2.2.r,
                height: (size / 2).r,
                color: const Color(0xFF34A853),
              ),
            ],
          ),
          // Horizontal line (Yellow left, Blue right)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: (size / 2).r,
                height: 2.2.r,
                color: const Color(0xFFFBBC05),
              ),
              Container(
                width: (size / 2).r,
                height: 2.2.r,
                color: const Color(0xFF4285F4),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Common Finance & Audit Header (Save / Cancel Actions)
class CommonFinanceHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onSave;
  final VoidCallback? onCancel;
  final Color saveButtonColor;

  const CommonFinanceHeader({
    super.key,
    this.title = 'Finance & Audit',
    this.onSave,
    this.onCancel,
    this.saveButtonColor = const Color(0xFF1E40AF),
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 22.sp,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        Row(
          children: [
            TextButton(
              onPressed: onCancel,
              style: TextButton.styleFrom(
                foregroundColor: Colors.black,
                side: const BorderSide(color: Colors.black),
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              ),
              child: Text(
                'Cancel',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.sp,
                ),
              ),
            ),
            SizedBox(width: 12.w),
            ElevatedButton(
              onPressed:
                  onSave ??
                  () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Finance settings saved successfully!',
                          style: GoogleFonts.poppins(),
                        ),
                        backgroundColor: Colors.green,
                      ),
                    );
                  },
              style: ElevatedButton.styleFrom(
                backgroundColor: saveButtonColor,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
              ),
              child: Text(
                'Save',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.sp,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Common Finance & Audit Card Component matching standardized UI
class CommonFinanceAuditCard extends StatelessWidget {
  final String startMonth;
  final String endMonth;
  final List<String> months;
  final ValueChanged<String?>? onStartMonthChanged;
  final ValueChanged<String?>? onEndMonthChanged;
  final VoidCallback? onAddPaymentMethodTap;
  final bool isReadOnly;

  const CommonFinanceAuditCard({
    super.key,
    required this.startMonth,
    required this.endMonth,
    required this.months,
    this.onStartMonthChanged,
    this.onEndMonthChanged,
    this.onAddPaymentMethodTap,
    this.isReadOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Container(
        width: double.infinity,
        height: 227.h,
        padding: EdgeInsets.only(left: 6.w, right: 6.w, top: 8.h, bottom: 6.h),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.35),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: Colors.white, width: 1.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Container(
        width: double.infinity,
        height: double.infinity,
        padding: EdgeInsets.all(14.r),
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
          mainAxisSize: MainAxisSize.min,
          children: [
            // Add New Payment Method Button
            InkWell(
              onTap: onAddPaymentMethodTap,
              borderRadius: BorderRadius.circular(24.r),
              child: Container(
                height: 27.h,
                padding: EdgeInsets.fromLTRB(15.w, 6.h, 15.w, 6.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MultiColorAddIcon(size: 14),
                    SizedBox(width: 8.w),
                    Text(
                      'Add New Payment Method',
                      style: GoogleFonts.montserrat(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF3D4043),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 22.h),

            // Financial Year Section
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left Title & Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Financial Year',
                        style: GoogleFonts.poppins(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF333333),
                          height: 1.0,
                          letterSpacing: 0,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        'You Can Choose The Start & End Of Your Financial Year .',
                        style: GoogleFonts.montserrat(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF334155),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(width: 8.w),

                // Right Month Selectors
                Row(
                  children: [
                    // START MONTH
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'START MONTH',
                          style: GoogleFonts.montserrat(
                            fontSize: 8.5.sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF334155),
                            letterSpacing: 0.3,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        _buildMonthBox(
                          context: context,
                          selectedValue: startMonth,
                          months: months,
                          onChanged: onStartMonthChanged,
                          isReadOnly: isReadOnly,
                        ),
                      ],
                    ),

                    SizedBox(width: 6.w),

                    // END MONTH
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'END MONTH',
                          style: GoogleFonts.montserrat(
                            fontSize: 8.5.sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF334155),
                            letterSpacing: 0.3,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        _buildMonthBox(
                          context: context,
                          selectedValue: endMonth,
                          months: months,
                          onChanged: onEndMonthChanged,
                          isReadOnly: isReadOnly,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildMonthBox({
    required BuildContext context,
    required String selectedValue,
    required List<String> months,
    required ValueChanged<String?>? onChanged,
    required bool isReadOnly,
  }) {
    final validValue = months.contains(selectedValue)
        ? selectedValue
        : (months.isNotEmpty ? months.first : '');

    return Container(
      height: 28.h,
      width: 96.w,
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: 6.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: (isReadOnly || onChanged == null)
          ? Center(
              child: Text(
                validValue,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                  letterSpacing: 0,
                  color: const Color(0xFF666666),
                ),
              ),
            )
          : DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: validValue,
                isExpanded: true,
                isDense: true,
                borderRadius: BorderRadius.circular(10.r),
                dropdownColor: const Color(0xFFE2EDF7),
                elevation: 4,
                menuMaxHeight: 240.h,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: Color(0xFF666666),
                ),
                selectedItemBuilder: (BuildContext context) {
                  return months.map<Widget>((String month) {
                    return Align(
                      alignment: Alignment.center,
                      child: Text(
                        month,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w600,
                          height: 1.0,
                          letterSpacing: 0,
                          color: const Color(0xFF666666),
                        ),
                      ),
                    );
                  }).toList();
                },
                items: months.map((month) {
                  final isSelected = month == validValue;
                  return DropdownMenuItem<String>(
                    value: month,
                    child: Container(
                      width: double.infinity,
                      padding:
                          EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.85)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              month,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 10.sp,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFF334155),
                              ),
                            ),
                          ),
                          if (isSelected) ...[
                            SizedBox(width: 2.w),
                            const Icon(
                              Icons.check_rounded,
                              size: 12,
                              color: Color(0xFF2563EB),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
                onChanged: onChanged,
              ),
            ),
    );
  }
}
