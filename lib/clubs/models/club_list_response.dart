// import 'package:json_annotation/json_annotation.dart';
// import 'club_item.dart';
//
// part 'club_list_response.g.dart';
//
// @JsonSerializable(explicitToJson: true)
// class ClubListResponse {
//   final bool success;
//   final List<ClubItem> data;
//
//   ClubListResponse({
//     required this.success,
//     required this.data,
//   });
//
//   factory ClubListResponse.fromJson(Map<String, dynamic> json) =>
//       _$ClubListResponseFromJson(json);
//
//   Map<String, dynamic> toJson() => _$ClubListResponseToJson(this);
// }

import '../../common/models/club_item.dart';

class ClubPagination {
  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;
  final int from;
  final int to;

  const ClubPagination({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
    required this.from,
    required this.to,
  });

  factory ClubPagination.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic value, [int fallback = 0]) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? fallback;
    }

    final currentPage = parseInt(json['current_page'], 1);
    final perPage = parseInt(json['per_page'], 10);
    final total = parseInt(json['total'], 0);
    final rawLastPage = parseInt(json['last_page'], 1);
    final lastPage = rawLastPage < 1 ? 1 : rawLastPage;
    final from = parseInt(
      json['from'],
      total > 0 ? ((currentPage - 1) * perPage + 1) : 0,
    );
    final to = parseInt(
      json['to'],
      (currentPage * perPage).clamp(0, total),
    );

    return ClubPagination(
      currentPage: currentPage,
      perPage: perPage,
      total: total,
      lastPage: lastPage,
      from: from,
      to: to,
    );
  }
}

class ClubListResponse {
  final bool success;
  final List<ClubItem> data;
  final ClubPagination? pagination;

  ClubListResponse({
    required this.success,
    required this.data,
    this.pagination,
  });

  factory ClubListResponse.fromJson(Map<String, dynamic> json) {
    dynamic rawData = json['data'];
    dynamic rawPagination = json['pagination'] ?? json['meta'];

    // Support flat List, single-level Laravel paginator ({ data: { current_page, data: [...] } }),
    // and double-wrapped Laravel paginator ({ data: { data: { current_page, data: [...] } } }).
    while (rawData is Map) {
      final dataMap = Map<String, dynamic>.from(rawData);
      if (rawPagination == null &&
          (dataMap.containsKey('current_page') ||
              dataMap.containsKey('last_page') ||
              dataMap.containsKey('total'))) {
        rawPagination = dataMap;
      }
      rawPagination ??= dataMap['pagination'] ?? dataMap['meta'];
      if (dataMap.containsKey('data')) {
        rawData = dataMap['data'];
      } else {
        rawData = const <dynamic>[];
        break;
      }
    }

    final List<dynamic> list = rawData is List ? rawData : const <dynamic>[];
    final pagination = rawPagination is Map
        ? ClubPagination.fromJson(Map<String, dynamic>.from(rawPagination))
        : null;

    return ClubListResponse(
      success: json['success'] == true,
      data: list
          .whereType<Map>()
          .map((item) => ClubItem.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      pagination: pagination,
    );
  }
}
