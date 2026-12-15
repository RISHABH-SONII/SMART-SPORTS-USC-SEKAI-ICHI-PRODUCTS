import 'package:json_annotation/json_annotation.dart';

part 'corporate_health_benefits_response.g.dart';

@JsonSerializable()
class CorporateHealthBenefitsResponse {
  final bool status;
  final int? year;
  @JsonKey(name: 'selected_filter')
  final String? selectedFilter;
  @JsonKey(name: 'companies_engaged')
  final int? companiesEngaged;
  final List<CorporateHealthBenefitData> data;
  @JsonKey(name: 'previousYear')
  final int? previousYear;
  @JsonKey(name: 'nextYear')
  final int? nextYear;

  CorporateHealthBenefitsResponse({
    required this.status,
    this.year,
    this.selectedFilter,
    this.companiesEngaged,
    this.data = const [],
    this.previousYear,
    this.nextYear,
  });

  factory CorporateHealthBenefitsResponse.fromJson(Map<String, dynamic> json) => _$CorporateHealthBenefitsResponseFromJson(json);
  Map<String, dynamic> toJson() => _$CorporateHealthBenefitsResponseToJson(this);
}

@JsonSerializable()
class CorporateHealthBenefitData {
  @JsonKey(name: 'company_name')
  final String companyName;
  @JsonKey(name: 'company_logo')
  final String? companyLogo;
  @JsonKey(name: 'company_url')
  final String? companyUrl;
  @JsonKey(name: 'booking_count')
  final int? bookingCount;
  @JsonKey(name: 'event_count')
  final int? eventCount;
  @JsonKey(name: 'booking_percentage')
  final double? bookingPercentage;
  @JsonKey(name: 'event_percentage')
  final double? eventPercentage;

  CorporateHealthBenefitData({
    required this.companyName,
    this.companyLogo,
    this.companyUrl,
    this.bookingCount,
    this.eventCount,
    this.bookingPercentage,
    this.eventPercentage,
  });

  factory CorporateHealthBenefitData.fromJson(Map<String, dynamic> json) => _$CorporateHealthBenefitDataFromJson(json);
  Map<String, dynamic> toJson() => _$CorporateHealthBenefitDataToJson(this);
}
