import 'package:json_annotation/json_annotation.dart';

part 'rating_summary.g.dart';

@JsonSerializable()
class RatingSummary {
  @JsonKey(name: 'average_rating', fromJson: _toDouble, defaultValue: 0.0)
  final double averageRating;

  @JsonKey(name: 'total_reviews', fromJson: _toInt, defaultValue: 0)
  final int totalReviews;

  const RatingSummary({this.averageRating = 0.0, this.totalReviews = 0});

  factory RatingSummary.fromJson(Map<String, dynamic> json) =>
      _$RatingSummaryFromJson(json);

  Map<String, dynamic> toJson() => _$RatingSummaryToJson(this);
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
