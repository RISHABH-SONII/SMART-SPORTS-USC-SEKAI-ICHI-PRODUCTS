import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/bookings/models/booking_model.dart';
import 'package:smart_sports/bookings/services/reservation_timer_manager.dart';
import 'package:smart_sports/core/constants/api_endpoints.dart';

import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // Ensure all timers are cleared before each test
    ReservationTimerManager().cancelAll();
  });

  tearDown(() {
    ReservationTimerManager().cancelAll();
  });

  test('ReservationTimerManager registers timers and tracks count', () {
    final manager = ReservationTimerManager();
    expect(manager.activeTimersCount, 0);

    final payload1 = {
      'user_id': 1,
      'branch_id': 2,
      'selected_slotes': [
        {
          'court_id': 101,
          'slot_date': '2026-06-18',
          'slot_time': ['12:00:00-12:30:00']
        }
      ]
    };
    final payload2 = {
      'user_id': 1,
      'branch_id': 2,
      'selected_slotes': [
        {
          'court_id': 102,
          'slot_date': '2026-06-18',
          'slot_time': ['13:00:00-13:30:00']
        }
      ]
    };

    manager.registerReservation(payload1);
    expect(manager.activeTimersCount, 1);

    manager.registerReservation(payload2);
    expect(manager.activeTimersCount, 2);

    manager.cancelAll();
    expect(manager.activeTimersCount, 0);
  });

  test('ReservationTimerManager cancelReservation cancels matching timer only', () {
    final manager = ReservationTimerManager();

    final payloadA = {
      'user_id': 590,
      'branch_id': 2,
      'selected_slotes': [
        {
          'court_id': 101,
          'slot_date': '2026-06-18',
          'slot_time': ['12:00:00-12:30:00']
        }
      ]
    };
    final payloadB = {
      'user_id': 590,
      'branch_id': 2,
      'selected_slotes': [
        {
          'court_id': 102,
          'slot_date': '2026-06-18',
          'slot_time': ['13:00:00-13:30:00']
        }
      ]
    };

    manager.registerReservation(payloadA);
    manager.registerReservation(payloadB);
    expect(manager.activeTimersCount, 2);

    // Cancel matching payload B (even with slight formatting variation like short/long times)
    final paidPayloadB = {
      'user_id': 590,
      'branch_id': 2,
      'selected_slotes': [
        {
          'court_id': '102',
          'slot_date': '2026-06-18',
          'slot_time': ['1300-1330']
        }
      ]
    };

    manager.cancelReservation(paidPayloadB);
    
    // Payload B should be canceled and removed, but Payload A must remain active!
    expect(manager.activeTimersCount, 1);

    // Cancel payload A
    manager.cancelReservation(payloadA);
    expect(manager.activeTimersCount, 0);
  });

  test('ReservationTimerManager independent timer triggers callback', () async {
    final manager = ReservationTimerManager();
    final payload = {
      'branch_id': 2,
      'selected_slotes': [
        {
          'court_id': 101,
          'slot_date': '2026-06-18',
          'slot_time': ['10:00:00-10:30:00']
        }
      ]
    };

    // Register with a very short 50ms duration override
    manager.registerReservation(payload, const Duration(milliseconds: 50));
    expect(manager.activeTimersCount, 1);

    // Wait for the timer to expire
    await Future.delayed(const Duration(milliseconds: 100));

    // After timer expiry, it should have initiated the delete request and been removed from the active queue
    expect(manager.activeTimersCount, 0);
  });

  test('ReservationTimerManager isReservationActive reports status correctly', () async {
    final manager = ReservationTimerManager();
    final payload = {
      'user_id': 123,
      'branch_id': 2,
      'selected_slotes': [
        {
          'court_id': 101,
          'slot_date': '2026-06-18',
          'slot_time': ['10:00:00-10:30:00']
        }
      ]
    };

    expect(manager.isReservationActive(payload), false);

    // Register with a 100ms duration
    manager.registerReservation(payload, const Duration(milliseconds: 100));
    expect(manager.isReservationActive(payload), true);

    // Check with a modified matching format
    final paidPayload = {
      'user_id': '123',
      'branch_id': '2',
      'selected_slotes': [
        {
          'court_id': '101',
          'slot_date': '2026-06-18',
          'slot_time': ['10:00:00-10:30:00']
        }
      ]
    };
    expect(manager.isReservationActive(paidPayload), true);

    // Wait for expiry
    await Future.delayed(const Duration(milliseconds: 150));
    expect(manager.isReservationActive(payload), false);
  });

  test('ReservationTimerManager handles Map structure of selected_slotes (recurring bookings)', () {
    final manager = ReservationTimerManager();
    final payloadMap = {
      'user_id': 625,
      'branch_id': 426,
      'selected_slotes': {
        'available': [
          {
            'court_id': 187,
            'is_privilege': 0,
            'no_slots': 13,
            'per_slot_amt': 60,
            'total_amt': 780,
            'no_guest_inviting': 2,
            'slot_date': '2026-06-24',
            'slot_time': ['09:00:00-15:30:00']
          }
        ],
        'waiting': []
      }
    };

    expect(manager.isReservationActive(payloadMap), false);

    manager.registerReservation(payloadMap);
    expect(manager.isReservationActive(payloadMap), true);

    // Cancel matching payload
    manager.cancelReservation(payloadMap);
    expect(manager.isReservationActive(payloadMap), false);
  });

  test('Selected slots consolidation merges duplicate court_id entries correctly', () {
    final rawSlots = [
      {
        'court_id': 187,
        'court_no': 1,
        'no_slots': 12,
        'total_amt': 720,
        'discount_amt': 0.0,
        'isWaiting': false,
        'is_waiting': false
      },
      {
        'court_id': 187,
        'court_no': 1,
        'no_slots': 2,
        'total_amt': 120,
        'discount_amt': 0.0,
        'isWaiting': true,
        'is_waiting': true
      },
      {
        'court_id': 188,
        'court_no': 2,
        'no_slots': 5,
        'total_amt': 300,
        'discount_amt': 10.0,
        'isWaiting': false,
        'is_waiting': false
      }
    ];

    final Map<String, Map<String, dynamic>> consolidated = {};
    for (final item in rawSlots) {
      final courtId = int.tryParse(item['court_id']?.toString() ?? '0') ?? 0;
      final slotDate = item['slot_date']?.toString() ?? '';
      final key = '${courtId}_$slotDate';
      if (courtId > 0) {
        if (!consolidated.containsKey(key)) {
          consolidated[key] = Map<String, dynamic>.from(item);
        } else {
          final existing = consolidated[key]!;
          final existingNoSlots = int.tryParse(existing['no_slots']?.toString() ?? '0') ?? 0;
          final itemNoSlots = int.tryParse(item['no_slots']?.toString() ?? '0') ?? 0;
          existing['no_slots'] = existingNoSlots + itemNoSlots;

          final existingTotalAmt = int.tryParse(existing['total_amt']?.toString() ?? '0') ?? 0;
          final itemTotalAmt = int.tryParse(item['total_amt']?.toString() ?? '0') ?? 0;
          existing['total_amt'] = existingTotalAmt + itemTotalAmt;

          final existingDiscountAmt = double.tryParse(existing['discount_amt']?.toString() ?? '0.0') ?? 0.0;
          final itemDiscountAmt = double.tryParse(item['discount_amt']?.toString() ?? '0.0') ?? 0.0;
          existing['discount_amt'] = existingDiscountAmt + itemDiscountAmt;
        }
      }
    }

    final cleanList = consolidated.values.map((item) {
      final copy = Map<String, dynamic>.from(item);
      copy.remove('isWaiting');
      copy.remove('is_waiting');
      return copy;
    }).toList();

    expect(cleanList.length, 2);
    
    final court187 = cleanList.firstWhere((s) => s['court_id'] == 187);
    expect(court187['no_slots'], 14);
    expect(court187['total_amt'], 840);
    expect(court187['isWaiting'], isNull);
    expect(court187['is_waiting'], isNull);

    final court188 = cleanList.firstWhere((s) => s['court_id'] == 188);
    expect(court188['no_slots'], 5);
    expect(court188['total_amt'], 300);
    expect(court188['discount_amt'], 10.0);
  });

  test('ApiEndpoints.getDeleteReservedSlotsUrl formats 0 and bookingId properly', () {
    expect(ApiEndpoints.getDeleteReservedSlotsUrl().endsWith('/bookings/0/delete'), true);
    expect(ApiEndpoints.getDeleteReservedSlotsUrl(0).endsWith('/bookings/0/delete'), true);
    expect(ApiEndpoints.getDeleteReservedSlotsUrl('0').endsWith('/bookings/0/delete'), true);
    expect(ApiEndpoints.getDeleteReservedSlotsUrl(456).endsWith('/bookings/456/delete'), true);
    expect(ApiEndpoints.getDeleteReservedSlotsUrl('456').endsWith('/bookings/456/delete'), true);
  });

  test('stripUiOnlyKeys strips internal metadata and UI flags', () {
    final manager = ReservationTimerManager();
    final rawPayload = {
      'user_id': 995,
      'sport_id': 31,
      'branch_id': 599,
      'is_multiple_slot': 0,
      'slot_type': 'full_day',
      'date_ranges': [
        {'start_date': '2026-10-15', 'end_date': ''}
      ],
      'selected_slotes': [
        {
          'court_id': 1037,
          'court_no': 'west side court',
          'is_privilege': 0,
          'per_slot_amt': 2000,
          'no_guest_inviting': 2,
          'isWaiting': false,
          'is_waiting': false,
        }
      ],
      '_requestDatesStr': '2026-10-15',
      '_requestWeeksStr': '42',
      '_requestMonthsStr': '2026-10',
    };

    final cleaned = manager.stripUiOnlyKeys(rawPayload);

    expect(cleaned.containsKey('_requestDatesStr'), false);
    expect(cleaned.containsKey('_requestWeeksStr'), false);
    expect(cleaned.containsKey('_requestMonthsStr'), false);

    final slot = (cleaned['selected_slotes'] as List).first as Map<String, dynamic>;
    expect(slot.containsKey('court_no'), false);
    expect(slot.containsKey('isWaiting'), false);
    expect(slot.containsKey('is_waiting'), false);
    expect(slot['court_id'], 1037);
    expect(slot['is_privilege'], 0);
    expect(slot['per_slot_amt'], 2000);
    expect(slot['no_guest_inviting'], 2);
  });

  test('BookingModel parses waiting_list_confirmed properly', () {
    final json = {
      'booking_id': 342,
      'club_rating': 4.5,
      'booking_as_role': 'club',
      'status': 'waiting_list_confirmed',
      'cancelled_at': null,
      'club': {
        'id': 599,
        'name': 'montreal club branch',
        'rating': 4.5,
        'rating_summary': {'average_rating': 4.5, 'total_reviews': 1},
        'address': {'line1': null, 'line2': null, 'city': 'Montreal', 'state': 'Quebec', 'zip': null}
      },
      'sport_type': {'id': 31, 'name': 'Football'},
      'coach_count': 0,
      'coaches': [],
      'player_count': 0,
      'players': [],
      'reserved_by': {
        'id': 995,
        'name': 'John Doe',
        'email': 'john@example.com'
      },
      'booking_schedule': []
    };

    final booking = BookingModel.fromJson(json);
    expect(booking.requestStatus, BookingRequestStatus.waitListConfirmed);
  });
}
