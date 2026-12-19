import '../../../../../core/constants/api_endpoints.dart';
import '../../../../../core/exceptions/api_exception.dart';
import '../../../../../core/network/network_client.dart';
import '../models/transaction_response_model.dart';
import '../models/transaction_pagination_model.dart';

class TransactionRepository {
  final NetworkClient _networkClient = NetworkClient();

  // Future<TransactionPaginationModel> getTransactions({
  //   int page = 1,
  //   int perPage = 10,
  //   String orderBy = 'id|ASC',
  //   String? serviceType,
  //   String? commonSearch,
  //   String? transactionId,
  //   String? startDate,
  //   String? endDate,
  //   String? netTotalAmount,
  //   String? paymentMethod,
  //   String? paymentStatus,
  //   String? paymentDate,
  //   String? financialYearStart,
  //   String? financialYearEnd,
  //   String? flexibleDurationStart,
  //   String? flexibleDurationEnd,
  // }) async {
  //
  //   final url = ApiEndpoints.getTransactionsUrl();
  //
  //   // final queryParams = <String, String>{
  //   //   'page': page.toString(),
  //   //   'perPage': perPage.toString(),
  //   //   'orderBy': orderBy,
  //   //   'common_search': commonSearch ?? '',
  //   // };
  //   final queryParams = <String, String>{
  //     'page': page.toString(),
  //     'perPage': perPage.toString(),
  //     'orderBy': orderBy,
  //   };
  //
  //   if (commonSearch != null && commonSearch.isNotEmpty) {
  //     queryParams['common_search'] = commonSearch;
  //   }
  //
  //   if (serviceType != null) {
  //     queryParams['service_type'] = serviceType;
  //   }
  //   if (transactionId != null) {
  //     queryParams['transaction_id'] = transactionId;
  //   }
  //   if (startDate != null) {
  //     queryParams['start_date'] = startDate;
  //   }
  //   if (endDate != null) {
  //     queryParams['end_date'] = endDate;
  //   }
  //   if (netTotalAmount != null) {
  //     queryParams['net_total_amount'] = netTotalAmount;
  //   }
  //   if (paymentMethod != null) {
  //     queryParams['payment_method'] = paymentMethod;
  //   }
  //   if (paymentStatus != null) {
  //     queryParams['payment_status'] = paymentStatus;
  //   }
  //   if (paymentDate != null) {
  //     queryParams['payment_date'] = paymentDate;
  //   }
  //   if (financialYearStart != null) {
  //     queryParams['financial_year_start'] = financialYearStart;
  //   }
  //   if (financialYearEnd != null) {
  //     queryParams['financial_year_end'] = financialYearEnd;
  //   }
  //   if (flexibleDurationStart != null) {
  //     queryParams['flexible_duration_start'] = flexibleDurationStart;
  //   }
  //   if (flexibleDurationEnd != null) {
  //     queryParams['flexible_duration_end'] = flexibleDurationEnd;
  //   }

  Future<TransactionPaginationModel> getTransactions({
    int page = 1,
    int perPage = 10,
    String orderBy = 'id|ASC',
    String? serviceType,
    String? commonSearch,
    String? transactionId,
    String? startDate,
    String? endDate,
    String? netTotalAmount,
    String? paymentMethod,
    String? paymentStatus,
    String? paymentDate,
    String? financialYearStart,
    String? financialYearEnd,
    String? flexibleDurationStart,
    String? flexibleDurationEnd,
    String? transactionStatus,
    String? transactionType,
    String? transactionCategory,
    String? subscriptionID,
  }) async {
    final url = ApiEndpoints.getTransactionsUrl();

    final queryParams = <String, String>{
      'page': page.toString(),
      'perPage': perPage.toString(),
      'orderBy': orderBy,
    };

    void addIfNotEmpty(String key, String? value) {
      if (value != null && value.isNotEmpty) {
        queryParams[key] = value;
      }
    }

    addIfNotEmpty('service_type', serviceType);

    addIfNotEmpty('common_search', commonSearch);
    addIfNotEmpty('transaction_id', transactionId);
    addIfNotEmpty('start_date', startDate);
    addIfNotEmpty('end_date', endDate);
    addIfNotEmpty('net_total_amount', netTotalAmount);
    addIfNotEmpty('payment_method', paymentMethod);
    addIfNotEmpty('payment_status', paymentStatus);
    addIfNotEmpty('payment_date', paymentDate);
    addIfNotEmpty('financial_year_start', financialYearStart);
    addIfNotEmpty('financial_year_end', financialYearEnd);
    addIfNotEmpty('flexible_duration_start', flexibleDurationStart);
    addIfNotEmpty('flexible_duration_end', flexibleDurationEnd);
    addIfNotEmpty('transaction_status', transactionStatus);
    addIfNotEmpty('transaction_type', transactionType);
    addIfNotEmpty('transaction_category', transactionCategory);
    addIfNotEmpty('subscription_id', subscriptionID);
    print("Transaction Query Params: $queryParams");

    final response = await _networkClient.get<TransactionResponseModel>(
      url,
      queryParameters: queryParams,
      requiresAuth: true,
      fromJson: (json) =>
          TransactionResponseModel.fromJson(json as Map<String, dynamic>),
    );
    print("Transaction Total: ${response.dataOrThrow.data.pagination.total}");
    print(
      "Transaction List Length: ${response.dataOrThrow.data.pagination.data.length}",
    );
    if (response.success && response.hasData) {
      return response.dataOrThrow.data.pagination;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  Future<List<int>> downloadInvoice(int transactionId) async {
    final url = ApiEndpoints.getDownloadInvoiceUrl(transactionId);
    return await _networkClient.getForBytes(url, requiresAuth: true);
  }

  Future<List<int>> downloadReceipt(int transactionId) async {
    final url = ApiEndpoints.getDownloadReceiptUrl(transactionId);
    return await _networkClient.getForBytes(url, requiresAuth: true);
  }
}
