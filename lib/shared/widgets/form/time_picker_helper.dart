import 'package:flutter/material.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

/// Helper function to display the styled Material Time Picker dialog matching the app theme.
Future<TimeOfDay?> showAppTimePicker({
  required BuildContext context,
  TimeOfDay? initialTime,
  Color? primaryColor,
  bool use24HourFormat = false,
}) async {
  final primaryNavy = primaryColor ?? AppTheme.onboardingActiveNavy;

  return showTimePicker(
    context: context,
    initialTime: initialTime ?? TimeOfDay.now(),
    builder: (BuildContext context, Widget? child) {
      return MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(alwaysUse24HourFormat: use24HourFormat),
        child: Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryNavy,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: primaryNavy,
              secondaryContainer: const Color(0xFFE2E8F0),
              onSecondaryContainer: primaryNavy,
              tertiaryContainer: const Color(0xFFE2E8F0),
              onTertiaryContainer: primaryNavy,
            ),
            timePickerTheme: TimePickerThemeData(
              backgroundColor: Colors.white,
              hourMinuteColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return primaryNavy;
                }
                return const Color(0xFFF1F5F9);
              }),
              hourMinuteTextColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }
                return primaryNavy;
              }),
              dayPeriodColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return primaryNavy;
                }
                return const Color(0xFFF1F5F9);
              }),
              dayPeriodTextColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }
                return primaryNavy;
              }),
              dayPeriodBorderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              dialBackgroundColor: const Color(0xFFF1F5F9),
              dialHandColor: primaryNavy,
              dialTextColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }
                return primaryNavy;
              }),
              entryModeIconColor: primaryNavy,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: primaryNavy,
                textStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
          ),
          child: child!,
        ),
      );
    },
  );
}
