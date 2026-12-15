import 'package:flutter/material.dart';
import 'package:smart_sports/core/constants/app_strings.dart';

import '../models/court_specific_models/court_schedule_response_model.dart';
import 'court_common_slot_widgets.dart';

class CourtGeneralSlotsSection extends StatelessWidget {
  final CourtScheduleResponseModel schedule;
  final String courtLabel;
  final DateTime selectedDate;
  final String? currency;
  final ValueChanged<List<CourtSlot>> onSlotTap;

  const CourtGeneralSlotsSection({
    super.key,
    required this.schedule,
    required this.courtLabel,
    required this.selectedDate,
    this.currency,
    required this.onSlotTap,
  });

  @override
  Widget build(BuildContext context) {
    return CourtSlotGrid(
      header: BaseSlotSectionHeader(
        title: AppStrings.generalSlots,
        selectedDate: selectedDate,
      ),
      courtLabel: courtLabel,
      slots: schedule.generalSlots,
      privilegeTimes: schedule.privilegeSlots
          .map((slot) => slot.timeRange)
          .toSet(),
      currency: currency,
      onSlotTap: onSlotTap,
    );
  }
}
