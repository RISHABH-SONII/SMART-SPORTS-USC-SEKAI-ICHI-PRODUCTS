import 'package:json_annotation/json_annotation.dart';

part 'courts_filter.g.dart';

@JsonSerializable(includeIfNull: false)
class CourtsFilter {
  @JsonKey(name: 'branch_name')
  final String? branchName;

  final String? sport;

  @JsonKey(name: 'start_date')
  final String? startDate;

  @JsonKey(name: 'end_date')
  final String? endDate;

  @JsonKey(name: 'start_time')
  final String? startTime;

  @JsonKey(name: 'end_time')
  final String? endTime;

  final String? weekday;
  final String? status;

  @JsonKey(name: 'per_page')
  final int? perPage;

  final int? page;

  const CourtsFilter({
    this.branchName,
    this.sport,
    this.startDate,
    this.endDate,
    this.startTime,
    this.endTime,
    this.weekday,
    this.status,
    this.perPage = 10,
    this.page = 1,
  });

  factory CourtsFilter.fromJson(Map<String, dynamic> json) =>
      _$CourtsFilterFromJson(json);

  Map<String, dynamic> toJson() => _$CourtsFilterToJson(this);

  Map<String, String> toQuery() {
    final json = toJson();
    final query = <String, String>{};

    json.forEach((key, value) {
      if (value == null) return;

      final text = value.toString().trim();
      if (text.isEmpty) return;

      query[key] = text;
    });

    return query;
  }

  CourtsFilter copyWith({
    String? branchName,
    String? sport,
    String? startDate,
    String? endDate,
    String? startTime,
    String? endTime,
    String? weekday,
    String? status,
    int? perPage,
    int? page,
    bool clearBranchName = false,
    bool clearSport = false,
    bool clearStartDate = false,
    bool clearEndDate = false,
    bool clearStartTime = false,
    bool clearEndTime = false,
    bool clearWeekday = false,
    bool clearStatus = false,
  }) {
    return CourtsFilter(
      branchName: clearBranchName ? null : branchName ?? this.branchName,
      sport: clearSport ? null : sport ?? this.sport,
      startDate: clearStartDate ? null : startDate ?? this.startDate,
      endDate: clearEndDate ? null : endDate ?? this.endDate,
      startTime: clearStartTime ? null : startTime ?? this.startTime,
      endTime: clearEndTime ? null : endTime ?? this.endTime,
      weekday: clearWeekday ? null : weekday ?? this.weekday,
      status: clearStatus ? null : status ?? this.status,
      perPage: perPage ?? this.perPage,
      page: page ?? this.page,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is CourtsFilter &&
        other.branchName == branchName &&
        other.sport == sport &&
        other.startDate == startDate &&
        other.endDate == endDate &&
        other.startTime == startTime &&
        other.endTime == endTime &&
        other.weekday == weekday &&
        other.status == status &&
        other.perPage == perPage &&
        other.page == page;
  }

  @override
  int get hashCode {
    return Object.hash(
      branchName,
      sport,
      startDate,
      endDate,
      startTime,
      endTime,
      weekday,
      status,
      perPage,
      page,
    );
  }
}
