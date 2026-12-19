import 'package:json_annotation/json_annotation.dart';

part 'embedded_review.g.dart';

@JsonSerializable(explicitToJson: true)
class EmbeddedReview {
  final int id;
  @JsonKey(name: 'role_type')
  final String? roleType;
  @JsonKey(name: 'role_id')
  final int? roleId;
  @JsonKey(name: 'reviewer_user_id')
  final int? reviewerUserId;
  @JsonKey(name: 'reviewer_name')
  final String? reviewerName;
  @JsonKey(name: 'reviewer_role')
  final String? reviewerRole;
  @JsonKey(name: 'reviewer_email')
  final String? reviewerEmail;
  // Newly added
  @JsonKey(name: 'reviewer_company_name')
  final String? reviewerCompanyName;
  // Newly added
  @JsonKey(name: 'reviewer_company_logo')
  final String? reviewerCompanyLogo;
  @JsonKey(name: 'reviewer_company_logo_url')
  final String? reviewerCompanyLogoUrl;

  @JsonKey(fromJson: _toDouble)
  final double rating;

  final String? review;
  @JsonKey(name: 'review_status')
  final String? reviewStatus;

  // Newly added
  @JsonKey(name: 'status_reason')
  final String? statusReason;

  // Newly added
  @JsonKey(name: 'reviewed_by', fromJson: _toNullableInt)
  final int? reviewedBy;

  @JsonKey(name: 'reviewed_at')
  final String? reviewedAt;

  // Newly added
  @JsonKey(name: 'created_at')
  final String? createdAt;

  // Newly added
  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  EmbeddedReview({
    required this.id,
    this.roleType,
    this.roleId,
    this.reviewerUserId,
    this.reviewerName,
    this.reviewerRole,
    this.reviewerEmail,
    this.reviewerCompanyName,
    this.reviewerCompanyLogo,
    this.reviewerCompanyLogoUrl,
    required this.rating,
    this.review,
    this.reviewStatus,
    this.statusReason,
    this.reviewedBy,
    this.reviewedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory EmbeddedReview.fromJson(Map<String, dynamic> json) =>
      _$EmbeddedReviewFromJson(json);
  Map<String, dynamic> toJson() => _$EmbeddedReviewToJson(this);
}

int _toInt(dynamic value) {
  return _toNullableInt(value) ?? 0;
}

double? _toNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim());
}

String? _toNullableString(dynamic value) {
  if (value == null) return null;
  return value.toString();
}

double _toDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0.0;
}

// int _toInt(dynamic value) {
//   if (value == null) return 0;
//   if (value is int) return value;
//   if (value is num) return value.toInt();
//   if (value is String) return int.tryParse(value) ?? 0;
//   return 0;
// }

int? _toNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim());
}

dynamic _toIntToJson(int value) => value;
