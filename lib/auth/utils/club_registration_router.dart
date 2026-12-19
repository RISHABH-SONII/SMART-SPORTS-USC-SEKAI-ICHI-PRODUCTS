import 'dart:convert';
import 'package:flutter/material.dart';
import '../../common/models/api_models.dart';
import '../../core/constants/registration_constants.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/storage_service.dart';
import '../../onboarding/screens/onboarding_screen.dart';
import '../screens/membership_plans/common_membership_plan.dart';
import '../screens/payment/payment_method_page.dart';
import '../screens/registration/forms/club/club_branch_registration_page.dart';
import '../screens/registration/role_selection_page.dart';

class ClubRegistrationRouter {
  /// Resolves the next widget for a club user or mid-registration club user.
  /// Returns null if the user has a specific non-club role (member, coach, etc.),
  /// allowing other role flows to execute uninterrupted.
  ///
  /// Flow for Club:
  /// - Step 1 & (role == null || role.isEmpty): RoleSelectionPage
  /// - Step 1 & role == 'club': RoleSelectionPage
  /// - Step 2 & role == 'club': ClubBranchRegistrationPage
  /// - Step 3 & role == 'club': CommonMembershipPlan(role: 'club') (Privilege tab default)
  /// - Step 4 & subscription == 'Free': OnboardingScreen (Dashboard - Free flow complete)
  /// - Step 4 & subscription == 'Paid': CommonMembershipPlan(role: 'club') (Paid chosen, optional services pending)
  /// - Step 5 & subscription == 'Paid': PaymentMethodPage (Services saved, payment pending)
  /// - Step 'End' (999) / completion flag: OnboardingScreen (Dashboard - Paid flow complete)
  static Future<Widget?> resolveClubRoute({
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
    final isClub = role == 'club';

    // If user has a known non-club role (e.g. 'member', 'corporate', 'coach', 'freelancer', 'merchandiser'),
    // return null so existing other flows handle it.
    if (!isClub && !isRoleEmpty) {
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

    final branchSubmitted = await storageService.getString('club_branch_details_submitted');
    if (branchSubmitted == 'true' && (localStep == null || localStep < 3)) {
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
      '[ClubRegistrationRouter] role=$role, effectiveStep=$effectiveStep, '
      'subType=$subType, isLocallyComplete=$isLocallyComplete, user.currentStep=${user.currentStep}',
    );

    // CASE: Step 'End' (mapped to 999) → Registration completely finished
    if (effectiveStep != null && effectiveStep >= 999) {
      await storageService.saveString('user_role', 'club');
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
      await storageService.saveString('user_role', 'club');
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
        await storageService.saveString('user_role', 'club');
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
      await storageService.saveString('user_role', 'club');
      await storageService.saveString('user_subscription_type', 'Paid');
      await storageService.remove(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );
      return const CommonMembershipPlan(role: 'club');
    }

    // If local flag is complete, and API step is not in mid-registration (1, 2, 3, 4-paid, 5)
    if (isLocallyComplete == 'true' &&
        (effectiveStep == null || effectiveStep == 0)) {
      await storageService.saveString('user_role', 'club');
      return const OnboardingScreen();
    }

    // CASE 1: Step 1 (or role is null/empty) → RoleSelectionPage
    if (effectiveStep == 1 || isRoleEmpty) {
      await AuthService().updateStoredRegistrationStep('1');
      if (isClub) {
        await storageService.saveString('user_role', 'club');
      }
      await storageService.remove(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );
      return const RoleSelectionPage();
    }

    // CASE 2: Step 2 & role is club → ClubBranchRegistrationPage (with server check recovery)
    if (effectiveStep == 2 && isClub) {
      // Check if branches were already submitted (flag or server check)
      final branchSubmitted = await storageService.getString('club_branch_details_submitted');
      bool hasBranchesOnServer = branchSubmitted == 'true';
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
        await storageService.saveString('club_branch_details_submitted', 'true');
        await storageService.saveString('user_role', 'club');
        await storageService.remove(
          RegistrationConstants.KEY_REGISTRATION_COMPLETE,
        );
        return const CommonMembershipPlan(role: 'club');
      }

      // Restore saved club registration fields for branch registration
      final clubIdStr = await storageService.getString('club_registration_club_id');
      final userIdStr = await storageService.getString('club_registration_user_id');
      final noBranchesStr = await storageService.getString('club_registration_no_of_branches');
      final allSportsSameStr = await storageService.getString('club_registration_all_sports_same');
      final branch1SportsStr = await storageService.getString('club_registration_branch1_sports');

      int clubId = int.tryParse(clubIdStr ?? '') ?? 0;
      int userId = int.tryParse(userIdStr ?? '') ?? user.id;
      int noOfBranches = int.tryParse(noBranchesStr ?? '') ?? 1;
      bool allSportsSame = allSportsSameStr == 'true';
      List<String> branch1Sports = [];
      if (branch1SportsStr != null && branch1SportsStr.isNotEmpty) {
        try {
          final decoded = jsonDecode(branch1SportsStr);
          if (decoded is List) {
            branch1Sports = decoded.map((e) => e.toString()).toList();
          }
        } catch (_) {}
      }
      if (branch1Sports.isEmpty && user.sportsNames != null) {
        branch1Sports = List<String>.from(user.sportsNames!);
      }

      await AuthService().updateStoredRegistrationStep('2');
      await storageService.saveString('user_role', 'club');
      await storageService.remove(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );

      return ClubBranchRegistrationPage(
        clubId: clubId,
        userId: userId,
        noOfBranches: noOfBranches,
        allSportsSame: allSportsSame,
        branch1Sports: branch1Sports,
      );
    }

    // CASE 3: Step 3 & role is club → CommonMembershipPlan
    if (effectiveStep == 3 && isClub) {
      await AuthService().updateStoredRegistrationStep('3');
      await storageService.saveString('club_branch_details_submitted', 'true');
      await storageService.saveString('user_role', 'club');
      await storageService.remove(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );
      return const CommonMembershipPlan(role: 'club');
    }

    // Fallback if step is unknown and role is club
    if (isClub) {
      return const OnboardingScreen();
    }

    return const RoleSelectionPage();
  }
}
