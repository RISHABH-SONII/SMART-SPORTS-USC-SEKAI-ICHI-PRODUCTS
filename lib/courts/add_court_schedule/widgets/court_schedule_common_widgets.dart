import 'package:flutter/material.dart';

import 'court_schedule_colors.dart';

class CourtScheduleCommon {
  static InputDecoration inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      labelStyle: const TextStyle(color: CourtScheduleColors.greyText),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: CourtScheduleColors.borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: CourtScheduleColors.borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: CourtScheduleColors.primaryBlue,
          width: 1.3,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  static BoxDecoration innerBoxDecoration() {
    return BoxDecoration(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: CourtScheduleColors.borderColor),
    );
  }

  static Widget subHeader({
    required String title,
    required IconData icon,
  }) {
    return Row(
      children: [
        Icon(icon, color: CourtScheduleColors.primaryBlue, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: CourtScheduleColors.darkText,
          ),
        ),
      ],
    );
  }

  static Widget checkboxTile({
    required bool value,
    required String title,
    required ValueChanged<bool?> onChanged,
  }) {
    return CheckboxListTile(
      value: value,
      dense: true,
      contentPadding: EdgeInsets.zero,
      activeColor: CourtScheduleColors.primaryBlue,
      title: Text(
        title,
        style: const TextStyle(
          color: CourtScheduleColors.darkText,
          fontWeight: FontWeight.w600,
        ),
      ),
      onChanged: onChanged,
    );
  }

  static Widget sportIcon(String sportName) {
    final name = sportName.toLowerCase().trim();

    if (name.contains("basket")) {
      return const Text("🏀", style: TextStyle(fontSize: 30));
    } else if (name.contains("foot")) {
      return const Text("⚽", style: TextStyle(fontSize: 30));
    } else if (name.contains("tennis")) {
      return const Text("🎾", style: TextStyle(fontSize: 30));
    } else if (name.contains("cricket")) {
      return const Text("🏏", style: TextStyle(fontSize: 30));
    } else if (name.contains("badminton")) {
      return const Text("🏸", style: TextStyle(fontSize: 30));
    }

    return const Icon(
      Icons.sports,
      size: 30,
      color: CourtScheduleColors.primaryBlue,
    );
  }
}