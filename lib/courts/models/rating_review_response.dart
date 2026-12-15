import 'package:freezed_annotation/freezed_annotation.dart';

part 'rating_review_response.g.dart';

@JsonSerializable()
class RatingReviewResponse {
  final bool success;
  final RatingReviewData data;

  RatingReviewResponse({
    required this.success,
    required this.data,
  });

  factory RatingReviewResponse.fromJson(Map<String, dynamic> json) => _$RatingReviewResponseFromJson(json);
  Map<String, dynamic> toJson() => _$RatingReviewResponseToJson(this);
}

@JsonSerializable()
class RatingReviewData {
  final RoleInfo? role;
  final ReviewSummary? summary;
  final List<ReviewItem>? reviews;
  final PaginationInfo? pagination;

  RatingReviewData({
    this.role,
    this.summary,
    this.reviews,
    this.pagination,
  });

  factory RatingReviewData.fromJson(Map<String, dynamic> json) => _$RatingReviewDataFromJson(json);
  Map<String, dynamic> toJson() => _$RatingReviewDataToJson(this);
}

@JsonSerializable()
class RoleInfo {
  final int id;
  @JsonKey(name: 'user_id')
  final int? userId;
  @JsonKey(name: 'role_type')
  final String? roleType;
  @JsonKey(name: 'user_full_name')
  final String? userFullName;
  @JsonKey(name: 'company_name')
  final String? companyName;
  @JsonKey(name: 'role_name')
  final String? roleName;
  @JsonKey(name: 'display_name')
  final String? displayName;

  RoleInfo({
    required this.id,
    this.userId,
    this.roleType,
    this.userFullName,
    this.companyName,
    this.roleName,
    this.displayName,
  });

  factory RoleInfo.fromJson(Map<String, dynamic> json) => _$RoleInfoFromJson(json);
  Map<String, dynamic> toJson() => _$RoleInfoToJson(this);
}

@JsonSerializable()
class ReviewSummary {
  @JsonKey(name: 'average_rating')
  final double averageRating;
  @JsonKey(name: 'total_reviews')
  final int totalReviews;

  ReviewSummary({
    required this.averageRating,
    required this.totalReviews,
  });

  factory ReviewSummary.fromJson(Map<String, dynamic> json) => ReviewSummary(
        averageRating: (json['average_rating'] as num?)?.toDouble() ?? 0.0,
        totalReviews: (json['total_reviews'] as num?)?.toInt() ?? 0,
      );
  Map<String, dynamic> toJson() => _$ReviewSummaryToJson(this);
}

@JsonSerializable()
class ReviewItem {
  final int id;
  @JsonKey(name: 'role_type')
  final String? roleType;
  @JsonKey(name: 'role_id')
  final int? roleId;
  @JsonKey(name: 'reviewer_user_id')
  final int? reviewerUserId;
  @JsonKey(name: 'reviewer_name')
  final String? reviewerName;
  @JsonKey(name: 'reviewer_email')
  final String? reviewerEmail;
  @JsonKey(name: 'reviewer_company_name')
  final String? reviewerCompanyName;
  @JsonKey(name: 'reviewer_role')
  final String? reviewerRole;
  @JsonKey(name: 'reviewer_profile_image_url')
  final String? reviewerProfileImageUrl;
  @JsonKey(name: 'avatar_url')
  final String? avatarUrl;
  final double? rating;
  final String? review;
  final String? comment;
  @JsonKey(name: 'review_status')
  final String? reviewStatus;
  @JsonKey(name: 'created_at')
  final String? createdAt;
  @JsonKey(name: 'updated_at')
  final String? updatedAt;
  final String? date;
  final String? time;

  ReviewItem({
    required this.id,
    this.roleType,
    this.roleId,
    this.reviewerUserId,
    this.reviewerName,
    this.reviewerEmail,
    this.reviewerCompanyName,
    this.reviewerRole,
    this.reviewerProfileImageUrl,
    this.avatarUrl,
    this.rating,
    this.review,
    this.comment,
    this.reviewStatus,
    this.createdAt,
    this.updatedAt,
    this.date,
    this.time,
  });

  factory ReviewItem.fromJson(Map<String, dynamic> json) {
    return ReviewItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      roleType: json['role_type'] as String?,
      roleId: (json['role_id'] as num?)?.toInt(),
      reviewerUserId: (json['reviewer_user_id'] as num?)?.toInt(),
      reviewerName: json['reviewer_name'] as String?,
      reviewerEmail: json['reviewer_email'] as String?,
      reviewerCompanyName: json['reviewer_company_name'] as String?,
      reviewerRole: json['reviewer_role'] as String?,
      reviewerProfileImageUrl: json['reviewer_profile_image_url'] as String?,
      avatarUrl: (json['reviewer_profile_image_url'] ?? json['avatar_url']) as String?,
      rating: (json['rating'] as num?)?.toDouble(),
      review: json['review'] as String?,
      comment: (json['review'] ?? json['comment']) as String?,
      reviewStatus: json['review_status'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
      date: json['date'] as String?,
      time: json['time'] as String?,
    );
  }

  Map<String, dynamic> toJson() => _$ReviewItemToJson(this);

  String get displayComment => (review != null && review!.isNotEmpty) ? review! : (comment ?? '');
  String get displayAvatar => (reviewerProfileImageUrl != null && reviewerProfileImageUrl!.isNotEmpty)
      ? reviewerProfileImageUrl!
      : (avatarUrl ?? '');
}

@JsonSerializable()
class PaginationInfo {
  @JsonKey(name: 'current_page')
  final int currentPage;
  @JsonKey(name: 'per_page')
  final int perPage;
  final int total;
  @JsonKey(name: 'last_page')
  final int lastPage;
  final int? from;
  final int? to;
  @JsonKey(name: 'has_more_pages')
  final bool hasMorePages;

  PaginationInfo({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
    this.from,
    this.to,
    required this.hasMorePages,
  });

  factory PaginationInfo.fromJson(Map<String, dynamic> json) => PaginationInfo(
        currentPage: (json['current_page'] as num?)?.toInt() ?? 1,
        perPage: (json['per_page'] as num?)?.toInt() ?? 10,
        total: (json['total'] as num?)?.toInt() ?? 0,
        lastPage: (json['last_page'] as num?)?.toInt() ?? 1,
        from: (json['from'] as num?)?.toInt(),
        to: (json['to'] as num?)?.toInt(),
        hasMorePages: json['has_more_pages'] == true || json['has_more_pages'] == 1,
      );
  Map<String, dynamic> toJson() => _$PaginationInfoToJson(this);
}
