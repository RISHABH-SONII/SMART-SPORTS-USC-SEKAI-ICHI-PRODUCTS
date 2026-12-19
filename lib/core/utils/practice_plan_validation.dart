import 'package:flutter/material.dart';

/// Shared validation helper for Practice Plan day & time ranges.
/// Allows multiple practice plans on the same day as long as their
/// [start, end) time ranges do not overlap.
class PracticePlanValidation {
  /// Converts a `TimeOfDay` or `'HH:mm'` string into minutes since midnight.
  static int? toMinutes(dynamic value) {
    if (value == null) return null;
    if (value is TimeOfDay) {
      return value.hour * 60 + value.minute;
    }
    final str = value.toString().trim();
    if (str.isEmpty || str.toLowerCase() == 'null') return null;
    final parts = str.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0].trim());
    final m = int.tryParse(parts[1].trim());
    if (h == null || m == null) return null;
    if (h < 0 || h > 23 || m < 0 || m > 59) return null;
    return h * 60 + m;
  }

  static String? _readDay(Map plan) {
    final raw = plan['practice_day'] ?? plan['practiceDays'] ?? plan['day'];
    final s = raw?.toString().trim();
    return (s != null && s.isNotEmpty && s.toLowerCase() != 'null') ? s : null;
  }

  static int? _readStart(Map plan) =>
      toMinutes(plan['practice_start_time'] ?? plan['startTime']);

  static int? _readEnd(Map plan) =>
      toMinutes(plan['practice_end_time'] ?? plan['endTime']);

  static String _formatMinutes(int totalMinutes) {
    final h = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final m = (totalMinutes % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Validates prerequisites before opening the time picker for a plan.
  /// - Requires [day] to be selected before picking start or end time.
  /// - Requires [startTime] to be selected before picking end time.
  static String? validateBeforePickingTime({
    required String? day,
    required dynamic startTime,
    required dynamic endTime,
    required bool isStartTime,
  }) {
    if (day == null || day.trim().isEmpty || day.trim().toLowerCase() == 'null') {
      return 'Please select a practice day first.';
    }
    if (!isStartTime) {
      final startMin = toMinutes(startTime);
      final endMin = toMinutes(endTime);
      final startUnset = startMin == null || (startMin == 0 && (endMin == null || endMin == 0));
      if (startUnset) {
        return 'Please select the start time first.';
      }
    }
    return null;
  }

  /// Validates a candidate `(day, startTime, endTime)` for [planIndex] against
  /// all other plans in [allPlans].
  ///
  /// Returns `null` if valid, or a user-facing error message if:
  /// - `endTime <= startTime` (when both are set), or
  /// - the time range (or single chosen time) overlaps another plan on the same day.
  static String? validateCandidate({
    required List<Map<String, dynamic>> allPlans,
    required int planIndex,
    required String? day,
    required dynamic startTime,
    required dynamic endTime,
  }) {
    int? startMin = toMinutes(startTime);
    int? endMin = toMinutes(endTime);

    // Treat untouched default placeholder "00:00" as unselected.
    if (startMin == 0 && endMin == 0) {
      startMin = null;
      endMin = null;
    } else if (startMin != null && startMin > 0 && endMin == 0) {
      endMin = null;
    }

    if (startMin != null && endMin != null && endMin <= startMin) {
      return 'End time must be after start time.';
    }

    final normalizedDay = day?.trim().toLowerCase();
    if (normalizedDay == null || normalizedDay.isEmpty) {
      return null;
    }

    for (int i = 0; i < allPlans.length; i++) {
      if (i == planIndex) continue;
      final other = allPlans[i];
      final otherDay = _readDay(other)?.toLowerCase();
      if (otherDay != normalizedDay) continue;

      final oStart = _readStart(other);
      final oEnd = _readEnd(other);
      if (oStart == null || oEnd == null) continue;
      if (oStart == 0 && oEnd == 0) continue;

      if (startMin != null && endMin != null) {
        if (startMin < oEnd && oStart < endMin) {
          return 'This time overlaps with another practice plan on $day '
              '(${_formatMinutes(oStart)} - ${_formatMinutes(oEnd)}).';
        }
      } else if (startMin != null) {
        if (startMin >= oStart && startMin < oEnd) {
          return 'Start time falls inside an existing practice plan on $day '
              '(${_formatMinutes(oStart)} - ${_formatMinutes(oEnd)}).';
        }
      } else if (endMin != null) {
        if (endMin > oStart && endMin <= oEnd) {
          return 'End time falls inside an existing practice plan on $day '
              '(${_formatMinutes(oStart)} - ${_formatMinutes(oEnd)}).';
        }
      }
    }

    return null;
  }
}

