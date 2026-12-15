class DashboardCountriesResponse {
  final bool success;
  final DashboardData? data;

  DashboardCountriesResponse({required this.success, this.data});

  factory DashboardCountriesResponse.fromJson(Map<String, dynamic> json) {
    return DashboardCountriesResponse(
      success: json['success'] ?? false,
      data: json['data'] != null ? DashboardData.fromJson(json['data']) : null,
    );
  }
}

class DashboardData {
  final int totalSubscribers;
  final int totalCountries;
  final List<CountryData> countries;
  final GraphData? graph;

  DashboardData({
    required this.totalSubscribers,
    required this.totalCountries,
    required this.countries,
    this.graph,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    return DashboardData(
      totalSubscribers: json['total_subscribers'] ?? 0,
      totalCountries: json['total_countries'] ?? 0,
      countries: (json['countries'] as List?)
              ?.map((e) => CountryData.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      graph: json['graph'] != null
          ? GraphData.fromJson(json['graph'] as Map<String, dynamic>)
          : null,
    );
  }
}

class CountryData {
  final String country;
  final Map<String, int> roles;

  CountryData({required this.country, required this.roles});

  factory CountryData.fromJson(Map<String, dynamic> json) {
    final rolesMap = json['roles'] as Map<String, dynamic>? ?? {};
    final parsedRoles = <String, int>{};
    rolesMap.forEach((key, value) {
      if (value is int) {
        parsedRoles[key] = value;
      } else if (value is String) {
        parsedRoles[key] = int.tryParse(value) ?? 0;
      }
    });
    return CountryData(
      country: json['country']?.toString() ?? 'Unknown',
      roles: parsedRoles,
    );
  }
}

class GraphData {
  final List<String> labels;
  final List<int> data;

  GraphData({required this.labels, required this.data});

  factory GraphData.fromJson(Map<String, dynamic> json) {
    final rawLabels = json['labels'] as List<dynamic>? ?? [];
    final rawData = json['data'] as List<dynamic>? ?? [];

    return GraphData(
      labels: rawLabels.map((e) => e.toString()).toList(),
      data: rawData.map((e) {
        if (e is int) return e;
        if (e is String) return int.tryParse(e) ?? 0;
        return 0;
      }).toList(),
    );
  }
}
