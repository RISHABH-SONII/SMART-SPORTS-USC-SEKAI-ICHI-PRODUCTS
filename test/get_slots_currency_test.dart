import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/bookings/models/schedule_response_model.dart';
import 'package:smart_sports/bookings/providers/booking_provider.dart';
import 'package:smart_sports/bookings/widgets/common_slot_widgets.dart';

void main() {
  group('Get Slots Branch Currency Model Tests', () {
    test('ScheduleResponseModel deserializes branch currency and details correctly', () {
      const jsonString = '''
      {
        "success": true,
        "date": "2026-10-24",
        "schedules": [
          {
            "id": 313,
            "user_id": 1015,
            "role": "club",
            "branch_id": 599,
            "sport_id": 31,
            "guest_seating": "1",
            "capacity": "5",
            "is_activated": 1,
            "is_deleted": 0,
            "created_at": "2026-09-24 12:03:50",
            "updated_at": "2026-10-23 09:59:07",
            "branch": {
              "id": 599,
              "club_name": "montreal club branch",
              "currency": "CAD"
            },
            "courts": [
              {
                "id": 1051,
                "court_no": "1",
                "court_name": "Court 1",
                "general_slots": [
                  {
                    "slot": "06:00 - 06:30",
                    "price": 100,
                    "discounted_price": 80,
                    "discount": 20,
                    "status": 0,
                    "status_text": "available"
                  }
                ],
                "privilege_slots": [
                  {
                    "slot": "06:30 - 07:00",
                    "price": 120,
                    "discounted_price": 100,
                    "discount": 20,
                    "status": 0,
                    "status_text": "available"
                  }
                ]
              }
            ]
          }
        ]
      }
      ''';

      final Map<String, dynamic> jsonMap = jsonDecode(jsonString);
      final model = ScheduleResponseModel.fromJson(jsonMap);

      expect(model.success, isTrue);
      expect(model.date, equals('2026-10-24'));
      expect(model.schedules, isNotNull);
      expect(model.schedules!.length, equals(1));

      final schedule = model.schedules!.first;
      expect(schedule.branch, isNotNull);
      expect(schedule.branch!.id, equals(599));
      expect(schedule.branch!.clubName, equals('montreal club branch'));
      expect(schedule.branch!.currency, equals('CAD'));

      // Test serialization round-trip
      final serialized = model.toJson();
      final roundTrip = ScheduleResponseModel.fromJson(serialized);
      expect(roundTrip.schedules!.first.branch?.currency, equals('CAD'));
      expect(roundTrip.schedules!.first.branch?.clubName, equals('montreal club branch'));
    });

    test('_stripDiscountsFromResponse preserves branch information', () {
      final initialModel = ScheduleResponseModel(
        success: true,
        date: '2026-10-24',
        schedules: [
          ScheduleModel(
            id: 313,
            branchId: 599,
            sportId: 31,
            branch: ScheduleBranchModel(
              id: 599,
              clubName: 'montreal club branch',
              currency: 'CAD',
            ),
            courts: [
              CourtModel(
                id: 1051,
                courtNo: '1',
                generalSlots: [
                  BookingSlotModel(
                    slot: '06:00 - 06:30',
                    price: 100,
                    discount: 20,
                    discountedPrice: 80,
                    status: 0,
                    statusText: 'available',
                  ),
                ],
              ),
            ],
          ),
        ],
      );

      final stripped = stripDiscountsFromScheduleForTesting(initialModel);
      expect(stripped.schedules, isNotNull);
      expect(stripped.schedules!.first.branch, isNotNull);
      expect(stripped.schedules!.first.branch!.currency, equals('CAD'));
      expect(stripped.schedules!.first.branch!.clubName, equals('montreal club branch'));
      // Discount stripped to 0 and discountedPrice matches price
      expect(stripped.schedules!.first.courts!.first.generalSlots!.first.discount, equals(0));
      expect(stripped.schedules!.first.courts!.first.generalSlots!.first.discountedPrice, equals(100));
    });

    testWidgets('BaseSlotCard renders custom currency (CAD)', (tester) async {
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (context, child) => const MaterialApp(
            home: Scaffold(
              body: ProviderScope(
                child: BaseSlotCard(
                  status: 0,
                  statusText: 'Available',
                  price: 100,
                  discountedPrice: 100,
                  discount: 0,
                  isSelected: false,
                  currency: 'CAD',
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('CAD'), findsOneWidget);
      expect(find.text('100.0'), findsOneWidget);
    });

    testWidgets('BaseSlotCard falls back to USD when currency is null', (tester) async {
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (context, child) => const MaterialApp(
            home: Scaffold(
              body: ProviderScope(
                child: BaseSlotCard(
                  status: 0,
                  statusText: 'Available',
                  price: 100,
                  discountedPrice: 100,
                  discount: 0,
                  isSelected: false,
                  currency: null,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('USD'), findsOneWidget);
      expect(find.text('100.0'), findsOneWidget);
    });
  });
}

