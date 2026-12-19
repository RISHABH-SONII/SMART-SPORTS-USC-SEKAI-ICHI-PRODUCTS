import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/bookings/repository/booking_repository.dart';

void main() {
  late BookingRepository repository;

  setUp(() {
    repository = BookingRepository();
  });

  group('BookingRepository.formatBookingPayloadForApi', () {
    test(
      'every month with fixed_dates includes start_date and end_date in yyyy-MM format',
      () {
        final rawPayload = {
          'sport_id': 31,
          'branch_id': 599,
          'is_multiple_slot': 1,
          'slot_type': 'every month',
          'month_type': 'fixed_dates',
          'start_date': '2027-03',
          'end_date': '2027-04',
          'start_time': '08:00:00',
          'end_time': '17:30:00',
          'fixed_dates': ['2027-03-09', '2027-03-10'],
          'selected_slotes': {
            'available': [
              {
                'court_id': 1051,
                'is_privilege': 0,
                'no_slots': 76,
                'per_slot_amt': 50,
                'total_amt': 3800,
                'no_guest_inviting': 2,
              }
            ],
            'waiting': [],
          },
          'coach_for_slots': [],
          'players': [
            {'user_id': 1083},
            {'user_id': 1075},
          ],
          'no_coach_request': 0,
          'is_local_coaches_allowed': 0,
          'no_players': 2,
          'no_players_request': 2,
          'no_guest_inviting': 0,
          'is_local_players_allowed': 1,
          'teams': [
            {
              'court_id': 1051,
              'team_list': [
                {
                  'team': 'Team 1',
                  'players': ['Player 1', 'Player 2', 'Player 3'],
                },
                {
                  'team': 'Team 2',
                  'players': ['Player 1', 'Player 2', 'Player 3'],
                },
              ],
            }
          ],
          'is_booking_for_event': 0,
          'sponsorship_data': [],
        };

        final formatted = repository.formatBookingPayloadForApi(rawPayload);

        expect(formatted['sport_id'], 31);
        expect(formatted['branch_id'], 599);
        expect(formatted['is_multiple_slot'], 1);
        expect(formatted['slot_type'], 'every month');
        expect(formatted['month_type'], 'fixed_dates');
        expect(formatted['start_date'], '2027-03');
        expect(formatted['end_date'], '2027-04');
        expect(formatted['start_time'], '08:00:00');
        expect(formatted['end_time'], '17:30:00');
        expect(formatted['fixed_dates'], ['2027-03-09', '2027-03-10']);

        // Check selected_slotes structure
        final selectedSlotes = formatted['selected_slotes'] as Map;
        expect(selectedSlotes['available'], isA<List>());
        expect((selectedSlotes['available'] as List).length, 1);
        expect(selectedSlotes['available'][0]['court_id'], 1051);
        expect(selectedSlotes['available'][0]['total_amt'], 3800);
        expect(selectedSlotes['waiting'], isEmpty);

        // Ensure days and date_ranges are not present
        expect(formatted.containsKey('days'), isFalse);
        expect(formatted.containsKey('date_ranges'), isFalse);
      },
    );

    test(
      'every month derives start_date and end_date from fixed_dates if not explicitly set',
      () {
        final rawPayload = {
          'sport_id': 31,
          'branch_id': 599,
          'is_multiple_slot': 1,
          'slot_type': 'every month',
          'month_type': 'fixed_dates',
          'fixed_dates': ['2027-03-09', '2027-04-15'],
          'selected_slotes': {
            'available': [
              {
                'court_id': 1051,
                'is_privilege': 0,
                'no_slots': 10,
                'per_slot_amt': 50,
                'total_amt': 500,
                'no_guest_inviting': 0,
              }
            ],
            'waiting': [],
          },
        };

        final formatted = repository.formatBookingPayloadForApi(rawPayload);

        expect(formatted['start_date'], '2027-03');
        expect(formatted['end_date'], '2027-04');
      },
    );

    test(
      'everyday and every week bookings maintain days, start_date (yyyy-MM-dd), and times without regression',
      () {
        final rawPayload = {
          'sport_id': 1,
          'branch_id': 10,
          'is_multiple_slot': 1,
          'slot_type': 'every week',
          'days': ['Monday', 'Wednesday'],
          'start_date': '2026-06-05',
          'end_date': '2026-08-05',
          'start_time': '03:00:00',
          'end_time': '04:00:00',
          'selected_slotes': {
            'available': [
              {
                'court_id': 101,
                'is_privilege': 0,
                'no_slots': 4,
                'per_slot_amt': 60,
                'total_amt': 240,
                'no_guest_inviting': 1,
              }
            ],
            'waiting': [],
          },
        };

        final formatted = repository.formatBookingPayloadForApi(rawPayload);

        expect(formatted['is_multiple_slot'], 1);
        expect(formatted['slot_type'], 'every week');
        expect(formatted['days'], ['monday', 'wednesday']);
        expect(formatted['start_date'], '2026-06-05');
        expect(formatted['end_date'], '2026-08-05');
        expect(formatted['start_time'], '03:00:00');
        expect(formatted['end_time'], '04:00:00');
        expect(formatted.containsKey('month_type'), isFalse);
        expect(formatted.containsKey('fixed_dates'), isFalse);
      },
    );

    test('full slot bookings (full_day) maintain date_ranges and structure', () {
      final rawPayload = {
        'sport_id': 5,
        'branch_id': 20,
        'is_multiple_slot': 0,
        'slot_type': 'full_day',
        'date_ranges': [
          {'start_date': '2026-07-01', 'end_date': ''},
        ],
        'selected_slotes': [
          {
            'court_id': 201,
            'is_privilege': 0,
            'per_slot_amt': 300,
            'no_guest_inviting': 2,
          }
        ],
      };

      final formatted = repository.formatBookingPayloadForApi(rawPayload);

      expect(formatted['is_multiple_slot'], 0);
      expect(formatted['slot_type'], 'full_day');
      expect(formatted['date_ranges'], [
        {'start_date': '2026-07-01', 'end_date': ''},
      ]);
      expect(formatted['selected_slotes'], isA<List>());
      expect((formatted['selected_slotes'] as List).length, 1);
      expect(formatted['selected_slotes'][0]['court_id'], 201);
      expect(formatted.containsKey('days'), isFalse);
      expect(formatted.containsKey('month_type'), isFalse);
    });

    test('single slot bookings maintain selected_slotes and waiting_slotes', () {
      final rawPayload = {
        'sport_id': 3,
        'branch_id': 15,
        'is_multiple_slot': 0,
        'slot_type': 'single_slot',
        'selected_slotes': [
          {
            'court_id': 301,
            'is_privilege': 0,
            'slot_date': '2026-06-10',
            'slot_time': ['09:00:00-10:00:00'],
            'no_slots': 1,
            'per_slot_amt': 100,
            'total_amt': 100,
            'no_guest_inviting': 0,
            'isWaiting': false,
          },
          {
            'court_id': 301,
            'is_privilege': 0,
            'slot_date': '2026-06-10',
            'slot_time': ['10:00:00-11:00:00'],
            'no_slots': 1,
            'per_slot_amt': 100,
            'total_amt': 100,
            'no_guest_inviting': 0,
            'isWaiting': true,
          },
        ],
      };

      final formatted = repository.formatBookingPayloadForApi(rawPayload);

      expect(formatted['is_multiple_slot'], 0);
      expect(formatted['selected_slotes'], isA<List>());
      expect((formatted['selected_slotes'] as List).length, 1);
      expect(formatted['waiting_slotes'], isA<List>());
      expect((formatted['waiting_slotes'] as List).length, 1);
      expect(formatted.containsKey('month_type'), isFalse);
      expect(formatted.containsKey('date_ranges'), isFalse);
    });
  });
}
