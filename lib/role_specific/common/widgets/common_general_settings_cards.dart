import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';

/// Common Form Row Widget for General Settings
class CommonFormRow extends StatelessWidget {
  final String label;
  final Widget child;

  const CommonFormRow({super.key, required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: GoogleFonts.montserrat(
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E283B),
            ),
          ),
        ),
        SizedBox(width: 7.18.w),
        Expanded(flex: 3, child: child),
      ],
    );
  }
}

/// Common General Settings Outer Tab Card Shell (wraps both parameters and utilization cards)
class CommonGeneralSettingsTabCard extends StatelessWidget {
  final Widget child;

  const CommonGeneralSettingsTabCard({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Container(
        constraints: BoxConstraints(maxWidth: 400.w),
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
        child: child,
      ),
    );
  }
}

/// Common Card 1: General Parameters Card
class CommonGeneralParametersCard extends StatelessWidget {
  final TextEditingController consumptionTaxController;
  final TextEditingController taxRegistrationController;
  final String selectedCurrency;
  final String? defaultDateFormat;
  final List<String> currencies;
  final ValueChanged<String?> onCurrencyChanged;
  final ValueChanged<String?>? onDefaultDateFormatChanged;
  final bool feedbackPublish;
  final ValueChanged<bool> onFeedbackPublishChanged;
  final bool? autoTaxCalc;
  final ValueChanged<bool>? onAutoTaxCalcChanged;

  const CommonGeneralParametersCard({
    super.key,
    required this.consumptionTaxController,
    required this.taxRegistrationController,
    required this.selectedCurrency,
    this.defaultDateFormat,
    required this.currencies,
    required this.onCurrencyChanged,
    this.onDefaultDateFormatChanged,
    required this.feedbackPublish,
    required this.onFeedbackPublishChanged,
    this.autoTaxCalc,
    this.onAutoTaxCalcChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Container(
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
            children: [
              // Consumption Tax
              CommonFormRow(
                label: 'Consumption Tax',
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 31.h,
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(7.r),
                          border: Border.all(color: Colors.white, width: 0.9.r),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextFormField(
                          controller: consumptionTaxController,
                          style: GoogleFonts.montserrat(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w500,
                            color: const Color(0x99333333),
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 6.h,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            hintText: '10',
                            hintStyle: GoogleFonts.montserrat(
                              color: Colors.grey.shade400,
                              fontSize: 10.sp,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 20.w,
                      child: Center(
                        child: Text(
                          '%',
                          style: GoogleFonts.montserrat(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w500,
                            color: const Color(0x99333333),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 10.h),

              // Tax Registration Number
              CommonFormRow(
                label: 'Tax Registration Number',
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 31.h,
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(7.r),
                          border: Border.all(color: Colors.white, width: 0.9.r),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextFormField(
                          controller: taxRegistrationController,
                          style: GoogleFonts.montserrat(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF1E283B),
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 6.h,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            hintText: 'XXXXXXXXXXXXXXX',
                            hintStyle: GoogleFonts.montserrat(
                              color: Colors.grey.shade400,
                              fontSize: 10.sp,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 20.w),
                  ],
                ),
              ),
              SizedBox(height: 10.h),

              // Applicable Currency
              CommonFormRow(
                label: 'Applicable Currency',
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 31.h,
                        alignment: Alignment.centerLeft,
                        padding: EdgeInsets.symmetric(horizontal: 8.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(7.r),
                        border: Border.all(color: Colors.white, width: 0.9.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedCurrency,
                          isExpanded: true,
                          isDense: true,
                          borderRadius: BorderRadius.circular(10.r),
                          dropdownColor: const Color(0xFFE2EDF7),
                          elevation: 4,
                          menuMaxHeight: 240.h,
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: Color(0xFF1E283B),
                          ),
                          selectedItemBuilder: (BuildContext context) {
                            return currencies.map<Widget>((String currency) {
                              return Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  currency,
                                  style: GoogleFonts.montserrat(
                                    fontSize: 9.5.sp,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF1E283B),
                                  ),
                                ),
                              );
                            }).toList();
                          },
                          items: currencies.map((currency) {
                            final isSelected = currency == selectedCurrency;
                            return DropdownMenuItem<String>(
                              value: currency,
                              child: Container(
                                width: double.infinity,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6.w,
                                  vertical: 4.h,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.white.withValues(alpha: 0.85)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(6.r),
                                ),
                                child: Text(
                                  currency,
                                  style: GoogleFonts.montserrat(
                                    fontSize: 9.5.sp,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? const Color(0xFF0F172A)
                                        : const Color(0xFF334155),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: onCurrencyChanged,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 20.w),
                ],
              ),
            ),
            SizedBox(height: 10.h),

              // Default Date Format
              CommonFormRow(
                label: 'Default Date Format',
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 31.h,
                        padding: EdgeInsets.symmetric(horizontal: 8.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(7.r),
                          border: Border.all(color: Colors.white, width: 0.9.r),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: AppDateUtils.findOption(defaultDateFormat)?.format ??
                                (AppDateUtils.availableFormats.any((f) => f.format == defaultDateFormat)
                                    ? defaultDateFormat
                                    : (defaultDateFormat ?? AppDateUtils.defaultFormatString)),
                            icon: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: const Color(0xFF64748B),
                              size: 18.r,
                            ),
                            items: [
                              ...AppDateUtils.availableFormats.map((opt) {
                                return DropdownMenuItem(
                                  value: opt.format,
                                  child: Text(
                                    '${opt.label} (${opt.example})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }),
                              if (defaultDateFormat != null &&
                                  AppDateUtils.findOption(defaultDateFormat) == null &&
                                  !AppDateUtils.availableFormats.any((f) => f.format == defaultDateFormat))
                                DropdownMenuItem(
                                  value: defaultDateFormat,
                                  child: Text(
                                    defaultDateFormat!,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: onDefaultDateFormatChanged,
                            style: GoogleFonts.montserrat(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF1E283B),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 20.w),
                  ],
                ),
              ),
              SizedBox(height: 10.h),

            // Feedback & Review
            CommonFormRow(
              label: 'Feedback & Review',
              child: Row(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final totalWidth = constraints.maxWidth;
                        final knobWidth = totalWidth * 0.54;
                        final isLeftSelected = !feedbackPublish;

                        return SizedBox(
                          height: 34.h,
                          width: totalWidth,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Inactive Metallic Background Bar (22.h)
                              Container(
                                height: 22.h,
                                width: totalWidth,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE2E8F0),
                                  borderRadius: BorderRadius.circular(20.r),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.9),
                                    width: 0.8.r,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.20),
                                      blurRadius: 6,
                                      spreadRadius: 1,
                                      offset: Offset.zero,
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(20.r),
                                  child: Stack(
                                    children: [
                                      // Top Inside Shadow (Inset Shadow)
                                      Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            stops: const [0.0, 0.65],
                                            colors: [
                                              Colors.black.withOpacity(0.25),
                                              Colors.transparent,
                                            ],
                                          ),
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTap: () =>
                                                  onFeedbackPublishChanged(
                                                    false,
                                                  ),
                                              child: Center(
                                                child: Text(
                                                  'UNPUBLISH',
                                                  style: GoogleFonts.montserrat(
                                                    fontSize: 9.sp,
                                                    fontWeight: FontWeight.w800,
                                                    color: const Color(
                                                      0xFF0F172A,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTap: () =>
                                                  onFeedbackPublishChanged(
                                                    true,
                                                  ),
                                              child: Center(
                                                child: Text(
                                                  'PUBLISH',
                                                  style: GoogleFonts.montserrat(
                                                    fontSize: 9.sp,
                                                    fontWeight: FontWeight.w800,
                                                    color: const Color(
                                                      0xFF0F172A,
                                                    ),
                                                  ),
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

                              // Active 3D Sliding Knob (34.h)
                              AnimatedPositioned(
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.fastOutSlowIn,
                                left: isLeftSelected
                                    ? 0
                                    : totalWidth - knobWidth,
                                width: knobWidth,
                                top: 0,
                                bottom: 0,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () =>
                                      onFeedbackPublishChanged(!isLeftSelected),
                                  child: Container(
                                    height: 34.h,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      gradient: AppTheme.darkNavyGradient,
                                      borderRadius: BorderRadius.circular(20.r),
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1.2.r,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.28),
                                          blurRadius: 6,
                                          spreadRadius: 1,
                                          offset: Offset.zero,
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      isLeftSelected ? 'UNPUBLISH' : 'PUBLISH',
                                      style: GoogleFonts.montserrat(
                                        fontSize: 9.sp,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  SizedBox(width: 20.w),
                ],
              ),
            ),
            if (autoTaxCalc != null && onAutoTaxCalcChanged != null) ...[
              SizedBox(height: 10.h),
              CommonFormRow(
                label: 'Auto Tax Calculation',
                child: Row(
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final totalWidth = constraints.maxWidth;
                          final knobWidth = totalWidth * 0.54;
                          final isLeftSelected = !autoTaxCalc!;

                          return SizedBox(
                            height: 34.h,
                            width: totalWidth,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Inactive Metallic Background Bar (22.h)
                                Container(
                                  height: 22.h,
                                  width: totalWidth,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE2E8F0),
                                    borderRadius: BorderRadius.circular(20.r),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.9),
                                      width: 0.8.r,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.20),
                                        blurRadius: 6,
                                        spreadRadius: 1,
                                        offset: Offset.zero,
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(20.r),
                                    child: Stack(
                                      children: [
                                        // Top Inside Shadow (Inset Shadow)
                                        Container(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              stops: const [0.0, 0.65],
                                              colors: [
                                                Colors.black.withOpacity(0.25),
                                                Colors.transparent,
                                              ],
                                            ),
                                          ),
                                        ),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: GestureDetector(
                                                behavior:
                                                    HitTestBehavior.opaque,
                                                onTap: () =>
                                                    onAutoTaxCalcChanged!(
                                                      false,
                                                    ),
                                                child: Center(
                                                  child: Text(
                                                    'OFF',
                                                    style:
                                                        GoogleFonts.montserrat(
                                                          fontSize: 9.sp,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color: const Color(
                                                            0xFF0F172A,
                                                          ),
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: GestureDetector(
                                                behavior:
                                                    HitTestBehavior.opaque,
                                                onTap: () =>
                                                    onAutoTaxCalcChanged!(true),
                                                child: Center(
                                                  child: Text(
                                                    'ON',
                                                    style:
                                                        GoogleFonts.montserrat(
                                                          fontSize: 9.sp,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color: const Color(
                                                            0xFF0F172A,
                                                          ),
                                                        ),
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

                                // Active 3D Sliding Knob (34.h)
                                AnimatedPositioned(
                                  duration: const Duration(milliseconds: 350),
                                  curve: Curves.fastOutSlowIn,
                                  left: isLeftSelected
                                      ? 0
                                      : totalWidth - knobWidth,
                                  width: knobWidth,
                                  top: 0,
                                  bottom: 0,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () =>
                                        onAutoTaxCalcChanged!(!isLeftSelected),
                                    child: Container(
                                      height: 34.h,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        gradient: AppTheme.darkNavyGradient,
                                        borderRadius: BorderRadius.circular(
                                          20.r,
                                        ),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.2.r,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(
                                              0.28,
                                            ),
                                            blurRadius: 6,
                                            spreadRadius: 1,
                                            offset: Offset.zero,
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        isLeftSelected ? 'OFF' : 'ON',
                                        style: GoogleFonts.montserrat(
                                          fontSize: 9.sp,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}


/// Common Card 2: Role Utilization / Color Settings Card
class CommonRoleUtilizationCard extends StatelessWidget {
  final String title;
  final Color bgColor1;
  final Color textColor1;
  final ValueChanged<Color> onBg1Changed;
  final ValueChanged<Color> onText1Changed;
  final Color bgColor2;
  final Color textColor2;
  final ValueChanged<Color> onBg2Changed;
  final ValueChanged<Color> onText2Changed;
  final Color bgColor3;
  final Color textColor3;
  final ValueChanged<Color> onBg3Changed;
  final ValueChanged<Color> onText3Changed;
  final Widget Function({
    required String criteria,
    required Color selectedBgColor,
    required Color selectedTextColor,
    required ValueChanged<Color> onBgChanged,
    required ValueChanged<Color> onTextChanged,
  })?
  buildUtilizationRow;

  const CommonRoleUtilizationCard({
    super.key,
    required this.title,
    required this.bgColor1,
    required this.textColor1,
    required this.onBg1Changed,
    required this.onText1Changed,
    required this.bgColor2,
    required this.textColor2,
    required this.onBg2Changed,
    required this.onText2Changed,
    required this.bgColor3,
    required this.textColor3,
    required this.onBg3Changed,
    required this.onText3Changed,
    this.buildUtilizationRow,
  });

  Widget _defaultBuildUtilizationRow({
    required String criteria,
    required Color selectedBgColor,
    required Color selectedTextColor,
    required ValueChanged<Color> onBgChanged,
    required ValueChanged<Color> onTextChanged,
  }) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            criteria,
            style: GoogleFonts.montserrat(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E283B),
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: CommonColorDropdown(
            selectedColor: selectedBgColor,
            isTextColor: false,
            onColorSelected: onBgChanged,
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          flex: 2,
          child: CommonColorDropdown(
            selectedColor: selectedTextColor,
            isTextColor: true,
            onColorSelected: onTextChanged,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final rowBuilder = buildUtilizationRow ?? _defaultBuildUtilizationRow;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.only(
          left: 8.w,
          right: 8.w,
          top: 12.h,
          bottom: 10.h,
        ),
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
            Text(
              title,
              style: GoogleFonts.montserrat(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E293B),
              ),
            ),
            SizedBox(height: 10.h),

            // Table Header
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    'Utilisation Criteria',
                    style: GoogleFonts.montserrat(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E283B),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Background Color',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E283B),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Text Color',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E283B),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),

            // Row 1: < 50%
            rowBuilder(
              criteria: '< 50%',
              selectedBgColor: bgColor1,
              selectedTextColor: textColor1,
              onBgChanged: onBg1Changed,
              onTextChanged: onText1Changed,
            ),
            SizedBox(height: 10.h),

            // Row 2: 50% To 75%
            rowBuilder(
              criteria: '50% To 75%',
              selectedBgColor: bgColor2,
              selectedTextColor: textColor2,
              onBgChanged: onBg2Changed,
              onTextChanged: onText2Changed,
            ),
            SizedBox(height: 10.h),

            // Row 3: > 75%
            rowBuilder(
              criteria: '> 75%',
              selectedBgColor: bgColor3,
              selectedTextColor: textColor3,
              onBgChanged: onBg3Changed,
              onTextChanged: onText3Changed,
            ),
          ],
        ),
      ),
    );
  }
}


//// coomman card 3


class ColorPickerDialog extends StatelessWidget {
  final bool isTextColor;
  final ValueChanged<Color> onColorSelected;

  const ColorPickerDialog({
    super.key,
    required this.isTextColor,
    required this.onColorSelected,
  });

  static Future<void> show(
    BuildContext context, {
    required bool isTextColor,
    required ValueChanged<Color> onColorSelected,
  }) {
    return showDialog(
      context: context,
      builder: (context) => ColorPickerDialog(
        isTextColor: isTextColor,
        onColorSelected: onColorSelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final baseColors = [
      const Color(0xFFFFFFFF),
      const Color(0xFF000000),
      const Color(0xFFE8ECEF),
      const Color(0xFF1E2A38),
      const Color(0xFF2C6B9E),
      const Color(0xFFD96B27),
      const Color(0xFF2E7D32),
      const Color(0xFF29B6F6),
      const Color(0xFF8E24AA),
      const Color(0xFF689F38),
    ];

    final standardColors = [
      const Color(0xFFC62828),
      const Color(0xFFFF3D00),
      const Color(0xFFFFB300),
      const Color(0xFFFFFF00),
      const Color(0xFF9E9D24),
      const Color(0xFF4CAF50),
      const Color(0xFF29B6F6),
      const Color(0xFF1E88E5),
      const Color(0xFF0D47A1),
      const Color(0xFF673AB7),
    ];

    final gridShades = [
      [
        const Color(0xFFF5F5F5),
        const Color(0xFF757575),
        const Color(0xFFE0E0E0),
        const Color(0xFFE3F2FD),
        const Color(0xFFE1F5FE),
        const Color(0xFFFBE9E7),
        const Color(0xFFE8F5E9),
        const Color(0xFFE0F7FA),
        const Color(0xFFF3E5F5),
        const Color(0xFFF1F8E9),
      ],
      [
        const Color(0xFFEEEEEE),
        const Color(0xFF616161),
        const Color(0xFFBDBDBD),
        const Color(0xFFBBDEFB),
        const Color(0xFFB3E5FC),
        const Color(0xFFFFCCBC),
        const Color(0xFFC8E6C9),
        const Color(0xFFB2EBF2),
        const Color(0xFFE1BEE7),
        const Color(0xFFDCEDC8),
      ],
      [
        const Color(0xFFE0E0E0),
        const Color(0xFF424242),
        const Color(0xFF9E9E9E),
        const Color(0xFF64B5F6),
        const Color(0xFF4FC3F7),
        const Color(0xFFFF8A65),
        const Color(0xFF81C784),
        const Color(0xFF4DD0E1),
        const Color(0xFFBA68C8),
        const Color(0xFFAED581),
      ],
      [
        const Color(0xFFBDBDBD),
        const Color(0xFF303030),
        const Color(0xFF757575),
        const Color(0xFF1976D2),
        const Color(0xFF0288D1),
        const Color(0xFFD84315),
        const Color(0xFF388E3C),
        const Color(0xFF0097A7),
        const Color(0xFF7B1FA2),
        const Color(0xFF558B2F),
      ],
      [
        const Color(0xFF9E9E9E),
        const Color(0xFF212121),
        const Color(0xFF424242),
        const Color(0xFF0D47A1),
        const Color(0xFF01579B),
        const Color(0xFFBF360C),
        const Color(0xFF1B5E20),
        const Color(0xFF006064),
        const Color(0xFF4A148C),
        const Color(0xFF33691E),
      ],
    ];

    Widget buildColorBox(Color color, {double size = 18}) {
      return GestureDetector(
        onTap: () {
          onColorSelected(color);
          Navigator.of(context).pop();
        },
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3.r),
            border: color == Colors.white
                ? Border.all(color: Colors.grey.shade400, width: 0.5)
                : null,
          ),
        ),
      );
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
      child: Container(
        width: 310.w,
        padding: EdgeInsets.all(14.r),
        decoration: BoxDecoration(
          color: const Color(0xFF2B2B2C),
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.35),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isTextColor ? 'Font Colour' : 'Background Colour',
                  style: GoogleFonts.montserrat(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Icon(Icons.close, color: Colors.white, size: 20.r),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            InkWell(
              onTap: () {
                onColorSelected(isTextColor ? Colors.black : Colors.white);
                Navigator.of(context).pop();
              },
              child: Row(
                children: [
                  buildColorBox(
                    isTextColor ? Colors.black : Colors.white,
                    size: 16.r,
                  ),
                  SizedBox(width: 10.w),
                  Text(
                    'Automatic',
                    style: GoogleFonts.montserrat(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 8.h),
            const Divider(color: Colors.white24, height: 1),
            SizedBox(height: 8.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: baseColors
                  .map((c) => buildColorBox(c, size: 18.r))
                  .toList(),
            ),
            SizedBox(height: 5.h),
            ...gridShades.map(
              (rowColors) => Padding(
                padding: EdgeInsets.only(bottom: 5.h),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: rowColors
                      .map((c) => buildColorBox(c, size: 18.r))
                      .toList(),
                ),
              ),
            ),
            SizedBox(height: 4.h),
            const Divider(color: Colors.white24, height: 1),
            SizedBox(height: 8.h),
            Text(
              'Standard Colours',
              style: GoogleFonts.montserrat(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 8.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: standardColors
                  .map((c) => buildColorBox(c, size: 18.r))
                  .toList(),
            ),
            SizedBox(height: 8.h),
            const Divider(color: Colors.white24, height: 1),
            SizedBox(height: 8.h),
            InkWell(
              onTap: () {
                onColorSelected(const Color(0xFF4285F4));
                Navigator.of(context).pop();
              },
              child: Row(
                children: [
                  Icon(Icons.palette_outlined, color: Colors.white, size: 16.r),
                  SizedBox(width: 10.w),
                  Text(
                    'More Colours',
                    style: GoogleFonts.montserrat(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CommonColorDropdown extends StatelessWidget {
  final Color selectedColor;
  final bool isTextColor;
  final ValueChanged<Color> onColorSelected;

  const CommonColorDropdown({
    super.key,
    required this.selectedColor,
    required this.isTextColor,
    required this.onColorSelected,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        ColorPickerDialog.show(
          context,
          isTextColor: isTextColor,
          onColorSelected: onColorSelected,
        );
      },
      child: Container(
        height: 34.h,
        padding: EdgeInsets.symmetric(horizontal: 6.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(7.r),
          border: Border.all(color: Colors.white),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: EdgeInsets.only(right: 14.w),
              child: Container(
                height: 18.h,
                width: isTextColor ? 44.w : 40.w,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selectedColor,
                  borderRadius: BorderRadius.circular(4.r),
                  border: Border.all(
                    color: Colors.black.withOpacity(0.1),
                    width: 0.8.r,
                  ),
                ),
                child: isTextColor
                    ? Text(
                        'Text',
                        style: GoogleFonts.montserrat(
                          fontSize: 9.sp,
                          fontWeight: FontWeight.w700,
                          color: selectedColor.computeLuminance() > 0.5
                              ? Colors.black
                              : Colors.white,
                        ),
                      )
                    : null,
              ),
            ),
            Positioned(
              right: 2.w,
              child: Icon(
                Icons.keyboard_arrow_down,
                size: 20.r,
                color: const Color(0xFF1E283B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
