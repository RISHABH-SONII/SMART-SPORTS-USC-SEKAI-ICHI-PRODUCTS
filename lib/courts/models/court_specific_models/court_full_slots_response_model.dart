import 'court_schedule_response_model.dart';

/// Full-period summaries at the root of the court details response.
class CourtFullSlotsResponseModel {
  final CourtFullSlot? fullDay;
  final CourtFullSlot? fullWeek;
  final CourtFullSlot? wholeMonth;

  const CourtFullSlotsResponseModel({
    this.fullDay,
    this.fullWeek,
    this.wholeMonth,
  });

  factory CourtFullSlotsResponseModel.fromJson(Map<String, dynamic> json) {
    CourtFullSlot? period(String key) {
      final value = json[key];
      return value is Map<String, dynamic>
          ? CourtFullSlot.fromJson(value)
          : null;
    }

    return CourtFullSlotsResponseModel(
      fullDay: period('full_day'),
      fullWeek: period('full_week'),
      wholeMonth: period('whole_month') ?? period('full_month'),
    );
  }

  Map<String, dynamic> toJson() => {
    'full_day': fullDay?.toJson(),
    'full_week': fullWeek?.toJson(),
    'whole_month': wholeMonth?.toJson(),
  };
}

class CourtFullSlot {
  final String? startDate;
  final String? endDate;
  final String? startTime;
  final String? endTime;
  final String? currency;
  final CourtSlotOccupancy occupancy;

  const CourtFullSlot({
    this.startDate,
    this.endDate,
    this.startTime,
    this.endTime,
    this.currency,
    required this.occupancy,
  });

  factory CourtFullSlot.fromJson(Map<String, dynamic> json) => CourtFullSlot(
    startDate: json['start_date']?.toString(),
    endDate: json['end_date']?.toString(),
    startTime: json['start_time']?.toString(),
    endTime: json['end_time']?.toString(),
    currency: json['currency']?.toString(),
    occupancy: CourtSlotOccupancy.fromJson(json),
  );

  Map<String, dynamic> toJson() => {
    ...occupancy.toJson(),
    'start_date': startDate,
    'end_date': endDate,
    'start_time': startTime,
    'end_time': endTime,
    'currency': currency,
  };
}
