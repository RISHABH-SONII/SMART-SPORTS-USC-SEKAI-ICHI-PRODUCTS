import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:smart_sports/core/exceptions/api_exception.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_pagination_model.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_query_params.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_profile_model.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_subscription_model.dart';
import 'package:smart_sports/role_specific/for_all/users/repositories/common_users_repository.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';

class AddUserResult {
  final bool success;
  final String? message;
  final Map<String, String> fieldErrors;

  AddUserResult({
    required this.success,
    this.message,
    this.fieldErrors = const {},
  });
}

final commonUsersRepositoryProvider = Provider<CommonUsersRepository>((ref) {
  return CommonUsersRepository();
});

class CommonUsersState {
  final AsyncValue<CommonUserPaginationModel> paginationModel;
  final CommonUserQueryParams params;

  CommonUsersState({required this.paginationModel, required this.params});

  CommonUsersState copyWith({
    AsyncValue<CommonUserPaginationModel>? paginationModel,
    CommonUserQueryParams? params,
  }) {
    return CommonUsersState(
      paginationModel: paginationModel ?? this.paginationModel,
      params: params ?? this.params,
    );
  }
}

final commonUsersProvider =
    StateNotifierProvider.family<
      CommonUsersNotifier,
      CommonUsersState,
      UserRole
    >((ref, role) {
      final repo = ref.watch(commonUsersRepositoryProvider);
      return CommonUsersNotifier(repo, role);
    });

class CommonUsersNotifier extends StateNotifier<CommonUsersState> {
  final CommonUsersRepository _repository;
  final UserRole role;

  CommonUsersNotifier(this._repository, this.role)
    : super(
        CommonUsersState(
          paginationModel: const AsyncValue.loading(),
          params: CommonUserQueryParams(),
        ),
      );

  String get _endpoint {
    return role == UserRole.corporate ? '/users-employees-list' : '/users-list';
  }

  Future<void> fetchUsers(CommonUserQueryParams params) async {
    state = state.copyWith(
      paginationModel: const AsyncValue.loading(),
      params: params,
    );
    try {
      final result = await _repository.getUsers(params, _endpoint);
      state = state.copyWith(paginationModel: AsyncValue.data(result));
    } catch (e, st) {
      debugPrint('Error fetching users: $e');
      debugPrint(st.toString());
      state = state.copyWith(paginationModel: AsyncValue.error(e, st));
    }
  }

  Future<AddUserResult> addUser(
    Map<String, String> fields, {
    File? companyLogo,
    int userId = 0,
  }) async {
    try {
      final response = await _repository.addUser(
        fields,
        companyLogo,
        userId: userId,
      );
      if (response.success) {
        // Refresh list
        await fetchUsers(state.params);
        return AddUserResult(success: true, message: response.message);
      }
      return AddUserResult(success: false, message: response.message);
    } on ApiException catch (e) {
      debugPrint('Error adding user: $e');
      final fieldErrors = <String, String>{};
      if (e.errors != null) {
        e.errors!.forEach((key, val) {
          if (val is List && val.isNotEmpty) {
            fieldErrors[key] = val.first.toString();
          } else if (val is String) {
            fieldErrors[key] = val;
          }
        });
      }
      return AddUserResult(
        success: false,
        message: e.message.isNotEmpty ? e.message : 'Failed to save user.',
        fieldErrors: fieldErrors,
      );
    } catch (e) {
      debugPrint('Error adding user: $e');
      return AddUserResult(success: false, message: e.toString());
    }
  }

  Future<bool> deleteUser(int id) async {
    try {
      final response = await _repository.deleteUser(id);
      if (response.success) {
        await fetchUsers(state.params);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<void> loadMore() async {
    final currentData = state.paginationModel.asData?.value;
    if (currentData == null || currentData.currentPage >= currentData.lastPage)
      return;

    final nextParams = state.params.copyWith(page: currentData.currentPage + 1);

    try {
      final result = await _repository.getUsers(nextParams, _endpoint);

      final combinedUsers = [...currentData.data, ...result.data];
      final updatedData = result.copyWith(data: combinedUsers);

      state = state.copyWith(
        paginationModel: AsyncValue.data(updatedData),
        params: nextParams,
      );
    } catch (e) {
      // Handle silently on load more or show snackbar in UI
    }
  }
}

final commonUserProfileProvider = FutureProvider.family
    .autoDispose<CommonUserProfileModel, int>((ref, id) async {
      final repo = ref.watch(commonUsersRepositoryProvider);
      return await repo.getUserProfile(id);
    });

final commonUserBankDetailsProvider = FutureProvider.family
    .autoDispose<Map<String, dynamic>, int>((ref, id) async {
      final repo = ref.watch(commonUsersRepositoryProvider);
      return await repo.getBankDetails(id);
    });

final commonUserBranchesProvider = FutureProvider.family
    .autoDispose<Map<String, dynamic>, int>((ref, id) async {
      final repo = ref.watch(commonUsersRepositoryProvider);
      return await repo.getClubBranches(id);
    });

final commonUserCompanyDetailsProvider = FutureProvider.family
    .autoDispose<Map<String, dynamic>, int>((ref, id) async {
      final repo = ref.watch(commonUsersRepositoryProvider);
      return await repo.getFreelancerCompanyDetails(id);
    });

final commonUserCoachAssociatedClubsProvider = FutureProvider.family
    .autoDispose<Map<String, dynamic>, int>((ref, id) async {
      ref.keepAlive();
      final repo = ref.watch(commonUsersRepositoryProvider);
      return await repo.getCoachAssociatedClubs(id);
    });

final commonUserSubscriptionsProvider = FutureProvider.family
    .autoDispose<CommonUserSubscriptionResponse, int>((ref, id) async {
      ref.keepAlive();
      final repo = ref.watch(commonUsersRepositoryProvider);
      return await repo.getProfileSubscriptions(id);
    });
