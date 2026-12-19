// import 'package:json_annotation/json_annotation.dart';
//
// part 'get_slots_response.g.dart';
//
// @JsonSerializable()
// class GetSlotsResponse {
//   final bool success;
//   final String date;
//
//   @JsonKey(name: 'schedules')
//   final List<SlotSchedule> schedules;
//
//   GetSlotsResponse({
//     required this.success,
//     required this.date,
//     required this.schedules,
//   });
//
//   factory GetSlotsResponse.fromJson(Map<String, dynamic> json) =>
//       _$GetSlotsResponseFromJson(json);
//
//   Map<String, dynamic> toJson() => _$GetSlotsResponseToJson(this);
// }
//
//
// @JsonSerializable()
// class SlotSchedule {
//   final int id;
//
//   @JsonKey(name: 'branch_id')
//   final int branchId;
//
//   @JsonKey(name: 'sport_id')
//   final int sportId;
//
//   @JsonKey(name: 'guest_seating')
//   final String guestSeating;
//
//   final String capacity;
//
//   final List<CourtSchedule> courts;
//
//   SlotSchedule({
//     required this.id,
//     required this.branchId,
//     required this.sportId,
//     required this.guestSeating,
//     required this.capacity,
//     required this.courts,
//   });
//
//   factory SlotSchedule.fromJson(Map<String, dynamic> json) =>
//       _$SlotScheduleFromJson(json);
//
//   Map<String, dynamic> toJson() => _$SlotScheduleToJson(this);
// }
//
// @JsonSerializable()
// class CourtSchedule {
//   final int id;
//
//   @JsonKey(name: 'court_no')
//   final int courtNumber;
//
//   @JsonKey(name: 'sports_type')
//   final String sportsType;
//
//   final int discount;
//
//   @JsonKey(name: 'break_after_each_booking')
//   final int breakAfterEachBooking;
//
//   @JsonKey(name: 'max_players')
//   final int maxPlayers;
//
//   @JsonKey(name: 'max_teams')
//   final int maxTeams;
//
//   @JsonKey(name: 'schedule_status')
//   final String scheduleStatus;
//
//   @JsonKey(name: 'general_slots')
//   final List<CourtTimeSlot> generalSlots;
//
//   @JsonKey(name: 'privilege_slots')
//   final List<CourtTimeSlot> privilegeSlots;
//
//   @JsonKey(name: 'full_slots')
//   final CourtFullSlotGroup fullSlots;
//
//   CourtSchedule({
//     required this.id,
//     required this.courtNumber,
//     required this.sportsType,
//     required this.discount,
//     required this.breakAfterEachBooking,
//     required this.maxPlayers,
//     required this.maxTeams,
//     required this.scheduleStatus,
//     required this.generalSlots,
//     required this.privilegeSlots,
//     required this.fullSlots,
//   });
//
//   factory CourtSchedule.fromJson(Map<String, dynamic> json) =>
//       _$CourtScheduleFromJson(json);
//
//   Map<String, dynamic> toJson() => _$CourtScheduleToJson(this);
// }
//
//
// @JsonSerializable()
// class CourtTimeSlot {
//   final String slot;
//
//   /// 0 = Available
//   /// 1 = Booked
//   /// 2 = Not Available
//   /// 3 = Rushing
//   final int status;
//
//   final int price;
//   final int discount;
//
//   @JsonKey(name: 'discounted_price')
//   final int discountedPrice;
//
//   CourtTimeSlot({
//     required this.slot,
//     required this.status,
//     required this.price,
//     required this.discount,
//     required this.discountedPrice,
//   });
//
//   factory CourtTimeSlot.fromJson(Map<String, dynamic> json) =>
//       _$CourtTimeSlotFromJson(json);
//
//   Map<String, dynamic> toJson() => _$CourtTimeSlotToJson(this);
// }
//
// @JsonSerializable()
// class CourtFullSlotGroup {
//   @JsonKey(name: 'full_day')
//   final FullSlotDetail fullDay;
//
//   @JsonKey(name: 'full_week')
//   final FullSlotDetail fullWeek;
//
//   @JsonKey(name: 'full_month')
//   final FullSlotDetail fullMonth;
//
//   CourtFullSlotGroup({
//     required this.fullDay,
//     required this.fullWeek,
//     required this.fullMonth,
//   });
//
//   factory CourtFullSlotGroup.fromJson(Map<String, dynamic> json) =>
//       _$CourtFullSlotGroupFromJson(json);
//
//   Map<String, dynamic> toJson() => _$CourtFullSlotGroupToJson(this);
// }
//
// @JsonSerializable()
// class FullSlotDetail {
//   /// 0 = Available
//   /// 1 = Booked
//   /// 2 = Not Available
//   /// 3 = Rushing
//   final int status;
//
//   final int price;
//   final int discount;
//
//   @JsonKey(name: 'discounted_price')
//   final int discountedPrice;
//
//   @JsonKey(name: 'billing_type')
//   final String billingType;
//
//   final String comment;
//
//   FullSlotDetail({
//     required this.status,
//     required this.price,
//     required this.discount,
//     required this.discountedPrice,
//     required this.billingType,
//     required this.comment,
//   });
//
//   factory FullSlotDetail.fromJson(Map<String, dynamic> json) =>
//       _$FullSlotDetailFromJson(json);
//
//   Map<String, dynamic> toJson() => _$FullSlotDetailToJson(this);
// }
//
