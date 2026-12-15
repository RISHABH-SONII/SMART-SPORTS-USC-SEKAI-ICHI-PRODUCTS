import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';

void main() {
  group('AppDateUtils - 9 Canonical Formats', () {
    final testDate = DateTime(2026, 10, 24);

    final expectedMap = <String, String>{
      'DAY MONTH dd, YYYY': 'Saturday October 24, 2026',
      'dd-mm-yyyy': '24-10-2026',
      'dd/mm/yyyy': '24/10/2026',
      'mm-dd-yyyy': '10-24-2026',
      'mm/dd/yyyy': '10/24/2026',
      'yyyy-mm-dd': '2026-10-24',
      'yyyy/mm/dd': '2026/10/24',
      'yyyy-dd-mm': '2026-24-10',
      'yyyy/dd/mm': '2026/24/10',
    };

    test('Contains exactly the 9 required formats with matching examples', () {
      expect(AppDateUtils.availableFormats.length, equals(9));

      for (final entry in expectedMap.entries) {
        final option = AppDateUtils.findOption(entry.key);
        expect(option, isNotNull, reason: 'Option should exist for ${entry.key}');
        expect(option!.example, equals(entry.value),
            reason: 'Example for ${entry.key} should match');
      }
    });

    test('toDartPattern converts all 9 canonical formats correctly', () {
      expect(AppDateUtils.toDartPattern('DAY MONTH dd, YYYY'),
          equals('EEEE MMMM dd, yyyy'));
      expect(AppDateUtils.toDartPattern('dd-mm-yyyy'), equals('dd-MM-yyyy'));
      expect(AppDateUtils.toDartPattern('dd/mm/yyyy'), equals('dd/MM/yyyy'));
      expect(AppDateUtils.toDartPattern('mm-dd-yyyy'), equals('MM-dd-yyyy'));
      expect(AppDateUtils.toDartPattern('mm/dd/yyyy'), equals('MM/dd/yyyy'));
      expect(AppDateUtils.toDartPattern('yyyy-mm-dd'), equals('yyyy-MM-dd'));
      expect(AppDateUtils.toDartPattern('yyyy/mm/dd'), equals('yyyy/MM/dd'));
      expect(AppDateUtils.toDartPattern('yyyy-dd-mm'), equals('yyyy-dd-MM'));
      expect(AppDateUtils.toDartPattern('yyyy/dd/mm'), equals('yyyy/dd/MM'));
    });

    test('formatDate formats DateTime into exact strings for all 9 formats', () {
      for (final entry in expectedMap.entries) {
        final formatted = AppDateUtils.formatDate(testDate, entry.key);
        expect(formatted, equals(entry.value),
            reason: 'Formatting $testDate with ${entry.key} should produce ${entry.value}');
      }
    });

    test('parseDate cleanly parses all 9 formatted date strings back to DateTime', () {
      for (final entry in expectedMap.entries) {
        final parsed = AppDateUtils.parseDate(entry.value, entry.key);
        expect(parsed, isNotNull,
            reason: 'Failed to parse "${entry.value}" using format "${entry.key}"');
        expect(parsed!.year, equals(2026));
        expect(parsed.month, equals(10));
        expect(parsed.day, equals(24));
      }
    });

    test('parseDate auto-detects formats without explicit pattern argument', () {
      for (final entry in expectedMap.entries) {
        final parsed = AppDateUtils.parseDate(entry.value);
        expect(parsed, isNotNull,
            reason: 'Auto-detection failed for "${entry.value}"');
        expect(parsed!.year, equals(2026));
        expect(parsed.month, equals(10));
        expect(parsed.day, equals(24));
      }
    });

    test('sanitizeFormat converts legacy and custom strings safely', () {
      expect(AppDateUtils.sanitizeFormat('DD-MM-YYYY'), equals('dd-MM-yyyy'));
      expect(AppDateUtils.sanitizeFormat('YYYY/MM/DD'), equals('yyyy/MM/dd'));
      expect(AppDateUtils.sanitizeFormat('DAY MONTH dd, YYYY'),
          equals('EEEE MMMM dd, yyyy'));
    });
  });
}
