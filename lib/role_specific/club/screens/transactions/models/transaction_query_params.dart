class TransactionQueryParams {
  final int page;
  final int perPage;

  final String? transactionId;
  final String? paymentStatus;
  final String? paymentMethod;
  final String? serviceType;
  final String? amount;
  final String? netTotalAmount;
  final String? paymentDate;

  final String? startDate;
  final String? endDate;
  final String? financialYearStart;
  final String? financialYearEnd;
  final String? flexibleDurationStart;
  final String? flexibleDurationEnd;
  final String? commonSearch;

  final String? transactionStatus;
  final String? transactionType;
  final String? transactionCategory;
  final String? orderBy;
  final String? subscriptionID;

  const TransactionQueryParams({
    this.page = 1,
    this.perPage = 10,
    this.transactionId,
    this.paymentStatus,
    this.paymentMethod,
    this.serviceType,
    this.amount,
    this.netTotalAmount,
    this.paymentDate,
    this.startDate,
    this.endDate,
    this.financialYearStart,
    this.financialYearEnd,
    this.flexibleDurationStart,
    this.flexibleDurationEnd,
    this.commonSearch,
    this.transactionStatus,
    this.transactionType,
    this.transactionCategory,
    this.orderBy,
    this.subscriptionID
  });

  Map<String, dynamic> toJson() {
    return {
      "page": page,
      "perPage": perPage,
      "transaction_id": transactionId,
      "payment_status": paymentStatus,
      "payment_method": paymentMethod,
      "service_type": serviceType,
      "amount": amount,
      "net_total_amount": netTotalAmount,
      "payment_date": paymentDate,
      "start_date": startDate,
      "end_date": endDate,
      "financial_year_start": financialYearStart,
      "financial_year_end": financialYearEnd,
      "flexible_duration_start": flexibleDurationStart,
      "flexible_duration_end": flexibleDurationEnd,
      "common_search": commonSearch,
      "transaction_status": transactionStatus,
      "transaction_type": transactionType,
      "transaction_category": transactionCategory,
      "orderBy": orderBy,
      "subscription_id": subscriptionID,
    }..removeWhere((key, value) => value == null);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionQueryParams &&
          page == other.page &&
          perPage == other.perPage &&
          transactionId == other.transactionId &&
          paymentStatus == other.paymentStatus &&
          paymentMethod == other.paymentMethod &&
          serviceType == other.serviceType &&
          amount == other.amount &&
          netTotalAmount == other.netTotalAmount &&
          paymentDate == other.paymentDate &&
          startDate == other.startDate &&
          endDate == other.endDate &&
          financialYearStart == other.financialYearStart &&
          financialYearEnd == other.financialYearEnd &&
          flexibleDurationStart == other.flexibleDurationStart &&
          flexibleDurationEnd == other.flexibleDurationEnd &&
          commonSearch == other.commonSearch &&
          transactionStatus == other.transactionStatus &&
          transactionType == other.transactionType &&
          transactionCategory == other.transactionCategory &&
          orderBy == other.orderBy&&
          subscriptionID == other.subscriptionID;

  @override
  int get hashCode => Object.hashAll([
        page,
        perPage,
        transactionId,
        paymentStatus,
        paymentMethod,
        serviceType,
        amount,
        netTotalAmount,
        paymentDate,
        startDate,
        endDate,
        financialYearStart,
        financialYearEnd,
        flexibleDurationStart,
        flexibleDurationEnd,
        commonSearch,
        transactionStatus,
        transactionType,
        transactionCategory,
        orderBy,
        subscriptionID
      ]);
}
