import 'package:json_annotation/json_annotation.dart';

part 'full_slots_response_model.g.dart';

@JsonSerializable(explicitToJson: true)
class FullSlotsResponseModel {
  final bool? success;

  @JsonKey(name: 'full_slots')
  final List<CourtFullSlotsModel>? fullSlots;

  FullSlotsResponseModel({this.success, this.fullSlots});

  factory FullSlotsResponseModel.fromJson(Map<String, dynamic> json) =>
      _$FullSlotsResponseModelFromJson(json);

  Map<String, dynamic> toJson() => _$FullSlotsResponseModelToJson(this);
}

String? _courtNoToString(dynamic value) {
  if (value == null) return null;
  return value.toString();
}

dynamic _courtNoToStringJson(String? value) => value;

@JsonSerializable(explicitToJson: true)
class CourtFullSlotsModel {
  @JsonKey(name: 'court_id')
  final int? courtId;

  @JsonKey(name: 'court_no', fromJson: _courtNoToString, toJson: _courtNoToStringJson)
  final String? courtNo;

  @JsonKey(name: 'branch_currency')
  final String? branchCurrency;

  @JsonKey(name: 'full_day')
  final List<FullSlotsCategoryModel>? fullDay;

  @JsonKey(name: 'full_week')
  final List<FullSlotsCategoryModel>? fullWeek;

  @JsonKey(name: 'full_month')
  final List<FullSlotsCategoryModel>? fullMonth;

  CourtFullSlotsModel({
    this.courtId,
    this.courtNo,
    this.branchCurrency,
    this.fullDay,
    this.fullWeek,
    this.fullMonth,
  });

  factory CourtFullSlotsModel.fromJson(Map<String, dynamic> json) =>
      _$CourtFullSlotsModelFromJson(json);

  Map<String, dynamic> toJson() => _$CourtFullSlotsModelToJson(this);
}

List<FullSlotItemModel>? _slotsFromJson(dynamic value) {
  if (value == null) return null;
  if (value is List) {
    return value
        .whereType<Map>()
        .map((e) => FullSlotItemModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
  if (value is Map) {
    return value.entries.where((entry) => entry.value is Map).map((entry) {
      final itemMap = Map<String, dynamic>.from(entry.value as Map);
      itemMap['slot_time'] ??= entry.key.toString();
      return FullSlotItemModel.fromJson(itemMap);
    }).toList();
  }
  return null;
}

List<Map<String, dynamic>>? _slotsToJson(List<FullSlotItemModel>? slots) =>
    slots?.map((e) => e.toJson()).toList();

List<FullSlotsCategoryModel>? _daysFromJson(dynamic value) {
  if (value == null) return null;
  if (value is List) {
    return value
        .whereType<Map>()
        .map(
          (e) => FullSlotsCategoryModel.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }
  if (value is Map) {
    return value.values
        .whereType<Map>()
        .map(
          (e) => FullSlotsCategoryModel.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }
  return null;
}

List<Map<String, dynamic>>? _daysToJson(List<FullSlotsCategoryModel>? days) =>
    days?.map((e) => e.toJson()).toList();

@JsonSerializable(explicitToJson: true)
class FullSlotsCategoryModel {
  final String? date;

  final String? day;

  @JsonKey(name: 'week_no')
  final int? weekNo;

  @JsonKey(name: 'week_start')
  final String? weekStart;

  @JsonKey(name: 'week_end')
  final String? weekEnd;

  final String? month;

  @JsonKey(name: 'month_year')
  final String? monthYear;

  @JsonKey(name: 'month_start')
  final String? monthStart;

  @JsonKey(name: 'month_end')
  final String? monthEnd;

  @JsonKey(name: 'court_id')
  final int? courtId;

  @JsonKey(name: 'court_no', fromJson: _courtNoToString, toJson: _courtNoToStringJson)
  final String? courtNo;

  @JsonKey(name: 'no_of_slots')
  final int? noOfSlots;

  @JsonKey(name: 'available_no_of_slots')
  final int? availableNoOfSlots;

  @JsonKey(name: 'booked_no_of_slots')
  final int? bookedNoOfSlots;

  @JsonKey(name: 'waiting_no_of_slots')
  final int? waitingNoOfSlots;

  final int? status;

  @JsonKey(name: 'status_text')
  final String? statusText;

  @JsonKey(name: 'color_code')
  final String? colorCode;

  @JsonKey(name: 'percentage_availability')
  final num? percentageAvailability;

  @JsonKey(name: 'billing_type')
  final String? billingType;

  final num? price;

  final num? discount;

  final num? originalDiscount;

  @JsonKey(fromJson: _slotsFromJson, toJson: _slotsToJson)
  final List<FullSlotItemModel>? slots;

  final List<CoachModel>? coaches;

  /// Used in full_week and full_month
  @JsonKey(fromJson: _daysFromJson, toJson: _daysToJson)
  final List<FullSlotsCategoryModel>? days;

  FullSlotsCategoryModel({
    this.date,
    this.day,
    this.weekNo,
    this.weekStart,
    this.weekEnd,
    this.month,
    this.monthYear,
    this.monthStart,
    this.monthEnd,
    this.courtId,
    this.courtNo,
    this.noOfSlots,
    this.availableNoOfSlots,
    this.bookedNoOfSlots,
    this.waitingNoOfSlots,
    this.status,
    this.statusText,
    this.colorCode,
    this.percentageAvailability,
    this.billingType,
    this.price,
    this.discount,
    this.originalDiscount,
    this.slots,
    this.coaches,
    this.days,
  });

  factory FullSlotsCategoryModel.fromJson(Map<String, dynamic> json) =>
      _$FullSlotsCategoryModelFromJson(json);

  Map<String, dynamic> toJson() => _$FullSlotsCategoryModelToJson(this);
}

@JsonSerializable(explicitToJson: true)
class FullSlotItemModel {
  final String? date;

  @JsonKey(name: 'slot_time')
  final String? slotTime;

  @JsonKey(name: 'is_available')
  final bool? isAvailable;

  @JsonKey(name: 'is_booked')
  final bool? isBooked;

  @JsonKey(name: 'is_reserved')
  final bool? isReserved;

  @JsonKey(name: 'is_waiting')
  final bool? isWaiting;

  final int? status;

  @JsonKey(name: 'status_text')
  final String? statusText;

  final List<CoachModel>? coaches;

  FullSlotItemModel({
    this.date,
    this.slotTime,
    this.isAvailable,
    this.isBooked,
    this.isReserved,
    this.isWaiting,
    this.status,
    this.statusText,
    this.coaches,
  });

  factory FullSlotItemModel.fromJson(Map<String, dynamic> json) =>
      _$FullSlotItemModelFromJson(json);

  Map<String, dynamic> toJson() => _$FullSlotItemModelToJson(this);
}

@JsonSerializable(explicitToJson: true)
class CoachModel {
  @JsonKey(name: 'coach_id')
  final int? coachId;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'coach_name')
  final String? coachName;

  @JsonKey(
    name: 'hourly_session_rate',
    fromJson: _courtNoToString,
    toJson: _courtNoToStringJson,
  )
  final String? hourlySessionRate;

  @JsonKey(name: '30mins_session_rate')
  final num? thirtyMinsSessionRate;

  final String? currency;

  @JsonKey(name: 'service_days')
  final List<String>? serviceDays;

  @JsonKey(name: 'service_start_time')
  final String? serviceStartTime;

  @JsonKey(name: 'service_end_time')
  final String? serviceEndTime;

  CoachModel({
    this.coachId,
    this.userId,
    this.coachName,
    this.hourlySessionRate,
    this.thirtyMinsSessionRate,
    this.currency,
    this.serviceDays,
    this.serviceStartTime,
    this.serviceEndTime,
  });

  factory CoachModel.fromJson(Map<String, dynamic> json) => _$CoachModelFromJson(json);

  Map<String, dynamic> toJson() => _$CoachModelToJson(this);
}
