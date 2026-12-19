import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/bookings/models/booking_checkout_details_response_model.dart';

void main() {
  group('PaymentDetailsScreen Data Parsing Verification for all 8 API Responses', () {
    Map<String, dynamic> parsePayload(Map<String, dynamic> responsePayload) {
      final checkoutResponse =
          BookingCheckoutDetailsResponse.fromJson(responsePayload);
      final model = checkoutResponse.data;

      final Map<String, List<Map<String, dynamic>>> grouped = {};
      final rateMultiplier = 1.0;

      // 1. Process Courts
      for (final court in model?.courts ?? <BookingCheckoutCourtModel>[]) {
        final totalCourtSlots = court.computedSlotsCount;
        final courtTotalAmt = court.effectiveAmount * rateMultiplier;
        final perSlotAmt = court.effectivePerSlotAmt * rateMultiplier;
        final discountPercent = court.effectiveDiscount;
        final discountAmt = court.effectiveDiscountAmount * rateMultiplier;

        final normalizedSlots = court.normalizedDateSlots;
        for (final dateSlot in normalizedSlots) {
          final dateStr = dateSlot.date;
          if (!grouped.containsKey(dateStr)) {
            grouped[dateStr] = [];
          }
          final dateSlotsCount = dateSlot.slots.length;
          final itemTotal = (totalCourtSlots > 0 && courtTotalAmt > 0)
              ? (dateSlotsCount / totalCourtSlots) * courtTotalAmt
              : (perSlotAmt * (dateSlotsCount > 0 ? dateSlotsCount : 1));
          final itemPrice = dateSlotsCount > 0
              ? (itemTotal / dateSlotsCount)
              : (perSlotAmt > 0 ? perSlotAmt : itemTotal);
          final itemDiscountAmt = (totalCourtSlots > 0 && discountAmt > 0)
              ? (dateSlotsCount / totalCourtSlots) * discountAmt
              : 0.0;

          grouped[dateStr]!.add({
            'court_id': court.courtId,
            'court_no': court.effectiveCourtNo,
            'name': court.displayName,
            'price': itemPrice,
            'slots': dateSlotsCount > 0 ? dateSlotsCount : totalCourtSlots,
            'total': itemTotal,
            'discount': discountPercent,
            'discount_amt': itemDiscountAmt,
            'isWaiting': false,
          });
        }
      }

      // 2. Process Waiting Slots
      for (final court in model?.waitingSlots ?? <BookingCheckoutCourtModel>[]) {
        final totalCourtSlots = court.computedSlotsCount;
        final courtTotalAmt = court.effectiveAmount * rateMultiplier;
        final perSlotAmt = court.effectivePerSlotAmt * rateMultiplier;
        final discountPercent = court.effectiveDiscount;
        final discountAmt = court.effectiveDiscountAmount * rateMultiplier;

        final normalizedSlots = court.normalizedDateSlots;
        for (final dateSlot in normalizedSlots) {
          final dateStr = dateSlot.date;
          if (!grouped.containsKey(dateStr)) {
            grouped[dateStr] = [];
          }
          final dateSlotsCount = dateSlot.slots.length;
          final itemTotal = (totalCourtSlots > 0 && courtTotalAmt > 0)
              ? (dateSlotsCount / totalCourtSlots) * courtTotalAmt
              : (perSlotAmt * (dateSlotsCount > 0 ? dateSlotsCount : 1));
          final itemPrice = dateSlotsCount > 0
              ? (itemTotal / dateSlotsCount)
              : (perSlotAmt > 0 ? perSlotAmt : itemTotal);
          final itemDiscountAmt = (totalCourtSlots > 0 && discountAmt > 0)
              ? (dateSlotsCount / totalCourtSlots) * discountAmt
              : 0.0;

          grouped[dateStr]!.add({
            'court_id': court.courtId,
            'court_no': court.effectiveCourtNo,
            'name': court.displayName,
            'price': itemPrice,
            'slots': dateSlotsCount > 0 ? dateSlotsCount : totalCourtSlots,
            'total': itemTotal,
            'discount': discountPercent,
            'discount_amt': itemDiscountAmt,
            'isWaiting': true,
          });
        }
      }

      final List<Map<String, dynamic>> dynamicBookings = [];
      int globalIndex = 0;
      double availableTotal = 0.0;
      double waitingTotal = 0.0;

      grouped.forEach((date, items) {
        final List<Map<String, dynamic>> itemsWithIndex = [];
        for (var item in items) {
          if (item['isWaiting'] == true) {
            waitingTotal += (item['total'] as num).toDouble();
          } else {
            availableTotal += (item['total'] as num).toDouble();
          }
          itemsWithIndex.add({...item, 'globalIndex': globalIndex++});
        }
        dynamicBookings.add({'date': date, 'items': itemsWithIndex});
      });

      return {
        'dynamicBookings': dynamicBookings,
        'itemCount': globalIndex,
        'availableTotal': availableTotal,
        'waitingTotal': waitingTotal,
        'hasWaiting': model?.hasWaitingSlots ?? false,
      };
    }

    test('Booking 447 calculates available 100.0 and waiting 100.0', () {
      final jsonMap = {
        "success": true,
        "data": {
          "booking_id": 447,
          "has_waiting_slots": true,
          "waiting_slots": [
            {
              "court_id": 1051,
              "amount": "100.00",
              "per_slot_amt": "50.00",
              "slots": [
                {
                  "date": "Wednesday December 02, 2026",
                  "slots": ["07:00-07:30", "07:30-08:00"]
                }
              ]
            }
          ],
          "courts": [
            {
              "court_id": 1051,
              "amount": "100.00",
              "per_slot_amt": "50.00",
              "slots": [
                {
                  "date": "Wednesday December 02, 2026",
                  "slots": ["09:00-09:30", "09:30-10:00"]
                }
              ]
            }
          ]
        }
      };

      final result = parsePayload(jsonMap);
      expect(result['itemCount'], 2);
      expect(result['availableTotal'], 100.0);
      expect(result['waitingTotal'], 100.0);
      expect(result['hasWaiting'], isTrue);
    });

    test('Booking 448 full day calculates available 2000.0 and waiting 100.0', () {
      final jsonMap = {
        "success": true,
        "data": {
          "booking_id": 448,
          "has_waiting_slots": true,
          "waiting_slots": [
            {
              "court_id": 1051,
              "amount": "100.00",
              "no_slots": 2,
              "slots": [
                {
                  "date": "Wednesday December 02, 2026",
                  "slots": ["07:00-07:30", "07:30-08:00"]
                }
              ]
            }
          ],
          "courts": [
            {
              "court_id": 1051,
              "amount": "2000.00",
              "no_slots": 2,
              "slots": [
                {
                  "date": "Wednesday December 02, 2026",
                  "slots": ["08:00-08:30", "08:30-09:00"]
                }
              ]
            }
          ]
        }
      };

      final result = parsePayload(jsonMap);
      expect(result['itemCount'], 2);
      expect(result['availableTotal'], 2000.0);
      expect(result['waitingTotal'], 100.0);
    });

    test('Booking 453 flat waiting slots calculates available 1900.0 and waiting 950.0', () {
      final jsonMap = {
        "success": true,
        "data": {
          "booking_id": 453,
          "has_waiting_slots": true,
          "waiting_slots": [
            {
              "court_id": 1051,
              "court_no": "1",
              "date": "Saturday December 26, 2026",
              "total_slots": 2,
              "amount": "950.00",
              "slots": ["08:00-08:30", "08:30-09:00"]
            }
          ],
          "courts": [
            {
              "court_id": 1051,
              "total_slots": 4,
              "amount": 1900,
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
          ]
        }
      };

      final result = parsePayload(jsonMap);
      expect(result['availableTotal'], 1900.0);
      expect(result['waitingTotal'], 950.0);
      final List bookings = result['dynamicBookings'] as List;
      expect(bookings.length, 2); // Two distinct dates
      expect(bookings.first['date'], 'Saturday December 26, 2026');
      expect((bookings.first['items'] as List).length, 2); // 1 available, 1 waiting
      expect(bookings.last['date'], 'Saturday January 02, 2027');
      expect((bookings.last['items'] as List).length, 1); // 1 available
    });
  });
}
