import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/auth/screens/membership_plans/common_membership_plan.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/services/payment_settings_service.dart';

void main() {
  testWidgets('Free membership benefits displays dynamic trial duration from site settings',
      (WidgetTester tester) async {
    final mockSettings = SiteSettingData(
      id: 1,
      freeTrialForPaidServices: '35 Days',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          siteSettingsProvider.overrideWith(
            () => _MockPaymentSettingsService(mockSettings),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  ClubFreeMembershipBenefits(),
                  CoachFreeMembershipBenefits(),
                  CorporateFreeMembershipBenefits(),
                  FreelancerFreeMembershipBenefits(),
                  MerchandiserFreeMembershipBenefits(),
                  MemberFreeMembershipBenefits(),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(
      find.text(
        'With Free Membership, You Will Be Missing Our Following Services, However You Will Avail First 35 Days Of Free Trial For All * Indicated Services.',
      ),
      findsNWidgets(4), // Club, Coach, Freelancer, Member
    );

    expect(
      find.text(
        'With Free Corporate Membership, You Will Be Missing Our Following Services, However You Will Avail First 35 Days Of Free Trial For All * Indicated Services.',
      ),
      findsOneWidget, // Corporate
    );

    expect(
      find.text(
        'With Free Merchandiser Membership, You Will Be Missing Our Following Services, However You Will Avail First 35 Days Of Free Trial For All * Indicated Services.',
      ),
      findsOneWidget, // Merchandiser
    );

    // Verify "XX Days" is NOT present
    expect(find.textContaining('XX Days'), findsNothing);
  });
}

class _MockPaymentSettingsService extends PaymentSettingsService {
  final SiteSettingData _mockData;

  _MockPaymentSettingsService(this._mockData);

  @override
  Future<SiteSettingData?> build() async {
    return _mockData;
  }
}
