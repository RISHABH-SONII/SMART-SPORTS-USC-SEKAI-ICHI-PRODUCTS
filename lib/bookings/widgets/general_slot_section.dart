import 'package:flutter/material.dart';
import 'package:smart_sports/bookings/models/schedule_response_model.dart';
import 'package:smart_sports/bookings/widgets/common_slot_widgets.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/utils/extensions.dart';

class GeneralSlotsSection extends StatelessWidget {
  final List<CourtModel> courts;
  final Map<String, bool> selectedGeneralSlots;
  final Map<String, bool> selectedGeneralBundles;
  final String? selectedSlot;
  final void Function({
    required String court,
    required String time,
    required String slotKey,
    required bool isSelected,
  })
  onGeneralSlotSelected;
  final void Function(CourtModel, SlotBundleModel) onGeneralBundleSelected;
  final DateTime? selectedDate;
  final bool isEnabled;
  final bool isCourtDetails;
  final String? currency;

  const GeneralSlotsSection({
    super.key,
    required this.courts,
    required this.selectedGeneralSlots,
    required this.selectedGeneralBundles,
    required this.selectedSlot,
    required this.onGeneralSlotSelected,
    required this.onGeneralBundleSelected,
    this.selectedDate,
    this.currency,
    this.isEnabled = true,
    this.isCourtDetails = false,
  });

  @override
  Widget build(BuildContext context) {
    final bundles = SlotBundleModel.generateBundles(
      courts: courts,
      getSlots: getGeneralSlotsExcludingPrivilege,
      selectedBundlesMap: selectedGeneralBundles,
    );

    return BaseSlotGridSection(
      isEnabled: isEnabled,
      isCourtDetails: isCourtDetails,
      currency: currency,
      selectedTime: selectedSlot != null ? selectedSlot!.split('_')[1] : null,
      selectedCourt: selectedSlot != null
          ? '${AppStrings.courtLabel} ${selectedSlot!.split('_')[0]}'
          : null,
      selectedSlots: selectedGeneralSlots,
      bundles: bundles,
      onBundleTap: onGeneralBundleSelected,
      header: BaseSlotSectionHeader(
        title: AppStrings.generalSlots,
        selectedDate: selectedDate,
      ),
      courts: courts,
      // Cards: only non-privilege slots are returned — privilege-time cells
      // render as blank spaces inside _buildCourtRow.
      getSlots: getGeneralSlotsExcludingPrivilege,
      // Headers: ALL general slot times (including privilege ones) so every
      // time column is visible in the time-label row above the grid.
      getAllSlotsForTimeHeaders: (court) => court.generalSlots ?? [],
      // Privilege-time cells show a placeholder card instead of a blank space.
      isPrivilegeSlot: isTimePrivilegeForCourt,
      buildSlotCard: (court, slot, time, isSelected) {
        final slotKey = '${court.courtNo}_$time';
        final String courtLabel = (court.courtNo != null && court.courtNo!.toString().isNotEmpty && court.courtNo!.toString() != '0')
            ? (int.tryParse(court.courtNo!.toString()) != null
                ? '${AppStrings.courtLabel} ${court.courtNo}'
                : court.courtNo!.toString().toTitleCase())
            : ((court.courtName != null && court.courtName!.isNotEmpty && court.courtName != '0')
                ? court.courtName!.toTitleCase()
                : '${AppStrings.courtLabel} ${court.id}');
        final status = slot.status ?? 2;

        return BaseSlotCard(
          status: status,
          statusText: (slot.statusText != null && slot.statusText!.toLowerCase().contains('wait'))
              ? 'Wait Listed'
              : (status == 0
                  ? AppStrings.available
                  : (status == 1 ? 'Wait Listed' : (status == 3 ? AppStrings.rushing : (status == 4 ? 'Blocked' : AppStrings.notAvailable)))),
          colorCode: slot.colorCode,
          apiStatusText: slot.statusText,
          currency: currency,
          price: slot.price ?? 0,
          discountedPrice: slot.discountedPrice ?? 0,
          discount: slot.discount ?? 0,
          originalDiscount: slot.originalDiscount,
          isSelected: isSelected,
          showSelectedBorder: true,
          isTapEnabled: !slot.isNotAvailableSlot,
          onTap: () {
            onGeneralSlotSelected(
              court: courtLabel,
              time: time,
              slotKey: slotKey,
              isSelected: isSelected,
            );
          },
          isCourtDetails: isCourtDetails,
        );
      },
    );
  }
}

// mobile ui
// Widget _buildMobileTimeSlotsGrid(
//     List<List<String>> timeSlots,
//     List<List<String>> courts,
//     List<List<List<dynamic>>> slotStatuses,
//     )
// {
//   return Container(
//     padding: EdgeInsets.all(12.r),
//     decoration: BoxDecoration(
//       color: Colors.white,
//       borderRadius: BorderRadius.circular(16.r),
//       boxShadow: [
//         BoxShadow(
//           color: Colors.grey.withValues(alpha: 0.15),
//           spreadRadius: 2,
//           blurRadius: 10,
//           offset: const Offset(0, 4),
//         ),
//       ],
//     ),
//     child: Column(
//       children: [
//         // Time Headers - Mobile responsive
//         SingleChildScrollView(
//           scrollDirection: Axis.horizontal,
//           child: Row(
//             children: [
//               SizedBox(width: 60.w), // Space for court labels
//               ...timeSlots[0].map(
//                     (time) => Container(
//                   width: 70.w, // Fixed width for better mobile layout
//                   margin: EdgeInsets.symmetric(horizontal: 2.w),
//                   child: Center(
//                     child: Text(
//                       time,
//                       style: GoogleFonts.poppins(
//                         fontSize: 11.sp,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.black87,
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//         SizedBox(height: 12.h),
//
//         // Court Rows - Mobile responsive
//         ...List.generate(courts.length, (courtIndex) {
//           return Column(
//             children: [
//               // Court Row
//               SingleChildScrollView(
//                 scrollDirection: Axis.horizontal,
//                 child: Row(
//                   children: [
//                     // Court Label
//                     SizedBox(
//                       width: 60.w,
//                       child: Text(
//                         courts[courtIndex][0],
//                         style: GoogleFonts.poppins(
//                           fontSize: 13.sp,
//                           fontWeight: FontWeight.w600,
//                           color: Colors.black87,
//                         ),
//                       ),
//                     ),
//                     // Time Slots
//                     ...List.generate(timeSlots[courtIndex].length, (timeIndex) {
//                       return Container(
//                         width: 70.w, // Fixed width for better mobile layout
//                         margin: EdgeInsets.symmetric(horizontal: 2.w),
//                         child: _buildMobileSlotCard(
//                           timeSlots[courtIndex][timeIndex],
//                           courts[courtIndex][0],
//                           slotStatuses[courtIndex][timeIndex][0],
//                           slotStatuses[courtIndex][timeIndex][1],
//                         ),
//                       );
//                     }),
//                   ],
//                 ),
//               ),
//               SizedBox(height: 8.h),
//             ],
//           );
//         }),
//       ],
//     ),
//   );
// }

// Widget _buildMobileSlotCard(
//     String time,
//     String court,
//     String status,
//     Color statusColor,
//     )
// {
//   final isSelected = selectedSlot == '$court-$time';
//
//   return GestureDetector(
//     onTap: () {
//       setState(() {
//         // Clear other section selections
//         selectedCourt = null;
//         selectedSlotIndex = null;
//         selectedPrivilegeSlots.clear();
//         selectedPrivilegeBundles.clear();
//
//         // Set General slot selection
//         selectedSlot = '$court-$time';
//         selectedCourt = court;
//         selectedSlotType = 'General Slot';
//         selectedTime = time;
//       });
//
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Selected: $court at $time', style: GoogleFonts.poppins()),
//           backgroundColor: Colors.green,
//           behavior: SnackBarBehavior.floating,
//           duration: const Duration(seconds: 1),
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
//         ),
//       );
//     },
//     child: Container(
//       height: 80.h,
//       margin: EdgeInsets.all(1.r),
//       padding: EdgeInsets.all(6.r),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(8.r),
//         border: Border.all(
//           color: isSelected ? const Color(0xFF007BFF) : Colors.grey.shade300,
//           width: isSelected ? 2.w : 1.w,
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.grey.withValues(alpha: 0.1),
//             spreadRadius: 1,
//             blurRadius: 3,
//             offset: const Offset(0, 1),
//           ),
//         ],
//       ),
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           // 20% Off Badge
//           Container(
//             padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
//             decoration: BoxDecoration(
//               color: Colors.green,
//               borderRadius: BorderRadius.circular(3.r),
//             ),
//             child: Text(
//               '20% Off',
//               style: GoogleFonts.poppins(
//                 fontSize: 7.sp,
//                 color: Colors.white,
//                 fontWeight: FontWeight.w600,
//               ),
//             ),
//           ),
//
//           // Status Badge
//           Container(
//             padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
//             decoration: BoxDecoration(
//               color: statusColor,
//               borderRadius: BorderRadius.circular(6.r),
//             ),
//             child: Text(
//               status,
//               style: GoogleFonts.poppins(
//                 fontSize: 7.sp,
//                 color: Colors.white,
//                 fontWeight: FontWeight.w600,
//               ),
//             ),
//           ),
//
//           // Price - Mobile optimized
//           Column(
//             children: [
//               Text(
//                 'USD 50.00',
//                 style: GoogleFonts.poppins(
//                   fontSize: 7.sp,
//                   decoration: TextDecoration.lineThrough,
//                   color: Colors.grey.shade600,
//                 ),
//               ),
//               Text(
//                 'USD 49.00',
//                 style: GoogleFonts.poppins(
//                   fontSize: 9.sp,
//                   fontWeight: FontWeight.w600,
//                   color: Colors.black87,
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     ),
//   );
// }
