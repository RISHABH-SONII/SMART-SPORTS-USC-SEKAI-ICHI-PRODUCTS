import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/repository/customer_support_repository.dart';

/// Provider for the Customer Support Repository
final customerSupportRepositoryProvider = Provider<CustomerSupportRepository>((ref) {
  return CustomerSupportRepository();
});

/// State for the Customer Support Notifier
class CustomerSupportState {
  final AsyncValue<SupportTicketListData> tickets;
  final int currentPage;
  final Map<String, dynamic>? filters;

  const CustomerSupportState({required this.tickets, this.currentPage = 1, this.filters});

  CustomerSupportState copyWith({
    AsyncValue<SupportTicketListData>? tickets,
    int? currentPage,
    Map<String, dynamic>? filters,
  }) {
    return CustomerSupportState(
      tickets: tickets ?? this.tickets,
      currentPage: currentPage ?? this.currentPage,
      filters: filters ?? this.filters,
    );
  }
}

/// Notifier for managing Customer Support Ticket state and pagination
class CustomerSupportNotifier extends StateNotifier<CustomerSupportState> {
  final CustomerSupportRepository _repository;
  int _currentRequestId = 0;

  CustomerSupportNotifier(this._repository)
    : super(CustomerSupportState(tickets: const AsyncValue.loading())) {
    fetchTickets();
  }

  /// Initial fetch or refresh
  Future<void> fetchTickets({
    Map<String, dynamic>? filters,
    int perPage = 10,
    int page = 1,
  }) async {
    final requestId = ++_currentRequestId;
    state = state.copyWith(
      tickets: const AsyncValue.loading(),
      currentPage: page,
      filters: filters,
    );

    try {
      final result = await _repository.getTickets(
        page: page,
        perPage: perPage,
        filters: filters,
      );
      // Discard response if a newer request was dispatched
      if (requestId != _currentRequestId) return;
      state = state.copyWith(tickets: AsyncValue.data(result));
    } catch (e, st) {
      if (requestId != _currentRequestId) return;
      state = state.copyWith(tickets: AsyncValue.error(e, st));
    }
  }

  /// Fetch next page and append data
  Future<void> fetchNextPage() async {
    final currentData = state.tickets.asData?.value;
    if (currentData == null || currentData.currentPage >= currentData.lastPage) return;

    final nextPage = currentData.currentPage + 1;
    final requestId = _currentRequestId;

    try {
      final result = await _repository.getTickets(
        page: nextPage,
        perPage: currentData.perPage,
        filters: state.filters,
      );

      // Discard if a new fetch was initiated
      if (requestId != _currentRequestId) return;

      // Combine old and new data
      final combinedTickets = [...currentData.data, ...result.data];

      // Create new list data object with updated current page and combined list
      final updatedResult = SupportTicketListData(
        currentPage: result.currentPage,
        data: combinedTickets,
        firstPageUrl: result.firstPageUrl,
        from: result.from,
        lastPage: result.lastPage,
        lastPageUrl: result.lastPageUrl,
        links: result.links,
        nextPageUrl: result.nextPageUrl,
        path: result.path,
        perPage: result.perPage,
        prevPageUrl: result.prevPageUrl,
        to: result.to,
        total: result.total,
      );

      state = state.copyWith(
        tickets: AsyncValue.data(updatedResult),
        currentPage: nextPage,
      );
    } catch (e, st) {
      debugPrint('Error fetching next page: $e');
      debugPrint(st.toString());
    }
  }

  /// Update local ticket status immediately in state
  void updateLocalTicketStatus(int ticketId, String newStatus) {
    final currentData = state.tickets.asData?.value;
    if (currentData == null) return;

    final updatedList = currentData.data.map((t) {
      if (t.id == ticketId) {
        return t.copyWith(status: newStatus);
      }
      return t;
    }).toList();

    final updatedResult = SupportTicketListData(
      currentPage: currentData.currentPage,
      data: updatedList,
      firstPageUrl: currentData.firstPageUrl,
      from: currentData.from,
      lastPage: currentData.lastPage,
      lastPageUrl: currentData.lastPageUrl,
      links: currentData.links,
      nextPageUrl: currentData.nextPageUrl,
      path: currentData.path,
      perPage: currentData.perPage,
      prevPageUrl: currentData.prevPageUrl,
      to: currentData.to,
      total: currentData.total,
    );

    state = state.copyWith(tickets: AsyncValue.data(updatedResult));
  }
}

/// Provider for the Customer Support Notifier
final customerSupportProvider =
    StateNotifierProvider<CustomerSupportNotifier, CustomerSupportState>((ref) {
      final repository = ref.watch(customerSupportRepositoryProvider);
      return CustomerSupportNotifier(repository);
    });
