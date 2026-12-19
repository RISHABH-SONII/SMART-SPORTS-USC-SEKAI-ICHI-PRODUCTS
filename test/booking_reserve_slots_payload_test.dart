import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  // Port of the payload cleaning logic for testing
  Map<String, dynamic> stripUiOnlyKeys(Map<String, dynamic> payload) {
    final cleanPayload = Map<String, dynamic>.from(payload);

    cleanPayload.remove('_requestDatesStr');
    cleanPayload.remove('_requestWeeksStr');
    cleanPayload.remove('_requestMonthsStr');

    final String? slotType = payload['slot_type']?.toString();
    final bool isFullSlotPayload =
        slotType == 'full_day' ||
        slotType == 'full_week' ||
        slotType == 'full_month';

    Map<String, dynamic> cleanSlotItem(Map<String, dynamic> item) {
      final copy = Map<String, dynamic>.from(item);
      if (isFullSlotPayload) {
        final allowedKeys = {
          'court_id',
          'is_privilege',
          'per_slot_amt',
          'no_guest_inviting',
        };
        copy.removeWhere((key, value) => !allowedKeys.contains(key));
      } else {
        copy.remove('court_no');
        copy.remove('isWaiting');
        copy.remove('is_waiting');
      }
      return copy;
    }

    final rawSlots = cleanPayload['selected_slotes'];

    if (rawSlots is List) {
      cleanPayload['selected_slotes'] = rawSlots
          .whereType<Map<String, dynamic>>()
          .map(cleanSlotItem)
          .toList();
    } else if (rawSlots is Map) {
      final available = rawSlots['available'];
      final waiting = rawSlots['waiting'];
      cleanPayload['selected_slotes'] = {
        'available': (available is List)
            ? available
                  .whereType<Map<String, dynamic>>()
                  .map(cleanSlotItem)
                  .toList()
            : <Map<String, dynamic>>[],
        'waiting': (waiting is List)
            ? waiting
                  .whereType<Map<String, dynamic>>()
                  .map(cleanSlotItem)
                  .toList()
            : <Map<String, dynamic>>[],
      };
    }

    return cleanPayload;
  }

  // Port of date-ranges grouping logic
  List<Map<String, String>> buildDateRanges({
    required String slotType,
    required Set<DateTime> selectedMonthlyDates,
  }) {
    final dateRanges = <Map<String, String>>[];
    if (slotType == 'full_month') {
      final Map<String, List<DateTime>> groups = {};
      for (final date in selectedMonthlyDates) {
        final key = '${date.year}-${date.month}';
        groups.putIfAbsent(key, () => []).add(date);
      }
      final sortedKeys = groups.keys.toList()
        ..sort((a, b) {
          final partsA = a.split('-');
          final partsB = b.split('-');
          final yearA = int.parse(partsA[0]);
          final monthA = int.parse(partsA[1]);
          final yearB = int.parse(partsB[0]);
          final monthB = int.parse(partsB[1]);
          if (yearA != yearB) return yearA.compareTo(yearB);
          return monthA.compareTo(monthB);
        });
      for (final key in sortedKeys) {
        final parts = key.split('-');
        final year = int.parse(parts[0]);
        final month = int.parse(parts[1]);
        final start = DateTime(year, month, 1);
        final end = DateTime(year, month + 1, 0);
        dateRanges.add({
          'start_date': DateFormat('yyyy-MM-dd').format(start),
          'end_date': DateFormat('yyyy-MM-dd').format(end),
        });
      }
    } else if (slotType == 'full_week') {
      final Map<DateTime, List<DateTime>> groups = {};
      for (final date in selectedMonthlyDates) {
        final offset = date.weekday % 7;
        final sunday = DateTime(
          date.year,
          date.month,
          date.day,
        ).subtract(Duration(days: offset));
        groups.putIfAbsent(sunday, () => []).add(date);
      }
      final sortedSundays = groups.keys.toList()..sort();
      for (final sunday in sortedSundays) {
        final weekDates = groups[sunday]!..sort();
        dateRanges.add({
          'start_date': DateFormat('yyyy-MM-dd').format(weekDates.first),
          'end_date': DateFormat('yyyy-MM-dd').format(weekDates.last),
        });
      }
    } else {
      // full_day: end_date is ""
      final sortedDates = selectedMonthlyDates.toList()..sort();
      for (final date in sortedDates) {
        dateRanges.add({
          'start_date': DateFormat('yyyy-MM-dd').format(date),
          'end_date': '',
        });
      }
    }
    return dateRanges;
  }

  group('Booking Reserve Slots Payload Helper Tests', () {
    test(
      'stripUiOnlyKeys leaves only required properties for full slot bookings',
      () {
        final payload = {
          'slot_type': 'full_day',
          'selected_slotes': [
            {
              'court_id': 1,
              'court_no': 2,
              'is_privilege': 0,
              'no_slots': 1,
              'per_slot_amt': 100,
              'total_amt': 100,
              'discount': 0.0,
              'discount_amt': 0.0,
              'no_guest_inviting': 2,
              'isWaiting': false,
              'is_waiting': false,
            },
          ],
        };

        final cleaned = stripUiOnlyKeys(payload);
        final list = cleaned['selected_slotes'] as List;
        expect(list.length, 1);
        final item = list.first as Map;
        expect(item.keys.toSet(), {
          'court_id',
          'is_privilege',
          'per_slot_amt',
          'no_guest_inviting',
        });
        expect(item['court_id'], 1);
        expect(item['per_slot_amt'], 100);
        expect(item['no_guest_inviting'], 2);
      },
    );

    test('buildDateRanges works correctly for full_day', () {
      final dates = {
        DateTime(2026, 6, 1),
        DateTime(2026, 6, 10),
        DateTime(2026, 6, 20),
      };

      final ranges = buildDateRanges(
        slotType: 'full_day',
        selectedMonthlyDates: dates,
      );

      expect(ranges, [
        {'start_date': '2026-06-01', 'end_date': ''},
        {'start_date': '2026-06-10', 'end_date': ''},
        {'start_date': '2026-06-20', 'end_date': ''},
      ]);
    });

    test('buildDateRanges works correctly for full_week', () {
      // Selected first week of June 2026 (Sun 2026-05-31 to Sat 2026-06-06)
      final week1 = List.generate(
        7,
        (i) => DateTime(2026, 5, 31).add(Duration(days: i)),
      ).toSet();
      // Selected second week of June 2026 (Sun 2026-06-07 to Sat 2026-06-13)
      final week2 = List.generate(
        7,
        (i) => DateTime(2026, 6, 7).add(Duration(days: i)),
      ).toSet();

      final dates = {...week1, ...week2};

      final ranges = buildDateRanges(
        slotType: 'full_week',
        selectedMonthlyDates: dates,
      );

      expect(ranges, [
        {'start_date': '2026-05-31', 'end_date': '2026-06-06'},
        {'start_date': '2026-06-07', 'end_date': '2026-06-13'},
      ]);
    });

    test('buildDateRanges works correctly for full_month', () {
      final dates = {
        DateTime(2026, 6, 5),
        DateTime(2026, 6, 15),
        DateTime(2026, 7, 2),
      };

      final ranges = buildDateRanges(
        slotType: 'full_month',
        selectedMonthlyDates: dates,
      );

      expect(ranges, [
        {'start_date': '2026-06-01', 'end_date': '2026-06-30'},
        {'start_date': '2026-07-01', 'end_date': '2026-07-31'},
      ]);
    });
  });
}
