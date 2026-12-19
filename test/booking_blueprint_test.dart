import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/bookings/models/booking_model.dart';

void main() {
  test('deserializes new developer blueprint booking JSON correctly', () {
    const rawJson = '''
{
  "booking_id": 4,
  "no_guest_inviting": 0,
  "share_url": "http://local-smart-sports-super-admin.com/booking/4",
  "club_rating": 0,
  "booking_as_role": "coach",
  "status": "waiting",
  "booking_type": "single_slot",
  "total_slots": 2,
  "confirmed_slots": 0,
  "total_waitlisted_slots": 2,
  "confirmed_waitlisted_slots": 0,
  "attendance_status": null,
  "can_check_in": false,
  "first_slot_start": null,
  "check_in_available_at": null,
  "cancelled_at": null,
  "club": {
    "id": 2,
    "name": "Club Branch1",
    "club_branch_image_url": "http://local-smart-sports-super-admin.com/images/sign_in_bg.webp",
    "rating": 0,
    "rating_summary": {
      "average_rating": 0,
      "total_reviews": 0
    },
    "address": {
      "line1": null,
      "line2": null,
      "city": "fghfg",
      "state": "hgjghj",
      "zip": null
    }
  },
  "sport_type": {
    "id": 2,
    "name": "Basketball"
  },
  "coach_count": 0,
  "coaches": [],
  "requested_player_count": 0,
  "requested_players": [],
  "player_count": 1,
  "players": [
    {
      "name": "Player 1"
    }
  ],
  "reserved_by": {
    "id": 5,
    "name": "member fn member ln",
    "company_name": null,
    "email": "member1@example.com"
  },
  "booking_schedule": [
    {
      "slot_id": 4,
      "court_id": 4,
      "court_no": "1",
      "slot_date": "2026-10-30",
      "attendance_status": "pending",
      "checked_in_at": null,
      "booked": {
        "count": 0,
        "slots": []
      },
      "waiting": {
        "count": 2,
        "slots": [
          "1000_1030",
          "1030_1100"
        ]
      }
    }
  ],
  "booking_as": "Owner",
  "teams": [
    {
      "id": 4,
      "team": "Court 4 Team 1",
      "court_id": 1,
      "players": [
        {
          "id": 4,
          "name": "Player 1"
        }
      ]
    }
  ]
}
''';

    final Map<String, dynamic> jsonMap = jsonDecode(rawJson);
    final booking = BookingModel.fromJson(jsonMap);

    expect(booking.bookingId, 4);
    expect(booking.noGuestInviting, 0);
    expect(booking.shareUrl, 'http://local-smart-sports-super-admin.com/booking/4');
    expect(booking.clubRating, 0);
    expect(booking.bookingAsRole, 'coach');
    expect(booking.requestStatus, BookingRequestStatus.waiting);
    expect(booking.bookingType, 'single_slot');
    expect(booking.totalSlots, 2);
    expect(booking.confirmedSlots, 0);
    expect(booking.totalWaitlistedSlots, 2);
    expect(booking.confirmedWaitlistedSlots, 0);
    expect(booking.attendanceStatus, isNull);
    expect(booking.canCheckIn, false);
    expect(booking.firstSlotStart, isNull);
    expect(booking.checkInAvailableAt, isNull);
    expect(booking.cancelledAt, isNull);

    // Club
    expect(booking.club.id, 2);
    expect(booking.club.name, 'Club Branch1');
    expect(booking.club.clubBranchImageUrl, 'http://local-smart-sports-super-admin.com/images/sign_in_bg.webp');
    expect(booking.club.rating, 0);
    expect(booking.club.ratingSummary.averageRating, 0);
    expect(booking.club.ratingSummary.totalReviews, 0);
    expect(booking.club.address.city, 'fghfg');
    expect(booking.club.address.state, 'hgjghj');

    // Sport
    expect(booking.sportType.id, 2);
    expect(booking.sportType.name, 'Basketball');

    // Coaches
    expect(booking.coachCount, 0);
    expect(booking.coaches, isEmpty);

    // Players
    expect(booking.playerCount, 1);
    expect(booking.players.length, 1);
    expect(booking.players.first.name, 'Player 1');
    expect(booking.players.first.id, isNull);

    // Reserved by
    expect(booking.reservedBy.id, 5);
    expect(booking.reservedBy.name, 'member fn member ln');
    expect(booking.reservedBy.companyName, isNull);
    expect(booking.reservedBy.email, 'member1@example.com');

    // Booking schedule
    expect(booking.bookingSchedule.length, 1);
    final schedule = booking.bookingSchedule.first;
    expect(schedule.slotId, 4);
    expect(schedule.courtId, 4);
    expect(schedule.courtNo, '1');
    expect(schedule.slotDate, '2026-10-30');
    expect(schedule.attendanceStatus, 'pending');
    expect(schedule.checkedInAt, isNull);
    expect(schedule.booked.count, 0);
    expect(schedule.booked.slots, isEmpty);
    expect(schedule.waiting.count, 2);
    expect(schedule.waiting.slots, ['1000_1030', '1030_1100']);

    // Booking as
    expect(booking.bookingAs, 'coach'); // reads booking_as_role first

    // Teams
    expect(booking.teams, isNotNull);
    expect(booking.teams!.length, 1);
    final team = booking.teams!.first;
    expect(team.id, 4);
    expect(team.team, 'Court 4 Team 1');
    expect(team.courtId, 1);
    expect(team.players!.length, 1);
    expect(team.players!.first.id, 4);
    expect(team.players!.first.name, 'Player 1');
  });

  test('BookingListResponse also parses wrapper containing blueprint list', () {
    const listWrapperJson = '''
{
  "data": [
    {
      "booking_id": 4,
      "no_guest_inviting": 0,
      "share_url": "http://local-smart-sports-super-admin.com/booking/4",
      "club_rating": 0,
      "booking_as_role": "coach",
      "status": "waiting",
      "booking_type": "single_slot",
      "total_slots": 2,
      "confirmed_slots": 0,
      "total_waitlisted_slots": 2,
      "confirmed_waitlisted_slots": 0,
      "attendance_status": null,
      "can_check_in": false,
      "first_slot_start": null,
      "check_in_available_at": null,
      "cancelled_at": null,
      "club": {
        "id": 2,
        "name": "Club Branch1",
        "club_branch_image_url": "http://local-smart-sports-super-admin.com/images/sign_in_bg.webp",
        "rating": 0,
        "rating_summary": {
          "average_rating": 0,
          "total_reviews": 0
        },
        "address": {
          "line1": null,
          "line2": null,
          "city": "fghfg",
          "state": "hgjghj",
          "zip": null
        }
      },
      "sport_type": {
        "id": 2,
        "name": "Basketball"
      },
      "coach_count": 0,
      "coaches": [],
      "requested_player_count": 0,
      "requested_players": [],
      "player_count": 1,
      "players": [
        {
          "name": "Player 1"
        }
      ],
      "reserved_by": {
        "id": 5,
        "name": "member fn member ln",
        "company_name": null,
        "email": "member1@example.com"
      },
      "booking_schedule": [
        {
          "slot_id": 4,
          "court_id": 4,
          "court_no": "1",
          "slot_date": "2026-10-30",
          "attendance_status": "pending",
          "checked_in_at": null,
          "booked": {
            "count": 0,
            "slots": []
          },
          "waiting": {
            "count": 2,
            "slots": [
              "1000_1030",
              "1030_1100"
            ]
          }
        }
      ],
      "booking_as": "Owner",
      "teams": [
        {
          "id": 4,
          "team": "Court 4 Team 1",
          "court_id": 1,
          "players": [
            {
              "id": 4,
              "name": "Player 1"
            }
          ]
        }
      ]
    }
  ],
  "links": {
    "first": "http://example.com?page=1",
    "last": "http://example.com?page=1",
    "prev": null,
    "next": null
  },
  "meta": {
    "current_page": 1,
    "from": 1,
    "last_page": 1,
    "links": [],
    "path": "http://example.com",
    "per_page": 10,
    "to": 1,
    "total": 1
  }
}
''';

    final response = BookingListResponse.fromJson(jsonDecode(listWrapperJson));
    expect(response.data.length, 1);
    expect(response.data.first.bookingId, 4);
    expect(response.data.first.bookingType, 'single_slot');
    expect(response.data.first.totalWaitlistedSlots, 2);
  });

  test('parses booking with missing/null slot_id in booking_schedule', () {
    const rawJson = '''
{
  "booking_id": 429,
  "club_rating": 4.5,
  "booking_as_role": "freelancer",
  "status": "confirmed",
  "attendance_status": "pending",
  "can_check_in": false,
  "booking_type": "single_slot",
  "total_slots": 2,
  "confirmed_slots": 2,
  "total_waitlisted_slots": 0,
  "confirmed_waitlisted_slots": 0,
  "club": {
    "id": 599,
    "name": "montreal club branch",
    "rating": 4.5,
    "rating_summary": {
      "average_rating": 4.5,
      "total_reviews": 3
    },
    "address": {
      "line1": null,
      "line2": null,
      "city": "Montreal",
      "state": "Quebec",
      "zip": null
    }
  },
  "sport_type": {
    "id": 31,
    "name": "Football"
  },
  "coach_count": 1,
  "coaches": [
    {
      "id": 199,
      "name": "Samantha Clark",
      "email": "coach@gmail.com",
      "image_url": ""
    }
  ],
  "player_count": 0,
  "players": [],
  "reserved_by": {
    "id": 1089,
    "name": "Matthew Harris",
    "company_name": "Southern Sports Club",
    "email": "matthew@gmail.com"
  },
  "booking_schedule": [
    {
      "court_id": 1051,
      "court_no": "1",
      "slot_date": "2026-12-02",
      "attendance_status": "pending",
      "checked_in_at": null,
      "booked": {
        "count": 2,
        "slots": ["0700_0730", "0730_0800"]
      },
      "waiting": {
        "count": 0,
        "slots": []
      }
    }
  ]
}
''';

    final model = BookingModel.fromJson(jsonDecode(rawJson));
    expect(model.bookingId, 429);
    expect(model.bookingSchedule.length, 1);
    expect(model.bookingSchedule.first.slotId, isNull);
    expect(model.bookingSchedule.first.courtId, 1051);
    expect(model.bookingSchedule.first.courtNo, '1');
    expect(model.bookingSchedule.first.booked.count, 2);
    expect(model.bookingSchedule.first.booked.slots.length, 2);
  });
}

