// lib/core/utils/filter_format_helper.dart

import 'package:flutter/material.dart';

class FilterFormatHelper {
  static String formatApiDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  static String formatDisplayDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  static String formatApiTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  static String? nullableApiDate(DateTime? date) {
    if (date == null) return null;
    return formatApiDate(date);
  }

  static String? nullableApiTime(TimeOfDay? time) {
    if (time == null) return null;
    return formatApiTime(time);
  }
}