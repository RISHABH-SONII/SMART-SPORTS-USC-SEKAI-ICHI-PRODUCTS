import 'package:flutter/material.dart';

/// Standard 30-minute interval times matching web portal (from 00:00 to 24:00)
const List<String> kCourtScheduleTimeSlots = [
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

/// Displays a sleek bottom sheet tab/grid picker for Court Schedule operational hours.
/// Enables 1-tap direct selection of 30-minute intervals from 00:00 up to 24:00.
/// Supports minTime/maxTime constraints to disable invalid out-of-range times.
Future<String?> showCourtTimePickerSheet({
  required BuildContext context,
  required String initialTime,
  String title = 'Select Time',
  String? minTime,
  String? maxTime,
  bool minInclusive = true,
  bool maxInclusive = true,
  String? hintText,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _CourtTimePickerSheet(
      initialTime: initialTime,
      title: title,
      minTime: minTime,
      maxTime: maxTime,
      minInclusive: minInclusive,
      maxInclusive: maxInclusive,
      hintText: hintText,
    ),
  );
}

class _CourtTimePickerSheet extends StatefulWidget {
  const _CourtTimePickerSheet({
    required this.initialTime,
    required this.title,
    this.minTime,
    this.maxTime,
    this.minInclusive = true,
    this.maxInclusive = true,
    this.hintText,
  });

  final String initialTime;
  final String title;
  final String? minTime;
  final String? maxTime;
  final bool minInclusive;
  final bool maxInclusive;
  final String? hintText;

  @override
  State<_CourtTimePickerSheet> createState() => _CourtTimePickerSheetState();
}

class _CourtTimePickerSheetState extends State<_CourtTimePickerSheet> {
  late String _selectedTime;

  @override
  void initState() {
    super.initState();
    _selectedTime = _normalizeTime(widget.initialTime);
    if (_selectedTime.isEmpty) {
      _selectedTime = '08:00';
    }

    // Auto-clamp if initial time is empty or disabled by constraints
    if (_selectedTime.isEmpty || _isTimeDisabled(_selectedTime)) {
      final validSlots = kCourtScheduleTimeSlots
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
        if (_selectedTime.isEmpty) _selectedTime = '08:00';
      }
    }
  }

  String _normalizeTime(String raw) {
    if (raw.trim().isEmpty) return '';
    final parts = raw.split(':');
    if (parts.length >= 2) {
      int h = int.tryParse(parts[0]) ?? 8;
      int m = int.tryParse(parts[1]) ?? 0;
      if (h >= 24) return '24:00';
      if (m < 15) {
        m = 0;
      } else if (m < 45) {
        m = 30;
      } else {
        m = 0;
        h = (h + 1) % 24;
      }
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    }
    return raw.trim();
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

  List<String> _getAllSlots() {
    return kCourtScheduleTimeSlots;
  }

  @override
  Widget build(BuildContext context) {
    const primaryNavy = Color(0xFF22284F);
    const accentBlue = Color(0xFF2563EB);

    final currentSlots = _getAllSlots();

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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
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
                        const Icon(
                          Icons.access_time_rounded,
                          size: 15,
                          color: Color(0xFF1E293B),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _selectedTime,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                            fontFamily: 'Montserrat',
                          ),
                        ),
                        if (_selectedTime == '24:00') ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: accentBlue,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'End of Day',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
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
                          : primaryNavy,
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

            const SizedBox(height: 12),

            // Time Slots Multi-Item Grid (4 Columns)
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
                  itemCount: currentSlots.length,
                  itemBuilder: (context, index) {
                    final time = currentSlots[index];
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
                              // Immediately confirm and return the selected time on 1 tap
                            },
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isDisabled
                              ? const Color(0xFFF1F5F9).withOpacity(0.55)
                              : isSelected
                              ? (is24 ? accentBlue : primaryNavy)
                              : (is24
                                    ? const Color(0xFFEFF6FF)
                                    : const Color(0xFFF8FAFC)),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDisabled
                                ? const Color(0xFFE2E8F0).withOpacity(0.6)
                                : isSelected
                                ? (is24 ? accentBlue : primaryNavy)
                                : (is24
                                      ? const Color(0xFF93C5FD)
                                      : const Color(0xFFCBD5E1)),
                            width: isSelected && !isDisabled ? 1.6 : 1.0,
                          ),
                          boxShadow: (isSelected && !isDisabled)
                              ? [
                                  BoxShadow(
                                    color: (is24 ? accentBlue : primaryNavy)
                                        .withOpacity(0.25),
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
                                ? const Color(0xFF94A3B8).withOpacity(0.40)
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
