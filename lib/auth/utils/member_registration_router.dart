import 'package:flutter/material.dart';
import '../../common/models/api_models.dart';
import '../../core/constants/registration_constants.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/storage_service.dart';
import '../../onboarding/screens/onboarding_screen.dart';
import '../screens/membership_plans/common_membership_plan.dart';
import '../screens/payment/payment_method_page.dart';
import '../screens/registration/family_details_page.dart';
import '../screens/registration/role_selection_page.dart';

class MemberRegistrationRouter {
  /// Resolves the next widget for a member user or mid-registration user.
  /// Returns null if the user has a specific non-member role (club, coach, etc.),
  /// allowing existing non-member flows to execute uninterrupted.
  ///
  /// Flow for Member:
  /// - Step 1 & (role == null || role.isEmpty): RoleSelectionPage
  /// - Step 1 & role == 'member': RoleSelectionPage
  /// - Step 2 & role == 'member': FamilyDetailsPage
  /// - Step 3 & role == 'member': CommonMembershipPlan(role: 'member') (Privilege tab default)
  /// - Step 4 & subscription == 'Free': OnboardingScreen (Dashboard - Free flow complete)
  /// - Step 4 & subscription == 'Paid': CommonMembershipPlan(role: 'member') (Paid chosen, optional services pending)
  /// - Step 5 & subscription == 'Paid': PaymentMethodPage (Services saved, payment pending)
  /// - Step 'End' (999) / completion flag: OnboardingScreen (Dashboard - Paid flow complete)
  static Future<Widget?> resolveMemberRoute({
    required UserProfile user,
  }) async {
    final storageService = StorageService();

    // 1. Determine user role
    final storedRole = await storageService.getString('user_role');
    final tempRole =
        await storageService.getString(RegistrationConstants.KEY_TEMP_ROLE);
    final rawRole = user.role ?? storedRole ?? tempRole;
    final role = rawRole?.trim().toLowerCase();

    final isRoleEmpty = role == null || role.isEmpty;
    final isMember = role == 'member';

    // Rule: "make sure this flow we need to make only for the member user role"
    // If user has a known non-member role (e.g. 'club', 'corporate', 'coach', 'freelancer', 'merchandiser'),
    // return null so existing non-member flow handles it.
    if (!isMember && !isRoleEmpty) {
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
    // API currentStep and local storage progress are compared taking the highest forward progress
    final storedStepStr = await storageService.getString(
      RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
    );

    int? localStep;
    if (storedStepStr != null && storedStepStr.trim().toLowerCase() == 'end') {
      localStep = 999;
    } else {
      localStep = int.tryParse(storedStepStr ?? '');
    }

    final familySubmitted = await storageService.getString('family_details_submitted');
    if (familySubmitted == 'true' && (localStep == null || localStep < 3)) {
      localStep = 3;
    }

    final candidateSteps = [
      user.currentStep,
      localStep,
    ].whereType<int>().toList();

    int? effectiveStep = candidateSteps.isNotEmpty
        ? candidateSteps.reduce((a, b) => a > b ? a : b)
        : null;

    // If role is null/empty and step is null or 0, default to step 1
    if (isRoleEmpty && (effectiveStep == null || effectiveStep == 0)) {
      effectiveStep = 1;
    }

    debugPrint(
      '[MemberRegistrationRouter] role=$role, effectiveStep=$effectiveStep, '
      'subType=$subType, isLocallyComplete=$isLocallyComplete, user.currentStep=${user.currentStep}',
    );

    // CASE: Step 'End' (mapped to 999) → Registration completely finished
    if (effectiveStep != null && effectiveStep >= 999) {
      await storageService.saveString('user_role', 'member');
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
      await storageService.saveString('user_role', 'member');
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
        await storageService.saveString('user_role', 'member');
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
      await storageService.saveString('user_role', 'member');
      await storageService.saveString('user_subscription_type', 'Paid');
      await storageService.remove(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );
      return const CommonMembershipPlan(role: 'member');
    }

    // If local flag is complete, and API step is not in mid-registration (1, 2, 3, 4-paid, 5)
    if (isLocallyComplete == 'true' &&
        (effectiveStep == null || effectiveStep == 0)) {
      await storageService.saveString('user_role', 'member');
      return const OnboardingScreen();
    }

    // CASE 1: Step 1 (or role is null/empty) → RoleSelectionPage
    if (effectiveStep == 1 || isRoleEmpty) {
      await AuthService().updateStoredRegistrationStep('1');
      if (isMember) {
        await storageService.saveString('user_role', 'member');
      }
      await storageService.remove(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );
      return const RoleSelectionPage();
    }

    // CASE 2: Step 2 & role is member → FamilyDetailsPage (with server check recovery)
    if (effectiveStep == 2 && isMember) {
      // Check if family members were already submitted (flag or server check)
      final familySubmitted = await storageService.getString('family_details_submitted');
      bool hasFamilyOnServer = familySubmitted == 'true';
      if (!hasFamilyOnServer) {
        try {
          final membersData = await AuthService().getProfileMembers();
          final membersList = membersData['members'];
          final noOfMembers = membersData['no_of_members'];
          if ((membersList is List && membersList.isNotEmpty) ||
              (noOfMembers is num && noOfMembers > 0)) {
            hasFamilyOnServer = true;
          }
        } catch (_) {}
      }

      if (hasFamilyOnServer) {
        await AuthService().updateStoredRegistrationStep('3');
        await storageService.saveString('family_details_submitted', 'true');
        await storageService.saveString('user_role', 'member');
        await storageService.remove(
          RegistrationConstants.KEY_REGISTRATION_COMPLETE,
        );
        return const CommonMembershipPlan(role: 'member');
      }

      await AuthService().updateStoredRegistrationStep('2');
      await storageService.saveString('user_role', 'member');
      await storageService.remove(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );
      return const FamilyDetailsPage();
    }

    // CASE 3: Step 3 & role is member → CommonMembershipPlan
    if (effectiveStep == 3 && isMember) {
      await AuthService().updateStoredRegistrationStep('3');
      await storageService.saveString('family_details_submitted', 'true');
      await storageService.saveString('user_role', 'member');
      await storageService.remove(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );
      return const CommonMembershipPlan(role: 'member');
    }

    // Fallback if step is unknown and role is member
    if (isMember) {
      return const OnboardingScreen();
    }

    return const RoleSelectionPage();
  }
}
