import 'package:flutter/material.dart';

import 'branch_sport_tabs_section.dart';
import 'change_schedule_section.dart';
import 'coaches_section.dart';
import 'court_schedule_section.dart';
import 'edit_billing_section.dart';
import 'guest_seating_section.dart';

class AddEditCourtContent extends StatelessWidget {
  // ================= TAB SECTION =================
  final List<String> branches;
  final List<String> sports;
  final TabController branchTabController;
  final TabController sportTabController;
  final ValueChanged<int> onBranchTap;
  final ValueChanged<int> onSportTap;

  // ================= COURT SECTION =================
  final List<Map<String, dynamic>> courts;
  final VoidCallback onAddCourt;
  final Function(int) onDeleteCourt;
  final Function(int) onAddSchedule;
  final Function(int) onAddPrivilegeSlot;

  final Future<void> Function(Map<String, dynamic>, int, bool) onDeleteSchedule;

  final Future<bool> Function(Map<String, dynamic> court, String newStatus)
  onCourtStatusChange;

  // 🔥 NEW CALLBACKS (Required by updated CourtScheduleSection)
  final void Function(
    int courtIndex,
    int scheduleIndex,
    String key,
    dynamic value,
    bool isPrivilege,
  )
  onUpdateScheduleField;

  final void Function(int courtIndex, String key, dynamic value) onUpdateCourtField;

  // ================= COACH SECTION =================
  final List<Map<String, dynamic>> coaches;
  final bool isPremiumUser;
  final Future<bool> Function(Map<String, dynamic>) onCheckCoachBookings;
  final Future<String?> Function(BuildContext, Map<String, dynamic>)
  onShowCoachBlockingDialog;
  final Function(Map<String, dynamic>) onToggleBlock;

  // ================= BILLING =================
  final ValueChanged<String> onCurrencyChanged;
  final Function(String period, String value) onBillingAmountChanged;
  final Map<String, String> billingRates;

  // ================= CHANGE SCHEDULE =================
  final String scheduleType;
  final String? fromDate;
  final String? toDate;
  final String scheduleNote;

  final ValueChanged<String?> onScheduleTypeChanged;
  final VoidCallback onSelectFromDate;
  final VoidCallback onSelectToDate;
  final ValueChanged<String> onScheduleNoteChanged;
  final VoidCallback onScheduleCancel;
  final VoidCallback onScheduleSave;

  // ================= GUEST SEATING =================
  final bool guestSeatingAvailable;
  final String capacity;
  final ValueChanged<bool> onGuestSeatingChanged;
  final ValueChanged<String> onCapacityChanged;

  // ================= SPONSORSHIP =================
  // ================= SPONSORSHIP =================
  final List<Map<String, dynamic>> sponsorships;
  // final List<Map<String, dynamic>> sponsorshipTypes;     // 🔥 NEW
  // final List<Map<String, dynamic>> sponsorshipInclusions; // 🔥 NEW
  // final List<Map<String, dynamic>> sponsorshipRoles;      // 🔥 NEW

  final VoidCallback onAddSponsorship;
  final Function(int) onDeleteSponsorship;
  final Function(int, Map<String, dynamic>) onUpdateSponsorship;

  const AddEditCourtContent({
    super.key,

    // Tabs
    required this.branches,
    required this.sports,
    required this.branchTabController,
    required this.sportTabController,
    required this.onBranchTap,
    required this.onSportTap,

    // Courts
    required this.courts,
    required this.onAddCourt,
    required this.onDeleteCourt,
    required this.onAddSchedule,
    required this.onAddPrivilegeSlot,
    required this.onDeleteSchedule,
    required this.onCourtStatusChange,
    required this.onUpdateScheduleField, // 🔥 added
    required this.onUpdateCourtField, // 🔥 added
    // Coaches
    required this.coaches,
    required this.isPremiumUser,
    required this.onCheckCoachBookings,
    required this.onShowCoachBlockingDialog,
    required this.onToggleBlock,

    // Billing
    required this.billingRates,
    required this.onCurrencyChanged,
    required this.onBillingAmountChanged,

    // Change Schedule
    required this.scheduleType,
    required this.fromDate,
    required this.toDate,
    required this.scheduleNote,
    required this.onScheduleTypeChanged,
    required this.onSelectFromDate,
    required this.onSelectToDate,
    required this.onScheduleNoteChanged,
    required this.onScheduleCancel,
    required this.onScheduleSave,

    // Guest Seating
    required this.guestSeatingAvailable,
    required this.capacity,
    required this.onGuestSeatingChanged,
    required this.onCapacityChanged,

    // Sponsorship
    required this.sponsorships,
    // required this.sponsorshipTypes,      // 🔥 NEW
    // required this.sponsorshipInclusions, // 🔥 NEW
    // required this.sponsorshipRoles,      // 🔥 NEW
    required this.onAddSponsorship,
    required this.onDeleteSponsorship,
    required this.onUpdateSponsorship,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ================= Branch + Sport Tabs =================
          BranchSportTabsSection(
            branches: branches,
            sports: sports,
            branchController: branchTabController,
            sportController: sportTabController,
            onBranchTap: onBranchTap,
            onSportTap: onSportTap,
          ),

          const SizedBox(height: 24),

          // ================= Court Schedule =================
          CourtScheduleSection(
            courts: courts,
            onAddCourt: onAddCourt,
            onDeleteCourt: onDeleteCourt,
            onAddSchedule: onAddSchedule,
            onAddPrivilegeSlot: onAddPrivilegeSlot,
            onDeleteSchedule: onDeleteSchedule,
            onCourtStatusChange: onCourtStatusChange,
            onUpdateScheduleField: onUpdateScheduleField, // 🔥 passed
            onUpdateCourtField: onUpdateCourtField, // 🔥 passed
          ),

          const SizedBox(height: 24),

          // ================= Coaches =================
          CoachesSection(
            coaches: coaches,
            isPremiumUser: isPremiumUser,
            onCheckCoachBookings: onCheckCoachBookings,
            onShowCoachBlockingDialog: onShowCoachBlockingDialog,
            onToggleBlock: onToggleBlock,
          ),

          const SizedBox(height: 24),

          // ================= Change Schedule =================
          ChangeScheduleSection(
            scheduleType: scheduleType,
            fromDate: fromDate,
            toDate: toDate,
            note: scheduleNote,
            onTypeChanged: onScheduleTypeChanged,
            onSelectFromDate: onSelectFromDate,
            onSelectToDate: onSelectToDate,
            onNoteChanged: onScheduleNoteChanged,
            onCancel: onScheduleCancel,
            onSave: onScheduleSave,
          ),

          const SizedBox(height: 24),

          // ================= Billing =================
          EditBillingSection(
            billingRates: billingRates,
            onCurrencyChanged: onCurrencyChanged,
            onAmountChanged: onBillingAmountChanged,
          ),

          const SizedBox(height: 24),

          // ================= Guest Seating =================
          GuestSeatingSection(
            guestSeatingAvailable: guestSeatingAvailable,
            capacity: capacity,
            onAvailabilityChanged: onGuestSeatingChanged,
            onCapacityChanged: onCapacityChanged,
          ),

          const SizedBox(height: 24),

          // ================= Sponsorship =================
          // ================= Sponsorship =================
          // SponsorshipSection(
          //   sponsorships: sponsorships,
          //   typeList: sponsorshipTypes,
          //   inclusionList: sponsorshipInclusions,
          //   roleList: sponsorshipRoles,
          //   onAdd: onAddSponsorship,
          //   onDelete: onDeleteSponsorship,
          //   onUpdate: onUpdateSponsorship,
          // ),
        ],
      ),
    );
  }
}
