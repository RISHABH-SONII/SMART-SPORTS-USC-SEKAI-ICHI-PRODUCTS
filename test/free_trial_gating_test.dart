import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/auth/models/sign_in_response.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/bookings/widgets/membership_plan_details_widget.dart';

void main() {
  SignInUser createDummyUser({
    required String createdAt,
    String role = 'member',
  }) {
    return SignInUser(
      id: 1,
      firstname: 'Jane',
      lastname: 'Doe',
      email: 'jane@example.com',
      userRole: role,
      isActive: 1,
      isDeleted: 0,
      createdAt: createdAt,
      updatedAt: createdAt,
    );
  }

  group('SignInResponse Free Trial & Gating Tests', () {
    test(
      'isFreeTrialActive returns true when freeTrial.isActive is true and remainingDays > 0',
      () {
        final response = SignInResponse(
          accessToken: 'token',
          tokenType: 'Bearer',
          user: createDummyUser(
            createdAt: DateTime.now()
                .subtract(const Duration(days: 40))
                .toIso8601String(),
          ),
          freeTrial: FreeTrial(
            isActive: true,
            remainingDays: 5,
            endDate: '2026-08-01',
            hasUsedTrial: false,
          ),
        );

        expect(response.isFreeTrialActive, isTrue);
      },
    );

    test(
      'isFreeTrialActive returns false when freeTrial.isActive is false',
      () {
        final response = SignInResponse(
          accessToken: 'token',
          tokenType: 'Bearer',
          user: createDummyUser(createdAt: DateTime.now().toIso8601String()),
          freeTrial: FreeTrial(
            isActive: false,
            remainingDays: 0,
            endDate: null,
            hasUsedTrial: true,
          ),
        );

        expect(response.isFreeTrialActive, isFalse);
      },
    );

    test(
      'isFreeTrialActive falls back to user.createdAt date + 30 days when freeTrial is null',
      () {
        // 1. Created 15 days ago (should be active)
        final activeResponse = SignInResponse(
          accessToken: 'token',
          tokenType: 'Bearer',
          user: createDummyUser(
            createdAt: DateTime.now()
                .subtract(const Duration(days: 15))
                .toIso8601String(),
          ),
          freeTrial: null,
        );
        expect(activeResponse.isFreeTrialActive, isTrue);

        // 2. Created 45 days ago (should be expired)
        final expiredResponse = SignInResponse(
          accessToken: 'token',
          tokenType: 'Bearer',
          user: createDummyUser(
            createdAt: DateTime.now()
                .subtract(const Duration(days: 45))
                .toIso8601String(),
          ),
          freeTrial: null,
        );
        expect(expiredResponse.isFreeTrialActive, isFalse);
      },
    );

    test(
      'isServiceAccessible uses correct gating logic based on role + active/inactive status',
      () {
        // User with active trial should access 'priority_booking' (a trial service)
        final activeTrialUser = SignInResponse(
          accessToken: 'token',
          tokenType: 'Bearer',
          user: createDummyUser(
            role: 'member',
            createdAt: DateTime.now()
                .subtract(const Duration(days: 1))
                .toIso8601String(),
          ),
          freeTrial: FreeTrial(
            isActive: true,
            remainingDays: 29,
            endDate: null,
            hasUsedTrial: false,
          ),
        );
        expect(activeTrialUser.isServiceAccessible('priority_booking'), isTrue);

        // User with expired trial and no subscription should not access 'priority_booking'
        final expiredTrialUser = SignInResponse(
          accessToken: 'token',
          tokenType: 'Bearer',
          user: createDummyUser(
            role: 'member',
            createdAt: DateTime.now()
                .subtract(const Duration(days: 45))
                .toIso8601String(),
          ),
          freeTrial: null,
        );
        expect(
          expiredTrialUser.isServiceAccessible('priority_booking'),
          isFalse,
        );
      },
    );

    test(
      'getDisplayPlans categorizes plans correctly for active and expired Free Trial status',
      () {
        final expiredTrialUser = SignInResponse(
          accessToken: 'token',
          tokenType: 'Bearer',
          user: createDummyUser(
            role: 'member',
            createdAt: DateTime.now()
                .subtract(const Duration(days: 45))
                .toIso8601String(),
          ),
          freeTrial: null, // Trial expired
          membershipPlanDetailsAsPerUserRole: [
            MembershipPlanDetails(
              id: 1,
              name: 'Priority Booking Slot For Designated Clubs',
              nameSlug: 'member_priority_booking',
              amount: 'Free',
              serviceType: 'Free',
              description1: 'Priority booking description',
            ),
            MembershipPlanDetails(
              id: 2,
              name: 'Unlock Coach Rating',
              nameSlug: 'member_unlock_coach_rating',
              amount: '15.00',
              serviceType: 'Paid',
            ),
          ],
        );

        final displayPlans = getDisplayPlans(expiredTrialUser);

        // We expect the Free/trial-eligible plan to be marked as isTrial: true
        final priorityBookingPlan = displayPlans.firstWhere(
          (p) => p.slug == 'member_priority_booking',
        );
        expect(priorityBookingPlan.isTrial, isTrue);
        expect(priorityBookingPlan.status, 'expired');

        // The paid plan should be marked as isTrial: false and status: unapproved
        final paidPlan = displayPlans.firstWhere(
          (p) => p.slug == 'member_unlock_coach_rating',
        );
        expect(paidPlan.isTrial, isFalse);
        expect(paidPlan.status, 'unapproved');
      },
    );
  });
}
