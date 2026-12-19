import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/bookings/models/booking_model.dart';

void main() {
  test(
    'parses real booking list response with null status and other fields',
    () {
      final jsonResponse = {
        "data": [
          {
            "booking_id": 125,
            "club_rating": 0,
            "booking_as": "member",
            "status": null,
            "cancelled_at": null,
            "club": {
              "id": 426,
              "name": "tri club branch",
              "club_branch_image_url": null,
              "rating": 0,
              "rating_summary": {"average_rating": 0, "total_reviews": 0},
              "address": {
                "line1": null,
                "line2": null,
                "city": "Nagpur",
                "state": "Maharashtra",
                "zip": null,
              },
            },
            "sport_type": {"id": 31, "name": "Football"},
            "coach_count": 1,
            "coaches": [
              {"id": 121, "name": "shandesh kale"},
            ],
            "requested_player_count": 1,
            "requested_players": [
              {"id": 373, "name": "satish pandey"},
            ],
            "player_count": 2,
            "players": [
              {"name": "Player 1"},
              {"name": "11:00 AM"},
            ],
            "reserved_by": {
              "id": 590,
              "name": "Vinayak belkhode",
              "company_name": null,
              "email": "testsmartsports+1V@gmail.com",
            },
            "booking_schedule": [
              {
                "slot_id": 1110,
                "court_id": 187,
                "slot_date": "2026-07-02",
                "booked": {
                  "count": 14,
                  "slots": [
                    "0900_0930",
                    "0930_1000",
                    "1000_1030",
                    "1030_1100",
                    "1100_1130",
                    "1130_1200",
                    "1200_1230",
                    "1230_1300",
                    "1300_1330",
                    "1330_1400",
                    "1400_1430",
                    "1430_1500",
                    "1500_1530",
                    "1530_1600",
                  ],
                },
                "waiting": {"count": 0, "slots": []},
              },
            ],
            "distance": null,
          },
        ],
        "links": {"first": null, "last": null, "prev": null, "next": null},
        "meta": {
          "current_page": 1,
          "from": 1,
          "last_page": 1,
          "path": "https://stg-sports-admin.sekai-ichi.com/api/bookings",
          "per_page": 10,
          "to": 1,
          "total": 1,
        },
      };

      final response = BookingListResponse.fromJson(jsonResponse);
      expect(response.data.length, 1);
      final booking = response.data.first;
      expect(booking.bookingId, 125);
      expect(booking.requestStatus, null);
      expect(booking.players.length, 2);
      expect(booking.players.first.name, "Player 1");
      expect(booking.distance, null);
    },
  );

  test('parses booking with booking_as_role instead of booking_as', () {
    final jsonResponse = {
      "data": [
        {
          "booking_id": 188,
          "club_rating": 0,
          "booking_as_role": "coach",
          "status": "request_to_play",
          "cancelled_at": null,
          "club": {
            "id": 426,
            "name": "tri club branch",
            "club_branch_image_url": null,
            "rating": 0,
            "rating_summary": {"average_rating": 0, "total_reviews": 0},
            "address": {
              "line1": null,
              "line2": null,
              "city": "Nagpur",
              "state": "Maharashtra",
              "zip": null,
            },
          },
          "sport_type": {"id": 31, "name": "Football"},
          "coach_count": 0,
          "coaches": [],
          "requested_player_count": 1,
          "requested_players": [
            {"id": 373, "name": "satish pandey"},
          ],
          "player_count": 0,
          "players": [],
          "reserved_by": {
            "id": 590,
            "name": "Vinayak belkhode",
            "company_name": null,
            "email": "testsmartsports+1V@gmail.com",
          },
          "booking_schedule": [],
          "distance": null,
        },
      ],
      "links": {"first": null, "last": null, "prev": null, "next": null},
      "meta": {
        "current_page": 1,
        "from": 1,
        "last_page": 1,
        "path": "https://stg-sports-admin.sekai-ichi.com/api/bookings",
        "per_page": 10,
        "to": 1,
        "total": 1,
      },
    };

    final response = BookingListResponse.fromJson(jsonResponse);
    expect(response.data.length, 1);
    final booking = response.data.first;
    expect(booking.bookingId, 188);
    expect(booking.bookingAs, "coach");
    expect(booking.requestStatus, BookingRequestStatus.requestToPlay);
    expect(booking.distance, null);
  });

  test('parses booking with distance as double and string', () {
    final jsonResponse = {
      "data": [
        {
          "booking_id": 188,
          "club_rating": 0,
          "booking_as_role": "coach",
          "status": "request_to_play",
          "cancelled_at": null,
          "club": {
            "id": 426,
            "name": "tri club branch",
            "club_branch_image_url": null,
            "rating": 0,
            "rating_summary": {"average_rating": 0, "total_reviews": 0},
            "address": {
              "line1": null,
              "line2": null,
              "city": "Nagpur",
              "state": "Maharashtra",
              "zip": null,
            },
          },
          "sport_type": {"id": 31, "name": "Football"},
          "coach_count": 0,
          "coaches": [],
          "requested_player_count": 1,
          "requested_players": [],
          "player_count": 0,
          "players": [],
          "reserved_by": {
            "id": 590,
            "name": "Vinayak",
            "company_name": null,
            "email": "test@gmail.com",
          },
          "booking_schedule": [],
          "distance": 5.23,
        },
        {
          "booking_id": 189,
          "club_rating": 0,
          "booking_as_role": "coach",
          "status": "request_to_play",
          "cancelled_at": null,
          "club": {
            "id": 426,
            "name": "tri club branch",
            "club_branch_image_url": null,
            "rating": 0,
            "rating_summary": {"average_rating": 0, "total_reviews": 0},
            "address": {
              "line1": null,
              "line2": null,
              "city": "Nagpur",
              "state": "Maharashtra",
              "zip": null,
            },
          },
          "sport_type": {"id": 31, "name": "Football"},
          "coach_count": 0,
          "coaches": [],
          "requested_player_count": 1,
          "requested_players": [],
          "player_count": 0,
          "players": [],
          "reserved_by": {
            "id": 590,
            "name": "Vinayak",
            "company_name": null,
            "email": "test@gmail.com",
          },
          "booking_schedule": [],
          "distance": "3.5 Miles",
        },
      ],
      "links": {"first": null, "last": null, "prev": null, "next": null},
      "meta": {
        "current_page": 1,
        "from": 1,
        "last_page": 1,
        "path": "https://stg-sports-admin.sekai-ichi.com/api/bookings",
        "per_page": 10,
        "to": 2,
        "total": 2,
      },
    };

    final response = BookingListResponse.fromJson(jsonResponse);
    expect(response.data.length, 2);
    expect(response.data[0].distance, "5.23");
    expect(response.data[1].distance, "3.5 Miles");
  });

  test('parses booking with status as joining', () {
    final jsonResponse = {
      "data": [
        {
          "booking_id": 203,
          "club_rating": 0,
          "booking_as_role": "member",
          "status": "joining",
          "cancelled_at": null,
          "club": {
            "id": 426,
            "name": "tri club branch",
            "club_branch_image_url": null,
            "rating": 0,
            "rating_summary": {"average_rating": 0, "total_reviews": 0},
            "address": {
              "line1": null,
              "line2": null,
              "city": "Nagpur",
              "state": "Maharashtra",
              "zip": null,
            },
          },
          "sport_type": {"id": 31, "name": "Football"},
          "coach_count": 0,
          "coaches": [],
          "requested_player_count": 1,
          "requested_players": [],
          "player_count": 0,
          "players": [],
          "reserved_by": {
            "id": 590,
            "name": "Vinayak",
            "company_name": null,
            "email": "test@gmail.com",
          },
          "booking_schedule": [],
          "distance": null,
        },
      ],
      "links": {"first": null, "last": null, "prev": null, "next": null},
      "meta": {
        "current_page": 1,
        "from": 1,
        "last_page": 1,
        "path": "https://stg-sports-admin.sekai-ichi.com/api/bookings",
        "per_page": 10,
        "to": 1,
        "total": 1,
      },
    };

    final response = BookingListResponse.fromJson(jsonResponse);
    expect(response.data.length, 1);
    final booking = response.data.first;
    expect(booking.bookingId, 203);
    expect(booking.requestStatus, BookingRequestStatus.joining);
  });

  test('parses new updated backend booking format', () {
    final newFormatPayload = {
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
        "club_branch_image_url":
            "http://local-smart-sports-super-admin.com/images/sign_in_bg.webp",
        "rating": 0,
        "rating_summary": {"average_rating": 0, "total_reviews": 0},
        "address": {
          "line1": null,
          "line2": null,
          "city": "fghfg",
          "state": "hgjghj",
          "zip": null,
        },
      },
      "sport_type": {"id": 2, "name": "Basketball"},
      "coach_count": 0,
      "coaches": [],
      "requested_player_count": 0,
      "requested_players": [],
      "player_count": 1,
      "players": [
        {"name": "Player 1"},
      ],
      "reserved_by": {
        "id": 5,
        "name": "member fn member ln",
        "company_name": null,
        "email": "member1@example.com",
      },
      "booking_schedule": [
        {
          "slot_id": 4,
          "court_id": 4,
          "court_no": "1",
          "slot_date": "2026-10-30",
          "attendance_status": "pending",
          "checked_in_at": null,
          "booked": {"count": 0, "slots": []},
          "waiting": {
            "count": 2,
            "slots": ["1000_1030", "1030_1100"],
          },
        },
      ],
      "booking_as": "Owner",
      "teams": [
        {
          "id": 4,
          "team": "Court 4 Team 1",
          "court_id": 1,
          "players": [
            {"id": 4, "name": "Player 1"},
          ],
        },
      ],
    };

    // 1. Direct BookingModel parsing
    final booking = BookingModel.fromJson(newFormatPayload);
    expect(booking.bookingId, 4);
    expect(booking.bookingType, "single_slot");
    expect(booking.totalSlots, 2);
    expect(booking.totalWaitlistedSlots, 2);
    expect(booking.confirmedSlots, 0);
    expect(booking.confirmedWaitlistedSlots, 0);
    expect(booking.bookingAsRole, "coach");
    expect(booking.requestStatus, BookingRequestStatus.waiting);
    expect(booking.club.clubBranchImageUrl,
        "http://local-smart-sports-super-admin.com/images/sign_in_bg.webp");
    expect(booking.bookingSchedule.first.attendanceStatus, "pending");
    expect(booking.teams?.length, 1);
    expect(booking.teams?.first.team, "Court 4 Team 1");
    expect(booking.teams?.first.players?.first.name, "Player 1");

    // 2. BookingListResponse parsing fallback (if single object returned)
    final listResponseSingle = BookingListResponse.fromJson(newFormatPayload);
    expect(listResponseSingle.data.length, 1);
    expect(listResponseSingle.data.first.bookingId, 4);

    // 3. BookingListResponse wrapped in data: [...]
    final wrappedResponse = BookingListResponse.fromJson({
      "data": [newFormatPayload],
      "links": {"first": null, "last": null, "prev": null, "next": null},
      "meta": {
        "current_page": 1,
        "from": 1,
        "last_page": 1,
        "links": [],
        "path": "https://stg-sports-admin.sekai-ichi.com/api/bookings",
        "per_page": 10,
        "to": 1,
        "total": 1,
      },
    });
    expect(wrappedResponse.data.length, 1);
    expect(wrappedResponse.data.first.bookingType, "single_slot");
  });

  test('parses booking 416 with split booked and waiting schedule items', () {
    final payload416 = {
      "booking_id": 416,
      "no_guest_inviting": 0,
      "share_url": "https://stg-sports-admin.sekai-ichi.com/booking/416",
      "club_rating": 4.5,
      "booking_as_role": "freelancer",
      "status": "waiting",
      "attendance_status": "pending",
      "can_check_in": false,
      "first_slot_start": "2026-10-31 08:00:00",
      "check_in_available_at": "2026-10-31 07:30:00",
      "cancelled_at": null,
      "club": {
        "id": 599,
        "name": "montreal club branch",
        "club_branch_image_url": "https://stg-sports-admin.sekai-ichi.com/images/sign_in_bg.webp",
        "rating": 4.5,
        "rating_summary": {"average_rating": 4.5, "total_reviews": 1},
        "address": {
          "line1": null,
          "line2": null,
          "city": "Montreal",
          "state": "Quebec",
          "zip": null,
        },
      },
      "sport_type": {"id": 31, "name": "Football"},
      "coach_count": 0,
      "coaches": [],
      "requested_player_count": 2,
      "requested_players": [
        {"id": 1083, "name": "Christopher Brown", "image_url": ""},
        {"id": 1075, "name": "James Wilson", "image_url": ""},
      ],
      "player_count": 6,
      "players": [
        {"name": "Player 1"},
      ],
      "reserved_by": {
        "id": 1089,
        "name": "Matthew Harris",
        "company_name": "Southern Sports Club",
        "email": "shirish.moon775+freelMaHa@gmail.com",
      },
      "booking_schedule": [
        {
          "slot_id": 1536,
          "court_id": 1051,
          "court_no": "1",
          "slot_date": "2026-10-31",
          "attendance_status": "pending",
          "checked_in_at": null,
          "booked": {
            "count": 30,
            "slots": [
              "0800_0830",
              "2230_2300",
            ],
          },
          "waiting": {"count": 0, "slots": []},
        },
        {
          "slot_id": 1537,
          "court_id": 1051,
          "court_no": "1",
          "slot_date": "2026-10-31",
          "attendance_status": "pending",
          "checked_in_at": null,
          "booked": {"count": 0, "slots": []},
          "waiting": {
            "count": 2,
            "slots": ["0700_0730", "0730_0800"],
          },
        },
      ],
      "status_label": "Pay by Fri, 30 Oct 2026 or wait list will be canceled.",
      "booking_as": "Owner",
      "teams": [],
    };

    final booking = BookingModel.fromJson(payload416);
    expect(booking.bookingId, 416);
    expect(booking.statusLabel, "Pay by Fri, 30 Oct 2026 or wait list will be canceled.");
    expect(booking.bookingSchedule.length, 2);
    expect(booking.bookingSchedule[0].slotId, 1536);
    expect(booking.bookingSchedule[0].booked.count, 30);
    expect(booking.bookingSchedule[1].slotId, 1537);
    expect(booking.bookingSchedule[1].waiting.count, 2);
  });
}

