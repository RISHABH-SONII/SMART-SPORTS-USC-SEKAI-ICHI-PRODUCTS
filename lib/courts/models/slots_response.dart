import 'package:json_annotation/json_annotation.dart';

part 'slots_response.g.dart';

@JsonSerializable(explicitToJson: true)
class SlotsResponse {
  final bool success;

  @JsonKey(defaultValue: '')
  final String date;

  @JsonKey(defaultValue: [])
  final List<ScheduleData> schedules;

  @JsonKey(defaultValue: [])
  final List<CalendarData> calendar;

  final CourtCalendarPagination? pagination;

  SlotsResponse({
    required this.success,
    required this.date,
    required this.schedules,
    required this.calendar,
    this.pagination,
  });

  factory SlotsResponse.fromJson(Map<String, dynamic> json) =>
      _$SlotsResponseFromJson(json);

  Map<String, dynamic> toJson() => _$SlotsResponseToJson(this);
}

@JsonSerializable(explicitToJson: true)
class CalendarData {
  @JsonKey(defaultValue: '')
  final String date;

  final int? totalSlots;
  final int? bookedSlots;
  final int? waitingSlots;
  final int? availableSlots;
  final int? status;
  final String? statusText;

  @JsonKey(includeIfNull: true)
  final String? colorCode;

  final bool? isCurrentMonth;

  // Older slot responses can still include these fields.
  final String? dayName;
  final int? bookingPercentage;

  const CalendarData({
    required this.date,
    this.totalSlots,
    this.bookedSlots,
    this.waitingSlots,
    this.availableSlots,
    this.status,
    this.statusText,
    this.colorCode,
    this.isCurrentMonth,
    this.dayName,
    this.bookingPercentage,
  });

  factory CalendarData.fromJson(Map<String, dynamic> json) =>
      _$CalendarDataFromJson(json);

  Map<String, dynamic> toJson() => _$CalendarDataToJson(this);
}

@JsonSerializable()
class CourtCalendarPagination {
  final int? currentMonthIndex;
  final String? monthName;
  final String? startDate;
  final String? endDate;
  final bool? hasNext;
  final bool? hasPrev;
  final int? totalMonths;

  const CourtCalendarPagination({
    this.currentMonthIndex,
    this.monthName,
    this.startDate,
    this.endDate,
    this.hasNext,
    this.hasPrev,
    this.totalMonths,
  });

  factory CourtCalendarPagination.fromJson(Map<String, dynamic> json) =>
      _$CourtCalendarPaginationFromJson(json);

  Map<String, dynamic> toJson() => _$CourtCalendarPaginationToJson(this);
}

@JsonSerializable(explicitToJson: true)
class ScheduleData {
  final int id;

  @JsonKey(name: 'branch_id')
  final int branchId;

  @JsonKey(name: 'sport_id')
  final int sportId;

  @JsonKey(defaultValue: '')
  final String capacity;

  @JsonKey(name: 'guest_seating', defaultValue: '')
  final String guestSeating;

  @JsonKey(defaultValue: [])
  final List<CourtData> courts;

  ScheduleData({
    required this.id,
    required this.branchId,
    required this.sportId,
    required this.capacity,
    required this.guestSeating,
    required this.courts,
  });

  factory ScheduleData.fromJson(Map<String, dynamic> json) =>
      _$ScheduleDataFromJson(json);

  Map<String, dynamic> toJson() => _$ScheduleDataToJson(this);
}

String? _courtNoFromJson(dynamic value) {
  if (value == null) return null;
  return value.toString();
}

dynamic _courtNoToJson(String? value) => value;

@JsonSerializable(explicitToJson: true)
class CourtData {
  final int id;

  @JsonKey(name: 'court_no', fromJson: _courtNoFromJson, toJson: _courtNoToJson)
  final String? courtNo;

  @JsonKey(name: 'court_name')
  final String? courtName;

  @JsonKey(name: 'court_img')
  final String? courtImg;

  @JsonKey(defaultValue: 0)
  final int discount;

  @JsonKey(name: 'break_after_each_booking', defaultValue: 0)
  final int breakAfterEachBooking;

  @JsonKey(name: 'max_players', defaultValue: 0)
  final int maxPlayers;

  @JsonKey(name: 'max_teams', defaultValue: 0)
  final int maxTeams;

  @JsonKey(name: 'sports_type', defaultValue: '')
  final String sportsType;

  @JsonKey(name: 'schedule_status', defaultValue: '')
  final String scheduleStatus;

  @JsonKey(name: 'schedule_type')
  final String? scheduleType;

  @JsonKey(name: 'from_datetime')
  final String? fromDatetime;

  @JsonKey(name: 'to_datetime')
  final String? toDatetime;

  final String? note;

  @JsonKey(name: 'court_end_date')
  final String? courtEndDate;

  @JsonKey(name: 'general_slots', defaultValue: [])
  final List<SlotData> generalSlots;

  @JsonKey(name: 'privilege_slots', defaultValue: [])
  final List<SlotData> privilegeSlots;

  @JsonKey(name: 'full_slots')
  final FullSlotsData? fullSlots;

  @JsonKey(defaultValue: [])
  final List<CourtMetaSlot> slots;

  CourtData({
    required this.id,
    required this.courtNo,
    this.courtName,
    this.courtImg,
    required this.discount,
    required this.breakAfterEachBooking,
    required this.maxPlayers,
    required this.maxTeams,
    required this.sportsType,
    required this.scheduleStatus,
    this.scheduleType,
    this.fromDatetime,
    this.toDatetime,
    this.note,
    this.courtEndDate,
    required this.generalSlots,
    required this.privilegeSlots,
    this.fullSlots,
    required this.slots,
  });

  factory CourtData.fromJson(Map<String, dynamic> json) => _$CourtDataFromJson(json);

  Map<String, dynamic> toJson() => _$CourtDataToJson(this);
}

@JsonSerializable(explicitToJson: true)
class SlotData {
  @JsonKey(defaultValue: '')
  final String slot;

  @JsonKey(defaultValue: 0)
  final int status;

  @JsonKey(defaultValue: 0)
  final int price;

  @JsonKey(defaultValue: 0)
  final int discount;

  @JsonKey(name: 'discounted_price', defaultValue: 0)
  final int discountedPrice;

  @JsonKey(defaultValue: [])
  final List<dynamic> coaches;

  SlotData({
    required this.slot,
    required this.status,
    required this.price,
    required this.discount,
    required this.discountedPrice,
    this.coaches = const [],
  });

  factory SlotData.fromJson(Map<String, dynamic> json) => _$SlotDataFromJson(json);

  Map<String, dynamic> toJson() => _$SlotDataToJson(this);
}

@JsonSerializable(explicitToJson: true)
class FullSlotsData {
  @JsonKey(name: 'full_day')
  final FullSlotDetail fullDay;

  @JsonKey(name: 'full_week')
  final FullSlotDetail fullWeek;

  @JsonKey(name: 'full_month')
  final FullSlotDetail fullMonth;

  FullSlotsData({required this.fullDay, required this.fullWeek, required this.fullMonth});

  factory FullSlotsData.fromJson(Map<String, dynamic> json) =>
      _$FullSlotsDataFromJson(json);

  Map<String, dynamic> toJson() => _$FullSlotsDataToJson(this);
}

@JsonSerializable()
class FullSlotDetail {
  @JsonKey(name: 'booking_percentage', defaultValue: 0)
  final int bookingPercentage;

  @JsonKey(defaultValue: 0)
  final int price;

  @JsonKey(defaultValue: 0)
  final int discount;

  @JsonKey(name: 'discounted_price', defaultValue: 0)
  final int discountedPrice;

  @JsonKey(name: 'billing_type', defaultValue: '')
  final String billingType;

  @JsonKey(name: 'color_code')
  final String? colorCode;

  FullSlotDetail({
    required this.bookingPercentage,
    required this.price,
    required this.discount,
    required this.discountedPrice,
    required this.billingType,
    this.colorCode,
  });

  factory FullSlotDetail.fromJson(Map<String, dynamic> json) =>
      _$FullSlotDetailFromJson(json);

  Map<String, dynamic> toJson() => _$FullSlotDetailToJson(this);
}

@JsonSerializable()
class CourtMetaSlot {
  final int id;

  @JsonKey(name: 'schedule_day', defaultValue: '')
  final String scheduleDay;

  @JsonKey(name: 'start_time', defaultValue: '')
  final String startTime;

  @JsonKey(name: 'end_time', defaultValue: '')
  final String endTime;

  @JsonKey(name: 'is_privilege_slot', defaultValue: 0)
  final int isPrivilegeSlot;

  @JsonKey(name: 'privilege_start_time')
  final String? privilegeStartTime;

  @JsonKey(name: 'privilege_end_time')
  final String? privilegeEndTime;

  CourtMetaSlot({
    required this.id,
    required this.scheduleDay,
    required this.startTime,
    required this.endTime,
    required this.isPrivilegeSlot,
    this.privilegeStartTime,
    this.privilegeEndTime,
  });

  factory CourtMetaSlot.fromJson(Map<String, dynamic> json) =>
      _$CourtMetaSlotFromJson(json);

  Map<String, dynamic> toJson() => _$CourtMetaSlotToJson(this);
}
