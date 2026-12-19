import 'package:flutter/material.dart';
import '../../common/models/api_models.dart';
import '../../core/constants/registration_constants.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/storage_service.dart';
import '../../onboarding/screens/onboarding_screen.dart';
import '../screens/membership_plans/common_membership_plan.dart';
import '../screens/payment/payment_method_page.dart';
import '../screens/registration/forms/merchandiser/merchandiser_branch_registration_page.dart';
import '../screens/registration/role_selection_page.dart';


class MerchandiserRegistrationRouter {
  /// Resolves the next widget for a merchandiser user or mid-registration merchandiser user.
  /// Returns null if the user has a specific non-merchandiser role (member, club, coach, etc.),
  /// allowing other role flows to execute uninterrupted.
  ///
  /// Flow for Merchandiser (4-step base flow + paid extensions):
  /// - Step 1: Sign up & role form (MerchandiseRegistrationPage)
  /// - Step 2: Merchandiser Branch Registrations (MerchandiserBranchRegistrationPage)
  /// - Step 3: chooseMembershipType (CommonMembershipPlan(role: 'merchandiser'))
  /// - Step 4 & subscription == 'Free': OnboardingScreen (Dashboard - Free flow complete)
  /// - Step 4 & subscription == 'Paid': CommonMembershipPlan(role: 'merchandiser') (Paid chosen, optional services pending)
  /// - Step 5 & subscription == 'Paid': PaymentMethodPage (Services saved, payment pending)
  /// - Step 'End' (999) / completion flag: OnboardingScreen (Dashboard - Paid flow complete)
  static Future<Widget?> resolveMerchandiserRoute({
    required UserProfile user,
  }) async {
    final storageService = StorageService();

    // 1. Determine user role
    final storedRole = await storageService.getString('user_role');
    final tempRole =
        await storageService.getString(RegistrationConstants.KEY_TEMP_ROLE);
    final rawRole = user.role ?? storedRole ?? tempRole;
    final role = rawRole?.trim().toLowerCase();

    final isMerchandiser = role == 'merchandiser' ||
        role == 'merchandizer' ||
        role == 'merchandise';

    // If user has a known non-merchandiser role, return null
    if (!isMerchandiser) {
      return null;
    }

    // 2. Check local completion flag
    final isLocallyComplete = await storageService.getString(
      RegistrationConstants.KEY_REGISTRATION_COMPLETE,
    );

    // 3. Determine subscription type
    final storedSubType = await storageService.getString('user_subscription_type');
    final subType = (user.subscriptionType ?? storedSubType)?.trim().toLowerCase();

    // 4. Determine effective step
    final storedStepStr = await storageService.getString(
      RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
    );

    int? localStep;
    if (storedStepStr != null && storedStepStr.trim().toLowerCase() == 'end') {
      localStep = 999;
    } else {
      localStep = int.tryParse(storedStepStr ?? '');
    }

    final branchSubmitted =
        await storageService.getString('merchandiser_branch_details_submitted');
    if (branchSubmitted == 'true' && (localStep == null || localStep < 3)) {
      localStep = 3;
    }

    // Always take forward-most progress to prevent stale cached steps from regressing user
    final candidateSteps = [
      user.currentStep,
      localStep,
    ].whereType<int>().toList();

    final int effectiveStep = candidateSteps.isNotEmpty
        ? candidateSteps.reduce((a, b) => a > b ? a : b)
        : 0;

    debugPrint(
      '[MerchandiserRegistrationRouter] role=$role, effectiveStep=$effectiveStep, '
      'subType=$subType, isLocallyComplete=$isLocallyComplete, user.currentStep=${user.currentStep}',
    );

    // CASE: Step 'End' (mapped to 999) → Registration completely finished
    if (effectiveStep >= 999) {
      await storageService.saveString('user_role', 'merchandiser');
      await storageService.saveString('user_subscription_type', 'Paid');
      await storageService.saveString(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
        'true',
      );
      await AuthService().updateStoredRegistrationStep('End');
      await storageService.remove('pending_payment_amount');
      await storageService.remove('pending_subscription_id');
      return const OnboardingScreen();
    }

    // CASE: Step 5 → Paid optional services saved, payment pending
    if (effectiveStep == 5) {
      await AuthService().updateStoredRegistrationStep('5');
      await storageService.saveString('user_role', 'merchandiser');
      await storageService.saveString('user_subscription_type', 'Paid');
      await storageService.remove(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );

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

    // CASE: Step 4:
    // - If Free membership: Flow ends here! User completed registration → Dashboard
    // - If Paid membership: User chose Paid plan, but optional services are pending → CommonMembershipPlan
    if (effectiveStep == 4) {
      if (subType == 'free' || isLocallyComplete == 'true') {
        await storageService.saveString('user_role', 'merchandiser');
        await storageService.saveString('user_subscription_type', 'Free');
        await storageService.saveString(
          RegistrationConstants.KEY_REGISTRATION_COMPLETE,
          'true',
        );
        await AuthService().updateStoredRegistrationStep('4');
        return const OnboardingScreen();
      }

      // Paid flow step 4: Optional services pending on CommonMembershipPlan
      await AuthService().updateStoredRegistrationStep('4');
      await storageService.saveString('user_role', 'merchandiser');
      await storageService.saveString('user_subscription_type', 'Paid');
      await storageService.remove(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );
      return const CommonMembershipPlan(role: 'merchandiser');
    }

    // If local flag is complete, and API step is not in mid-registration (1, 2, 3, 4-paid, 5)
    if (isLocallyComplete == 'true' && effectiveStep == 0) {
      await storageService.saveString('user_role', 'merchandiser');
      return const OnboardingScreen();
    }

    // CASE 1: Step 1 (or 0) → RoleSelectionPage with merchandiser selected
    if (effectiveStep <= 1) {
      await AuthService().updateStoredRegistrationStep('1');
      await storageService.saveString('user_role', 'merchandiser');
      await storageService.saveString(
        RegistrationConstants.KEY_TEMP_ROLE,
        'merchandise',
      );
      await storageService.remove(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );
      return const RoleSelectionPage(initialRole: 'merchandise');
    }

    // CASE 2: Step 2 → MerchandiserBranchRegistrationPage (with recovery)
    if (effectiveStep == 2) {
      // Check if branches were already submitted (flag or server check)
      final hasBranchesFlag = branchSubmitted == 'true';
      bool hasBranchesOnServer = hasBranchesFlag;
      if (!hasBranchesOnServer) {
        try {
          final payload = await AuthService().getProfileBranches();
          final rawBranches = payload['branches'];
          final noOfBranches = payload['no_of_branches'];
          if ((rawBranches is List && rawBranches.isNotEmpty) ||
              (noOfBranches is num && noOfBranches > 0)) {
            hasBranchesOnServer = true;
          }
        } catch (_) {}
      }

      if (hasBranchesOnServer) {
        await AuthService().updateStoredRegistrationStep('3');
        await storageService.saveString('merchandiser_branch_details_submitted', 'true');
        await storageService.saveString('user_role', 'merchandiser');
        await storageService.remove(
          RegistrationConstants.KEY_REGISTRATION_COMPLETE,
        );
        return const CommonMembershipPlan(role: 'merchandiser');
      }

      final merchandizerId = await storageService.getInt('merchandizer_id') ?? 0;
      final noOfBranchesStr = await storageService.getString('merchandiser_no_of_branches');
      final noOfBranches = int.tryParse(noOfBranchesStr ?? '') ?? 1;

      await AuthService().updateStoredRegistrationStep('2');
      await storageService.saveString('user_role', 'merchandiser');
      await storageService.remove(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );

      return MerchandiserBranchRegistrationPage(
        merchandizerId: merchandizerId,
        noOfBranches: noOfBranches,
      );
    }

    // CASE 3: Step 3 → CommonMembershipPlan
    if (effectiveStep == 3) {
      await AuthService().updateStoredRegistrationStep('3');
      await storageService.saveString('merchandiser_branch_details_submitted', 'true');
      await storageService.saveString('user_role', 'merchandiser');
      await storageService.remove(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );
      return const CommonMembershipPlan(role: 'merchandiser');
    }

    return const RoleSelectionPage(initialRole: 'merchandise');
  }
}
