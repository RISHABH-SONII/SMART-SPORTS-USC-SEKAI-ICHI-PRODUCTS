import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/repository/site_settings_repository.dart';
import 'package:smart_sports/core/services/payment_settings_service.dart';
import 'package:smart_sports/core/services/storage_service.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

class AppDateFormatOption {
  final String format;
  final String label;
  final String example;
  final String dartPattern;

  const AppDateFormatOption({
    required this.format,
    required this.label,
    required this.example,
    required this.dartPattern,
  });
}

class AppDateUtils {
  static const String defaultFormatString = 'dd-mm-yyyy';

  /// The 9 standard date formats provided by the platform.
  static const List<AppDateFormatOption> availableFormats = [
    AppDateFormatOption(
      // format: 'DAY MONTH dd, YYYY',
      format: 'DD MM d, yy',
      label: 'DAY MONTH dd, YYYY',
      example: 'Saturday October 24, 2026',
      dartPattern: 'EEEE MMMM dd, yyyy',
    ),
    AppDateFormatOption(
      format: 'dd-mm-yyyy',
      label: 'dd-mm-yyyy',
      example: '24-10-2026',
      dartPattern: 'dd-MM-yyyy',
    ),
    AppDateFormatOption(
      format: 'dd/mm/yyyy',
      label: 'dd/mm/yyyy',
      example: '24/10/2026',
      dartPattern: 'dd/MM/yyyy',
    ),
    AppDateFormatOption(
      format: 'mm-dd-yyyy',
      label: 'mm-dd-yyyy',
      example: '10-24-2026',
      dartPattern: 'MM-dd-yyyy',
    ),
    AppDateFormatOption(
      format: 'mm/dd/yyyy',
      label: 'mm/dd/yyyy',
      example: '10/24/2026',
      dartPattern: 'MM/dd/yyyy',
    ),
    AppDateFormatOption(
      format: 'yyyy-mm-dd',
      label: 'yyyy-mm-dd',
      example: '2026-10-24',
      dartPattern: 'yyyy-MM-dd',
    ),
    AppDateFormatOption(
      format: 'yyyy/mm/dd',
      label: 'yyyy/mm/dd',
      example: '2026/10/24',
      dartPattern: 'yyyy/MM/dd',
    ),
    AppDateFormatOption(
      format: 'yyyy-dd-mm',
      label: 'yyyy-dd-mm',
      example: '2026-24-10',
      dartPattern: 'yyyy-dd-MM',
    ),
    AppDateFormatOption(
      format: 'yyyy/dd/mm',
      label: 'yyyy/dd/mm',
      example: '2026/24/10',
      dartPattern: 'yyyy/dd/MM',
    ),
  ];

  /// Finds a matching option from the available 9 formats (case-insensitive).
  static AppDateFormatOption? findOption(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim().toLowerCase();

    for (final opt in availableFormats) {
      if (opt.format.toLowerCase() == trimmed || opt.label.toLowerCase() == trimmed) {
        return opt;
      }
    }

    // Check uppercase or alias variations (e.g. jQuery Datepicker "DD MM d, yy")
    final normalized = trimmed.replaceAll(RegExp(r'[,.\s]+'), ' ').trim();
    if ((normalized.contains('day') && normalized.contains('month')) ||
        normalized == 'dd mm d yy' ||
        normalized == 'dd mm dd yy' ||
        normalized == 'dd mm d yyyy' ||
        normalized == 'dd mm dd yyyy' ||
        normalized == 'dd mm d y' ||
        normalized == 'dd mm dd y' ||
        normalized == 'dd mm d' ||
        normalized == 'day month dd yyyy') {
      return availableFormats[0];
    }

    return null;
  }

  /// Returns the default format string if the provided raw string is null or empty.
  static String defaultFormatDate(DateTime date) {
    return DateFormat('dd-MM-yyyy').format(date);
  }

  /// Returns the human-readable UI label (e.g. 'DAY MONTH dd, YYYY' for 'DD MM d, yy').
  static String getDisplayLabel(String? raw) {
    if (raw == null || raw.trim().isEmpty) return defaultFormatString;
    final opt = findOption(raw);
    return opt?.label ?? raw.trim();
  }

  /// Returns the API format string to send to backend (e.g. 'DD MM d, yy' for 'DAY MONTH dd, YYYY').
  static String getApiFormat(String? raw) {
    if (raw == null || raw.trim().isEmpty) return defaultFormatString;
    final opt = findOption(raw);
    return opt?.format ?? raw.trim();
  }

  /// Converts any raw date format string to a safe, valid Dart [DateFormat] pattern.
  static String toDartPattern(String? rawFormat) {
    if (rawFormat == null || rawFormat.trim().isEmpty) {
      return 'dd-MM-yyyy';
    }

    final trimmed = rawFormat.trim();
    final lower = trimmed.toLowerCase();

    // 1. Check if it matches one of the 9 canonical options
    final matched = findOption(trimmed);
    if (matched != null) {
      return matched.dartPattern;
    }

    // 2. Direct normalized check for jQuery / Web format
    final normalized = lower.replaceAll(RegExp(r'[,.\s]+'), ' ').trim();
    if (normalized == 'dd mm d yy' ||
        normalized == 'dd mm dd yy' ||
        normalized == 'dd mm d yyyy' ||
        normalized == 'dd mm dd yyyy' ||
        (normalized.contains('day') && normalized.contains('month'))) {
      return 'EEEE MMMM dd, yyyy';
    }

    // 3. Legacy / alias support
    switch (lower) {
      case 'dd mm d, yy':
      case 'dd mm dd, yy':
      case 'dd mm d, yyyy':
      case 'dd mm dd, yyyy':
      case 'day month dd, yyyy':
        return 'EEEE MMMM dd, yyyy';
      case 'dd-mmm-yyyy':
        return 'dd-MMM-yyyy';
      case 'mmm-dd-yyyy':
        return 'MMM-dd-yyyy';
      case 'yyyy-mmm-dd':
        return 'yyyy-MMM-dd';
      case 'd-m-y':
      case 'dd-mm-yy':
        return 'dd-MM-yyyy';
      case 'm-d-y':
      case 'mm-dd-yy':
        return 'MM-dd-yyyy';
      case 'yy-mm-dd':
        return 'yyyy-MM-dd';
      case 'yy/mm/dd':
        return 'yyyy/MM/dd';
      case 'yy-dd-mm':
        return 'yyyy-dd-MM';
      case 'yy/dd/mm':
        return 'yyyy/dd/MM';
      default:
        return sanitizeFormat(trimmed);
    }
  }

  /// Sanitizes a raw format string from the API for Dart's intl DateFormat.
  /// Converts 'YYYY' to 'yyyy', 'DD' to 'dd', and date-only 'mm' to 'MM'.
  static String sanitizeFormat(String rawFormat) {
    if (rawFormat.trim().isEmpty) return 'dd-MM-yyyy';

    final matched = findOption(rawFormat);
    if (matched != null) {
      return matched.dartPattern;
    }

    final lower = rawFormat.trim().toLowerCase();
    final normalized = lower.replaceAll(RegExp(r'[,.\s]+'), ' ').trim();
    if (normalized == 'dd mm d yy' ||
        normalized == 'dd mm dd yy' ||
        normalized == 'dd mm d yyyy' ||
        normalized == 'dd mm dd yyyy' ||
        (normalized.contains('day') && normalized.contains('month'))) {
      return 'EEEE MMMM dd, yyyy';
    }

    String result = rawFormat
        .trim()
        .replaceAll('YYYY', 'yyyy')
        .replaceAll('YY', 'yy')
        .replaceAll('DD', 'dd')
        .replaceAll('D', 'd')
        .replaceAll('Y', 'y');

    if (!result.contains('HH') && !result.contains('hh') && !result.contains('ss')) {
      result = result.replaceAll('mm', 'MM');
    }

    return result;
  }

  /// Parses a date string. If [formatOrPattern] is provided, attempts to parse using that pattern first.
  /// If not provided or if parsing fails, it attempts to parse strictly using all 9 canonical formats,
  /// then ISO-8601, and finally common fallback patterns.
  static DateTime? parseDate(String? raw, [String? formatOrPattern]) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();

    // 1. If a format or pattern was provided, try it first
    if (formatOrPattern != null && formatOrPattern.trim().isNotEmpty) {
      final pattern = toDartPattern(formatOrPattern);
      try {
        return DateFormat(pattern).parseStrict(trimmed);
      } catch (_) {
        try {
          return DateFormat(pattern).parse(trimmed);
        } catch (_) {}
      }
    }

    // 2. Try each of the 9 canonical format patterns strictly
    for (final opt in availableFormats) {
      try {
        return DateFormat(opt.dartPattern).parseStrict(trimmed);
      } catch (_) {}
    }

    // 3. Try standard ISO-8601 strictly (verifying month didn't roll over)
    try {
      final dt = DateTime.parse(trimmed);
      final isoMatch = RegExp(r'^\d{4}-(\d{2})-(\d{2})').firstMatch(trimmed);
      if (isoMatch != null) {
        final m = int.tryParse(isoMatch.group(1)!);
        if (m != null && m <= 12 && dt.month == m) {
          return dt;
        }
      } else {
        return dt;
      }
    } catch (_) {}

    // 4. Try additional common patterns (legacy / dots / full day names)
    const extraPatterns = [
      'EEEE MMMM dd, yyyy',
      'EEEE MMMM d, yyyy',
      'dd-MMM-yyyy',
      'MMM-dd-yyyy',
      'yyyy.MM.dd',
      'dd.MM.yyyy',
      'MM.dd.yyyy',
    ];
    for (final p in extraPatterns) {
      try {
        return DateFormat(p).parseStrict(trimmed);
      } catch (_) {}
    }

    // 5. If it contains whitespace or 'T', try parsing only the date portion
    if (trimmed.contains(' ') || trimmed.contains('T')) {
      final datePart = trimmed.split(RegExp(r'[ T]')).first.trim();
      if (datePart.isNotEmpty && datePart != trimmed) {
        final parsedDatePart = parseDate(datePart, formatOrPattern);
        if (parsedDatePart != null) {
          return parsedDatePart;
        }
      }
    }

    return null;
  }

  /// Formats a DateTime using a specific format option or dart pattern.
  static String formatDate(
    DateTime? date, [
    String? formatOrPattern,
    String fallback = '-',
  ]) {
    if (date == null) return fallback;
    try {
      final pattern = toDartPattern(formatOrPattern);
      return DateFormat(pattern).format(date);
    } catch (_) {
      return DateFormat('yyyy-MM-dd').format(date);
    }
  }

  /// Retrieves the global date format from Site Settings or User Profile.
  static String getDartDateFormat(WidgetRef ref) {
    // Priority 1: Current User Profile format
    final userFormat =
        ref.read(currentUserProvider)?.defaultDateFormat ??
        ref.read(authStateProvider).user?.defaultDateFormat;

    // Priority 2: Site Settings format
    final siteFormat = ref.read(paymentSettingsServiceProvider).value?.defaultDateFormat;

    final rawFormat = userFormat ?? siteFormat ?? defaultFormatString;

    return toDartPattern(rawFormat);
  }

  /// Resolves the initial default date format to prefill registration or sign-up forms.
  /// Checks User Profile -> paymentSettingsServiceProvider -> Site Settings Cache -> API.
  static Future<String> getInitialDateFormat([WidgetRef? ref]) async {
    // 1. User profile (if already authenticated)
    if (ref != null) {
      final userFormat =
          ref.read(currentUserProvider)?.defaultDateFormat ??
          ref.read(authStateProvider).user?.defaultDateFormat;
      if (userFormat != null && userFormat.trim().isNotEmpty) {
        return userFormat.trim();
      }

      // 2. Active Site Settings Provider
      final siteSettings = ref.read(paymentSettingsServiceProvider).value;
      if (siteSettings?.defaultDateFormat != null &&
          siteSettings!.defaultDateFormat!.trim().isNotEmpty) {
        return siteSettings.defaultDateFormat!.trim();
      }
    }

    // 3. Site Settings Cache in Local Storage
    try {
      final storage = StorageService();
      final cachedJson = await storage.getString('site_settings_cache');
      if (cachedJson != null && cachedJson.isNotEmpty) {
        final decoded = jsonDecode(cachedJson);
        if (decoded is Map<String, dynamic>) {
          final fmt = decoded['default_date_format']?.toString();
          if (fmt != null && fmt.trim().isNotEmpty) {
            return fmt.trim();
          }
        }
      }
    } catch (_) {}

    // 4. Fallback to API directly
    try {
      final repo = SiteSettingsRepository();
      final res = await repo.fetchSiteSettings();
      final fmt = res.data.defaultDateFormat;
      if (fmt != null && fmt.trim().isNotEmpty) {
        return fmt.trim();
      }
    } catch (_) {}

    return defaultFormatString;
  }

  /// Formats a DateTime using the global sanitized format.
  static String formatGlobalDate(WidgetRef ref, DateTime? date, {String fallback = '-'}) {
    if (date == null) return fallback;
    try {
      final fmt = getDartDateFormat(ref);
      return DateFormat(fmt).format(date);
    } catch (_) {
      return DateFormat('yyyy-MM-dd').format(date);
    }
  }

  /// Formats a date string using the global sanitized format.
  static String formatGlobalDateString(
    WidgetRef ref,
    String? dateStr, {
    String fallback = '-',
  }) {
    if (dateStr == null || dateStr.trim().isEmpty) return fallback;
    try {
      final date = parseDate(dateStr);
      if (date != null) {
        final fmt = getDartDateFormat(ref);
        return DateFormat(fmt).format(date);
      }
      return dateStr;
    } catch (_) {
      return dateStr;
    }
  }

  /// Shows the standard bottom sheet allowing the user to pick one of the 9 date formats.
  static Future<String?> showDateFormatSelectionSheet({
    required BuildContext context,
    required String? currentFormat,
    Color? primaryColor,
  }) async {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.75,
          ),
          decoration: BoxDecoration(
            gradient: AppTheme.onboardingCardGradient,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Pull-down handle indicator
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Select Date Format',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.6),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF1E293B)),
                          onPressed: () => Navigator.pop(ctx),
                          padding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: Colors.white.withValues(alpha: 0.5)),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
                    itemCount: availableFormats.length,
                    itemBuilder: (context, index) {
                      final item = availableFormats[index];
                      final isSelected =
                          currentFormat != null &&
                          (currentFormat.trim().toLowerCase() ==
                                  item.format.toLowerCase() ||
                              (findOption(currentFormat)?.format == item.format));

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          gradient: isSelected ? AppTheme.activeTabGradient : null,
                          color: isSelected ? null : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? const Color(0xFF22284F) : Colors.white,
                            width: isSelected ? 1.2 : 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isSelected
                                  ? const Color(0xFF22284F).withValues(alpha: 0.25)
                                  : Colors.black.withValues(alpha: 0.04),
                              blurRadius: isSelected ? 8 : 4,
                              offset: Offset(0, isSelected ? 3 : 2),
                            ),
                          ],
                        ),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          title: Text(
                            item.label,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                              color: isSelected ? Colors.white : const Color(0xFF1E293B),
                            ),
                          ),
                          subtitle: Text(
                            item.example,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: isSelected
                                  ? Colors.white.withValues(alpha: 0.85)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(Icons.check_circle_rounded, color: Colors.white, size: 22)
                              : const Icon(Icons.circle_outlined, color: Color(0xFF94A3B8), size: 22),
                          onTap: () {
                            Navigator.pop(ctx, item.format);
                          },
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Formats day names to Title Case (e.g., 'tuesday' -> 'Tuesday', 'national holidays' -> 'National Holidays')
  static String formatDayName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return trimmed;
    final lower = trimmed.toLowerCase();
    switch (lower) {
      case 'monday':
        return 'Monday';
      case 'tuesday':
        return 'Tuesday';
      case 'wednesday':
        return 'Wednesday';
      case 'thursday':
        return 'Thursday';
      case 'friday':
        return 'Friday';
      case 'saturday':
        return 'Saturday';
      case 'sunday':
        return 'Sunday';
      case 'weekend':
        return 'Weekend';
      default:
        return trimmed
            .split(' ')
            .map((word) {
              if (word.isEmpty) return word;
              return word[0].toUpperCase() + word.substring(1).toLowerCase();
            })
            .join(' ');
    }
  }

  /// Returns sort priority: Monday (1) to Sunday (7), then Weekend (8), Holidays (9), others (10)
  static int getDaySortOrder(String name) {
    final lower = name.trim().toLowerCase();
    if (lower.startsWith('mon')) return 1;
    if (lower.startsWith('tue')) return 2;
    if (lower.startsWith('wed')) return 3;
    if (lower.startsWith('thu')) return 4;
    if (lower.startsWith('fri')) return 5;
    if (lower.startsWith('sat')) return 6;
    if (lower.startsWith('sun')) return 7;
    if (lower.contains('weekend')) return 8;
    if (lower.contains('holiday') || lower.contains('national')) return 9;
    return 10;
  }

  /// Sorts a list of day names from Monday to Sunday, then Weekend and Holidays
  static List<String> sortDayNames(Iterable<String> days) {
    final list = days.map(formatDayName).toSet().toList();
    list.sort((a, b) {
      final orderA = getDaySortOrder(a);
      final orderB = getDaySortOrder(b);
      if (orderA != orderB) {
        return orderA.compareTo(orderB);
      }
      return a.compareTo(b);
    });
    return list;
  }

  /// Sorts and normalizes a list of [MstClubDay] objects from Monday to Sunday, then Weekend and Holidays
  static List<MstClubDay> sortClubDays(List<MstClubDay> rawDays) {
    final normalized = rawDays.map((d) {
      return MstClubDay(
        id: d.id,
        name: formatDayName(d.name),
        isActive: d.isActive,
        isDeleted: d.isDeleted,
        createdAt: d.createdAt,
        updatedAt: d.updatedAt,
      );
    }).toList();

    normalized.sort((a, b) {
      final orderA = getDaySortOrder(a.name);
      final orderB = getDaySortOrder(b.name);
      if (orderA != orderB) {
        return orderA.compareTo(orderB);
      }
      return a.name.compareTo(b.name);
    });

    return normalized;
  }

  /// Default list of week days and holidays in sequence
  static const List<String> defaultDaysList = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
    'Weekend',
    'National Holidays',
  ];
}
