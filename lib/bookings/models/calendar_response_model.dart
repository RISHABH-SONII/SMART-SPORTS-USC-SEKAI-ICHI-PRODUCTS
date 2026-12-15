import 'package:json_annotation/json_annotation.dart';

part 'calendar_response_model.g.dart';

@JsonSerializable()
class CalendarResponseModel {
  final bool success;
  final String? date;
  final List<dynamic>? schedules;
  final List<CalendarDayModel>? calendar;
  final CalendarPaginationModel? pagination;

  CalendarResponseModel({
    required this.success,
    this.date,
    this.schedules,
    this.calendar,
    this.pagination,
  });

  factory CalendarResponseModel.fromJson(Map<String, dynamic> json) =>
      _$CalendarResponseModelFromJson(json);

  Map<String, dynamic> toJson() => _$CalendarResponseModelToJson(this);
}

@JsonSerializable()
class CalendarDayModel {
  final String date;
  @JsonKey(name: 'total_slots')
  final int? totalSlots;
  @JsonKey(name: 'booked_slots')
  final int? bookedSlots;
  @JsonKey(name: 'available_slots')
  final int? availableSlots;
  @JsonKey(name: 'booking_percentage')
  final num? bookingPercentage;
  @JsonKey(name: 'color_code')
  final String? colorCode;

  CalendarDayModel({
    required this.date,
    this.totalSlots,
    this.bookedSlots,
    this.availableSlots,
    this.bookingPercentage,
    this.colorCode,
  });

  factory CalendarDayModel.fromJson(Map<String, dynamic> json) =>
      _$CalendarDayModelFromJson(json);

  Map<String, dynamic> toJson() => _$CalendarDayModelToJson(this);
}

@JsonSerializable()
class CalendarPaginationModel {
  @JsonKey(name: 'current_month_index')
  final int? currentMonthIndex;
  @JsonKey(name: 'month_name')
  final String? monthName;
  @JsonKey(name: 'start_date')
  final String? startDate;
  @JsonKey(name: 'end_date')
  final String? endDate;
  @JsonKey(name: 'has_next')
  final bool? hasNext;
  @JsonKey(name: 'has_prev')
  final bool? hasPrev;
  @JsonKey(name: 'total_months')
  final int? totalMonths;

  CalendarPaginationModel({
    this.currentMonthIndex,
    this.monthName,
    this.startDate,
    this.endDate,
    this.hasNext,
    this.hasPrev,
    this.totalMonths,
  });

  factory CalendarPaginationModel.fromJson(Map<String, dynamic> json) =>
      _$CalendarPaginationModelFromJson(json);

  Map<String, dynamic> toJson() => _$CalendarPaginationModelToJson(this);
}
