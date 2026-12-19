import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/constants/app_strings.dart';

class EmptyScheduleView extends StatelessWidget {
  const EmptyScheduleView({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 32.0.h),
        child: Column(
          children: [
            Icon(Icons.event_busy, size: 48.w, color: Colors.grey.shade400),

            SizedBox(height: 16.h),

            Text(
              AppStrings.noSchedulesAvailable,
              style: GoogleFonts.poppins(fontSize: 16.sp, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
