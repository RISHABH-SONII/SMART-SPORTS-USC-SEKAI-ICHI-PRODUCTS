import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/bookings/models/schedule_response_model.dart';
import 'package:smart_sports/bookings/widgets/priviledge_slots_section.dart';

void main() {
  testWidgets(
    'PrivilegeSlotsSection invokes onUpgradeTap when Upgrade button is tapped',
    (WidgetTester tester) async {
      // Provide a large enough viewport to prevent vertical/horizontal overflow warnings/failures in the test environment
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      bool onUpgradeTapCalled = false;

      // Create a court with some privilege slots so BaseSlotGridSection doesn't return SizedBox()
      final dummyCourt = CourtModel(
        id: 1,
        courtNo: '1',
        courtName: 'Court 1',
        privilegeSlots: [
          BookingSlotModel(
            slot: '09:00:00-09:30:00',
            status: 0,
            price: 50,
            discount: 0,
            discountedPrice: 50,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: ScreenUtilInit(
                designSize: const Size(360, 690),
                minTextAdapt: true,
                splitScreenMode: true,
                builder: (context, child) {
                  return SingleChildScrollView(
                    child: PrivilegeSlotsSection(
                      courts: [dummyCourt],
                      selectedPrivilegeSlots: const {},
                      selectedPrivilegeBundles: const {},
                      selectedSlot: null,
                      onPrivilegeSlotSelected:
                          ({
                            required court,
                            required time,
                            required slotKey,
                            required isSelected,
                          }) {},
                      onPrivilegeBundleSelected: (court, bundle) {},
                      showUpgradeButton: true,
                      onUpgradeTap: () {
                        onUpgradeTapCalled = true;
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find the Upgrade button text/InkWell
      final upgradeButtonFinder = find.text('Upgrade');
      expect(upgradeButtonFinder, findsOneWidget);

      // Tap the Upgrade button
      await tester.tap(upgradeButtonFinder);
      await tester.pump();

      // Verify callback was invoked
      expect(onUpgradeTapCalled, isTrue);
    },
  );
}
