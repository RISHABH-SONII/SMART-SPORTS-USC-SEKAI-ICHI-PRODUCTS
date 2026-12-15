import 'package:flutter/material.dart';

/// Standard 30-minute interval times for sports/court slots (from 00:00 to 24:00)
const List<String> kStandardSlotTimes = [
  '00:00',
  '00:30',
  '01:00',
  '01:30',
  '02:00',
  '02:30',
  '03:00',
  '03:30',
  '04:00',
  '04:30',
  '05:00',
  '05:30',
  '06:00',
  '06:30',
  '07:00',
  '07:30',
  '08:00',
  '08:30',
  '09:00',
  '09:30',
  '10:00',
  '10:30',
  '11:00',
  '11:30',
  '12:00',
  '12:30',
  '13:00',
  '13:30',
  '14:00',
  '14:30',
  '15:00',
  '15:30',
  '16:00',
  '16:30',
  '17:00',
  '17:30',
  '18:00',
  '18:30',
  '19:00',
  '19:30',
  '20:00',
  '20:30',
  '21:00',
  '21:30',
  '22:00',
  '22:30',
  '23:00',
  '23:30',
  '24:00',
];

/// Helper to display a bottom sheet modal restricting time selection strictly to
/// standard 30-minute interval slot patterns (e.g., 08:00, 08:30, 12:00, 12:30).
/// Prevents selecting arbitrary minutes (e.g., 08:01, 08:05, 08:15).
Future<TimeOfDay?> showSlotTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  String title = 'Select Slot Time',
  TimeOfDay? minTime,
  TimeOfDay? maxTime,
  bool minInclusive = true,
  bool maxInclusive = true,
  Color? primaryColor,
  String? hintText,
}) async {
  String toStr(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  final resultStr = await showSlotTimeStringPicker(
    context: context,
    initialTime: toStr(initialTime),
    title: title,
    minTime: minTime != null ? toStr(minTime) : null,
    maxTime: maxTime != null ? toStr(maxTime) : null,
    minInclusive: minInclusive,
    maxInclusive: maxInclusive,
    primaryColor: primaryColor,
    hintText: hintText,
  );

  if (resultStr == null) return null;

  final parts = resultStr.split(':');
  if (parts.length < 2) return null;
  final hour = int.tryParse(parts[0]) ?? 0;
  final minute = int.tryParse(parts[1]) ?? 0;

  if (hour >= 24) {
    return const TimeOfDay(hour: 0, minute: 0);
  }
  return TimeOfDay(hour: hour, minute: minute);
}

/// String-based slot time picker sheet (e.g. '08:00', '08:30')
Future<String?> showSlotTimeStringPicker({
  required BuildContext context,
  required String initialTime,
  String title = 'Select Time',
  String? minTime,
  String? maxTime,
  bool minInclusive = true,
  bool maxInclusive = true,
  Color? primaryColor,
  String? hintText,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _SlotTimePickerSheet(
      initialTime: initialTime,
      title: title,
      minTime: minTime,
      maxTime: maxTime,
      minInclusive: minInclusive,
      maxInclusive: maxInclusive,
      primaryColor: primaryColor,
      hintText: hintText,
    ),
  );
}

class _SlotTimePickerSheet extends StatefulWidget {
  const _SlotTimePickerSheet({
    required this.initialTime,
    required this.title,
    this.minTime,
    this.maxTime,
    this.minInclusive = true,
    this.maxInclusive = true,
    this.primaryColor,
    this.hintText,
  });

  final String initialTime;
  final String title;
  final String? minTime;
  final String? maxTime;
  final bool minInclusive;
  final bool maxInclusive;
  final Color? primaryColor;
  final String? hintText;

  @override
  State<_SlotTimePickerSheet> createState() => _SlotTimePickerSheetState();
}

class _SlotTimePickerSheetState extends State<_SlotTimePickerSheet> {
  late String _selectedTime;

  @override
  void initState() {
    super.initState();
    _selectedTime = _normalizeToSlotInterval(widget.initialTime);

    // Auto-clamp if initial time is empty or disabled by constraints
    if (_selectedTime.isEmpty || _isTimeDisabled(_selectedTime)) {
      final validSlots = kStandardSlotTimes
          .where((s) => !_isTimeDisabled(s))
          .toList();
      if (validSlots.isNotEmpty) {
        final curM = _toMinutes(_selectedTime);
        final maxM = widget.maxTime != null ? _toMinutes(widget.maxTime!) : -1;
        if (curM > 0 && maxM >= 0 && curM > maxM) {
          _selectedTime = validSlots.last;
        } else {
          _selectedTime = validSlots.first;
        }
      } else {
        _selectedTime = '08:00';
      }
    }
  }

  /// Strictly snaps any given time to the nearest 30-minute slot interval (:00 or :30).
  /// This prevents arbitrary minutes like 08:01, 08:05, 08:15 from being entered.
  String _normalizeToSlotInterval(String raw) {
    if (raw.trim().isEmpty) return '08:00';
    final parts = raw.split(':');
    if (parts.length < 2) return '08:00';

    int hour = int.tryParse(parts[0]) ?? 8;
    int minute = int.tryParse(parts[1]) ?? 0;

    if (hour >= 24) return '24:00';

    // Snap to nearest 30-minute boundary
    if (minute < 15) {
      minute = 0;
    } else if (minute < 45) {
      minute = 30;
    } else {
      minute = 0;
      hour = (hour + 1) % 24;
    }

    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  int _toMinutes(String t) {
    final parts = t.trim().split(':');
    if (parts.length < 2) return -1;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return h * 60 + m;
  }

  bool _isTimeDisabled(String time) {
    final targetM = _toMinutes(time);
    if (targetM < 0) return false;

    // Check minTime
    if (widget.minTime != null && widget.minTime!.trim().isNotEmpty) {
      final minM = _toMinutes(widget.minTime!);
      if (minM >= 0) {
        if (widget.minInclusive) {
          if (targetM < minM) return true;
        } else {
          if (targetM <= minM) return true;
        }
      }
    }

    // Check maxTime
    if (widget.maxTime != null && widget.maxTime!.trim().isNotEmpty) {
      final maxM = _toMinutes(widget.maxTime!);
      if (maxM >= 0) {
        if (widget.maxInclusive) {
          if (targetM > maxM) return true;
        } else {
          if (targetM >= maxM) return true;
        }
      }
    }

    return false;
  }

  String _formatPreviewWithAmPm(String time24) {
    if (time24 == '24:00') return '24:00 (12:00 AM Next Day)';
    final parts = time24.split(':');
    if (parts.length < 2) return time24;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    final period = h >= 12 ? 'PM' : 'AM';
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    final mStr = m.toString().padLeft(2, '0');
    return '$time24 ($h12:$mStr $period)';
  }

  @override
  Widget build(BuildContext context) {
    final activeThemeColor = widget.primaryColor ?? const Color(0xFF22284F);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Handle Indicator
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 12),

            // Top Header: Cancel | Title & Selected Time Preview | Done Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ),

                  // Selected Time Pill Badge
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 15,
                            color: activeThemeColor,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              _formatPreviewWithAmPm(_selectedTime),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: activeThemeColor,
                                fontFamily: 'Montserrat',
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Done Button
                  ElevatedButton(
                    onPressed: _isTimeDisabled(_selectedTime)
                        ? null
                        : () => Navigator.pop(context, _selectedTime),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isTimeDisabled(_selectedTime)
                          ? const Color(0xFFCBD5E1)
                          : activeThemeColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (widget.hintText != null && widget.hintText!.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  widget.hintText!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Strictly 30-Minute Time Slots Grid (4 Columns)
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.1,
                  ),
                  itemCount: kStandardSlotTimes.length,
                  itemBuilder: (context, index) {
                    final time = kStandardSlotTimes[index];
                    final isDisabled = _isTimeDisabled(time);
                    final isSelected = time == _selectedTime;
                    final is24 = time == '24:00';

                    return InkWell(
                      onTap: isDisabled
                          ? null
                          : () {
                              setState(() {
                                _selectedTime = time;
                              });
                            },
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isDisabled
                              ? const Color(0xFFF1F5F9).withValues(alpha: 0.55)
                              : isSelected
                              ? activeThemeColor
                              : (is24
                                    ? const Color(0xFFEFF6FF)
                                    : const Color(0xFFF8FAFC)),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDisabled
                                ? const Color(0xFFE2E8F0).withValues(alpha: 0.6)
                                : isSelected
                                ? activeThemeColor
                                : (is24
                                      ? const Color(0xFF93C5FD)
                                      : const Color(0xFFCBD5E1)),
                            width: isSelected && !isDisabled ? 1.6 : 1.0,
                          ),
                          boxShadow: (isSelected && !isDisabled)
                              ? [
                                  BoxShadow(
                                    color: activeThemeColor.withValues(alpha: 0.25),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          time,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected && !isDisabled
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isDisabled
                                ? const Color(0xFF94A3B8).withValues(alpha: 0.40)
                                : isSelected
                                ? Colors.white
                                : (is24
                                      ? const Color(0xFF1D4ED8)
                                      : const Color(0xFF1E293B)),
                            fontFamily: 'Montserrat',
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
