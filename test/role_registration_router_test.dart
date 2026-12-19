import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_sports/auth/screens/membership_plans/common_membership_plan.dart';
import 'package:smart_sports/auth/screens/payment/payment_method_page.dart';
import 'package:smart_sports/auth/screens/registration/family_details_page.dart';
import 'package:smart_sports/auth/screens/registration/forms/club/club_branch_registration_page.dart';
import 'package:smart_sports/auth/screens/registration/forms/corporate_registration_page.dart';
import 'package:smart_sports/auth/screens/registration/forms/merchandiser/merchandise_registration_page.dart';

import 'package:smart_sports/auth/screens/registration/forms/merchandiser/merchandiser_branch_registration_page.dart';
import 'package:smart_sports/auth/utils/merchandiser_registration_router.dart';
import 'package:smart_sports/auth/utils/role_registration_router.dart';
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

  group('RoleRegistrationRouter - 3-step roles (corporate, coach, freelancer)', () {
    test('Corporate with step 2 and default Free subscription routes to CommonMembershipPlan, NOT Dashboard', () async {
      // Simulate stale completion flag from previous session
      await StorageService().saveString(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
        'true',
      );

      final user = UserProfile(
        id: 1126,
        name: 'Test Test',
        email: 'mohangarase1234@mailinator.com',
        role: 'corporate',
        currentStep: 2,
        subscriptionType: 'Free',
      );

      final route = await RoleRegistrationRouter.resolveRoute(user: user);

      expect(route, isA<CommonMembershipPlan>());
      final planPage = route as CommonMembershipPlan;
      expect(planPage.role, equals('corporate'));

      // Verify stale completion flag was removed
      final isComplete = await StorageService().getString(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );
      expect(isComplete, isNull);
    });

    test('Corporate at step 1 routes to CorporateRegistrationPage', () async {
      final user = UserProfile(
        id: 1126,
        name: 'Test Test',
        email: 'test@corp.com',
        role: 'corporate',
        currentStep: 1,
        subscriptionType: 'Free',
      );

      final route = await RoleRegistrationRouter.resolveRoute(user: user);
      expect(route, isA<CorporateRegistrationPage>());
    });

    test('Corporate at step 3 Free routes to OnboardingScreen (Dashboard)', () async {
      final user = UserProfile(
        id: 1126,
        name: 'Test Test',
        email: 'test@corp.com',
        role: 'corporate',
        currentStep: 3,
        subscriptionType: 'Free',
      );

      final route = await RoleRegistrationRouter.resolveRoute(user: user);
      expect(route, isA<OnboardingScreen>());

      final isComplete = await StorageService().getString(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );
      expect(isComplete, equals('true'));
    });

    test('Corporate at step 3 Paid routes to CommonMembershipPlan for optional services', () async {
      final user = UserProfile(
        id: 1126,
        name: 'Test Test',
        email: 'test@corp.com',
        role: 'corporate',
        currentStep: 3,
        subscriptionType: 'Paid',
      );

      final route = await RoleRegistrationRouter.resolveRoute(user: user);
      expect(route, isA<CommonMembershipPlan>());
    });

    test('Corporate at step 4 Paid routes to PaymentMethodPage', () async {
      await StorageService().saveString('pending_payment_amount', '99.99');
      final user = UserProfile(
        id: 1126,
        name: 'Test Test',
        email: 'test@corp.com',
        role: 'corporate',
        currentStep: 4,
        subscriptionType: 'Paid',
      );

      final route = await RoleRegistrationRouter.resolveRoute(user: user);
      expect(route, isA<PaymentMethodPage>());
      expect((route as PaymentMethodPage).amount, equals(99.99));
    });

    test('Corporate at step End routes to OnboardingScreen', () async {
      final user = UserProfile(
        id: 1126,
        name: 'Test Test',
        email: 'test@corp.com',
        role: 'corporate',
        currentStep: 999,
        subscriptionType: 'Paid',
      );

      final route = await RoleRegistrationRouter.resolveRoute(user: user);
      expect(route, isA<OnboardingScreen>());
    });

    test('Coach at step 2 routes to CommonMembershipPlan, step 3 routes to OnboardingScreen', () async {
      final step2User = UserProfile(
        id: 200,
        name: 'Coach Test',
        email: 'coach@test.com',
        role: 'coach',
        currentStep: 2,
        subscriptionType: 'Free',
      );

      final route2 = await RoleRegistrationRouter.resolveRoute(user: step2User);
      expect(route2, isA<CommonMembershipPlan>());
      expect((route2 as CommonMembershipPlan).role, equals('coach'));

      final step3User = UserProfile(
        id: 200,
        name: 'Coach Test',
        email: 'coach@test.com',
        role: 'coach',
        currentStep: 3,
        subscriptionType: 'Free',
      );

      final route3 = await RoleRegistrationRouter.resolveRoute(user: step3User);
      expect(route3, isA<OnboardingScreen>());
    });

    test('Coach with stale step 1 in UserProfile but local step 3 and Free in storage routes to OnboardingScreen', () async {
      await StorageService().saveString('user_role', 'coach');
      await StorageService().saveString('user_subscription_type', 'Free');
      await StorageService().saveString(
        RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
        '3',
      );
      await StorageService().saveString(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
        'true',
      );

      final staleUser = UserProfile(
        id: 200,
        name: 'Coach Test',
        email: 'coach@test.com',
        role: null, // role is null from initial signup
        currentStep: 1, // step 1 from initial signup
        subscriptionType: null, // subscriptionType null in API profile
      );

      final route = await RoleRegistrationRouter.resolveRoute(user: staleUser);
      expect(route, isA<OnboardingScreen>());
    });

    test('Coach with null subscriptionType in UserProfile falls back to stored Free subscription', () async {
      await StorageService().saveString('user_subscription_type', 'Free');

      final user = UserProfile(
        id: 200,
        name: 'Coach Test',
        email: 'coach@test.com',
        role: 'coach',
        currentStep: 3,
        subscriptionType: null,
      );

      final route = await RoleRegistrationRouter.resolveRoute(user: user);
      expect(route, isA<OnboardingScreen>());
    });

    test('Freelancer at step 2 routes to CommonMembershipPlan, step 3 routes to OnboardingScreen', () async {
      final step2User = UserProfile(
        id: 300,
        name: 'Freelancer Test',
        email: 'free@test.com',
        role: 'freelancer',
        currentStep: 2,
        subscriptionType: 'Free',
      );

      final route2 = await RoleRegistrationRouter.resolveRoute(user: step2User);
      expect(route2, isA<CommonMembershipPlan>());
      expect((route2 as CommonMembershipPlan).role, equals('freelancer'));

      final step3User = UserProfile(
        id: 300,
        name: 'Freelancer Test',
        email: 'free@test.com',
        role: 'freelancer',
        currentStep: 3,
        subscriptionType: 'Free',
      );

      final route3 = await RoleRegistrationRouter.resolveRoute(user: step3User);
      expect(route3, isA<OnboardingScreen>());
    });
  });

  group('MerchandiserRegistrationRouter & 4-step roles', () {
    test('Non-merchandiser role returns null from MerchandiserRegistrationRouter', () async {
      final user = UserProfile(
        id: 1,
        name: 'Club User',
        email: 'club@test.com',
        role: 'club',
        currentStep: 2,
      );

      final route = await MerchandiserRegistrationRouter.resolveMerchandiserRoute(user: user);
      expect(route, isNull);
    });

    test('Merchandiser at step 1 routes to MerchandiseRegistrationPage', () async {
      final user = UserProfile(
        id: 400,
        name: 'Merch Test',
        email: 'merch@test.com',
        role: 'merchandiser',
        currentStep: 1,
      );

      final route = await MerchandiserRegistrationRouter.resolveMerchandiserRoute(user: user);
      expect(route, isA<MerchandiseRegistrationPage>());
    });

    test('Merchandiser at step 2 routes to MerchandiserBranchRegistrationPage', () async {
      final user = UserProfile(
        id: 400,
        name: 'Merch Test',
        email: 'merch@test.com',
        role: 'merchandizer',
        currentStep: 2,
      );

      final route = await MerchandiserRegistrationRouter.resolveMerchandiserRoute(user: user);
      expect(route, isA<MerchandiserBranchRegistrationPage>());
    });

    test('Merchandiser at step 2 with branches already submitted routes to CommonMembershipPlan', () async {
      await StorageService().saveString('merchandiser_branch_details_submitted', 'true');

      final user = UserProfile(
        id: 400,
        name: 'Merch Test',
        email: 'merch@test.com',
        role: 'merchandiser',
        currentStep: 2,
      );

      final route = await MerchandiserRegistrationRouter.resolveMerchandiserRoute(user: user);
      expect(route, isA<CommonMembershipPlan>());
    });

    test('Merchandiser at step 3 routes to CommonMembershipPlan, NOT Dashboard', () async {
      final user = UserProfile(
        id: 400,
        name: 'Merch Test',
        email: 'merch@test.com',
        role: 'merchandiser',
        currentStep: 3,
        subscriptionType: 'Free',
      );

      final route = await RoleRegistrationRouter.resolveRoute(user: user);
      expect(route, isA<CommonMembershipPlan>());
      expect((route as CommonMembershipPlan).role, equals('merchandiser'));
    });

    test('Merchandiser at step 4 Free routes to OnboardingScreen (Dashboard)', () async {
      final user = UserProfile(
        id: 400,
        name: 'Merch Test',
        email: 'merch@test.com',
        role: 'merchandiser',
        currentStep: 4,
        subscriptionType: 'Free',
      );

      final route = await RoleRegistrationRouter.resolveRoute(user: user);
      expect(route, isA<OnboardingScreen>());
    });

    test('Merchandiser at step 4 Paid routes to CommonMembershipPlan for optional services', () async {
      final user = UserProfile(
        id: 400,
        name: 'Merch Test',
        email: 'merch@test.com',
        role: 'merchandiser',
        currentStep: 4,
        subscriptionType: 'Paid',
      );

      final route = await RoleRegistrationRouter.resolveRoute(user: user);
      expect(route, isA<CommonMembershipPlan>());
    });

    test('Merchandiser at step 5 Paid routes to PaymentMethodPage', () async {
      await StorageService().saveString('pending_payment_amount', '150.00');
      final user = UserProfile(
        id: 400,
        name: 'Merch Test',
        email: 'merch@test.com',
        role: 'merchandiser',
        currentStep: 5,
        subscriptionType: 'Paid',
      );

      final route = await RoleRegistrationRouter.resolveRoute(user: user);
      expect(route, isA<PaymentMethodPage>());
      expect((route as PaymentMethodPage).amount, equals(150.00));
    });

    test('Merchandiser at step End routes to OnboardingScreen (Dashboard)', () async {
      final user = UserProfile(
        id: 400,
        name: 'Merch Test',
        email: 'merch@test.com',
        role: 'merchandiser',
        currentStep: 999,
        subscriptionType: 'Paid',
      );

      final route = await RoleRegistrationRouter.resolveRoute(user: user);
      expect(route, isA<OnboardingScreen>());
    });

    test('Member delegates to MemberRegistrationRouter', () async {
      final memberStep2 = UserProfile(
        id: 500,
        name: 'Member Test',
        email: 'member@test.com',
        role: 'member',
        currentStep: 2,
        subscriptionType: 'Free',
      );

      final route2 = await RoleRegistrationRouter.resolveRoute(user: memberStep2);
      expect(route2, isA<FamilyDetailsPage>());

      final memberStep3 = UserProfile(
        id: 500,
        name: 'Member Test',
        email: 'member@test.com',
        role: 'member',
        currentStep: 3,
        subscriptionType: 'Free',
      );

      final route3 = await RoleRegistrationRouter.resolveRoute(user: memberStep3);
      expect(route3, isA<CommonMembershipPlan>());

      final memberStep4 = UserProfile(
        id: 500,
        name: 'Member Test',
        email: 'member@test.com',
        role: 'member',
        currentStep: 4,
        subscriptionType: 'Free',
      );

      final route4 = await RoleRegistrationRouter.resolveRoute(user: memberStep4);
      expect(route4, isA<OnboardingScreen>());
    });

    test('Club delegates to ClubRegistrationRouter', () async {
      final clubStep2 = UserProfile(
        id: 600,
        name: 'Club Test',
        email: 'club@test.com',
        role: 'club',
        currentStep: 2,
        subscriptionType: 'Free',
      );

      final route2 = await RoleRegistrationRouter.resolveRoute(user: clubStep2);
      expect(route2, isA<ClubBranchRegistrationPage>());

      final clubStep3 = UserProfile(
        id: 600,
        name: 'Club Test',
        email: 'club@test.com',
        role: 'club',
        currentStep: 3,
        subscriptionType: 'Free',
      );

      final route3 = await RoleRegistrationRouter.resolveRoute(user: clubStep3);
      expect(route3, isA<CommonMembershipPlan>());

      final clubStep4 = UserProfile(
        id: 600,
        name: 'Club Test',
        email: 'club@test.com',
        role: 'club',
        currentStep: 4,
        subscriptionType: 'Free',
      );

      final route4 = await RoleRegistrationRouter.resolveRoute(user: clubStep4);
      expect(route4, isA<OnboardingScreen>());
    });
  });
}
