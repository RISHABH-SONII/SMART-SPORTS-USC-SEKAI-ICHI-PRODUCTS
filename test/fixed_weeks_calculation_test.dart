import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Fixed Weeks calculation includes overflow to 1st week of next month when month lacks 5th occurrence', () {
    // Port of the logic inside _parseBookingsFromPayload
    List<DateTime> calculateTargetDates({
      required String startDate,
      required String endDate,
      required Map<String, dynamic> fixedWeeks,
    }) {
      final List<DateTime> targetDates = [];

      DateTime? parseMonthStr(String? dateStr, {bool isEnd = false}) {
        if (dateStr == null || dateStr.isEmpty) return null;
        final parts = dateStr.split('-');
        if (parts.length == 2) {
          final year = int.tryParse(parts[0]);
          final month = int.tryParse(parts[1]);
          if (year != null && month != null) {
            if (isEnd) {
              return DateTime(year, month + 1, 0);
            } else {
              return DateTime(year, month, 1);
            }
          }
        }
        try {
          return DateTime.parse(dateStr);
        } catch (_) {
          return null;
        }
      }

      final startMonth = parseMonthStr(startDate);
      final endMonth = parseMonthStr(endDate, isEnd: true);

      if (startMonth != null && endMonth != null) {
        DateTime currentMonth = DateTime(startMonth.year, startMonth.month, 1);
        final limitMonth = DateTime(endMonth.year, endMonth.month, 1);

        while (currentMonth.isBefore(limitMonth) || currentMonth.isAtSameMomentAs(limitMonth)) {
          final year = currentMonth.year;
          final month = currentMonth.month;
          final lastDay = DateTime(year, month + 1, 0).day;
          final Map<int, int> weekdayCounts = {};

          for (int d = 1; d <= lastDay; d++) {
            final date = DateTime(year, month, d);
            final weekday = date.weekday;
            final dayNamesMap = {
              1: 'monday',
              2: 'tuesday',
              3: 'wednesday',
              4: 'thursday',
              5: 'friday',
              6: 'saturday',
              7: 'sunday',
            };
            final dayName = dayNamesMap[weekday]!;
            weekdayCounts[weekday] = (weekdayCounts[weekday] ?? 0) + 1;
            final occIndex = weekdayCounts[weekday]!;

            final weekList = fixedWeeks[occIndex.toString()] ??
                fixedWeeks[occIndex] ??
                fixedWeeks['week_$occIndex'] ??
                fixedWeeks['week $occIndex'] ??
                fixedWeeks['${occIndex}st Week'] ??
                fixedWeeks['${occIndex}nd Week'] ??
                fixedWeeks['${occIndex}rd Week'] ??
                fixedWeeks['${occIndex}th Week'];

            bool isSelected = false;
            if (weekList is List) {
              final lowerWeekList = weekList.map((e) => e.toString().toLowerCase().trim()).toList();
              if (lowerWeekList.contains(dayName)) {
                isSelected = true;
              }
            }

            if (!isSelected && occIndex == 1) {
              final prevMonthDate = DateTime(year, month - 1, 1);
              final startMonthDate = DateTime(startMonth.year, startMonth.month, 1);
              if (!prevMonthDate.isBefore(startMonthDate)) {
                int prevOccs = 0;
                final lastDayOfPrevMonth = DateTime(year, month, 0).day;
                for (int pd = 1; pd <= lastDayOfPrevMonth; pd++) {
                  if (DateTime(year, month - 1, pd).weekday == weekday) {
                    prevOccs++;
                  }
                }
                if (prevOccs == 4) {
                  final prevWeek5List = fixedWeeks['5'] ??
                      fixedWeeks[5] ??
                      fixedWeeks['week_5'] ??
                      fixedWeeks['week 5'] ??
                      fixedWeeks['5th Week'];
                  if (prevWeek5List is List) {
                    final lowerPrevWeek5List = prevWeek5List.map((e) => e.toString().toLowerCase().trim()).toList();
                    if (lowerPrevWeek5List.contains(dayName)) {
                      isSelected = true;
                    }
                  }
                }
              }
            }

            if (isSelected) {
              if (!date.isBefore(startMonth) && !date.isAfter(endMonth)) {
                targetDates.add(date);
              }
            }
          }
          currentMonth = DateTime(year, month + 1, 1);
        }
      }

      return targetDates;
    }

    // Run test case for Sept 2026 to Oct 2026
    final targetDates = calculateTargetDates(
      startDate: '2026-09',
      endDate: '2026-10',
      fixedWeeks: {
        '1': ['sunday'],
        '2': ['monday'],
        '3': ['tuesday'],
        '4': ['wednesday'],
        '5': ['thursday'],
      },
    );

    expect(targetDates, contains(DateTime(2026, 9, 6)));
    expect(targetDates, contains(DateTime(2026, 9, 14)));
    expect(targetDates, contains(DateTime(2026, 9, 15)));
    expect(targetDates, contains(DateTime(2026, 9, 23)));
    expect(targetDates, contains(DateTime(2026, 10, 1))); // This is the key overflow date!
    expect(targetDates, contains(DateTime(2026, 10, 4)));
    expect(targetDates, contains(DateTime(2026, 10, 12)));
    expect(targetDates, contains(DateTime(2026, 10, 20)));
    expect(targetDates, contains(DateTime(2026, 10, 28)));
    expect(targetDates, contains(DateTime(2026, 10, 29)));
  });
}
