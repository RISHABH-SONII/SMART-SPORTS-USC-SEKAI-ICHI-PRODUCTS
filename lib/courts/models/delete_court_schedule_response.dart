class DeleteCourtScheduleResponse {
  final bool success;
  final String? message;
  final int? courtId;
  final String? slotStartDate;
  final String? lastBookingDate;

  DeleteCourtScheduleResponse({
    required this.success,
    this.message,
    this.courtId,
    this.slotStartDate,
    this.lastBookingDate,
  });

  factory DeleteCourtScheduleResponse.fromJson(Map<String, dynamic> json) {
    return DeleteCourtScheduleResponse(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String?,
      courtId: _toInt(json['court_id']),
      slotStartDate: json['slot_start_date'] as String?,
      lastBookingDate: json['last_booking_date'] as String?,
    );
  }

  static int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }
}