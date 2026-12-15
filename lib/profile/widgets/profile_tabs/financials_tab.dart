import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/profile/models/user_financial_model.dart';
import 'package:smart_sports/profile/providers/user_financial_provider.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/sub_widgets/date_filter_widget.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/sub_widgets/financial_summary_card.dart';

import '../../../auth/providers/auth_provider.dart';
import '../../../common/models/api_models.dart';
import '../../../core/services/payment_settings_service.dart';

class FinancialsTab extends ConsumerStatefulWidget {
  final Color roleColor;
  final bool isMobile;
  final bool isEditMode;
  final int? userId;

  const FinancialsTab({
    super.key,
    required this.roleColor,
    required this.isMobile,
    this.isEditMode = false,
    this.userId,
  });

  @override
  ConsumerState<FinancialsTab> createState() => _FinancialsTabState();
}

class _FinancialsTabState extends ConsumerState<FinancialsTab> {
  static const List<String> _months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  // Revenue Earned Filters
  String _revenueFilter = 'Financial Year';
  String _revenueStartMonth = 'APR';
  String _revenueStartYear = DateTime.now().year.toString();
  String _revenueEndMonth = 'MAR';
  String _revenueEndYear = (DateTime.now().year + 1).toString();
  DateTime? _revenueFlexibleStartDate;
  DateTime? _revenueFlexibleEndDate;

  // Subscription Expenses Filters
  String _expensesFilter = 'Financial Year';
  String _expensesStartMonth = 'APR';
  String _expensesStartYear = DateTime.now().year.toString();
  String _expensesEndMonth = 'MAR';
  String _expensesEndYear = (DateTime.now().year + 1).toString();
  DateTime? _expensesFlexibleStartDate;
  DateTime? _expensesFlexibleEndDate;

  bool _isFinancialYearInitialized = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _revenueFlexibleStartDate = now;
    _revenueFlexibleEndDate = now;
    _expensesFlexibleStartDate = now;
    _expensesFlexibleEndDate = now;

    final initialSettings = ref.read(paymentSettingsServiceProvider).value;
    _initFinancialYearFromSettings(initialSettings);
  }

  void _initFinancialYearFromSettings(SiteSettingData? settings) {
    final now = DateTime.now();
    final currentYear = now.year;
    final currentMonth = now.month;

    // Use API values if available, else fallback to 4 (APR) and 3 (MAR)
    final startMonthNum =
        int.tryParse(settings?.financialYearStart ?? '4') ?? 4;
    final endMonthNum = int.tryParse(settings?.financialYearEnd ?? '3') ?? 3;

    final startMonth = (startMonthNum >= 1 && startMonthNum <= 12)
        ? _months[startMonthNum - 1]
        : 'APR';
    final endMonth = (endMonthNum >= 1 && endMonthNum <= 12)
        ? _months[endMonthNum - 1]
        : 'MAR';

    final int defaultStartYear;
    final int defaultEndYear;
    if (startMonthNum == 1) {
      // Calendar year: JAN to DEC
      defaultStartYear = currentYear;
      defaultEndYear = currentYear;
    } else if (currentMonth >= startMonthNum) {
      // Financial year started this calendar year (e.g. APR 2026 -> MAR 2027)
      defaultStartYear = currentYear;
      defaultEndYear = currentYear + 1;
    } else {
      // Jan-Mar still belongs to previous calendar year's financial cycle
      defaultStartYear = currentYear - 1;
      defaultEndYear = currentYear;
    }

    final startYearStr = defaultStartYear.toString();
    final endYearStr = defaultEndYear.toString();

    _revenueStartMonth = startMonth;
    _revenueEndMonth = endMonth;
    _revenueStartYear = startYearStr;
    _revenueEndYear = endYearStr;

    _expensesStartMonth = startMonth;
    _expensesEndMonth = endMonth;
    _expensesStartYear = startYearStr;
    _expensesEndYear = endYearStr;

    if (settings != null &&
        (settings.financialYearStart != null ||
            settings.financialYearEnd != null)) {
      _isFinancialYearInitialized = true;
    }
  }

  /// Computes the 12-month Financial Year end month and year for [startMonth]/[startYear].
  ({String month, String year}) _computeFinancialYearEnd(
    String startMonth,
    String startYear,
  ) {
    final startMonthIndex = _months.indexOf(startMonth);
    final startYearNum = int.tryParse(startYear) ?? DateTime.now().year;

    if (startMonthIndex == 0) {
      // Start is JAN (Index 0): 12-month period ends in DEC of same year
      return (month: 'DEC', year: startYearNum.toString());
    }
    // Start is any other month: ends in previous month of next year (e.g. APR 2026 -> MAR 2027)
    final endMonth =
        startMonthIndex > 0 ? _months[startMonthIndex - 1] : 'MAR';
    return (month: endMonth, year: (startYearNum + 1).toString());
  }

  String _toFilterTypeKey(String filter) {
    switch (filter) {
      case 'Financial Year':
        return 'financial_year';
      case 'Flexible Duration':
        return 'flexible_duration';
      default:
        return 'all';
    }
  }

  UserFinancialQueryParams _buildSectionQueryParams({
    required int? userId,
    required String section,
    required String filter,
    required String startMonth,
    required String startYear,
    required String endMonth,
    required String endYear,
    required DateTime? flexStart,
    required DateTime? flexEnd,
  }) {
    final filterType = _toFilterTypeKey(filter);
    if (filterType == 'financial_year') {
      final sMonth = (_months.indexOf(startMonth) + 1).clamp(1, 12);
      final eMonth = (_months.indexOf(endMonth) + 1).clamp(1, 12);
      return UserFinancialQueryParams(
        userId: userId,
        section: section,
        filterType: filterType,
        financialYearStart: '${sMonth.toString().padLeft(2, '0')}-$startYear',
        financialYearEnd: '${eMonth.toString().padLeft(2, '0')}-$endYear',
      );
    }
    if (filterType == 'flexible_duration') {
      final now = DateTime.now();
      return UserFinancialQueryParams(
        userId: userId,
        section: section,
        filterType: filterType,
        flexibleDurationStart: DateFormat('yyyy-MM-dd').format(flexStart ?? now),
        flexibleDurationEnd: DateFormat('yyyy-MM-dd').format(flexEnd ?? now),
      );
    }
    return UserFinancialQueryParams(
      userId: userId,
      section: section,
      filterType: filterType,
    );
  }

  UserFinancialQueryParams _currentRevenueParams([int? overrideUserId]) {
    final userId =
        overrideUserId ?? widget.userId ?? ref.read(currentUserProvider)?.id;
    return _buildSectionQueryParams(
      userId: userId,
      section: 'revenue',
      filter: _revenueFilter,
      startMonth: _revenueStartMonth,
      startYear: _revenueStartYear,
      endMonth: _revenueEndMonth,
      endYear: _revenueEndYear,
      flexStart: _revenueFlexibleStartDate,
      flexEnd: _revenueFlexibleEndDate,
    );
  }

  UserFinancialQueryParams _currentExpensesParams([int? overrideUserId]) {
    final userId =
        overrideUserId ?? widget.userId ?? ref.read(currentUserProvider)?.id;
    return _buildSectionQueryParams(
      userId: userId,
      section: 'expenses',
      filter: _expensesFilter,
      startMonth: _expensesStartMonth,
      startYear: _expensesStartYear,
      endMonth: _expensesEndMonth,
      endYear: _expensesEndYear,
      flexStart: _expensesFlexibleStartDate,
      flexEnd: _expensesFlexibleEndDate,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<SiteSettingData?>>(
      paymentSettingsServiceProvider,
      (prev, next) {
        final settings = next.value;
        if (settings != null && !_isFinancialYearInitialized) {
          setState(() {
            _initFinancialYearFromSettings(settings);
          });
        }
      },
    );

    final currentUser = ref.watch(currentUserProvider);
    final userId = widget.userId ?? currentUser?.id;
    final userCurrency = (currentUser?.currency ?? '').trim().isNotEmpty
        ? currentUser!.currency!.trim().toUpperCase()
        : 'USD';

    final revenueParams = _currentRevenueParams(userId);
    final expensesParams = _currentExpensesParams(userId);

    final revenueAsync = ref.watch(userFinancialProvider(revenueParams));
    final expensesAsync = ref.watch(userFinancialProvider(expensesParams));

    final emptyFallback = UserFinancialData.empty(currency: userCurrency);
    final revenueMetrics =
        revenueAsync.value?.revenueEarned ?? emptyFallback.revenueEarned;
    final expensesMetrics = expensesAsync.value?.subscriptionExpenses ??
        emptyFallback.subscriptionExpenses;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            _buildFinancialsSection(
              revenueMetrics: revenueMetrics,
              isRevenueLoading: revenueAsync.isLoading,
              expensesMetrics: expensesMetrics,
              isExpensesLoading: expensesAsync.isLoading,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildFinancialsSection({
    required FinancialMetrics revenueMetrics,
    required bool isRevenueLoading,
    required FinancialMetrics expensesMetrics,
    required bool isExpensesLoading,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFBED4E3),
            Color(0xFF97BAD6),
          ],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRevenueEarnedSection(
            revenueMetrics,
            isLoading: isRevenueLoading,
          ),
          const SizedBox(height: 30),
          _buildSubscriptionExpensesSection(
            expensesMetrics,
            isLoading: isExpensesLoading,
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueEarnedSection(
    FinancialMetrics metrics, {
    required bool isLoading,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'REVENUE EARNED',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF22284F),
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 12),
        DateFilterWidget(
          selectedFilter: _revenueFilter,
          onFilterChanged: (filter) {
            setState(() => _revenueFilter = filter);
            ref.invalidate(userFinancialProvider(_currentRevenueParams()));
          },
          startMonth: _revenueStartMonth,
          startYear: _revenueStartYear,
          endMonth: _revenueEndMonth,
          endYear: _revenueEndYear,
          onStartMonthChanged: (month) => setState(() {
            _revenueStartMonth = month;
            final end = _computeFinancialYearEnd(month, _revenueStartYear);
            _revenueEndMonth = end.month;
            _revenueEndYear = end.year;
          }),
          onStartYearChanged: (year) => setState(() {
            _revenueStartYear = year;
            final end = _computeFinancialYearEnd(_revenueStartMonth, year);
            _revenueEndMonth = end.month;
            _revenueEndYear = end.year;
          }),
          onEndMonthChanged: (month) => setState(() => _revenueEndMonth = month),
          onEndYearChanged: (year) => setState(() => _revenueEndYear = year),
          showFlexibleDuration: true,
          flexibleStartDate: _revenueFlexibleStartDate,
          flexibleEndDate: _revenueFlexibleEndDate,
          onFlexibleStartDateChanged: (date) =>
              setState(() => _revenueFlexibleStartDate = date),
          onFlexibleEndDateChanged: (date) =>
              setState(() => _revenueFlexibleEndDate = date),
        ),
        const SizedBox(height: 16),
        _buildSummaryCardsContainer(
          metrics,
          firstCardTitle: 'TOTAL\nREVENUES',
          isLoading: isLoading,
        ),
      ],
    );
  }

  Widget _buildSubscriptionExpensesSection(
    FinancialMetrics metrics, {
    required bool isLoading,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Subscription Expenses',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF22284F),
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 12),
        DateFilterWidget(
          selectedFilter: _expensesFilter,
          onFilterChanged: (filter) {
            setState(() => _expensesFilter = filter);
            ref.invalidate(userFinancialProvider(_currentExpensesParams()));
          },
          startMonth: _expensesStartMonth,
          startYear: _expensesStartYear,
          endMonth: _expensesEndMonth,
          endYear: _expensesEndYear,
          onStartMonthChanged: (month) => setState(() {
            _expensesStartMonth = month;
            final end = _computeFinancialYearEnd(month, _expensesStartYear);
            _expensesEndMonth = end.month;
            _expensesEndYear = end.year;
          }),
          onStartYearChanged: (year) => setState(() {
            _expensesStartYear = year;
            final end = _computeFinancialYearEnd(_expensesStartMonth, year);
            _expensesEndMonth = end.month;
            _expensesEndYear = end.year;
          }),
          onEndMonthChanged: (month) => setState(() => _expensesEndMonth = month),
          onEndYearChanged: (year) => setState(() => _expensesEndYear = year),
          showFlexibleDuration: true,
          flexibleStartDate: _expensesFlexibleStartDate,
          flexibleEndDate: _expensesFlexibleEndDate,
          onFlexibleStartDateChanged: (date) =>
              setState(() => _expensesFlexibleStartDate = date),
          onFlexibleEndDateChanged: (date) =>
              setState(() => _expensesFlexibleEndDate = date),
        ),
        const SizedBox(height: 16),
        _buildSummaryCardsContainer(
          metrics,
          firstCardTitle: 'TOTAL\nEXPENSES',
          isLoading: isLoading,
        ),
      ],
    );
  }

  Widget _buildSummaryCardsContainer(
    FinancialMetrics metrics, {
    required String firstCardTitle,
    required bool isLoading,
  }) {
    final profileCurrency =
        (ref.read(currentUserProvider)?.currency ?? '').trim().toUpperCase();
    final currency = metrics.currency.isNotEmpty
        ? metrics.currency
        : (profileCurrency.isNotEmpty ? profileCurrency : 'USD');
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFBDD8EC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: isLoading
          ? _buildSummaryCardsShimmer()
          : Row(
              children: [
                FinancialSummaryCard(
                  title: firstCardTitle,
                  amount: '$currency ${_formatCurrency(metrics.total)}',
                  cardColor: const Color(0xFF25B863),
                ),
                const SizedBox(width: 8),
                FinancialSummaryCard(
                  title: 'PAYMENT RELEASED\nBY USC',
                  amount: '$currency ${_formatCurrency(metrics.released)}',
                  cardColor: const Color(0xFF22284F),
                ),
                const SizedBox(width: 8),
                FinancialSummaryCard(
                  title: 'PAYMENT\nPENDING',
                  amount: '$currency ${_formatCurrency(metrics.pending)}',
                  cardColor: const Color(0xFF1D9BF0),
                ),
              ],
            ),
    );
  }

  Widget _buildSummaryCardsShimmer() {
    Widget buildCardPlaceholder() {
      return Expanded(
        child: Container(
          height: 95,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Shimmer.fromColors(
            baseColor: const Color(0xFFD0E3F2),
            highlightColor: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      height: 10,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      width: 55,
                      height: 10,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
                Container(
                  width: 68,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        buildCardPlaceholder(),
        const SizedBox(width: 8),
        buildCardPlaceholder(),
        const SizedBox(width: 8),
        buildCardPlaceholder(),
      ],
    );
  }

  String _formatCurrency(double amount) {
    final bool isWhole = amount % 1 == 0;
    final raw =
        isWhole ? amount.toStringAsFixed(0) : amount.toStringAsFixed(2);
    final parts = raw.split('.');
    final intFormatted = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return parts.length > 1 ? '$intFormatted.${parts[1]}' : intFormatted;
  }
}
