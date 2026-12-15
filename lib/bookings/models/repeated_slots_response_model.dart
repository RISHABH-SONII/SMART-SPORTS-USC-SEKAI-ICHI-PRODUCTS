import 'package:json_annotation/json_annotation.dart';
import 'package:smart_sports/bookings/models/schedule_response_model.dart'
    show ScheduleResponseModel, SlotGroupResponseModel, SlotGroupModel, SlotAmountApiModel, ScheduleModel, CourtModel, ScheduleSlotModel;
import 'package:smart_sports/bookings/widgets/coach_card.dart';

part 'repeated_slots_response_model.g.dart';

String? _courtNoFromJson(dynamic value) {
  if (value == null) return null;
  return value.toString();
}

dynamic _courtNoToJson(String? value) => value;

@JsonSerializable(explicitToJson: true)
class RepeatedSlotsResponseModel {
  final bool? success;

  @JsonKey(name: 'is_multiple_repeated_slot')
  final int? isMultipleRepeatedSlot;

  final List<RepeatedScheduleModel>? schedules;

  final RepeatedSlotGroupResponseModel? general;

  final RepeatedSlotGroupResponseModel? privilege;

  RepeatedSlotsResponseModel({
    this.success,
    this.isMultipleRepeatedSlot,
    this.schedules,
    this.general,
    this.privilege,
  });

  factory RepeatedSlotsResponseModel.fromJson(Map<String, dynamic> json) =>
      _$RepeatedSlotsResponseModelFromJson(json);

  Map<String, dynamic> toJson() => _$RepeatedSlotsResponseModelToJson(this);

  /// Extracts all unique coaches across general and privilege slots as [CoachCardData].
  List<CoachCardData> toUniqueCoachCards({String specialisation = ''}) {
    final Map<int, CoachCardData> uniqueMap = {};

    void processGroups(List<RepeatedSlotGroupModel>? groups) {
      if (groups == null) return;
      for (final g in groups) {
        for (final slot in g.slots ?? const <RepeatedSlotAmountModel>[]) {
          for (final c in slot.coaches ?? const <RepeatedCoachDataModel>[]) {
            final card = c.toCoachCardData(specialisation: specialisation);
            if (card.id != 0 && !uniqueMap.containsKey(card.id)) {
              uniqueMap[card.id] = card;
            }
          }
        }
      }
    }

    processGroups(general?.available);
    processGroups(general?.waiting);
    processGroups(privilege?.available);
    processGroups(privilege?.waiting);

    return uniqueMap.values.toList();
  }

  /// Backward-compatible bridge to convert into [ScheduleResponseModel]
  ScheduleResponseModel toScheduleResponseModel() {
    return ScheduleResponseModel(
      success: success,
      isMultipleRepeatedSlot: isMultipleRepeatedSlot,
      schedules: schedules?.map((s) => s.toScheduleModel()).toList(),
      general: general?.toSlotGroupResponseModel(),
      privilege: privilege?.toSlotGroupResponseModel(),
    );
  }
}

@JsonSerializable(explicitToJson: true)
class RepeatedSlotGroupResponseModel {
  final List<RepeatedSlotGroupModel>? available;
  final List<RepeatedSlotGroupModel>? waiting;

  RepeatedSlotGroupResponseModel({this.available, this.waiting});

  factory RepeatedSlotGroupResponseModel.fromJson(Map<String, dynamic> json) =>
      _$RepeatedSlotGroupResponseModelFromJson(json);

  Map<String, dynamic> toJson() => _$RepeatedSlotGroupResponseModelToJson(this);

  SlotGroupResponseModel toSlotGroupResponseModel() {
    return SlotGroupResponseModel(
      available: available?.map((a) => a.toSlotGroupModel()).toList(),
      waiting: waiting?.map((w) => w.toSlotGroupModel()).toList(),
    );
  }
}

@JsonSerializable(explicitToJson: true)
class RepeatedSlotGroupModel {
  @JsonKey(name: 'start_date')
  final String? startDate;

  @JsonKey(name: 'end_date')
  final String? endDate;

  final List<RepeatedSlotAmountModel>? slots;

  RepeatedSlotGroupModel({this.startDate, this.endDate, this.slots});

  factory RepeatedSlotGroupModel.fromJson(Map<String, dynamic> json) =>
      _$RepeatedSlotGroupModelFromJson(json);

  Map<String, dynamic> toJson() => _$RepeatedSlotGroupModelToJson(this);

  SlotGroupModel toSlotGroupModel() {
    return SlotGroupModel(
      startDate: startDate,
      endDate: endDate,
      slots: slots?.map((s) => s.toSlotAmountApiModel()).toList(),
    );
  }
}

@JsonSerializable(explicitToJson: true)
class RepeatedSlotAmountModel {
  @JsonKey(name: 'court_id')
  final int? courtId;

  @JsonKey(name: 'no_slots')
  final int? noSlots;

  @JsonKey(name: 'per_slot_amt')
  final num? perSlotAmt;

  @JsonKey(name: 'total_amt')
  final num? totalAmt;

  final List<RepeatedCoachDataModel>? coaches;

  RepeatedSlotAmountModel({
    this.courtId,
    this.noSlots,
    this.perSlotAmt,
    this.totalAmt,
    this.coaches,
  });

  factory RepeatedSlotAmountModel.fromJson(Map<String, dynamic> json) =>
      _$RepeatedSlotAmountModelFromJson(json);

  Map<String, dynamic> toJson() => _$RepeatedSlotAmountModelToJson(this);

  SlotAmountApiModel toSlotAmountApiModel() {
    return SlotAmountApiModel(
      courtId: courtId,
      noSlots: noSlots,
      perSlotAmt: perSlotAmt,
      totalAmt: totalAmt,
    );
  }
}

@JsonSerializable(explicitToJson: true)
class RepeatedCoachDataModel {
  @JsonKey(name: 'coach_id')
  final int? coachId;

  final RepeatedCoachUserModel? user;

  @JsonKey(name: 'gender_preference')
  final String? genderPreference;

  @JsonKey(name: 'language_spoken')
  final String? languageSpoken;

  @JsonKey(name: 'hourly_session_rate')
  final String? hourlySessionRate;

  @JsonKey(name: '30mins_session_rate')
  final num? thirtyMinsSessionRate;

  final String? currency;

  final num? distance;

  @JsonKey(name: 'distance_unit')
  final String? distanceUnit;

  final RepeatedCoachRatingModel? rating;

  @JsonKey(name: 'experience_levels')
  final List<RepeatedCoachExperienceModel>? experienceLevels;

  RepeatedCoachDataModel({
    this.coachId,
    this.user,
    this.genderPreference,
    this.languageSpoken,
    this.hourlySessionRate,
    this.thirtyMinsSessionRate,
    this.currency,
    this.distance,
    this.distanceUnit,
    this.rating,
    this.experienceLevels,
  });

  factory RepeatedCoachDataModel.fromJson(Map<String, dynamic> json) =>
      _$RepeatedCoachDataModelFromJson(json);

  Map<String, dynamic> toJson() => _$RepeatedCoachDataModelToJson(this);

  String get coachFullName {
    final first = user?.firstname ?? '';
    final last = user?.lastname ?? '';
    final full = '$first $last'.trim();
    return full.isNotEmpty ? full : 'Coach';
  }

  CoachCardData toCoachCardData({String specialisation = ''}) {
    String experience = 'N/A';
    String certification = 'N/A';
    String? certificationUrl;
    if (experienceLevels != null && experienceLevels!.isNotEmpty) {
      final exp = experienceLevels!.first;
      experience = exp.expLevelName ?? 'N/A';
      certification = exp.certiFilename ?? 'N/A';
      certificationUrl = exp.certiFilenameUrl;
    }

    String availability = 'N/A';
    final sDays = user?.serviceDays ?? [];
    if (sDays.isNotEmpty) {
      availability = sDays
          .map((d) => '${d.day ?? ''}: ${d.startTime ?? ''} - ${d.endTime ?? ''}')
          .join(', ');
    }

    final dist = distance?.toString() ?? 'N/A';
    final unit = distanceUnit ?? 'km';
    final distStr = dist != 'N/A' ? '$dist $unit' : 'N/A';

    final rate = hourlySessionRate ?? 'N/A';
    final curr = currency ?? '';
    final rateStr = rate != 'N/A' ? '$curr $rate' : 'N/A';

    return CoachCardData(
      id: coachId ?? user?.userId ?? 0,
      name: coachFullName,
      status: CoachStatus.pending,
      rating: rating?.avgRating?.toDouble() ?? 0.0,
      reviewsCount: rating?.totalReviews ?? 0,
      genderPreference: genderPreference ?? 'N/A',
      specialisation: specialisation,
      experience: experience,
      certification: certification,
      language: languageSpoken ?? 'N/A',
      availability: availability,
      distance: distStr,
      hourlyRate: rateStr,
      imageUrl: user?.companyLogoUrl,
      email: user?.email,
      certificationUrl: certificationUrl,
    );
  }
}

@JsonSerializable(explicitToJson: true)
class RepeatedCoachUserModel {
  @JsonKey(name: 'user_id')
  final int? userId;

  final String? firstname;

  final String? lastname;

  final String? email;

  @JsonKey(name: 'company_logo_url')
  final String? companyLogoUrl;

  @JsonKey(name: 'service_days')
  final List<RepeatedCoachServiceDayModel>? serviceDays;

  RepeatedCoachUserModel({
    this.userId,
    this.firstname,
    this.lastname,
    this.email,
    this.companyLogoUrl,
    this.serviceDays,
  });

  factory RepeatedCoachUserModel.fromJson(Map<String, dynamic> json) =>
      _$RepeatedCoachUserModelFromJson(json);

  Map<String, dynamic> toJson() => _$RepeatedCoachUserModelToJson(this);
}

@JsonSerializable()
class RepeatedCoachServiceDayModel {
  final String? day;

  @JsonKey(name: 'start_time')
  final String? startTime;

  @JsonKey(name: 'end_time')
  final String? endTime;

  RepeatedCoachServiceDayModel({this.day, this.startTime, this.endTime});

  factory RepeatedCoachServiceDayModel.fromJson(Map<String, dynamic> json) =>
      _$RepeatedCoachServiceDayModelFromJson(json);

  Map<String, dynamic> toJson() => _$RepeatedCoachServiceDayModelToJson(this);
}

@JsonSerializable()
class RepeatedCoachRatingModel {
  @JsonKey(name: 'avg_rating')
  final num? avgRating;

  @JsonKey(name: 'total_reviews')
  final int? totalReviews;

  RepeatedCoachRatingModel({this.avgRating, this.totalReviews});

  factory RepeatedCoachRatingModel.fromJson(Map<String, dynamic> json) =>
      _$RepeatedCoachRatingModelFromJson(json);

  Map<String, dynamic> toJson() => _$RepeatedCoachRatingModelToJson(this);
}

@JsonSerializable()
class RepeatedCoachExperienceModel {
  @JsonKey(name: 'exp_level_name')
  final String? expLevelName;

  @JsonKey(name: 'certi_filename')
  final String? certiFilename;

  @JsonKey(name: 'certi_filename_url')
  final String? certiFilenameUrl;

  RepeatedCoachExperienceModel({
    this.expLevelName,
    this.certiFilename,
    this.certiFilenameUrl,
  });

  factory RepeatedCoachExperienceModel.fromJson(Map<String, dynamic> json) =>
      _$RepeatedCoachExperienceModelFromJson(json);

  Map<String, dynamic> toJson() => _$RepeatedCoachExperienceModelToJson(this);
}

@JsonSerializable(explicitToJson: true)
class RepeatedScheduleModel {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  final String? role;

  @JsonKey(name: 'branch_id')
  final int? branchId;

  @JsonKey(name: 'sport_id')
  final int? sportId;

  @JsonKey(name: 'billing_method_option1_id')
  final int? billingMethodOption1Id;

  @JsonKey(name: 'billing_method_option1_value')
  final num? billingMethodOption1Value;

  @JsonKey(name: 'billing_method_option2_id')
  final int? billingMethodOption2Id;

  @JsonKey(name: 'billing_method_option2_value')
  final num? billingMethodOption2Value;

  @JsonKey(name: 'billing_method_option3_id')
  final int? billingMethodOption3Id;

  @JsonKey(name: 'billing_method_option3_value')
  final num? billingMethodOption3Value;

  @JsonKey(name: 'billing_method_option4_id')
  final int? billingMethodOption4Id;

  @JsonKey(name: 'billing_method_option4_value')
  final num? billingMethodOption4Value;

  @JsonKey(name: 'billing_method_option5_id')
  final int? billingMethodOption5Id;

  @JsonKey(name: 'billing_method_option5_value')
  final num? billingMethodOption5Value;

  @JsonKey(name: 'guest_seating')
  final String? guestSeating;

  final String? capacity;

  @JsonKey(name: 'is_activated')
  final int? isActivated;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  final List<RepeatedCourtModel>? courts;

  RepeatedScheduleModel({
    this.id,
    this.userId,
    this.role,
    this.branchId,
    this.sportId,
    this.billingMethodOption1Id,
    this.billingMethodOption1Value,
    this.billingMethodOption2Id,
    this.billingMethodOption2Value,
    this.billingMethodOption3Id,
    this.billingMethodOption3Value,
    this.billingMethodOption4Id,
    this.billingMethodOption4Value,
    this.billingMethodOption5Id,
    this.billingMethodOption5Value,
    this.guestSeating,
    this.capacity,
    this.isActivated,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.courts,
  });

  factory RepeatedScheduleModel.fromJson(Map<String, dynamic> json) =>
      _$RepeatedScheduleModelFromJson(json);

  Map<String, dynamic> toJson() => _$RepeatedScheduleModelToJson(this);

  ScheduleModel toScheduleModel() {
    return ScheduleModel(
      id: id,
      userId: userId,
      role: role,
      branchId: branchId,
      sportId: sportId,
      guestSeating: guestSeating,
      capacity: capacity,
      isActivated: isActivated,
      isDeleted: isDeleted,
      createdAt: createdAt,
      updatedAt: updatedAt,
      courts: courts?.map((c) => c.toCourtModel()).toList(),
    );
  }
}

@JsonSerializable(explicitToJson: true)
class RepeatedCourtModel {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'schedule_id')
  final int? scheduleId;

  @JsonKey(name: 'court_no', fromJson: _courtNoFromJson, toJson: _courtNoToJson)
  final String? courtNo;

  @JsonKey(name: 'is_repeat_schedule_for_other_courts')
  final int? isRepeatScheduleForOtherCourts;

  @JsonKey(name: 'is_schedule_same')
  final int? isScheduleSame;

  @JsonKey(name: 'court_name')
  final String? courtName;

  @JsonKey(name: 'court_img')
  final String? courtImg;

  @JsonKey(name: 'sports_type')
  final String? sportsType;

  final int? discount;

  @JsonKey(name: 'break_after_each_booking')
  final int? breakAfterEachBooking;

  @JsonKey(name: 'max_players')
  final int? maxPlayers;

  @JsonKey(name: 'max_teams')
  final int? maxTeams;

  @JsonKey(name: 'schedule_status')
  final String? scheduleStatus;

  @JsonKey(name: 'from_datetime')
  final String? fromDatetime;

  @JsonKey(name: 'to_datetime')
  final String? toDatetime;

  @JsonKey(name: 'shutdown_from_datetime')
  final String? shutdownFromDatetime;

  @JsonKey(name: 'shutdown_to_datetime')
  final String? shutdownToDatetime;

  final String? note;

  @JsonKey(name: 'court_end_date')
  final String? courtEndDate;

  @JsonKey(name: 'is_activated')
  final int? isActivated;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  final List<RepeatedCourtSlotModel>? slots;

  RepeatedCourtModel({
    this.id,
    this.userId,
    this.scheduleId,
    this.courtNo,
    this.isRepeatScheduleForOtherCourts,
    this.isScheduleSame,
    this.courtName,
    this.courtImg,
    this.sportsType,
    this.discount,
    this.breakAfterEachBooking,
    this.maxPlayers,
    this.maxTeams,
    this.scheduleStatus,
    this.fromDatetime,
    this.toDatetime,
    this.shutdownFromDatetime,
    this.shutdownToDatetime,
    this.note,
    this.courtEndDate,
    this.isActivated,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.slots,
  });

  factory RepeatedCourtModel.fromJson(Map<String, dynamic> json) =>
      _$RepeatedCourtModelFromJson(json);

  Map<String, dynamic> toJson() => _$RepeatedCourtModelToJson(this);

  CourtModel toCourtModel() {
    return CourtModel(
      id: id,
      userId: userId,
      scheduleId: scheduleId,
      courtNo: courtNo,
      isRepeatScheduleForOtherCourts: isRepeatScheduleForOtherCourts,
      isScheduleSame: isScheduleSame,
      courtName: courtName,
      courtImg: courtImg,
      sportsType: sportsType,
      discount: discount,
      breakAfterEachBooking: breakAfterEachBooking,
      maxPlayers: maxPlayers,
      maxTeams: maxTeams,
      scheduleStatus: scheduleStatus,
      fromDatetime: fromDatetime,
      toDatetime: toDatetime,
      shutdownFromDatetime: shutdownFromDatetime,
      shutdownToDatetime: shutdownToDatetime,
      note: note,
      courtEndDate: courtEndDate,
      isActivated: isActivated,
      isDeleted: isDeleted,
      createdAt: createdAt,
      updatedAt: updatedAt,
      slots: slots?.map((s) => s.toScheduleSlotModel()).toList(),
    );
  }
}

@JsonSerializable()
class RepeatedCourtSlotModel {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'schedule_id')
  final int? scheduleId;

  @JsonKey(name: 'schedule_court_id')
  final int? scheduleCourtId;

  @JsonKey(name: 'slot_start_date')
  final String? slotStartDate;

  @JsonKey(name: 'slot_end_date')
  final String? slotEndDate;

  @JsonKey(name: 'schedule_day')
  final String? scheduleDay;

  @JsonKey(name: 'start_time')
  final String? startTime;

  @JsonKey(name: 'end_time')
  final String? endTime;

  @JsonKey(name: 'is_privilege_slot')
  final int? isPrivilegeSlot;

  @JsonKey(name: 'privilege_start_time')
  final String? privilegeStartTime;

  @JsonKey(name: 'privilege_end_time')
  final String? privilegeEndTime;

  @JsonKey(name: 'is_activated')
  final int? isActivated;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  RepeatedCourtSlotModel({
    this.id,
    this.userId,
    this.scheduleId,
    this.scheduleCourtId,
    this.slotStartDate,
    this.slotEndDate,
    this.scheduleDay,
    this.startTime,
    this.endTime,
    this.isPrivilegeSlot,
    this.privilegeStartTime,
    this.privilegeEndTime,
    this.isActivated,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory RepeatedCourtSlotModel.fromJson(Map<String, dynamic> json) =>
      _$RepeatedCourtSlotModelFromJson(json);

  Map<String, dynamic> toJson() => _$RepeatedCourtSlotModelToJson(this);

  ScheduleSlotModel toScheduleSlotModel() {
    return ScheduleSlotModel(
      id: id,
      userId: userId,
      scheduleId: scheduleId,
      scheduleCourtId: scheduleCourtId,
      slotStartDate: slotStartDate,
      slotEndDate: slotEndDate,
      scheduleDay: scheduleDay,
      startTime: startTime,
      endTime: endTime,
      isPrivilegeSlot: isPrivilegeSlot,
      privilegeStartTime: privilegeStartTime,
      privilegeEndTime: privilegeEndTime,
      isActivated: isActivated,
      isDeleted: isDeleted,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
