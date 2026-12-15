import 'dart:io';

class CourtModel {
  int? courtId;

  String courtNumber;
  String type;
  String discount;

  /// Image URL loaded from API (court_image field).
  String existingImageUrl;

  /// Locally picked image file — set when user picks a new image.
  /// Uploaded to API as part of save flow.
  File? newImageFile;

  /// API: is_schedule_same
  /// If true, this court uses another court's schedule.
  bool isScheduleSame;

  /// API: court_name
  /// Example: if Court 2 uses Court 1 schedule, pass "1".
  String sameAsCourtNo;

  /// API: is_repeat_schedule_for_other_courts
  bool repeatScheduleForOtherCourts;

  /// UI: repeat privilege slot for other courts checkbox
  bool repeatPrivilegeSlotForOtherCourts;

  bool breakAfterBooking;
  String breakMinutes;
  /// UI-only: false when breakMinutes was loaded from API (field locked until user enables).
  bool breakEditEnabled;

  bool isPlayerLimit;
  String maxPlayers;
  /// UI-only: false when maxPlayers was loaded from API (field locked until user enables).
  bool playerEditEnabled;

  bool isTeamLimit;
  String maxTeams;
  /// UI-only: false when maxTeams was loaded from API (field locked until user enables).
  bool teamEditEnabled;

  String status;

  /// API: slot_details
  List<ScheduleModel> schedules;

  /// Optional maintenance data
  String scheduleType;
  String fromDateTime;
  String toDateTime;
  String note;

  /// Local UI flag
  bool isDeleted;

  CourtModel({
    this.courtId,
    required this.courtNumber,
    required this.type,
    required this.discount,
    this.existingImageUrl = '',
    this.newImageFile,
    required this.isScheduleSame,
    required this.sameAsCourtNo,
    required this.repeatScheduleForOtherCourts,
    this.repeatPrivilegeSlotForOtherCourts = false,
    required this.breakAfterBooking,
    required this.breakMinutes,
    this.breakEditEnabled = true,
    required this.isPlayerLimit,
    required this.maxPlayers,
    this.playerEditEnabled = true,
    required this.isTeamLimit,
    required this.maxTeams,
    this.teamEditEnabled = true,
    required this.status,
    required this.schedules,
    this.scheduleType = '',
    this.fromDateTime = '',
    this.toDateTime = '',
    this.note = '',
    this.isDeleted = false,
  });

  factory CourtModel.empty({int courtNo = 1}) {
    return CourtModel(
      courtId: null,
      courtNumber: courtNo.toString(),
      type: 'Indoor',
      discount: '',
      existingImageUrl: '',
      newImageFile: null,
      isScheduleSame: false,
      sameAsCourtNo: '',
      repeatScheduleForOtherCourts: false,
      repeatPrivilegeSlotForOtherCourts: false,
      breakAfterBooking: false,
      breakMinutes: '',
      isPlayerLimit: false,
      maxPlayers: '',
      isTeamLimit: false,
      maxTeams: '',
      status: 'Available',
      schedules: [],
      scheduleType: '',
      fromDateTime: '',
      toDateTime: '',
      note: '',
      isDeleted: false,
    );
  }

  CourtModel copy() {
    return CourtModel(
      courtId: courtId,
      courtNumber: courtNumber,
      type: type,
      discount: discount,
      existingImageUrl: existingImageUrl,
      newImageFile: newImageFile,
      isScheduleSame: isScheduleSame,
      sameAsCourtNo: sameAsCourtNo,
      repeatScheduleForOtherCourts: repeatScheduleForOtherCourts,
      repeatPrivilegeSlotForOtherCourts: repeatPrivilegeSlotForOtherCourts,
      breakAfterBooking: breakAfterBooking,
      breakMinutes: breakMinutes,
      breakEditEnabled: breakEditEnabled,
      isPlayerLimit: isPlayerLimit,
      maxPlayers: maxPlayers,
      playerEditEnabled: playerEditEnabled,
      isTeamLimit: isTeamLimit,
      maxTeams: maxTeams,
      teamEditEnabled: teamEditEnabled,
      status: status,
      schedules: schedules.map((e) => e.copy()).toList(),
      scheduleType: scheduleType,
      fromDateTime: fromDateTime,
      toDateTime: toDateTime,
      note: note,
      isDeleted: isDeleted,
    );
  }

  Map<String, dynamic> toComparableJson() {
    return {
      'court_id': courtId,
      'court_no': courtNumber,
      'sports_type': type,
      'discount': discount,
      'is_schedule_same': isScheduleSame ? 1 : 0,
      'court_name': isScheduleSame ? sameAsCourtNo : '',
      'is_repeat_schedule_for_other_courts':
      repeatScheduleForOtherCourts ? 1 : 0,
      'is_break_after_each_booking': breakAfterBooking,
      'break_after_each_booking': breakMinutes,
      'is_player_limit': isPlayerLimit,
      'max_players': maxPlayers,
      'is_team_limit': isTeamLimit,
      'max_teams': maxTeams,
      'status': status,
      'slot_details': schedules.map((e) => e.toComparableJson()).toList(),
      'schedule_type': scheduleType,
      'from_datetime': fromDateTime,
      'to_datetime': toDateTime,
      'note': note,
    };
  }
}

class ScheduleModel {
  /// API does not clearly provide schedule id.
  /// Keep this for future/backend support.
  int? scheduleId;

  String startDate;
  String endDate;

  /// API: slots
  List<DayTimeModel> days;

  /// Local UI flag for delete handling
  bool isDeleted;

  ScheduleModel({
    this.scheduleId,
    required this.startDate,
    required this.endDate,
    required this.days,
    this.isDeleted = false,
  });

  factory ScheduleModel.empty() {
    return ScheduleModel(
      scheduleId: null,
      startDate: '',
      endDate: '',
      days: [DayTimeModel.empty()],
      isDeleted: false,
    );
  }

  ScheduleModel copy() {
    return ScheduleModel(
      scheduleId: scheduleId,
      startDate: startDate,
      endDate: endDate,
      days: days.map((e) => e.copy()).toList(),
      isDeleted: isDeleted,
    );
  }

  Map<String, dynamic> toComparableJson() {
    return {
      'schedule_id': scheduleId,
      'slot_start_date': startDate,
      'slot_end_date': endDate,
      'slots': days.map((e) => e.toComparableJson()).toList(),
    };
  }
}

class DayTimeModel {
  /// API slot id from GET response.
  /// Existing slot has id, new slot has null.
  int? slotId;

  String day;
  String startTime;
  String endTime;

  /// API: is_privilege_slot
  bool isPrivilegeSlot;

  /// API: pre_start_time / pre_end_time
  String preStartTime;
  String preEndTime;

  DayTimeModel({
    this.slotId,
    required this.day,
    required this.startTime,
    required this.endTime,
    required this.isPrivilegeSlot,
    required this.preStartTime,
    required this.preEndTime,
  });

  factory DayTimeModel.empty() {
    return DayTimeModel(
      slotId: null,
      day: '',
      startTime: '',
      endTime: '',
      isPrivilegeSlot: false,
      preStartTime: '',
      preEndTime: '',
    );
  }

  DayTimeModel copy() {
    return DayTimeModel(
      slotId: slotId,
      day: day,
      startTime: startTime,
      endTime: endTime,
      isPrivilegeSlot: isPrivilegeSlot,
      preStartTime: preStartTime,
      preEndTime: preEndTime,
    );
  }

  Map<String, dynamic> toComparableJson() {
    final hasPrivilege = isPrivilegeSlot ||
        (preStartTime.trim().isNotEmpty && preEndTime.trim().isNotEmpty);

    return {
      'id': slotId,
      'schedule_day': day,
      'start_time': startTime,
      'end_time': endTime,
      'is_privilege_slot': hasPrivilege ? 1 : 0,
      'pre_start_time': hasPrivilege ? preStartTime : null,
      'pre_end_time': hasPrivilege ? preEndTime : null,
    };
  }
}