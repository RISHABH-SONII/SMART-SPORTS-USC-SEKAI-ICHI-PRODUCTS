class RevenueResponse {
  final RevenueData? freelancerRevenue;
  final RevenueData? merchandiserRevenue; // Map from merchandizer_revenue

  RevenueResponse({
    this.freelancerRevenue,
    this.merchandiserRevenue,
  });

  factory RevenueResponse.fromJson(Map<String, dynamic> json) {
    // Sometimes API wraps in "data", sometimes not.
    final data = json.containsKey('data') && json['data'] != null ? json['data'] : json;
    
    return RevenueResponse(
      freelancerRevenue: data['freelancer_revenue'] != null
          ? RevenueData.fromJson(data['freelancer_revenue'])
          : null,
      merchandiserRevenue: data['merchandizer_revenue'] != null
          ? RevenueData.fromJson(data['merchandizer_revenue'])
          : null,
    );
  }
}

class RevenueData {
  final int year;
  final List<MonthlyRevenue> monthly;
  final double yearTotal;
  final double absoluteTotal;
  final int previousYear;
  final int nextYear;

  RevenueData({
    required this.year,
    required this.monthly,
    required this.yearTotal,
    required this.absoluteTotal,
    required this.previousYear,
    required this.nextYear,
  });

  factory RevenueData.fromJson(Map<String, dynamic> json) {
    return RevenueData(
      year: json['year'] ?? DateTime.now().year,
      monthly: json['monthly'] != null
          ? (json['monthly'] as List).map((i) => MonthlyRevenue.fromJson(i)).toList()
          : [],
      yearTotal: (json['year_total'] ?? 0).toDouble(),
      absoluteTotal: (json['absolute_total'] ?? 0).toDouble(),
      previousYear: json['previousYear'] ?? (DateTime.now().year - 1),
      nextYear: json['nextYear'] ?? (DateTime.now().year + 1),
    );
  }
}

class MonthlyRevenue {
  final String month;
  final double total;

  MonthlyRevenue({
    required this.month,
    required this.total,
  });

  factory MonthlyRevenue.fromJson(Map<String, dynamic> json) {
    return MonthlyRevenue(
      month: json['month'] ?? '',
      total: (json['total'] ?? 0).toDouble(),
    );
  }
}
