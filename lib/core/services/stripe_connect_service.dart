import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../../bookings/screens/stripe_onboarding_webview_screen.dart';
import '../../common/repository/base_repository.dart';
import '../constants/api_endpoints.dart';
import '../exceptions/api_exception.dart';

/// Result object returned by [StripeConnectService.startOnboarding].
class StripeConnectResult {
  final bool isSuccess;
  final String? stripeAccountId;
  final String? message;
  final Map<String, dynamic>? rawResponse;
  final Set<int>? connectedBranchIds;

  const StripeConnectResult({
    required this.isSuccess,
    this.stripeAccountId,
    this.message,
    this.rawResponse,
    this.connectedBranchIds,
  });

  factory StripeConnectResult.success({
    String? stripeAccountId,
    String? message,
    Map<String, dynamic>? rawResponse,
    Set<int>? connectedBranchIds,
  }) {
    return StripeConnectResult(
      isSuccess: true,
      stripeAccountId: stripeAccountId,
      message: message ?? 'Stripe account connected successfully!',
      rawResponse: rawResponse,
      connectedBranchIds: connectedBranchIds,
    );
  }

  factory StripeConnectResult.failure(
    String message, {
    String? stripeAccountId,
    Map<String, dynamic>? rawResponse,
    Set<int>? connectedBranchIds,
  }) {
    return StripeConnectResult(
      isSuccess: false,
      stripeAccountId: stripeAccountId,
      message: message,
      rawResponse: rawResponse,
      connectedBranchIds: connectedBranchIds,
    );
  }
}

/// Provider for [StripeConnectService].
final stripeConnectServiceProvider = Provider<StripeConnectService>((ref) {
  return StripeConnectService();
});

/// A common, reusable service for Stripe Connect Onboarding.
/// Used in Profile (BankDetailsTab) and future Sign Up flows.
class StripeConnectService extends BaseRepository {
  StripeConnectService();

  /// Converts a country name or abbreviation to ISO 2-letter uppercase country code (e.g. 'US', 'IN', 'JP').
  /// Fallbacks to currency if country cannot be determined.
  static String toIsoCountryCode(String? country, {String? currency}) {
    if (country != null && country.trim().isNotEmpty) {
      final trimmed = country.trim();
      if (trimmed.length == 2) {
        return trimmed.toUpperCase();
      }
      final lower = trimmed.toLowerCase();
      const map = {
        'japan': 'JP',
        'united states': 'US',
        'united states of america': 'US',
        'usa': 'US',
        'u.s.a.': 'US',
        'u.s.': 'US',
        'india': 'IN',
        'ind': 'IN',
        'indian': 'IN',
        'united kingdom': 'GB',
        'uk': 'GB',
        'great britain': 'GB',
        'england': 'GB',
        'australia': 'AU',
        'canada': 'CA',
        'singapore': 'SG',
        'germany': 'DE',
        'france': 'FR',
        'spain': 'ES',
        'italy': 'IT',
        'brazil': 'BR',
        'mexico': 'MX',
        'netherlands': 'NL',
        'new zealand': 'NZ',
        'philippines': 'PH',
        'thailand': 'TH',
        'vietnam': 'VN',
        'indonesia': 'ID',
        'malaysia': 'MY',
        'united arab emirates': 'AE',
        'uae': 'AE',
        'south africa': 'ZA',
        'switzerland': 'CH',
        'ireland': 'IE',
        'poland': 'PL',
        'portugal': 'PT',
        'south korea': 'KR',
        'korea': 'KR',
        'saudi arabia': 'SA',
        'sri lanka': 'LK',
        'bangladesh': 'BD',
        'nepal': 'NP',
        'pakistan': 'PK',
        'china': 'CN',
        'hong kong': 'HK',
        'taiwan': 'TW',
        'austria': 'AT',
        'belgium': 'BE',
        'denmark': 'DK',
        'finland': 'FI',
        'norway': 'NO',
        'sweden': 'SE',
        'greece': 'GR',
        'czech republic': 'CZ',
        'czechia': 'CZ',
        'hungary': 'HU',
        'romania': 'RO',
        'bulgaria': 'BG',
        'croatia': 'HR',
      };
      if (map.containsKey(lower)) {
        return map[lower]!;
      }
      if (trimmed.length >= 2) {
        return trimmed.substring(0, 2).toUpperCase();
      }
    }

    final curr = currency?.toLowerCase();
    if (curr == 'jpy') return 'JP';
    if (curr == 'usd') return 'US';
    if (curr == 'inr') return 'IN';
    if (curr == 'eur') return 'DE';
    if (curr == 'gbp') return 'GB';
    if (curr == 'aud') return 'AU';
    if (curr == 'cad') return 'CA';
    if (curr == 'sgd') return 'SG';
    return '';
  }

  List<int>? _resolveClubBranchIds({
    required bool isClub,
    required bool isAllBranches,
    int? branchId,
    List<int>? branchIds,
  }) {
    if (!isClub) return null;
    if (isAllBranches) {
      if (branchIds != null && branchIds.isNotEmpty) {
        final filtered = branchIds.where((id) => id > 0).toList();
        return filtered.isNotEmpty ? filtered : null;
      }
      if (branchId != null && branchId > 0) {
        return [branchId];
      }
      return null;
    }
    if (branchId != null && branchId > 0) {
      return [branchId];
    }
    if (branchIds != null && branchIds.isNotEmpty) {
      final firstValid =
          branchIds.firstWhere((id) => id > 0, orElse: () => 0);
      if (firstValid > 0) return [firstValid];
    }
    return null;
  }

  /// Step 1: Create Stripe Court Owner Account (/create-court-owner-account)
  /// Passes `branch_id` as `List<int>` (e.g. `[699]`) for both modes:
  /// - Single / separate branch: `branch_id: [699]`, `use_same_stripe_account_for_all_branches: false`
  /// - All branches: `branch_id: [699, ...]`, `use_same_stripe_account_for_all_branches: true`
  Future<Map<String, dynamic>> createCourtOwnerAccount({
    required String email,
    required String countryCode,
    int? branchId,
    List<int>? branchIds,
    bool? useSameStripeAccountForAllBranches,
    bool isClub = false,
  }) async {
    final bool isAllBranches = useSameStripeAccountForAllBranches == true;
    final List<int>? effectiveBranchIdValue = _resolveClubBranchIds(
      isClub: isClub,
      isAllBranches: isAllBranches,
      branchId: branchId,
      branchIds: branchIds,
    );

    final Map<String, dynamic> ownerPayload = {
      'email': email.trim(),
      'country': countryCode,
      if (isClub && effectiveBranchIdValue != null)
        'branch_id': effectiveBranchIdValue,
      if (isClub) 'use_same_stripe_account_for_all_branches': isAllBranches,
    };
    debugPrint('=== [StripeConnectService] Submitting createCourtOwnerAccount ===');
    debugPrint(jsonEncode(ownerPayload));
    return await handleResponse(
      networkClient.post<Map<String, dynamic>>(
        ApiEndpoints.getCreateCourtOwnerAccountUrl(),
        body: ownerPayload,
        fromJson: (json) => json as Map<String, dynamic>,
      ),
    );
  }

  /// Step 2: Create Onboarding Account Link (/onboarding-account)
  /// Passes `branch_id` as `List<int>` (e.g. `[697]`) when `isClub` is true.
  Future<Map<String, dynamic>> createOnboardingAccount({
    required String stripeAccountId,
    int? branchId,
    List<int>? branchIds,
    bool? useSameStripeAccountForAllBranches,
    bool isClub = false,
  }) async {
    final List<int>? effectiveBranchIdValue = _resolveClubBranchIds(
      isClub: isClub,
      isAllBranches: useSameStripeAccountForAllBranches == true,
      branchId: branchId,
      branchIds: branchIds,
    );

    final Map<String, dynamic> onboardingPayload = {
      'stripe_account_id': stripeAccountId.trim(),
      if (isClub && effectiveBranchIdValue != null)
        'branch_id': effectiveBranchIdValue,
    };
    debugPrint('=== [StripeConnectService] Submitting createOnboardingAccount ===');
    debugPrint(jsonEncode(onboardingPayload));
    return await handleResponse(
      networkClient.post<Map<String, dynamic>>(
        ApiEndpoints.getOnboardingAccountUrl(),
        body: onboardingPayload,
        fromJson: (json) => json as Map<String, dynamic>,
      ),
    );
  }

  /// Step 3: Verify Onboard (/accounts/verify-onboard)
  Future<Map<String, dynamic>> verifyOnboard() async {
    debugPrint('=== [StripeConnectService] Calling verifyOnboard ===');
    return await handleResponse(
      networkClient.get<Map<String, dynamic>>(
        ApiEndpoints.getVerifyOnboardUrl(),
        fromJson: (json) => json as Map<String, dynamic>,
      ),
    );
  }

  /// Fetches `/api/profile/branches` and returns IDs of branches whose
  /// `is_account_onboarding` value is truthy (`1`, `'1'`, or `true`).
  Future<Set<int>> getOnboardedBranchIds() async {
    try {
      final response = await networkClient.get<Map<String, dynamic>>(
        ApiEndpoints.getProfileBranchesUrl(),
        requiresAuth: true,
        fromJson: (data) {
          if (data is Map) {
            final body = Map<String, dynamic>.from(data);
            final inner = body['data'] is Map
                ? Map<String, dynamic>.from(body['data'] as Map)
                : body;
            return inner;
          }
          return <String, dynamic>{};
        },
      );
      if (!response.success || response.data == null) return <int>{};
      final rawBranches = response.data!['branches'];
      if (rawBranches is! List) return <int>{};

      final Set<int> connectedIds = <int>{};
      for (final item in rawBranches) {
        if (item is! Map) continue;
        final m = Map<String, dynamic>.from(item);
        final id = m['id'] is num
            ? (m['id'] as num).toInt()
            : int.tryParse('${m['id']}') ?? 0;
        if (id <= 0) continue;
        final onboarding = m['is_account_onboarding'];
        final isDone =
            onboarding == 1 || onboarding == '1' || onboarding == true;
        if (isDone) {
          connectedIds.add(id);
        }
      }
      debugPrint(
        '=== [StripeConnectService] Onboarded branch IDs from /profile/branches: $connectedIds ===',
      );
      return connectedIds;
    } catch (e) {
      debugPrint(
        '⚠️ [StripeConnectService] Failed reading /profile/branches: $e',
      );
      return <int>{};
    }
  }

  /// Checks whether the user's Stripe Connected Account has completed onboarding
  /// via API 3 (/api/accounts/verify-onboard).
  Future<bool> checkOnboardingStatus() async {
    try {
      final verifyRes = await verifyOnboard();
      final bool isVerifySuccess = (verifyRes['success'] == true ||
          verifyRes['status'] == true ||
          verifyRes['success'] == 1 ||
          verifyRes['success'] == 'true');
      return isVerifySuccess;
    } catch (_) {
      return false;
    }
  }

  /// Helper to safely extract onboarding URL from various backend response formats
  String? _extractOnboardingUrl(Map<String, dynamic> res) {
    if (res['on_board_account_link'] is Map) {
      return res['on_board_account_link']['url']?.toString();
    } else if (res['data'] is Map &&
        res['data']['on_board_account_link'] is Map) {
      return res['data']['on_board_account_link']['url']?.toString();
    } else if (res['url'] != null) {
      return res['url']?.toString();
    } else if (res['data'] is Map && res['data']['url'] != null) {
      return res['data']['url']?.toString();
    }
    return null;
  }

  /// Helper to extract stripe account id from response
  String? _extractStripeAccountId(Map<String, dynamic> res) {
    if (res['stripe_account_id'] != null) {
      return res['stripe_account_id']?.toString();
    }
    if (res['data'] is Map && res['data']['stripe_account_id'] != null) {
      return res['data']['stripe_account_id']?.toString();
    }
    return null;
  }

  /// Main method: Initiates and executes the entire Stripe Connect Onboarding flow.
  /// 
  /// 1. Validates email & resolves ISO country code
  /// 2. Creates Court Owner Account or reuses existing `stripeAccountId`
  /// 3. Creates Onboarding Account link
  /// 4. Opens [StripeOnboardingWebViewScreen] for the user to submit KYC/bank info
  /// 5. Calls `/accounts/verify-onboard` to verify status
  /// 6. Updates Auth state and local storage when authenticated
  /// 7. Returns [StripeConnectResult]
  Future<StripeConnectResult> startOnboarding({
    required BuildContext context,
    WidgetRef? ref,
    required String email,
    String? country,
    String? currency,
    int? branchId,
    List<int>? branchIds,
    bool? useSameStripeAccountForAllBranches,
    bool isClub = false,
    String? existingStripeAccountId,
  }) async {
    try {
      if (email.trim().isEmpty) {
        return StripeConnectResult.failure(
          'Email is required for Stripe onboarding.',
        );
      }

      final countryCode = toIsoCountryCode(country, currency: currency);
      if (countryCode.isEmpty) {
        return StripeConnectResult.failure(
          'Unable to determine country code for Stripe onboarding. Please check your account address.',
        );
      }

      String? stripeAccountId = existingStripeAccountId?.trim();
      String? onboardingUrl;

      // If an existing account id was passed, attempt creating onboarding link with it first
      if (stripeAccountId != null && stripeAccountId.isNotEmpty) {
        try {
          final onboardRes = await createOnboardingAccount(
            stripeAccountId: stripeAccountId,
            branchId: branchId,
            branchIds: branchIds,
            useSameStripeAccountForAllBranches:
                useSameStripeAccountForAllBranches,
            isClub: isClub,
          );
          onboardingUrl = _extractOnboardingUrl(onboardRes);
        } catch (e) {
          debugPrint(
            '⚠️ [StripeConnectService] createOnboardingAccount with existing ID failed: $e. Falling back to createCourtOwnerAccount.',
          );
          stripeAccountId = null;
        }
      }

      // If no valid stripeAccountId or onboardingUrl yet, create court owner account
      if (stripeAccountId == null || stripeAccountId.isEmpty || onboardingUrl == null) {
        final ownerRes = await createCourtOwnerAccount(
          email: email,
          countryCode: countryCode,
          branchId: branchId,
          branchIds: branchIds,
          useSameStripeAccountForAllBranches:
              useSameStripeAccountForAllBranches,
          isClub: isClub,
        );
        debugPrint('=== [StripeConnectService] createCourtOwnerAccount response: $ownerRes ===');

        stripeAccountId = _extractStripeAccountId(ownerRes) ?? stripeAccountId;

        if (stripeAccountId == null || stripeAccountId.isEmpty) {
          final errorMsg = ownerRes['message']?.toString() ??
              'Failed to create Stripe court owner account.';
          return StripeConnectResult.failure(errorMsg, rawResponse: ownerRes);
        }

        final onboardRes = await createOnboardingAccount(
          stripeAccountId: stripeAccountId,
          branchId: branchId,
          branchIds: branchIds,
          useSameStripeAccountForAllBranches:
              useSameStripeAccountForAllBranches,
          isClub: isClub,
        );
        debugPrint('=== [StripeConnectService] createOnboardingAccount response: $onboardRes ===');

        onboardingUrl = _extractOnboardingUrl(onboardRes);
      }

      if (onboardingUrl == null || onboardingUrl.isEmpty) {
        return StripeConnectResult.failure(
          'Failed to retrieve Stripe onboarding URL.',
          stripeAccountId: stripeAccountId,
        );
      }

      // Step 3: Open in WebView
      if (!context.mounted) {
        return StripeConnectResult.failure(
          'Screen context closed.',
          stripeAccountId: stripeAccountId,
        );
      }

      final webViewResult = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) => StripeOnboardingWebViewScreen(url: onboardingUrl!),
        ),
      );

      // Step 4: Verify onboarding status with backend
      Map<String, dynamic> verifyRes = <String, dynamic>{};
      String? verifyExceptionMessage;
      try {
        verifyRes = await verifyOnboard();
        debugPrint('=== [StripeConnectService] verifyOnboard response: $verifyRes ===');
      } catch (e) {
        verifyExceptionMessage = e is ApiException
            ? e.message
            : 'Verification failed: $e';
      }

      Set<int>? onboardedBranchIds;
      if (isClub) {
        onboardedBranchIds = await getOnboardedBranchIds();
      }

      final bool isVerifySuccess = verifyExceptionMessage == null &&
          (verifyRes['success'] == true ||
              verifyRes['status'] == true ||
              verifyRes['success'] == 1 ||
              verifyRes['success'] == 'true');

      if (isClub) {
        final bool isAllBranches = useSameStripeAccountForAllBranches == true;
        final List<int> submittedIds = _resolveClubBranchIds(
              isClub: true,
              isAllBranches: isAllBranches,
              branchId: branchId,
              branchIds: branchIds,
            ) ??
            <int>[];

        final bool branchVerified = isAllBranches
            ? (isVerifySuccess ||
                (submittedIds.isNotEmpty &&
                    submittedIds.any(
                      (id) => onboardedBranchIds?.contains(id) ?? false,
                    )))
            : (submittedIds.isNotEmpty &&
                    (onboardedBranchIds?.contains(submittedIds.first) ?? false)) ||
                isVerifySuccess;

        if (!branchVerified) {
          final errorMsg = verifyExceptionMessage ??
              (webViewResult == true
                  ? 'Onboarding submitted, verification is pending for this branch.'
                  : 'Stripe onboarding was not completed.');
          return StripeConnectResult.failure(
            errorMsg,
            stripeAccountId: stripeAccountId,
            rawResponse: verifyRes.isNotEmpty ? verifyRes : null,
            connectedBranchIds: onboardedBranchIds,
          );
        }

        final Set<int> effectiveConnected = <int>{
          ...?onboardedBranchIds,
          if (isVerifySuccess) ...submittedIds,
        };

        if (ref != null) {
          try {
            ref.read(authStateProvider.notifier).markAccountOnboarded(
                  stripeAccountId: stripeAccountId,
                  branchId: branchId,
                );
          } catch (e) {
            debugPrint('⚠️ [StripeConnectService] Failed updating authState: $e');
          }
        }

        return StripeConnectResult.success(
          stripeAccountId: stripeAccountId,
          message: 'Stripe account connected successfully!',
          rawResponse: verifyRes.isNotEmpty ? verifyRes : null,
          connectedBranchIds: effectiveConnected,
        );
      }

      if (verifyExceptionMessage != null) {
        return StripeConnectResult.failure(
          verifyExceptionMessage,
          stripeAccountId: stripeAccountId,
        );
      }

      if (!isVerifySuccess) {
        final errorMsg = verifyRes['message']?.toString() ??
            (verifyRes['issues'] is List
                ? (verifyRes['issues'] as List).join('\n')
                : null) ??
            (webViewResult == true
                ? 'Onboarding submitted, verification is being processed.'
                : 'Stripe onboarding was not completed.');
        return StripeConnectResult.failure(
          errorMsg,
          stripeAccountId: stripeAccountId,
          rawResponse: verifyRes,
        );
      }

      // Step 5: Update authenticated state & storage
      if (ref != null) {
        try {
          ref.read(authStateProvider.notifier).markAccountOnboarded(
                stripeAccountId: stripeAccountId,
                branchId: branchId,
              );
        } catch (e) {
          debugPrint('⚠️ [StripeConnectService] Failed updating authState: $e');
        }
      }

      return StripeConnectResult.success(
        stripeAccountId: stripeAccountId,
        message: 'Stripe account connected successfully!',
        rawResponse: verifyRes,
      );
    } on ApiException catch (e) {
      debugPrint('⚠️ [StripeConnectService] ApiException: ${e.message}');
      return StripeConnectResult.failure(e.message);
    } catch (e) {
      debugPrint('⚠️ [StripeConnectService] Unexpected Exception: $e');
      return StripeConnectResult.failure('An unexpected error occurred: $e');
    }
  }
}

