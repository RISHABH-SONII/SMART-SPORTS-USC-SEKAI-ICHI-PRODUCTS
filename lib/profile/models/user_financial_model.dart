/// Summary totals for either Revenue Earned or Subscription Expenses.
class FinancialMetrics {
  final double total;
  final double released;
  final double pending;
  final int transactionCount;
  final String? startDate;
  final String? endDate;
  final String currency;

  const FinancialMetrics({
    required this.total,
    required this.released,
    required this.pending,
    this.transactionCount = 0,
    this.startDate,
    this.endDate,
    this.currency = '',
  });

  factory FinancialMetrics.fromJson(
    Map<String, dynamic> json, {
    String fallbackCurrency = '',
  }) {
    final currencyVal =
        (json['currency'] ?? fallbackCurrency).toString().trim();
    final range = json['range'] is Map
        ? Map<String, dynamic>.from(json['range'] as Map)
        : null;
    final rawCount = json['transaction_count'];
    final txCount = rawCount is num
        ? rawCount.toInt()
        : int.tryParse('${rawCount ?? ''}') ?? 0;

    return FinancialMetrics(
      total: _parseAmount(
        json['total_amount'] ??
            json['total'] ??
            json['total_revenues'] ??
            json['total_revenue'] ??
            json['total_expenses'],
      ),
      released: _parseAmount(
        json['payment_released'] ??
            json['released'] ??
            json['released_amount'] ??
            json['paid_amount'],
      ),
      pending: _parseAmount(
        json['payment_pending'] ??
            json['pending'] ??
            json['pending_amount'] ??
            json['unpaid_amount'],
      ),
      transactionCount: txCount,
      startDate: range?['start_date']?.toString(),
      endDate: range?['end_date']?.toString(),
      currency: currencyVal.isNotEmpty ? currencyVal.toUpperCase() : '',
    );
  }

  static double _parseAmount(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    final cleaned = value.toString().replaceAll(RegExp(r'[^0-9.-]'), '');
    return double.tryParse(cleaned) ?? 0.0;
  }
}

/// Response model for `GET /api/users-financial/{userId}`.
class UserFinancialData {
  final FinancialMetrics revenueEarned;
  final FinancialMetrics subscriptionExpenses;
  final String? filterType;

  const UserFinancialData({
    required this.revenueEarned,
    required this.subscriptionExpenses,
    this.filterType,
  });

  factory UserFinancialData.empty({String currency = ''}) {
    return UserFinancialData(
      revenueEarned: FinancialMetrics(
        total: 0,
        released: 0,
        pending: 0,
        currency: currency,
      ),
      subscriptionExpenses: FinancialMetrics(
        total: 0,
        released: 0,
        pending: 0,
        currency: currency,
      ),
    );
  }

  factory UserFinancialData.fromJson(Map<String, dynamic> json) {
    final dynamic nested = json['data'];
    final Map<String, dynamic> root = nested is Map
        ? Map<String, dynamic>.from(nested)
        : Map<String, dynamic>.from(json);

    final topCurrency = (root['currency'] ?? json['currency'] ?? '')
        .toString()
        .trim();

    final revMap = _asMap(
      root['revenue_earned'] ?? root['revenue'] ?? root['revenues'],
    );
    final expMap = _asMap(
      root['subscription_expenses'] ?? root['expenses'] ?? root['expense'],
    );

    final FinancialMetrics revenue = revMap != null
        ? FinancialMetrics.fromJson(revMap, fallbackCurrency: topCurrency)
        : FinancialMetrics(
            total: FinancialMetrics._parseAmount(
              root['total_revenues'] ?? root['total_revenue'],
            ),
            released: FinancialMetrics._parseAmount(
              root['revenue_released'] ?? root['payment_released'],
            ),
            pending: FinancialMetrics._parseAmount(
              root['revenue_pending'] ?? root['payment_pending'],
            ),
            currency: topCurrency,
          );

    final FinancialMetrics expenses = expMap != null
        ? FinancialMetrics.fromJson(expMap, fallbackCurrency: topCurrency)
        : FinancialMetrics(
            total: FinancialMetrics._parseAmount(
              root['total_expenses'] ?? root['subscription_total'],
            ),
            released: FinancialMetrics._parseAmount(
              root['expenses_released'] ?? root['subscription_released'],
            ),
            pending: FinancialMetrics._parseAmount(
              root['expenses_pending'] ?? root['subscription_pending'],
            ),
            currency: topCurrency,
          );

    return UserFinancialData(
      revenueEarned: revenue,
      subscriptionExpenses: expenses,
      filterType: root['filter_type']?.toString(),
    );
  }

  static Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }
}

/// Query parameters passed to `GET /api/users-financial/{userId}`.
/// When [filterType] is `'all'`, returns an empty map so only `{userId}` is sent.
/// [section] keeps Revenue and Expenses provider states independent without
/// being sent to the API.
class UserFinancialQueryParams {
  final int? userId;
  final String section; // 'revenue' or 'expenses'
  final String filterType; // 'all', 'financial_year', 'flexible_duration'
  final String? financialYearStart; // MM-yyyy (e.g. 04-2026)
  final String? financialYearEnd; // MM-yyyy (e.g. 03-2027)
  final String? flexibleDurationStart; // yyyy-MM-dd (e.g. 2026-04-01)
  final String? flexibleDurationEnd; // yyyy-MM-dd (e.g. 2026-08-20)

  const UserFinancialQueryParams({
    this.userId,
    this.section = 'revenue',
    required this.filterType,
    this.financialYearStart,
    this.financialYearEnd,
    this.flexibleDurationStart,
    this.flexibleDurationEnd,
  });

  Map<String, String> toQueryParameters() {
    if (filterType == 'all') {
      return const <String, String>{};
    }

    final params = <String, String>{
      'filter_type': filterType,
    };
    if (filterType == 'financial_year') {
      if (financialYearStart != null && financialYearStart!.isNotEmpty) {
        params['financial_year_start'] = financialYearStart!;
      }
      if (financialYearEnd != null && financialYearEnd!.isNotEmpty) {
        params['financial_year_end'] = financialYearEnd!;
      }
    } else if (filterType == 'flexible_duration') {
      if (flexibleDurationStart != null && flexibleDurationStart!.isNotEmpty) {
        params['flexible_duration_start'] = flexibleDurationStart!;
      }
      if (flexibleDurationEnd != null && flexibleDurationEnd!.isNotEmpty) {
        params['flexible_duration_end'] = flexibleDurationEnd!;
      }
    }
    return params;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserFinancialQueryParams &&
          userId == other.userId &&
          section == other.section &&
          filterType == other.filterType &&
          financialYearStart == other.financialYearStart &&
          financialYearEnd == other.financialYearEnd &&
          flexibleDurationStart == other.flexibleDurationStart &&
          flexibleDurationEnd == other.flexibleDurationEnd;

  @override
  int get hashCode => Object.hash(
        userId,
        section,
        filterType,
        financialYearStart,
        financialYearEnd,
        flexibleDurationStart,
        flexibleDurationEnd,
      );
}
