import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

class MultipleSlotSummarySection extends StatelessWidget {
  final String title;
  final List<dynamic> availableSlots;
  final List<dynamic> waitingSlots;
  final Map<int, String> courtNames;
  final Set<String> selectedSlots;
  final Function(String) onSlotToggle;
  final String categoryPrefix;

  const MultipleSlotSummarySection({
    super.key,
    required this.title,
    required this.availableSlots,
    required this.waitingSlots,
    required this.courtNames,
    required this.selectedSlots,
    required this.onSlotToggle,
    required this.categoryPrefix,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.grey.shade300, width: 1.w),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF343A40),
            ),
          ),
          SizedBox(height: 12.h),
          const Divider(),
          SizedBox(height: 16.h),
          Text(
            'Multiple slot summary data is unavailable for the updated schedule response.',
            style: GoogleFonts.poppins(
              fontSize: 12.sp,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}
