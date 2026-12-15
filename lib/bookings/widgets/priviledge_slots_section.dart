import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/bookings/models/schedule_response_model.dart';
import 'package:smart_sports/bookings/widgets/common_slot_widgets.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/extensions.dart';

class PrivilegeSlotsSection extends StatelessWidget {
  final List<CourtModel> courts;
  final Map<String, bool> selectedPrivilegeSlots;
  final Map<String, bool> selectedPrivilegeBundles;
  final String? selectedSlot;
  final void Function({
    required String court,
    required String time,
    required String slotKey,
    required bool isSelected,
  })
  onPrivilegeSlotSelected;
  final void Function(CourtModel, SlotBundleModel) onPrivilegeBundleSelected;
  final DateTime? selectedDate;
  final bool isEnabled;

  final bool showUpgradeButton;
  final VoidCallback? onUpgradeTap;
  final bool isCourtDetails;
  final String? currency;

  const PrivilegeSlotsSection({
    super.key,
    required this.courts,
    required this.selectedPrivilegeSlots,
    required this.selectedPrivilegeBundles,
    required this.selectedSlot,
    required this.onPrivilegeSlotSelected,
    required this.onPrivilegeBundleSelected,
    this.selectedDate,
    this.currency,
    this.isEnabled = true,
    this.showUpgradeButton = true,
    this.onUpgradeTap,
    this.isCourtDetails = false,
  });

  @override
  Widget build(BuildContext context) {
    final bundles = SlotBundleModel.generateBundles(
      courts: courts,
      getSlots: (court) => court.privilegeSlots ?? [],
      selectedBundlesMap: selectedPrivilegeBundles,
    );

    return BaseSlotGridSection(
      isEnabled: isEnabled,
      isCourtDetails: isCourtDetails,
      currency: currency,
      selectedTime: selectedSlot != null ? selectedSlot!.split('_')[1] : null,
      selectedCourt: selectedSlot != null
          ? '${AppStrings.courtLabel} ${selectedSlot!.split('_')[0]}'
          : null,
      selectedSlots: selectedPrivilegeSlots,
      bundles: bundles,
      onBundleTap: onPrivilegeBundleSelected,
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BaseSlotSectionHeader(
            title: AppStrings.privilegeSlots,
            selectedDate: selectedDate,
          ),
          if (showUpgradeButton) ...[
            SizedBox(height: 8.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Unlock Privilege Slots By Upgrading\nNow.',
                    style: GoogleFonts.poppins(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
                InkWell(
                  onTap: onUpgradeTap,
                  borderRadius: BorderRadius.circular(24.r),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 6.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryNavy,
                      borderRadius: BorderRadius.circular(24.r),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.black.withValues(alpha: 0.25),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      'Upgrade',
                      style: GoogleFonts.poppins(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      courts: courts,
      getSlots: (court) => court.privilegeSlots ?? [],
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
            onPrivilegeSlotSelected(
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
