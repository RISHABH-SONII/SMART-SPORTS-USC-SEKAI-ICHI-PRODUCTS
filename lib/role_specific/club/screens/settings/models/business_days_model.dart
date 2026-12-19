import '../../../../../core/utils/app_date_utils.dart';

class NationalHolidayItem {
  final String holidayDate;
  final String holidayName;

  const NationalHolidayItem({
    required this.holidayDate,
    required this.holidayName,
  });

  static String normalizeApiDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(trimmed)) {
      return trimmed;
    }
    final parsed = AppDateUtils.parseDate(trimmed);
    if (parsed != null) {
      final y = parsed.year.toString().padLeft(4, '0');
      final m = parsed.month.toString().padLeft(2, '0');
      final d = parsed.day.toString().padLeft(2, '0');
      return '$y-$m-$d';
    }
    return trimmed;
  }

  factory NationalHolidayItem.fromJson(Map<String, dynamic> json) {
    return NationalHolidayItem(
      holidayDate: normalizeApiDate(json['holiday_date']?.toString() ?? ''),
      holidayName: json['holiday_name']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'holiday_date': normalizeApiDate(holidayDate),
        'holiday_name': holidayName,
      };

  NationalHolidayItem copyWith({
    String? holidayDate,
    String? holidayName,
  }) {
    return NationalHolidayItem(
      holidayDate: holidayDate ?? this.holidayDate,
      holidayName: holidayName ?? this.holidayName,
    );
  }
}

class CourtClosedDayItem {
  final String dayName;
  final int isClosed;

  const CourtClosedDayItem({
    required this.dayName,
    required this.isClosed,
  });

  factory CourtClosedDayItem.fromJson(Map<String, dynamic> json) {
    final rawClosed = json['is_closed'];
    final int closedValue = rawClosed is int
        ? rawClosed
        : (rawClosed is num
            ? rawClosed.toInt()
            : (rawClosed == true || rawClosed?.toString() == '1' ? 1 : 0));

    return CourtClosedDayItem(
      dayName: json['day_name']?.toString().trim() ?? '',
      isClosed: closedValue,
    );
  }

  Map<String, dynamic> toJson() => {
        'day_name': dayName,
        'is_closed': isClosed,
      };

  CourtClosedDayItem copyWith({String? dayName, int? isClosed}) {
    return CourtClosedDayItem(
      dayName: dayName ?? this.dayName,
      isClosed: isClosed ?? this.isClosed,
    );
  }
}

class BusinessDaysModel {
  final List<String> allDays;
  final List<String> weekdays;
  final List<String> weekends;
  final List<NationalHolidayItem> listOfNationalHolidays;
  final List<CourtClosedDayItem> courtClosed;

  const BusinessDaysModel({
    this.allDays = const [],
    this.weekdays = const [],
    this.weekends = const [],
    this.listOfNationalHolidays = const [],
    this.courtClosed = const [],
  });

  factory BusinessDaysModel.fromJson(Map<String, dynamic> json) {
    List<String> parseStringList(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .map((e) => e?.toString().trim() ?? '')
          .where((s) => s.isNotEmpty)
          .toList();
    }

    final holidays = <NationalHolidayItem>[];
    final rawHolidays = json['list_of_national_holidays'];
    if (rawHolidays is List) {
      for (final item in rawHolidays) {
        if (item is Map) {
          holidays.add(
            NationalHolidayItem.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final closedDays = <CourtClosedDayItem>[];
    final rawClosed = json['court_closed'];
    if (rawClosed is List) {
      for (final item in rawClosed) {
        if (item is Map) {
          final parsed = CourtClosedDayItem.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (parsed.dayName.isNotEmpty) {
            closedDays.add(parsed);
          }
        }
      }
    }

    return BusinessDaysModel(
      allDays: parseStringList(json['all_days']),
      weekdays: parseStringList(json['weekdays']),
      weekends: parseStringList(json['weekends']),
      listOfNationalHolidays: holidays,
      courtClosed: closedDays,
    );
  }

  BusinessDaysModel copyWith({
    List<String>? allDays,
    List<String>? weekdays,
    List<String>? weekends,
    List<NationalHolidayItem>? listOfNationalHolidays,
    List<CourtClosedDayItem>? courtClosed,
  }) {
    return BusinessDaysModel(
      allDays: allDays ?? this.allDays,
      weekdays: weekdays ?? this.weekdays,
      weekends: weekends ?? this.weekends,
      listOfNationalHolidays:
          listOfNationalHolidays ?? this.listOfNationalHolidays,
      courtClosed: courtClosed ?? this.courtClosed,
    );
  }

  Map<String, dynamic> toUpdateJson() {
    final closedByDay = <String, int>{
      for (final item in courtClosed) item.dayName: item.isClosed,
    };
    final orderedDays = <String>[
      ...allDays,
      for (final item in courtClosed)
        if (!allDays.contains(item.dayName)) item.dayName,
      if (!allDays.contains('National Holiday') &&
          !closedByDay.containsKey('National Holiday'))
        'National Holiday',
    ];

    return {
      'weekdays': weekdays,
      'weekends': weekends,
      'list_of_national_holidays':
          listOfNationalHolidays.map((e) => e.toJson()).toList(),
      'court_closed': orderedDays
          .map(
            (day) => {
              'day_name': day,
              'is_closed': closedByDay[day] ?? 0,
            },
          )
          .toList(),
    };
  }

  bool hasSameSettings(BusinessDaysModel other) {
    final weekSetA = weekdays.toSet();
    final weekSetB = other.weekdays.toSet();
    if (weekSetA.length != weekSetB.length || !weekSetA.containsAll(weekSetB)) {
      return false;
    }

    final endSetA = weekends.toSet();
    final endSetB = other.weekends.toSet();
    if (endSetA.length != endSetB.length || !endSetA.containsAll(endSetB)) {
      return false;
    }

    if (listOfNationalHolidays.length != other.listOfNationalHolidays.length) {
      return false;
    }
    for (var i = 0; i < listOfNationalHolidays.length; i++) {
      final a = listOfNationalHolidays[i];
      final b = other.listOfNationalHolidays[i];
      if (a.holidayDate != b.holidayDate || a.holidayName != b.holidayName) {
        return false;
      }
    }

    final closedA = <String, int>{
      for (final item in courtClosed) item.dayName: item.isClosed,
    };
    final closedB = <String, int>{
      for (final item in other.courtClosed) item.dayName: item.isClosed,
    };
    final keys = <String>{...closedA.keys, ...closedB.keys};
    for (final key in keys) {
      if ((closedA[key] ?? 0) != (closedB[key] ?? 0)) {
        return false;
      }
    }

    return true;
  }
}
