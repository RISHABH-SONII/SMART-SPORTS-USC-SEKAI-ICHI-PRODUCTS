class ScheduleValidationResponse {
  final bool success;
  final int? courtId;
  final String? slotStartDate;
  final String? lastBookingDate;
  final String? message;

  ScheduleValidationResponse({
    required this.success,
    this.courtId,
    this.slotStartDate,
    this.lastBookingDate,
    this.message,
  });

  factory ScheduleValidationResponse.fromJson(Map<String, dynamic> json) {
    return ScheduleValidationResponse(
      success: json['success'] as bool? ?? false,
      courtId: _toInt(json['court_id']),
      slotStartDate: json['slot_start_date'] as String?,
      lastBookingDate: json['last_booking_date'] as String?,
      message: json['message'] as String?,
    );
  }

  static int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  bool get hasBooking =>
      lastBookingDate != null && lastBookingDate!.trim().isNotEmpty;
}
