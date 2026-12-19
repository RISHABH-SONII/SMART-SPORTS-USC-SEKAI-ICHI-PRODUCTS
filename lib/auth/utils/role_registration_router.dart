import 'package:flutter/material.dart';
import '../../common/models/api_models.dart';
import '../../core/constants/registration_constants.dart';
import '../../core/services/storage_service.dart';
import '../../onboarding/screens/onboarding_screen.dart';
import '../screens/membership_plans/common_membership_plan.dart';
import '../screens/payment/payment_method_page.dart';
import '../screens/registration/role_selection_page.dart';

import 'club_registration_router.dart';
import 'member_registration_router.dart';
import 'merchandiser_registration_router.dart';

class RoleRegistrationRouter {
  /// Resolves the next screen for any user during sign-in or splash startup.
  ///
  /// Flow summary:
  /// - 3-step roles (`corporate`, `coach`, `freelancer`):
  ///   - Step 1: Sign up & role details
  ///   - Step 2: chooseMembershipType (CommonMembershipPlan)
  ///   - Step 3 & Free: Registration complete (OnboardingScreen)
  ///   - Step 3 & Paid: Optional services (CommonMembershipPlan)
  ///   - Step 4 & Paid: Save Payment Information (PaymentMethodPage)
  ///   - Step 'End': Registration complete (OnboardingScreen)
  ///
  /// - 4-step roles (`club`, `member`, `merchandiser`):
  ///   - Step 1: Sign up & role details
  ///   - Step 2: Sub-details (FamilyDetails / BranchRegistration)
  ///   - Step 3: chooseMembershipType (CommonMembershipPlan)
  ///   - Step 4 & Free: Registration complete (OnboardingScreen)
  ///   - Step 4 & Paid: Optional services (CommonMembershipPlan)
  ///   - Step 5 & Paid: Save Payment Information (PaymentMethodPage)
  ///   - Step 'End': Registration complete (OnboardingScreen)
  static Future<Widget> resolveRoute({
    required UserProfile user,
  }) async {
    // 1. Member Flow
    final memberRoute = await MemberRegistrationRouter.resolveMemberRoute(user: user);
    if (memberRoute != null) {
      return memberRoute;
    }

    // 2. Club Flow
    final clubRoute = await ClubRegistrationRouter.resolveClubRoute(user: user);
    if (clubRoute != null) {
      return clubRoute;
    }

    // 3. Merchandiser Flow
    final merchandiserRoute =
        await MerchandiserRegistrationRouter.resolveMerchandiserRoute(user: user);
    if (merchandiserRoute != null) {
      return merchandiserRoute;
    }

    final storageService = StorageService();

    // 4. Determine user role
    final storedRole = await storageService.getString('user_role');
    final tempRole = await storageService.getString(RegistrationConstants.KEY_TEMP_ROLE);
    final rawRole = user.role ?? storedRole ?? tempRole;
    final role = rawRole?.trim().toLowerCase();

    // 5. Determine effective step
    final storedStepStr = await storageService.getString(
      RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
    );
    int? localStep;
    if (storedStepStr != null && storedStepStr.trim().toLowerCase() == 'end') {
      localStep = 999;
    } else {
      localStep = int.tryParse(storedStepStr ?? '');
    }

    // Always take forward-most progress to prevent stale cached steps from regressing user
    final candidateSteps = [
      user.currentStep,
      localStep,
    ].whereType<int>().toList();

    final int effectiveStep = candidateSteps.isNotEmpty
        ? candidateSteps.reduce((a, b) => a > b ? a : b)
        : 0;

    final storedSubType = await storageService.getString('user_subscription_type');
    final subType = (user.subscriptionType ?? storedSubType)?.trim().toLowerCase();
    final isFree = subType == 'free';

    final isLocallyComplete = await storageService.getString(
      RegistrationConstants.KEY_REGISTRATION_COMPLETE,
    );

    // 6. Completion requirements:
    // Roles with 3 steps: corporate, coach, freelancer
    final is3StepRole = role == 'corporate' || role == 'coach' || role == 'freelancer';

    // Check if fully completed
    final isRegistrationFullyComplete = (effectiveStep >= 999) ||
        (is3StepRole && effectiveStep >= 3 && (isFree || isLocallyComplete == 'true'));

    if (isRegistrationFullyComplete) {
      if (role != null && role.isNotEmpty) {
        await storageService.saveString('user_role', role);
      }
      await storageService.saveString(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
        'true',
      );
      debugPrint(
        '[RoleRegistrationRouter] Completed (role=$role, step=$effectiveStep) → OnboardingScreen',
      );

      return const OnboardingScreen();
    }

    // If local flag is complete, and API step is not in mid-registration (1, 2, 3-paid, 4)
    if (isLocallyComplete == 'true' && effectiveStep == 0) {
      if (role != null && role.isNotEmpty) {
        await storageService.saveString('user_role', role);
      }
      return const OnboardingScreen();
    }

    // Since registration is NOT complete, remove any stale completion flag
    await storageService.remove(RegistrationConstants.KEY_REGISTRATION_COMPLETE);

    // If role is missing or step <= 0, go to role selection
    if (role == null || role.isEmpty || effectiveStep <= 0) {
      if (tempRole != null && tempRole.isNotEmpty) {
        await storageService.saveString(RegistrationConstants.KEY_TEMP_ROLE, tempRole);
      }
      return const RoleSelectionPage();
    }

    // ── 3-Step Roles: corporate, coach, freelancer ──────────────────────────
    if (is3StepRole) {
      if (effectiveStep >= 999) {
        return const OnboardingScreen();
      }
      // Step 4 in 3-step role: optional services saved, payment pending
      if (effectiveStep == 4) {
        final pendingAmountStr =
            await storageService.getString('pending_payment_amount');
        final pendingSubId =
            await storageService.getString('pending_subscription_id');
        final amount = double.tryParse(pendingAmountStr ?? '') ?? 0.0;

        return PaymentMethodPage(
          amount: amount,
          subscriptionId: (pendingSubId != null && pendingSubId.isNotEmpty)
              ? pendingSubId
              : null,
        );
      }
      // Step 3 in 3-step role: chooseMembershipType done
      if (effectiveStep == 3) {
        if (isFree || isLocallyComplete == 'true') {
          return const OnboardingScreen();
        }
        // Paid flow: optional services pending on CommonMembershipPlan
        return CommonMembershipPlan(role: role);
      }
      // Step 2 in 3-step role: role form submitted, plan selection pending
      if (effectiveStep == 2) {
        debugPrint(
          '[RoleRegistrationRouter] 3-step role "$role" at step 2 → CommonMembershipPlan',
        );
        return CommonMembershipPlan(role: role);
      }
      // Step 1: role registration form (always rendered inside RoleSelectionPage)
      if (effectiveStep == 1) {
        return _roleSelectionForRole(storageService, role);
      }
    }

    // Fallback to role selection with the resolved role preselected
    return _roleSelectionForRole(storageService, role);
  }

  static Future<Widget> _roleSelectionForRole(
    StorageService storageService,
    String role,
  ) async {
    final normalized = (role == 'merchandiser' || role == 'merchandizer')
        ? 'merchandise'
        : role;
    await storageService.saveString(
      RegistrationConstants.KEY_TEMP_ROLE,
      normalized,
    );
    return RoleSelectionPage(initialRole: normalized);
  }
}
