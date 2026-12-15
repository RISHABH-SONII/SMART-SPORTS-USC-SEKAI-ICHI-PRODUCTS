import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_sports/auth/screens/membership_plans/common_membership_plan.dart';
import 'package:smart_sports/auth/screens/payment/payment_method_page.dart';
import 'package:smart_sports/auth/screens/registration/forms/club/club_branch_registration_page.dart';
import 'package:smart_sports/auth/screens/registration/role_selection_page.dart';
import 'package:smart_sports/auth/utils/club_registration_router.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/constants/registration_constants.dart';
import 'package:smart_sports/core/services/storage_service.dart';
import 'package:smart_sports/onboarding/screens/onboarding_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService().clearAll();
  });

  group('ClubRegistrationRouter Tests', () {
    test('Non-club role returns null', () async {
      final user = UserProfile(
        id: 1,
        name: 'Coach User',
        email: 'coach@test.com',
        role: 'coach',
        currentStep: 2,
      );

      final route = await ClubRegistrationRouter.resolveClubRoute(user: user);
      expect(route, isNull);
    });

    test('Step 1 with empty role routes to RoleSelectionPage', () async {
      final user = UserProfile(
        id: 1,
        name: 'New User',
        email: 'new@test.com',
        role: null,
        currentStep: 1,
      );

      final route = await ClubRegistrationRouter.resolveClubRoute(user: user);
      expect(route, isA<RoleSelectionPage>());
    });

    test('Step 1 with club role routes to RoleSelectionPage', () async {
      final user = UserProfile(
        id: 1,
        name: 'Club User',
        email: 'club@test.com',
        role: 'club',
        currentStep: 1,
      );

      final route = await ClubRegistrationRouter.resolveClubRoute(user: user);
      expect(route, isA<RoleSelectionPage>());
    });

    test('Step 2 with club role routes to ClubBranchRegistrationPage', () async {
      final storage = StorageService();
      await storage.saveString('club_registration_club_id', '10');
      await storage.saveString('club_registration_user_id', '5');
      await storage.saveString('club_registration_no_of_branches', '2');
      await storage.saveString('club_registration_all_sports_same', 'true');
      await storage.saveString('club_registration_branch1_sports', '["Tennis", "Squash"]');

      final user = UserProfile(
        id: 5,
        name: 'Club User',
        email: 'club@test.com',
        role: 'club',
        currentStep: 2,
      );

      final route = await ClubRegistrationRouter.resolveClubRoute(user: user);
      expect(route, isA<ClubBranchRegistrationPage>());

      final branchPage = route as ClubBranchRegistrationPage;
      expect(branchPage.clubId, 10);
      expect(branchPage.userId, 5);
      expect(branchPage.noOfBranches, 2);
      expect(branchPage.allSportsSame, true);
      expect(branchPage.branch1Sports, ['Tennis', 'Squash']);
    });

    test('Step 2 with branches already submitted routes to CommonMembershipPlan', () async {
      await StorageService().saveString('club_branch_details_submitted', 'true');

      final user = UserProfile(
        id: 5,
        name: 'Club User',
        email: 'club@test.com',
        role: 'club',
        currentStep: 2,
      );

      final route = await ClubRegistrationRouter.resolveClubRoute(user: user);
      expect(route, isA<CommonMembershipPlan>());
      final planPage = route as CommonMembershipPlan;
      expect(planPage.role, 'club');
    });

    test('Step 3 with club role routes to CommonMembershipPlan', () async {
      final user = UserProfile(
        id: 5,
        name: 'Club User',
        email: 'club@test.com',
        role: 'club',
        currentStep: 3,
      );

      final route = await ClubRegistrationRouter.resolveClubRoute(user: user);
      expect(route, isA<CommonMembershipPlan>());
      final planPage = route as CommonMembershipPlan;
      expect(planPage.role, 'club');
    });

    test('Step 4 with club role and Free subscription routes to OnboardingScreen (Dashboard)', () async {
      final user = UserProfile(
        id: 5,
        name: 'Club User',
        email: 'club@test.com',
        role: 'club',
        subscriptionType: 'Free',
        currentStep: 4,
      );

      final route = await ClubRegistrationRouter.resolveClubRoute(user: user);
      expect(route, isA<OnboardingScreen>());
    });

    test('Step 4 with club role and Paid subscription routes to CommonMembershipPlan', () async {
      final user = UserProfile(
        id: 5,
        name: 'Club User',
        email: 'club@test.com',
        role: 'club',
        subscriptionType: 'Paid',
        currentStep: 4,
      );

      final route = await ClubRegistrationRouter.resolveClubRoute(user: user);
      expect(route, isA<CommonMembershipPlan>());
      final planPage = route as CommonMembershipPlan;
      expect(planPage.role, 'club');
    });

    test('Step 5 with club role routes to PaymentMethodPage', () async {
      final storage = StorageService();
      await storage.saveString('pending_payment_amount', '99.0');
      await storage.saveString('pending_subscription_id', 'sub_12345');

      final user = UserProfile(
        id: 5,
        name: 'Club User',
        email: 'club@test.com',
        role: 'club',
        subscriptionType: 'Paid',
        currentStep: 5,
      );

      final route = await ClubRegistrationRouter.resolveClubRoute(user: user);
      expect(route, isA<PaymentMethodPage>());
      final paymentPage = route as PaymentMethodPage;
      expect(paymentPage.amount, 99.0);
      expect(paymentPage.subscriptionId, 'sub_12345');
    });

    test('Step End with club role routes to OnboardingScreen (Dashboard)', () async {
      await StorageService().saveString(
        RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
        'End',
      );

      final user = UserProfile(
        id: 5,
        name: 'Club User',
        email: 'club@test.com',
        role: 'club',
      );

      final route = await ClubRegistrationRouter.resolveClubRoute(user: user);
      expect(route, isA<OnboardingScreen>());
    });
  });
}
