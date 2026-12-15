import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/bookings/models/booking_checkout_details_response_model.dart';
import 'package:smart_sports/bookings/models/booking_model.dart';
import 'package:smart_sports/core/constants/api_endpoints.dart';

void main() {
  group('BookingCheckoutDetailsResponse Model Tests for all 8 API Responses', () {
    test('1. Booking 447 - Individual general slots with waiting slots', () {
      const jsonStr = '''{
    "success": true,
    "data": {
        "booking_id": 447,
        "billing_methods": {
            "30_minutes": 50,
            "hour": 100,
            "full_day": 2000,
            "full_week": 10000,
            "full_month": 25000
        },
        "discount_for_referral": "0.00",
        "discount_for_referral_in_percent": "0.00",
        "japan_consumption_tax_in_percent": "0.00",
        "japan_consumption_tax": "0.00",
        "has_waiting_slots": true,
        "waiting_slots_message": "Once the waiting is clear, you can pay for waitlisted slots.",
        "club": {
            "id": 599,
            "name": "montreal club branch",
            "currency": "CAD"
        },
        "waiting_slots": [
            {
                "court_id": 1051,
                "is_privilege": 0,
                "no_slots": 2,
                "discount": 0,
                "discount_amount": "0.00",
                "per_slot_amt": "50.00",
                "amount": "100.00",
                "discounted_amount": "100.00",
                "slots": [
                    {
                        "date": "Wednesday December 02, 2026",
                        "slots": [
                            "07:00-07:30",
                            "07:30-08:00"
                        ]
                    }
                ]
            }
        ],
        "courts": [
            {
                "court_id": 1051,
                "is_privilege": 0,
                "no_slots": 2,
                "discount": 0,
                "discount_amount": "0.00",
                "per_slot_amt": "50.00",
                "amount": "100.00",
                "discounted_amount": "100.00",
                "slots": [
                    {
                        "date": "Wednesday December 02, 2026",
                        "slots": [
                            "09:00-09:30",
                            "09:30-10:00"
                        ]
                    }
                ]
            }
        ],
        "booking_total_before_referral": "100.00",
        "booking_total_after_referral": "100.00",
        "paid_amount": "0.00",
        "total_amount_after_waitlist": "200.00",
        "balance_amount_to_pay": "200.00"
    }
}''';
      final response = BookingCheckoutDetailsResponse.fromJson(jsonDecode(jsonStr));
      expect(response.success, isTrue);
      final data = response.data!;
      expect(data.bookingId, 447);
      expect(data.hasWaitingSlots, isTrue);
      expect(data.club?.currency, 'CAD');
      expect(data.club?.name, 'montreal club branch');
      expect(data.courts.length, 1);
      expect(data.courts.first.normalizedDateSlots.length, 1);
      expect(data.courts.first.normalizedDateSlots.first.slots.length, 2);
      expect(data.waitingSlots.length, 1);
      expect(data.waitingSlots.first.normalizedDateSlots.length, 1);
      expect(data.waitingSlots.first.normalizedDateSlots.first.slots.length, 2);
      expect(data.totalBeforeReferralValue, 100.0);
      expect(data.totalAmountAfterWaitlistValue, 200.0);
      expect(data.balanceAmountToPayValue, 200.0);
    });

    test('2. Booking 448 - Full day booking with waiting slots', () {
      const jsonStr = '''{
    "success": true,
    "data": {
        "booking_id": 448,
        "billing_methods": {
            "30_minutes": 50,
            "hour": 100,
            "full_day": 2000,
            "full_week": 10000,
            "full_month": 25000
        },
        "discount_for_referral": "0.00",
        "discount_for_referral_in_percent": "0.00",
        "japan_consumption_tax_in_percent": "0.00",
        "japan_consumption_tax": "0.00",
        "has_waiting_slots": true,
        "waiting_slots_message": "Once the waiting is clear, you can pay for waitlisted slots.",
        "club": {
            "id": 599,
            "name": "montreal club branch",
            "currency": "CAD"
        },
        "waiting_slots": [
            {
                "court_id": 1051,
                "is_privilege": 0,
                "no_slots": 2,
                "discount": 0,
                "discount_amount": "0.00",
                "per_slot_amt": "2000.00",
                "amount": "100.00",
                "discounted_amount": "100.00",
                "slots": [
                    {
                        "date": "Wednesday December 02, 2026",
                        "slots": [
                            "07:00-07:30",
                            "07:30-08:00"
                        ]
                    }
                ]
            }
        ],
        "courts": [
            {
                "court_id": 1051,
                "is_privilege": 0,
                "no_slots": 22,
                "discount": 0,
                "discount_amount": "0.00",
                "per_slot_amt": "2000.00",
                "amount": "2000.00",
                "discounted_amount": "2000.00",
                "slots": [
                    {
                        "date": "Wednesday December 02, 2026",
                        "slots": [
                            "08:00-08:30", "08:30-09:00", "09:00-09:30", "09:30-10:00",
                            "10:00-10:30", "10:30-11:00", "11:00-11:30", "11:30-12:00",
                            "12:00-12:30", "12:30-13:00", "13:00-13:30", "13:30-14:00",
                            "14:00-14:30", "14:30-15:00", "15:00-15:30", "15:30-16:00",
                            "16:00-16:30", "16:30-17:00", "17:00-17:30", "17:30-18:00",
                            "18:00-18:30", "18:30-19:00"
                        ]
                    }
                ]
            }
        ],
        "booking_total_before_referral": "2000.00",
        "booking_total_after_referral": "2000.00",
        "paid_amount": "0.00",
        "total_amount_after_waitlist": "1200.00",
        "balance_amount_to_pay": "1200.00"
    }
}''';
      final response = BookingCheckoutDetailsResponse.fromJson(jsonDecode(jsonStr));
      expect(response.success, isTrue);
      final data = response.data!;
      expect(data.bookingId, 448);
      expect(data.courts.first.noSlots, 22);
      expect(data.courts.first.effectiveAmount, 2000.0);
      expect(data.waitingSlots.first.noSlots, 2);
      expect(data.waitingSlots.first.effectiveAmount, 100.0);
    });

    test('3. Booking 449 - Full week booking type', () {
      const jsonStr = '''{
    "success": true,
    "data": {
        "booking_id": 449,
        "billing_methods": {
            "30_minutes": 50,
            "hour": 100,
            "full_day": 2000,
            "full_week": 10000,
            "full_month": 25000
        },
        "discount_for_referral": "0.00",
        "discount_for_referral_in_percent": "0.00",
        "japan_consumption_tax_in_percent": "0.00",
        "japan_consumption_tax": "0.00",
        "has_waiting_slots": true,
        "waiting_slots_message": "Once the waiting is clear, you can pay for waitlisted slots.",
        "club": {
            "id": 599,
            "name": "montreal club branch",
            "currency": "CAD"
        },
        "waiting_slots": [
            {
                "court_id": 1051,
                "is_privilege": 0,
                "no_slots": 48,
                "discount": 0,
                "discount_amount": "0.00",
                "per_slot_amt": "10000.00",
                "amount": "2400.00",
                "discounted_amount": "2400.00",
                "slots": [
                    {
                        "date": "Sunday December 06, 2026",
                        "slots": ["07:00-07:30", "07:30-08:00"]
                    },
                    {
                        "date": "Monday December 07, 2026",
                        "slots": ["07:00-07:30", "07:30-08:00"]
                    }
                ]
            }
        ],
        "courts": [
            {
                "court_id": 1051,
                "is_privilege": 0,
                "no_slots": 128,
                "discount": 0,
                "discount_amount": "0.00",
                "per_slot_amt": "10000.00",
                "amount": "6400.00",
                "discounted_amount": "6400.00",
                "slots": [
                    {
                        "date": "Tuesday December 08, 2026",
                        "slots": ["07:00-07:30", "07:30-08:00"]
                    }
                ]
            }
        ],
        "booking_total_before_referral": "6400.00",
        "booking_total_after_referral": "6400.00",
        "paid_amount": "0.00",
        "total_amount_after_waitlist": "8800.00",
        "balance_amount_to_pay": "8800.00"
    }
}''';
      final response = BookingCheckoutDetailsResponse.fromJson(jsonDecode(jsonStr));
      expect(response.success, isTrue);
      final data = response.data!;
      expect(data.bookingId, 449);
      expect(data.courts.first.noSlots, 128);
      expect(data.courts.first.effectiveAmount, 6400.0);
      expect(data.waitingSlots.first.noSlots, 48);
      expect(data.waitingSlots.first.effectiveAmount, 2400.0);
      expect(data.waitingSlots.first.normalizedDateSlots.length, 2);
    });

    test('4. Booking 450 - Full month booking type', () {
      const jsonStr = '''{
    "success": true,
    "data": {
        "booking_id": 450,
        "billing_methods": {
            "30_minutes": 50,
            "hour": 100,
            "full_day": 2000,
            "full_week": 10000,
            "full_month": 25000
        },
        "discount_for_referral": "0.00",
        "discount_for_referral_in_percent": "0.00",
        "japan_consumption_tax_in_percent": "0.00",
        "japan_consumption_tax": "0.00",
        "has_waiting_slots": true,
        "waiting_slots_message": "Once the waiting is clear, you can pay for waitlisted slots.",
        "club": {
            "id": 599,
            "name": "montreal club branch",
            "currency": "CAD"
        },
        "waiting_slots": [
            {
                "court_id": 1051,
                "is_privilege": 0,
                "no_slots": 131,
                "discount": 0,
                "discount_amount": "0.00",
                "per_slot_amt": "25000.00",
                "amount": "6550.00",
                "discounted_amount": "6550.00",
                "slots": [
                    {
                        "date": "Tuesday December 01, 2026",
                        "slots": ["07:00-07:30"]
                    }
                ]
            }
        ],
        "courts": [
            {
                "court_id": 1051,
                "is_privilege": 0,
                "no_slots": 645,
                "discount": 0,
                "discount_amount": "0.00",
                "per_slot_amt": "25000.00",
                "amount": "32250.00",
                "discounted_amount": "32250.00",
                "slots": [
                    {
                        "date": "Wednesday December 02, 2026",
                        "slots": ["08:00-08:30"]
                    }
                ]
            }
        ],
        "booking_total_before_referral": "32250.00",
        "booking_total_after_referral": "32250.00",
        "paid_amount": "0.00",
        "total_amount_after_waitlist": "38800.00",
        "balance_amount_to_pay": "38800.00"
    }
}''';
      final response = BookingCheckoutDetailsResponse.fromJson(jsonDecode(jsonStr));
      expect(response.success, isTrue);
      final data = response.data!;
      expect(data.bookingId, 450);
      expect(data.courts.first.noSlots, 645);
      expect(data.courts.first.effectiveAmount, 32250.0);
      expect(data.waitingSlots.first.noSlots, 131);
      expect(data.waitingSlots.first.effectiveAmount, 6550.0);
    });

    test('5. Booking 453 - Every week in multiple repeated slot (flat slots in waiting)', () {
      const jsonStr = '''{
    "success": true,
    "data": {
        "booking_id": 453,
        "billing_methods": {
            "30_minutes": 50,
            "hour": 100,
            "full_day": 2000,
            "full_week": 10000,
            "full_month": 25000
        },
        "discount_for_referral": "0.00",
        "discount_for_referral_in_percent": "0.00",
        "japan_consumption_tax_in_percent": "0.00",
        "japan_consumption_tax": "0.00",
        "has_waiting_slots": true,
        "waiting_slots_message": "Once the waiting is clear then you can pay for waitlisted slots",
        "club": {
            "id": 599,
            "name": "montreal club branch",
            "currency": "CAD"
        },
        "waiting_slots": [
            {
                "court_id": 1051,
                "court_no": "1",
                "date": "Saturday December 26, 2026",
                "total_slots": 19,
                "per_slot_amt": "50.00",
                "discount": "0.00",
                "discount_amount": "950.00",
                "slots": [
                    "08:00-08:30", "08:30-09:00", "09:00-09:30"
                ],
                "amount": "950.00",
                "discounted_amount": "950.00"
            }
        ],
        "courts": [
            {
                "court_id": 1051,
                "is_privilege": 0,
                "no_slots": 38,
                "discount": 0,
                "discount_amount": "0.00",
                "per_slot_amt": "50.00",
                "amount": 1900,
                "discounted_amount": "1900.00",
                "slots": [
                    {
                        "date": "Saturday December 26, 2026",
                        "slots": ["08:00-08:30", "08:30-09:00"]
                    },
                    {
                        "date": "Saturday January 02, 2027",
                        "slots": ["08:00-08:30", "08:30-09:00"]
                    }
                ]
            }
        ],
        "multi_slots": [
            {
                "slot_type": "every week",
                "slot_days": "saturday",
                "start_date": "Friday December 25, 2026",
                "end_date": "Thursday January 14, 2027",
                "start_time": "08:00:00",
                "end_time": "17:30:00"
            }
        ],
        "coaches": [],
        "booking_total_before_referral": "1900.00",
        "booking_total_after_referral": "1900.00",
        "paid_amount": "0.00",
        "total_amount_after_waitlist": 0,
        "balance_amount_to_pay": "1900.00"
    }
}''';
      final response = BookingCheckoutDetailsResponse.fromJson(jsonDecode(jsonStr));
      expect(response.success, isTrue);
      final data = response.data!;
      expect(data.bookingId, 453);
      expect(data.multiSlots.length, 1);
      expect(data.multiSlots.first.slotType, 'every week');
      expect(data.multiSlots.first.slotDays, 'saturday');
      expect(data.courts.first.effectiveAmount, 1900.0);
      expect(data.courts.first.normalizedDateSlots.length, 2);

      // Verify flat slots in waiting_slots normalized correctly
      expect(data.waitingSlots.first.courtNo, '1');
      expect(data.waitingSlots.first.effectiveCourtNo, '1');
      expect(data.waitingSlots.first.displayName, 'Court 1');
      expect(data.waitingSlots.first.normalizedDateSlots.length, 1);
      expect(data.waitingSlots.first.normalizedDateSlots.first.date, 'Saturday December 26, 2026');
      expect(data.waitingSlots.first.normalizedDateSlots.first.slots.length, 3);
      expect(data.waitingSlots.first.effectiveAmount, 950.0);
    });

    test('6. Booking 452 - Everyday booking type in multiple repeated slot', () {
      const jsonStr = '''{
    "success": true,
    "data": {
        "booking_id": 452,
        "billing_methods": {
            "30_minutes": 50,
            "hour": 100,
            "full_day": 2000,
            "full_week": 10000,
            "full_month": 25000
        },
        "discount_for_referral": "0.00",
        "discount_for_referral_in_percent": "0.00",
        "japan_consumption_tax_in_percent": "0.00",
        "japan_consumption_tax": "0.00",
        "has_waiting_slots": false,
        "waiting_slots_message": null,
        "club": {
            "id": 599,
            "name": "montreal club branch",
            "currency": "CAD"
        },
        "waiting_slots": [],
        "courts": [
            {
                "court_id": 1051,
                "is_privilege": 0,
                "no_slots": 38,
                "discount": 0,
                "discount_amount": "0.00",
                "per_slot_amt": "50.00",
                "amount": 1900,
                "discounted_amount": "1900.00",
                "slots": [
                    {
                        "date": "Wednesday December 16, 2026",
                        "slots": ["08:00-08:30"]
                    },
                    {
                        "date": "Thursday December 17, 2026",
                        "slots": ["08:00-08:30"]
                    }
                ]
            }
        ],
        "multi_slots": [
            {
                "slot_type": "everyday",
                "slot_days": "sunday,monday,tuesday,wednesday,thursday,friday,saturday",
                "start_date": "Wednesday December 16, 2026",
                "end_date": "Thursday December 17, 2026",
                "start_time": "08:00:00",
                "end_time": "17:30:00"
            }
        ],
        "coaches": [],
        "booking_total_before_referral": "1900.00",
        "booking_total_after_referral": "1900.00",
        "paid_amount": "0.00",
        "total_amount_after_waitlist": 0,
        "balance_amount_to_pay": "1900.00"
    }
}''';
      final response = BookingCheckoutDetailsResponse.fromJson(jsonDecode(jsonStr));
      expect(response.success, isTrue);
      final data = response.data!;
      expect(data.bookingId, 452);
      expect(data.multiSlots.first.slotType, 'everyday');
      expect(data.courts.first.effectiveAmount, 1900.0);
      expect(data.courts.first.normalizedDateSlots.length, 2);
    });

    test('7. Booking 454 - Every month fixed dates booking type in multiple repeated slot', () {
      const jsonStr = '''{
    "success": true,
    "data": {
        "booking_id": 454,
        "billing_methods": {
            "30_minutes": 50,
            "hour": 100,
            "full_day": 2000,
            "full_week": 10000,
            "full_month": 25000
        },
        "discount_for_referral": "0.00",
        "discount_for_referral_in_percent": "0.00",
        "japan_consumption_tax_in_percent": "0.00",
        "japan_consumption_tax": "0.00",
        "has_waiting_slots": false,
        "waiting_slots_message": null,
        "club": {
            "id": 599,
            "name": "montreal club branch",
            "currency": "CAD"
        },
        "waiting_slots": [],
        "courts": [
            {
                "court_id": 1051,
                "is_privilege": 0,
                "no_slots": 46,
                "discount": 0,
                "discount_amount": "0.00",
                "per_slot_amt": "50.00",
                "amount": 2300,
                "discounted_amount": "2300.00",
                "slots": [
                    {
                        "date": "Monday February 01, 2027",
                        "slots": ["08:00-08:30"]
                    },
                    {
                        "date": "Tuesday February 02, 2027",
                        "slots": ["08:00-08:30"]
                    }
                ]
            }
        ],
        "multi_slots": [
            {
                "slot_type": "every month",
                "slot_days": "Monday,Tuesday",
                "start_date": "Thursday October 01, 2026",
                "end_date": "Thursday December 31, 2026",
                "start_time": "08:00:00",
                "end_time": "19:30:00"
            }
        ],
        "coaches": [],
        "booking_total_before_referral": "2300.00",
        "booking_total_after_referral": "2300.00",
        "paid_amount": "0.00",
        "total_amount_after_waitlist": 0,
        "balance_amount_to_pay": "2300.00"
    }
}''';
      final response = BookingCheckoutDetailsResponse.fromJson(jsonDecode(jsonStr));
      expect(response.success, isTrue);
      final data = response.data!;
      expect(data.bookingId, 454);
      expect(data.multiSlots.first.slotType, 'every month');
      expect(data.courts.first.effectiveAmount, 2300.0);
    });

    test('8. Booking 455 - Every month fixed days of weeks in multiple repeated slot', () {
      const jsonStr = '''{
    "success": true,
    "data": {
        "booking_id": 455,
        "billing_methods": {
            "30_minutes": 50,
            "hour": 100,
            "full_day": 2000,
            "full_week": 10000,
            "full_month": 25000
        },
        "discount_for_referral": "0.00",
        "discount_for_referral_in_percent": "0.00",
        "japan_consumption_tax_in_percent": "0.00",
        "japan_consumption_tax": "0.00",
        "has_waiting_slots": false,
        "waiting_slots_message": null,
        "club": {
            "id": 599,
            "name": "montreal club branch",
            "currency": "CAD"
        },
        "waiting_slots": [],
        "courts": [
            {
                "court_id": 1051,
                "is_privilege": 0,
                "no_slots": 230,
                "discount": 0,
                "discount_amount": "0.00",
                "per_slot_amt": "50.00",
                "amount": 11500,
                "discounted_amount": "11500.00",
                "slots": [
                    {
                        "date": "Monday November 02, 2026",
                        "slots": ["08:00-08:30"]
                    },
                    {
                        "date": "Tuesday November 10, 2026",
                        "slots": ["08:00-08:30"]
                    }
                ]
            }
        ],
        "multi_slots": [
            {
                "slot_type": "every month",
                "slot_days": "Monday,Tuesday,Saturday,Wednesday,Thursday,Monday,Tuesday,Saturday,Wednesday,Thursday",
                "start_date": "Thursday October 01, 2026",
                "end_date": "Thursday December 31, 2026",
                "start_time": "08:00:00",
                "end_time": "19:30:00"
            }
        ],
        "coaches": [],
        "booking_total_before_referral": "11500.00",
        "booking_total_after_referral": "11500.00",
        "paid_amount": "0.00",
        "total_amount_after_waitlist": 0,
        "balance_amount_to_pay": "11500.00"
    }
}''';
      final response = BookingCheckoutDetailsResponse.fromJson(jsonDecode(jsonStr));
      expect(response.success, isTrue);
      final data = response.data!;
      expect(data.bookingId, 455);
      expect(data.multiSlots.first.slotType, 'every month');
      expect(data.courts.first.effectiveAmount, 11500.0);
    });

    test('9. Booking 352 - Full coach details parsing and CoachInfo mapping', () {
      const jsonStr = '''{
    "success": true,
    "data": {
        "booking_id": 352,
        "discount_for_referral": "0.00",
        "discount_for_referral_in_percent": "0.00",
        "billing_methods": {
            "30_minutes": "50.00",
            "hour": "100.00",
            "full_day": "2000.00",
            "full_week": "10000.00",
            "full_month": "25000.00"
        },
        "japan_consumption_tax_in_percent": "0.00",
        "japan_consumption_tax": "0.00",
        "has_waiting_slots": false,
        "waiting_slots_message": null,
        "club": {
            "id": 599,
            "name": "montreal club branch",
            "currency": "CAD"
        },
        "multi_slots": [],
        "courts": [
            {
                "court_id": 1051,
                "court_no": "1",
                "is_privilege": 0,
                "no_slots": 2,
                "per_slot_amt": "50.00",
                "amount": "100.00",
                "discount": "0.00",
                "discount_amount": "0.00",
                "total_amt": "100.00",
                "slots": [
                    {
                        "date": "2026-10-16",
                        "slots": [
                            "1200_1230",
                            "1230_1300"
                        ]
                    }
                ]
            }
        ],
        "waiting_slots": [],
        "cancelled_slots": [],
        "coaches": [
            {
                "id": 199,
                "name": "Samantha Clark",
                "email": "shirish.moon775+coachSaCl@gmail.com",
                "image_url": "https://example.com/coach.webp",
                "rating": 4.5,
                "reviews_count": 3,
                "gender_preference": ["Male"],
                "specialization": ["Football"],
                "experience": ["National Level Coach"],
                "certification": [
                    {
                        "name": "National Level Coach",
                        "file_name": "6ac62928abae7-thudarum.webp",
                        "url": "https://example.com/cert.webp"
                    }
                ],
                "language": ["English"],
                "availability": [
                    {"day": "Monday", "start_time": "07:00", "end_time": "20:00"},
                    {"day": "Tuesday", "start_time": "07:00", "end_time": "16:00"}
                ],
                "distance": "5 Km",
                "hourly_rate": 10,
                "session_rate": 10,
                "hourly_session_rate": "10.00",
                "currency": "CAD",
                "coach_id": 199,
                "coach_name": "Samantha Clark",
                "30mins_session_rate": "5.00",
                "company_logo_url": "https://example.com/logo.webp"
            }
        ],
        "booking_total_before_referral": "156.00",
        "booking_total_after_referral": "156.00",
        "paid_amount": "156.00",
        "total_amount_after_waitlist": "156.00",
        "balance_amount_to_pay": "0.00"
    }
}''';
      final response = BookingCheckoutDetailsResponse.fromJson(jsonDecode(jsonStr));
      expect(response.success, isTrue);
      final data = response.data!;
      expect(data.bookingId, 352);
      expect(data.courts.first.totalAmt, '100.00');
      expect(data.cancelledSlots, isEmpty);
      expect(data.coaches.length, 1);

      final coach = data.coaches.first;
      expect(coach.id, 199);
      expect(coach.coachId, 199);
      expect(coach.name, 'Samantha Clark');
      expect(coach.email, 'shirish.moon775+coachSaCl@gmail.com');
      expect(coach.rating, 4.5);
      expect(coach.reviewsCount, 3);
      expect(coach.formattedGenderPreference, 'Male');
      expect(coach.formattedSpecialization, 'Football');
      expect(coach.formattedExperience, 'National Level Coach');
      expect(coach.formattedCertification, 'National Level Coach');
      expect(coach.primaryCertificationUrl, 'https://example.com/cert.webp');
      expect(coach.formattedLanguage, 'English');
      expect(
        coach.formattedAvailability,
        'Monday: 07:00 - 20:00, Tuesday: 07:00 - 16:00',
      );
      expect(coach.distance, '5 Km');
      expect(coach.hourlyRate, 10.0);
      expect(coach.sessionRate, 10.0);
      expect(coach.hourlySessionRate, '10.00');
      expect(coach.thirtyMinSessionRate, 5.0);
      expect(coach.currency, 'CAD');
      expect(coach.formattedHourlyRate, 'CAD 10.00');

      final coachInfo = CoachInfo.fromBookingCoach(coach);
      expect(coachInfo.id, 199);
      expect(coachInfo.name, 'Samantha Clark');
      expect(coachInfo.email, 'shirish.moon775+coachSaCl@gmail.com');
      expect(coachInfo.imageUrl, 'https://example.com/coach.webp');
      expect(coachInfo.rating, 4.5);
      expect(coachInfo.reviewsCount, 3);
      expect(coachInfo.genderPreference, 'Male');
      expect(coachInfo.specialization, 'Football');
      expect(coachInfo.experience, 'National Level Coach');
      expect(coachInfo.certification, 'National Level Coach');
      expect(coachInfo.certificationUrl, 'https://example.com/cert.webp');
      expect(coachInfo.language, 'English');
      expect(
        coachInfo.availability,
        'Monday: 07:00 - 20:00, Tuesday: 07:00 - 16:00',
      );
      expect(coachInfo.distance, '5 Km');
      expect(coachInfo.hourlyRate, 'CAD 10.00');
    });

    test('10. Booking details URL appends show_more_details=1 for deep link', () {
      expect(
        ApiEndpoints.getBookingDetailsUrl('406'),
        endsWith('/bookings/406'),
      );
      expect(
        ApiEndpoints.getBookingDetailsUrl('406', showMoreDetails: true),
        endsWith('/bookings/406?show_more_details=1'),
      );
    });

    test('11. Booking 406 - show_more_details=1 full payload parsing without crash', () {
      const jsonStr = '''{
    "success": true,
    "data": {
        "booking_id": 406,
        "discount_for_referral": "0.00",
        "discount_for_referral_in_percent": "0.00",
        "billing_methods": {
            "30_minutes": "50.00",
            "hour": "100.00",
            "full_day": "2000.00",
            "full_week": "10000.00",
            "full_month": "25000.00"
        },
        "japan_consumption_tax_in_percent": "0.00",
        "japan_consumption_tax": "0.00",
        "has_waiting_slots": true,
        "waiting_slots_message": "Once the waiting is clear, you can pay for waitlisted slots.",
        "club": {
            "id": 599,
            "name": "montreal club branch",
            "currency": "CAD",
            "rating": 4.5,
            "address": {
                "city": "Montreal",
                "state": "Quebec"
            }
        },
        "multi_slots": [],
        "courts": [],
        "waiting_slots": [
            {
                "court_id": 1051,
                "court_no": "1",
                "is_privilege": 0,
                "no_slots": 2,
                "discount": "0.00",
                "discount_amount": "0.00",
                "per_slot_amt": "50.00",
                "amount": "100.00",
                "discounted_amount": "100.00",
                "slots": [
                    {
                        "date": "2026-10-24",
                        "payment_deadline": "2026-10-24 05:00:00",
                        "slots": ["0900_0930"]
                    },
                    {
                        "date": "2026-10-24",
                        "payment_deadline": "2026-10-24 05:30:00",
                        "slots": ["0930_1000"]
                    }
                ]
            }
        ],
        "cancelled_slots": [
            {
                "date": "2026-10-24",
                "payment_deadline": "2026-10-24 05:00:00",
                "slots": ["0900_0930"],
                "reason": "Payment cutoff time has passed."
            }
        ],
        "coaches": [],
        "booking_total_before_referral": "0.00",
        "booking_total_after_referral": "0.00",
        "paid_amount": "0.00",
        "total_amount_after_waitlist": "100.00",
        "balance_amount_to_pay": "100.00",
        "no_guest_inviting": 0,
        "share_url": "https://stg-sports-admin.sekai-ichi.com/booking/406",
        "club_rating": 4.5,
        "booking_as_role": "club",
        "status": "waiting",
        "attendance_status": null,
        "can_check_in": false,
        "first_slot_start": null,
        "booking_type": "single_slot",
        "sport_type": {"id": 31, "name": "Football"},
        "requested_players": [
            {"id": 1083, "name": "Christopher Brown", "image_url": ""},
            {"id": 1075, "name": "James Wilson", "image_url": ""}
        ],
        "players": [
            {"name": "Player 1"},
            {"name": "Player 2"}
        ],
        "reserved_by": {"name": "Ethan Anderson"},
        "booking_as": "Owner",
        "teams": [
            {
                "id": 604,
                "team": "Team 1",
                "court_id": 1051,
                "players": [
                    {"id": 1112, "name": "Player 1"}
                ]
            }
        ]
    }
}''';
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      final response = BookingCheckoutDetailsResponse.fromJson(decoded);
      expect(response.success, isTrue);
      final data = response.data!;
      expect(data.bookingId, 406);
      expect(data.club?.rating, 4.5);
      expect(data.club?.address?.city, 'Montreal');
      expect(data.club?.address?.state, 'Quebec');
      expect(data.waitingSlots.first.dateSlots.first.paymentDeadline, '2026-10-24 05:00:00');
      expect(data.cancelledSlots.length, 1);
      expect(data.cancelledSlots.first.reason, 'Payment cutoff time has passed.');
      expect(data.sportType?.name, 'Football');
      expect(data.reservedBy?.name, 'Ethan Anderson');
      expect(data.requestedPlayers?.length, 2);
      expect(data.players.length, 2);
      expect(data.teams?.length, 1);
      expect(data.status, 'waiting');
      expect(data.bookingAsRole, 'club');
      expect(data.bookingType, 'single_slot');
      expect(data.shareUrl, 'https://stg-sports-admin.sekai-ichi.com/booking/406');

      // Ensure BookingModel.fromJson also safely parses partial club/reserved_by
      final bookingModel = BookingModel.fromJson(
        decoded['data'] as Map<String, dynamic>,
      );
      expect(bookingModel.reservedBy.name, 'Ethan Anderson');
      expect(bookingModel.reservedBy.email, '');
      expect(bookingModel.club.address.city, 'Montreal');
    });
  });
}
