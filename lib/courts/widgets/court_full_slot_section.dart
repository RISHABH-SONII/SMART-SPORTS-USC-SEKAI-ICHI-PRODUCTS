import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

import '../models/court_specific_models/court_full_slots_response_model.dart';
import '../models/court_specific_models/court_schedule_response_model.dart';
import 'court_common_slot_widgets.dart';

class CourtFullSlotSection extends StatelessWidget {
  final CourtFullSlotsResponseModel? fullSlots;
  final CourtScheduleResponseModel schedule;
  final String courtLabel;
  final String? currency;
  final void Function(String period, CourtFullSlot slot) onSlotTap;

  const CourtFullSlotSection({
    super.key,
    required this.fullSlots,
    required this.schedule,
    required this.courtLabel,
    this.currency,
    required this.onSlotTap,
  });

  CourtSlotPrice? _priceFor(int billingTypeId) {
    for (final slot in [...schedule.generalSlots, ...schedule.privilegeSlots]) {
      final price = slot.priceFor(billingTypeId);
      if (price != null) return price;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final periods = [
      (AppStrings.wholeMonth, fullSlots?.wholeMonth, 5),
      (AppStrings.fullWeek, fullSlots?.fullWeek, 4),
      (AppStrings.fullDay, fullSlots?.fullDay, 3),
    ];

    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12.r),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFBED4E3), Color(0xFF97BAD6)],
        ),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.fullSlots,
            style: GoogleFonts.montserrat(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              height: 1,
              color: AppTheme.slotSectionTitle,
            ),
          ),
          SizedBox(height: 10.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(10.r),
            decoration: BoxDecoration(
              color: const Color(0xFF343A40),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Text(
              'Tap a slot to view booking and waitlist details.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 9.sp),
            ),
          ),
          SizedBox(height: 16.h),
          if (periods.every((period) => period.$2 == null))
            const Text('No full-slot details for this date.')
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  CourtRowLabel(label: courtLabel),
                  for (final (label, slot, billingId) in periods)
                    SizedBox(
                      width: 100.w,
                      child: Column(
                        children: [
                          Text(
                            label,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          SizedBox(height: 8.h),
                          if (slot != null)
                            CourtSlotCard(
                              occupancy: slot.occupancy,
                              pricing: _priceFor(billingId),
                              currency: slot.currency ?? currency,
                              onTap: () => onSlotTap(label, slot),
                            )
                          else
                            SizedBox(height: 70.h),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
