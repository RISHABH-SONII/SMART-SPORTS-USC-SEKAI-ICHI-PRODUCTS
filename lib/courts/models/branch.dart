import 'package:json_annotation/json_annotation.dart';

import 'branch_address.dart';
import 'embedded_review.dart';
import 'sport.dart';
import 'package:smart_sports/courts/models/rating_summary.dart';

part 'branch.g.dart';

double _toDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0.0;
}

@JsonSerializable(explicitToJson: true)
class Branch {
  @JsonKey(name: 'branch_id', fromJson: _toInt, toJson: _toIntToJson)
  final int branchId;

  @JsonKey(name: 'branch_name', fromJson: _toString, toJson: _toStringToJson)
  final String branchName;

  // Newly added
  @JsonKey(name: 'branch_currency')
  final String? branchCurrency;

  // Newly added
  @JsonKey(name: 'is_favorite', fromJson: _toInt, toJson: _toIntToJson)
  final int isFavorite;

  @JsonKey(name: 'branch_address', fromJson: _addressFromJson)
  final BranchAddress? branchAddress;

  @JsonKey(name: 'avg_rating', fromJson: _toDouble, defaultValue: 0.0)
  final double avgRating;

  @JsonKey(fromJson: _toDouble, defaultValue: 0.0)
  final double rating;

  // Updated for safe numeric parsing
  @JsonKey(name: 'total_reviews', fromJson: _toInt, toJson: _toIntToJson, defaultValue: 0)
  final int totalReviews;

  // Newly added
  @JsonKey(name: 'rating_summary')
  final RatingSummary? ratingSummary;

  @JsonKey(name: 'reviews', defaultValue: [])
  final List<EmbeddedReview> reviews;

  @JsonKey(defaultValue: [])
  final List<SportCourtResponse> sports;

  // Retained dynamic type for existing coach mapping
  @JsonKey(name: 'coaches')
  final List<dynamic> coaches;

  Branch({
    required this.branchId,
    required this.branchName,
    this.branchCurrency,
    this.isFavorite = 0,
    this.branchAddress,
    required this.avgRating,
    required this.rating,
    required this.totalReviews,
    this.ratingSummary,
    required this.reviews,
    required this.sports,
    this.coaches = const [],
  });

  factory Branch.fromJson(Map<String, dynamic> json) => _$BranchFromJson(json);

  Map<String, dynamic> toJson() => _$BranchToJson(this);

  static BranchAddress? _addressFromJson(dynamic json) {
    if (json == null) return null;
    return BranchAddress.fromJson(json as Map<String, dynamic>);
  }

  // Additional helper getters

  bool get isFavourite => isFavorite == 1;

  double get displayRating {
    if (avgRating > 0) return avgRating;

    final summaryRating = ratingSummary?.averageRating ?? 0.0;

    if (summaryRating > 0) return summaryRating;

    return rating;
  }

  bool get hasCurrency => branchCurrency?.trim().isNotEmpty ?? false;

  int get totalCoaches => coaches.length;

  int get totalSports => sports.length;

  bool get hasCoaches => coaches.isNotEmpty;

  bool get hasSports => sports.isNotEmpty;

  bool get hasReviews => reviews.isNotEmpty;
}

int _toInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

dynamic _toIntToJson(int value) => value;

String _toString(dynamic value) {
  if (value == null) return '';
  return value.toString();
}

dynamic _toStringToJson(String value) => value;
