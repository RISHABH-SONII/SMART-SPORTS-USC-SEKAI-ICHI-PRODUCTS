import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/transaction_pagination_model.dart';
import '../repository/transaction_repository.dart';
import '../models/transaction_query_params.dart';

/// Repository Provider
final transactionRepositoryProvider =
Provider<TransactionRepository>((ref) {
  return TransactionRepository();
});

/// Transaction List Provider
final transactionListProvider =
FutureProvider.family<TransactionPaginationModel, TransactionQueryParams>(
      (ref, params) async {
    final repository = ref.read(transactionRepositoryProvider);

    // return repository.getTransactions(
    //   page: params.page,
    //   perPage: params.perPage,
    //   transactionId: params.transactionId,
    //   paymentStatus: params.paymentStatus,
    //   paymentMethod: params.paymentMethod,
    //   startDate: params.startDate,
    //   endDate: params.endDate,
    //   serviceType: params.serviceType,
    //   commonSearch: params.commonSearch,
    // );

    ref.keepAlive();
    
    try {
      return await repository.getTransactions(
      page: params.page,
      perPage: params.perPage,
      serviceType: params.serviceType,
      transactionId: params.transactionId,

      paymentStatus: params.paymentStatus,
      paymentMethod: params.paymentMethod,
      startDate: params.startDate,
      endDate: params.endDate,
      financialYearStart: params.financialYearStart,
      financialYearEnd: params.financialYearEnd,
      flexibleDurationStart: params.flexibleDurationStart,
      flexibleDurationEnd: params.flexibleDurationEnd,
      commonSearch: params.commonSearch,
      netTotalAmount: params.amount,
      paymentDate: params.paymentDate,
      transactionStatus: params.transactionStatus,
      transactionType: params.transactionType,
      transactionCategory: params.transactionCategory,
      subscriptionID: params.subscriptionID
      );
    } catch (e) {
      // Return empty model instead of failing the provider to avoid UI loops on 404
      return TransactionPaginationModel(
        currentPage: 1,
        data: [],
        lastPage: 1,
        perPage: params.perPage,
        total: 0,
      );
    }
  },
);