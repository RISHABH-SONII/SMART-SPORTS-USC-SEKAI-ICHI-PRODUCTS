import 'club_detail_item.dart';

class ClubDetailResponse {
  final bool success;
  final String message;
  final ClubDetailItem? data;

  ClubDetailResponse({required this.success, required this.message, required this.data});

  factory ClubDetailResponse.fromJson(Map<String, dynamic> json) {
    return ClubDetailResponse(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      data: json['data'] is Map<String, dynamic>
          ? ClubDetailItem.fromJson(json['data'] as Map<String, dynamic>)
          : null,
    );
  }
}
