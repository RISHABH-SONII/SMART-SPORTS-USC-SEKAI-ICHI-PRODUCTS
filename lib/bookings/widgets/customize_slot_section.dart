import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

class CustomizeSlotsSection extends StatelessWidget {
  final bool isSingleSlot;
  final bool isMultipleSlot;
  final bool showCustomizeSlots;

  final VoidCallback onSingleSlotTap;
  final VoidCallback onMultipleSlotTap;

  final Widget customizeSlotsForm;
  final Widget? summaryWidget;

  const CustomizeSlotsSection({
    super.key,
    required this.isSingleSlot,
    required this.isMultipleSlot,
    required this.showCustomizeSlots,
    required this.onSingleSlotTap,
    required this.onMultipleSlotTap,
    required this.customizeSlotsForm,
    this.summaryWidget,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 10.h, left: 8.0.w, right: 8.0.w, bottom: 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.customizeSlots,
            style: GoogleFonts.montserrat(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF333333),
            ),
          ),

          SizedBox(height: 8.h),

          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: _buildSlotOption(AppStrings.bookSingleSlot, isSingleSlot, onSingleSlotTap),
              ),
              SizedBox(width: 10.w),
              Expanded(
                flex: 3,
                child: _buildSlotOption(
                  AppStrings.bookMultipleRepeatedSlot,
                  isMultipleSlot,
                  onMultipleSlotTap,
                ),
              ),
            ],
          ),

          if (showCustomizeSlots) ...[
            SizedBox(height: 24.h),
            customizeSlotsForm,
          ],
          if (summaryWidget != null) ...[
            SizedBox(height: 16.h),
            summaryWidget!,
          ],
        ],
      ),
    );
  }

  Widget _buildSlotOption(String title, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.only(left: 8.w, top: 5.h, right: 8.w, bottom: 5.h),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4.r),
          gradient: isSelected ? AppTheme.sectionHeaderPillGradient : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12.w,
              height: 12.w,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF2B3A4F) : Colors.transparent,
                border: Border.all(
                  color: isSelected ? Colors.transparent : Colors.black87,
                  width: 1.w,
                ),
                borderRadius: BorderRadius.circular(3.r),
              ),
              child: isSelected
                  ? Icon(
                      Icons.check,
                      size: 8.w,
                      color: Colors.white,
                    )
                  : null,
            ),
            SizedBox(width: 5.w),
            Expanded(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: GoogleFonts.montserrat(
                  fontSize: 9.sp,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
