import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/court_schedule_ui_model.dart';

typedef PickDateCallback =
    Future<void> Function({
      required String currentValue,
      required ValueChanged<String> onSelected,
    });

typedef PickTimeCallback =
    Future<void> Function({
      required String currentValue,
      required ValueChanged<String> onSelected,
      String? minTime,
      String? maxTime,
      bool minInclusive,
      bool maxInclusive,
      String? title,
      String? hintText,
    });

typedef DeleteScheduleCallback =
    Future<void> Function({
      required int courtIndex,
      required int scheduleIndex,
      required CourtModel court,
      required ScheduleModel schedule,
    });

typedef AddScheduleCallback = Future<void> Function(CourtModel court);

typedef DeleteSlotCallback =
    Future<void> Function({
      required CourtModel court,
      required ScheduleModel schedule,
      required int dayIndex,
    });

int _compareTimes(String t1, String t2) {
  final p1 = t1.trim().split(':');
  final p2 = t2.trim().split(':');
  if (p1.length < 2 || p2.length < 2) return 0;
  final m1 = (int.tryParse(p1[0]) ?? 0) * 60 + (int.tryParse(p1[1]) ?? 0);
  final m2 = (int.tryParse(p2[0]) ?? 0) * 60 + (int.tryParse(p2[1]) ?? 0);
  return m1.compareTo(m2);
}

int _timeToMinutes(String t) {
  final p = t.trim().split(':');
  if (p.length < 2) return 0;
  return (int.tryParse(p[0]) ?? 0) * 60 + (int.tryParse(p[1]) ?? 0);
}

String _minutesToTime(int minutes) {
  final clamped = minutes.clamp(0, 1440);
  final h = clamped ~/ 60;
  final m = clamped % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

String _addMinutesToTime(String time, int addMinutes) {
  final m = _timeToMinutes(time);
  return _minutesToTime(m + addMinutes);
}

String _subtractMinutesFromTime(String time, int subMinutes) {
  final m = _timeToMinutes(time);
  return _minutesToTime((m - subMinutes).clamp(0, 1440));
}

BoxDecoration _whiteBoxDecoration({double borderRadius = 10}) {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(borderRadius),
    border: Border.all(color: const Color(0xFF9E9E9E), width: 1.2),
  );
}

Widget _cleanTextFormField({
  required String initialValue,
  required TextInputType keyboardType,
  required TextAlign textAlign,
  required TextStyle style,
  required String hintText,
  required ValueChanged<String> onChanged,
}) {
  return Theme(
    data: ThemeData(
      inputDecorationTheme: const InputDecorationTheme(
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
      ),
    ),
    child: TextFormField(
      initialValue: initialValue,
      keyboardType: keyboardType,
      textAlign: textAlign,
      style: style,
      decoration: InputDecoration(
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
        hintText: hintText,
        hintStyle: style.copyWith(color: const Color(0xFF9E9E9E)),
      ),
      onChanged: onChanged,
    ),
  );
}

class CourtCard extends StatelessWidget {
  const CourtCard({
    super.key,
    required this.courtIndex,
    required this.court,
    required this.totalCourts,
    required this.onChanged,
    required this.pickDate,
    required this.pickTime,
    this.onDelete,
    this.onDeleteSchedule,
    this.onAddSchedule,
    this.onDeleteSlot,
  });

  final int courtIndex;
  final CourtModel court;
  final int totalCourts;
  final VoidCallback onChanged;
  final VoidCallback? onDelete;
  final PickDateCallback pickDate;
  final PickTimeCallback pickTime;
  final DeleteScheduleCallback? onDeleteSchedule;
  final AddScheduleCallback? onAddSchedule;
  final DeleteSlotCallback? onDeleteSlot;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFFFFFFF).withOpacity(0.05),
            const Color(0xFFBED4E3),
            const Color(0xFF97BAD6),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFFFFF), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.09),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Top Section: Court Image & Right Info Box ──────────────
          _TopHeaderSection(
            court: court,
            totalCourts: totalCourts,
            onChanged: onChanged,
            onDelete: onDelete,
          ),

          const SizedBox(height: 18),

          // ─── Section Header: Full Day Service Time & Privilege Slots ────
          _SectionHeadingsRow(
            court: court,
            courtIndex: courtIndex,
            onChanged: onChanged,
          ),

          const SizedBox(height: 14),

          // ─── Schedules List (Schedule 1, Schedule 2, Schedule 3...) ─────
          if (court.schedules.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'No schedule added',
                  style: TextStyle(
                    color: Color(0xFF475569),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else
            ...court.schedules.asMap().entries.map(
              (entry) => _ScheduleItemBlock(
                key: ValueKey(entry.value),
                courtIndex: courtIndex,
                court: court,
                scheduleIndex: entry.key,
                schedule: entry.value,
                onChanged: onChanged,
                pickDate: pickDate,
                pickTime: pickTime,
                onDeleteSchedule: onDeleteSchedule,
                onDeleteSlot: onDeleteSlot,
              ),
            ),

          const SizedBox(height: 12),

          // ─── Add Schedule Button ─────────────────────────────────────
          ElevatedButton.icon(
            onPressed: () {
              if (onAddSchedule != null) {
                onAddSchedule!(court);
              } else {
                court.schedules.add(ScheduleModel.empty());
                onChanged();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(
                0xFF1E2E43,
              ), // Dark navy blue rounded button
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            icon: const Icon(Icons.add, size: 18),
            label: const Text(
              'Add Schedule',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                fontFamily: 'Montserrat',
              ),
            ),
          ),

          const SizedBox(height: 20),

          // ─── Break After Each Booking Section ────────────────────────
          _BreakSettingsBlock(court: court, onChanged: onChanged),

          const SizedBox(height: 16),

          // ─── Status Section ──────────────────────────────────────────
          _StatusBlock(court: court, onChanged: onChanged),

          const SizedBox(height: 18),

          // ─── Maintenance & Shut Down Schedule Section ───────────────
          _MaintenanceAndShutdownBlock(
            court: court,
            onChanged: onChanged,
            pickDate: pickDate,
            pickTime: pickTime,
          ),
        ],
      ),
    );
  }
}

// ─── Top Header Section Widget ───────────────────────────────────────────────

class _TopHeaderSection extends StatelessWidget {
  const _TopHeaderSection({
    required this.court,
    required this.totalCourts,
    required this.onChanged,
    this.onDelete,
  });

  final CourtModel court;
  final int totalCourts;
  final VoidCallback onChanged;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column: Court Thumbnail Image
        Expanded(
          flex: 5,
          child: _CourtImagePickerWidget(court: court, onChanged: onChanged),
        ),
        const SizedBox(width: 14),

        // Right Column: Inputs & Delete Button
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Row 1: Court Number & Indoor/Outdoor Dropdown
              Row(
                children: [
                  // Court Number Input Box
                  Container(
                    width: 50,
                    height: 40,
                    decoration: _whiteBoxDecoration(borderRadius: 10),
                    alignment: Alignment.center,
                    child: _cleanTextFormField(
                      initialValue: court.courtNumber,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF666666),
                      ),
                      hintText: '1',
                      onChanged: (v) {
                        court.courtNumber = v;
                        onChanged();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Indoor/Outdoor Dropdown Box
                  Expanded(
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: _whiteBoxDecoration(borderRadius: 10),
                      alignment: Alignment.center,
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: ['Indoor', 'Outdoor'].contains(court.type)
                              ? court.type
                              : 'Indoor',
                          isExpanded: true,
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 22,
                            color: Color(0xFF333333),
                          ),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF666666),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Indoor',
                              child: Text('Indoor'),
                            ),
                            DropdownMenuItem(
                              value: 'Outdoor',
                              child: Text('Outdoor'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              court.type = v;
                              onChanged();
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Row 2: Discount Label & Split Input Box [ 20 | % ]
              Row(
                children: [
                  const Text(
                    'Discount',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    width: 90,
                    height: 40,
                    decoration: _whiteBoxDecoration(borderRadius: 10),
                    child: Row(
                      children: [
                        // Number Input (e.g. 20)
                        Expanded(
                          child: Center(
                            child: _cleanTextFormField(
                              initialValue: court.discount,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF888888),
                              ),
                              hintText: '20',
                              onChanged: (v) {
                                court.discount = v;
                                onChanged();
                              },
                            ),
                          ),
                        ),

                        // Full-height vertical divider line
                        Container(
                          width: 1.2,
                          height: double.infinity,
                          color: const Color(0xFF9E9E9E),
                        ),

                        // Suffix %
                        const SizedBox(
                          width: 32,
                          child: Center(
                            child: Text(
                              '%',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF888888),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Row 3: Delete Button Pill
              if (onDelete != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onDelete,
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF83A4D4), Color(0xFFB6FBFF)],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF1E3A8A,
                              ).withValues(alpha: 0.18),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              'assets/icons/delete_icon.png',
                              width: 16,
                              height: 16,
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'Delete',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1E2E43),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Section Headings Row Widget ──────────────────────────────────────────────

class _SectionHeadingsRow extends StatelessWidget {
  const _SectionHeadingsRow({
    required this.court,
    required this.courtIndex,
    required this.onChanged,
  });

  final CourtModel court;
  final int courtIndex;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column: Full Day Service Time Header & Checkbox (65% Width)
        Expanded(
          flex: 13,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Full Day Service Time',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: Checkbox(
                      value: courtIndex == 0
                          ? court.repeatScheduleForOtherCourts
                          : court.isScheduleSame,
                      activeColor: const Color(0xFF1E2E43),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      onChanged: (v) {
                        if (courtIndex == 0) {
                          court.repeatScheduleForOtherCourts = v ?? false;
                        } else {
                          court.isScheduleSame = v ?? false;
                          if (!court.isScheduleSame) {
                            court.sameAsCourtNo = '';
                          }
                        }
                        onChanged();
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      courtIndex == 0
                          ? 'Repeat Same Schedule For All Other Courts'
                          : 'Use Same Schedule As Another Court',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        // Right Column: Privilege Slots Header & Checkbox (35% Width)
        Expanded(
          flex: 7,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Privilege Slots',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 4),
              InkWell(
                onTap: () {
                  court.repeatPrivilegeSlotForOtherCourts =
                      !court.repeatPrivilegeSlotForOtherCourts;
                  onChanged();
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: court.repeatPrivilegeSlotForOtherCourts,
                        activeColor: const Color(0xFF1E2E43),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        onChanged: (v) {
                          court.repeatPrivilegeSlotForOtherCourts = v ?? false;
                          onChanged();
                        },
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Expanded(
                      child: Text(
                        'Repeat Same Slot For All Other Courts',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                          height: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Schedule Item Block Widget ───────────────────────────────────────────────

class _ScheduleItemBlock extends StatelessWidget {
  const _ScheduleItemBlock({
    super.key,
    required this.courtIndex,
    required this.court,
    required this.scheduleIndex,
    required this.schedule,
    required this.onChanged,
    required this.pickDate,
    required this.pickTime,
    this.onDeleteSchedule,
    this.onDeleteSlot,
  });

  final int courtIndex;
  final CourtModel court;
  final int scheduleIndex;
  final ScheduleModel schedule;
  final VoidCallback onChanged;
  final PickDateCallback pickDate;
  final PickTimeCallback pickTime;
  final DeleteScheduleCallback? onDeleteSchedule;
  final DeleteSlotCallback? onDeleteSlot;

  String _formatDate(String raw, String fallback) {
    if (raw.trim().isEmpty) return fallback;
    final datePart = raw.split(' ').first;
    DateTime? dt = DateTime.tryParse(datePart);
    if (dt == null) {
      final parts = datePart.split('-');
      if (parts.length == 3) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final d = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) {
          dt = DateTime(y, m, d);
        }
      }
    }
    if (dt != null) {
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${dt.year} ${months[dt.month - 1]} ${dt.day.toString().padLeft(2, '0')}';
    }
    return raw;
  }

  Widget _buildDateBox({
    required String rawDate,
    required String placeholder,
    required VoidCallback onTap,
  }) {
    final hasValue = rawDate.trim().isNotEmpty;
    final text = hasValue ? _formatDate(rawDate, placeholder) : placeholder;
    final textColor = hasValue
        ? const Color(0xFF334155)
        : const Color(0xFF94A3B8);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: _whiteBoxDecoration(borderRadius: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 2),
            Image.asset(
              'assets/icons/calender_icon.png',
              width: 14,
              height: 14,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Schedule 1 + Delete Pill (Left 65%) & Schedule 1 (Right 35%)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Left Column Header: Title + Delete Pill (65%)
              Expanded(
                flex: 13,
                child: Row(
                  children: [
                    Text(
                      'Schedule ${scheduleIndex + 1}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const Spacer(),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () async {
                          if (onDeleteSchedule != null) {
                            await onDeleteSchedule!(
                              courtIndex: courtIndex,
                              scheduleIndex: scheduleIndex,
                              court: court,
                              schedule: schedule,
                            );
                            return;
                          }
                          court.schedules.removeAt(scheduleIndex);
                          onChanged();
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF83A4D4), Color(0xFFB6FBFF)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF1E3A8A,
                                ).withValues(alpha: 0.18),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                'assets/icons/delete_icon.png',
                                width: 14,
                                height: 14,
                              ),
                              const SizedBox(width: 3),
                              const Text(
                                'Delete',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E2E43),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 27),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // Right Column Header: Schedule 1 Title (35%)
              Expanded(
                flex: 7,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Schedule ${scheduleIndex + 1}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Date Pickers Row (Contained inside Left Column 65%)
          Row(
            children: [
              Expanded(
                flex: 13,
                child: Row(
                  children: [
                    Expanded(
                      child: _buildDateBox(
                        rawDate: schedule.startDate,
                        placeholder: '2025 Jan 01',
                        onTap: () {
                          pickDate(
                            currentValue: schedule.startDate,
                            onSelected: (v) {
                              schedule.startDate = v;
                              onChanged();
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _buildDateBox(
                        rawDate: schedule.endDate,
                        placeholder: '2025 April 15',
                        onTap: () {
                          pickDate(
                            currentValue: schedule.endDate,
                            onSelected: (v) {
                              schedule.endDate = v;
                              onChanged();
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 27),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // Empty spacer to keep right column aligned (35%)
              const Expanded(flex: 7, child: SizedBox()),
            ],
          ),

          const SizedBox(height: 12),

          // Day Time Slot Rows (Side-by-side)
          ...schedule.days.asMap().entries.map(
            (entry) => _DayTimeSlotRow(
              isLastRow: entry.key == schedule.days.length - 1,
              court: court,
              schedule: schedule,
              dayIndex: entry.key,
              day: entry.value,
              onChanged: onChanged,
              pickTime: pickTime,
              onDeleteSlot: onDeleteSlot,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Day Time Slot Row Widget ─────────────────────────────────────────────────

class _DayTimeSlotRow extends StatelessWidget {
  const _DayTimeSlotRow({
    required this.isLastRow,
    required this.court,
    required this.schedule,
    required this.dayIndex,
    required this.day,
    required this.onChanged,
    required this.pickTime,
    this.onDeleteSlot,
  });

  final bool isLastRow;
  final CourtModel court;
  final ScheduleModel schedule;
  final int dayIndex;
  final DayTimeModel day;
  final VoidCallback onChanged;
  final PickTimeCallback pickTime;
  final DeleteSlotCallback? onDeleteSlot;

  Widget _buildSplitTimeBox({
    required String rawTime,
    required VoidCallback onTap,
    bool hasError = false,
  }) {
    final parts = rawTime.trim().isEmpty ? ['', ''] : rawTime.split(':');
    final hh = parts.isNotEmpty && parts[0].trim().isNotEmpty
        ? parts[0].padLeft(2, '0')
        : 'HH';
    final mm = parts.length > 1 && parts[1].trim().isNotEmpty
        ? parts[1].padLeft(2, '0')
        : 'MM';
    final isHhPlaceholder = hh == 'HH';
    final isMmPlaceholder = mm == 'MM';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 30,
        decoration: BoxDecoration(
          color: hasError ? const Color(0xFFFEF2F2) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: hasError ? const Color(0xFFEF4444) : const Color(0xFF9E9E9E),
            width: hasError ? 1.4 : 1.2,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    hh,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isHhPlaceholder
                          ? const Color(0xFF94A3B8)
                          : (hasError
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF334155)),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              width: 1.0,
              height: double.infinity,
              color: hasError
                  ? const Color(0xFFFCA5A5)
                  : const Color(0xFF9E9E9E),
            ),
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    mm,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isMmPlaceholder
                          ? const Color(0xFF94A3B8)
                          : (hasError
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF334155)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArrowIcon() {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black.withOpacity(0.45), width: 1.0),
      ),
      child: const Icon(
        Icons.arrow_forward_rounded,
        size: 12,
        color: Color(0xFF64748B),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Auto-align any existing out-of-range privilege times with court opening/closing
    if (day.startTime.isNotEmpty &&
        day.preStartTime.isNotEmpty &&
        _compareTimes(day.preStartTime, day.startTime) < 0) {
      day.preStartTime = day.startTime;
    }
    if (day.endTime.isNotEmpty &&
        day.preEndTime.isNotEmpty &&
        _compareTimes(day.preEndTime, day.endTime) > 0) {
      day.preEndTime = day.endTime;
    }

    final isCourtTimeConflict = day.startTime.isNotEmpty &&
        day.endTime.isNotEmpty &&
        (_timeToMinutes(day.endTime) - _timeToMinutes(day.startTime) < 60);

    final isPreEndConflict = day.preEndTime.isNotEmpty &&
        ((day.endTime.isNotEmpty && _compareTimes(day.preEndTime, day.endTime) > 0) ||
            (day.preStartTime.isNotEmpty &&
                (_timeToMinutes(day.preEndTime) - _timeToMinutes(day.preStartTime) < 60)) ||
            (day.startTime.isNotEmpty &&
                _compareTimes(day.preEndTime, day.startTime) <= 0));

    final isPreStartConflict = day.preStartTime.isNotEmpty &&
        ((day.startTime.isNotEmpty &&
                _compareTimes(day.preStartTime, day.startTime) < 0) ||
            (day.endTime.isNotEmpty &&
                _compareTimes(day.preStartTime, day.endTime) >= 0) ||
            (day.preEndTime.isNotEmpty &&
                (_timeToMinutes(day.preEndTime) - _timeToMinutes(day.preStartTime) < 60)));

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          // Left Column (Full Day Service Time Slot) - 65% Width
          Expanded(
            flex: 13,
            child: Row(
              children: [
                // Weekday Dropdown Box
                Expanded(
                  flex: 6,
                  child: Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: _whiteBoxDecoration(borderRadius: 8),
                    alignment: Alignment.center,
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value:
                            [
                              'Monday',
                              'Tuesday',
                              'Wednesday',
                              'Thursday',
                              'Friday',
                              'Saturday',
                              'Sunday',
                              'WeekEnds',
                              'Sunday And Mat...',
                            ].contains(day.day)
                            ? day.day
                            : null,
                        hint: const Text(
                          'Select',
                          style: TextStyle(
                            fontSize: 9,
                            color: Color(0xFF94A3B8),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        isExpanded: true,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: Color(0xFF333333),
                        ),
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                        items:
                            [
                                  'Monday',
                                  'Tuesday',
                                  'Wednesday',
                                  'Thursday',
                                  'Friday',
                                  'Saturday',
                                  'Sunday',
                                  'WeekEnds',
                                  'Sunday And Mat...',
                                ]
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e,
                                    child: Text(
                                      e,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            day.day = v;
                            onChanged();
                          }
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 3),

                // Start Time Split Box [ HH | MM ]
                Expanded(
                  flex: 5,
                  child: _buildSplitTimeBox(
                    rawTime: day.startTime,
                    hasError: isCourtTimeConflict,
                    onTap: () {
                      pickTime(
                        currentValue: day.startTime,
                        title: 'Court Start Time',
                        onSelected: (v) {
                          day.startTime = v;
                          // Do not auto-select end time if it is empty.
                          // If end time was already set but is less than 1 hour after new start time, clear it so user picks a valid one.
                          if (day.endTime.isNotEmpty) {
                            final minRequiredEnd = _addMinutesToTime(v, 60);
                            if (_compareTimes(day.endTime, minRequiredEnd) < 0) {
                              day.endTime = '';
                            }
                          }
                          // If privilege start is earlier than new court start, align it
                          if (day.preStartTime.isNotEmpty &&
                              _compareTimes(day.preStartTime, day.startTime) < 0) {
                            day.preStartTime = day.startTime;
                          }
                          // If privilege end is on or before new court start, reset privilege
                          if (day.preEndTime.isNotEmpty &&
                              _compareTimes(day.preEndTime, day.startTime) <= 0) {
                            day.preStartTime = '';
                            day.preEndTime = '';
                            day.isPrivilegeSlot = false;
                          }
                          onChanged();
                        },
                      );
                    },
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _buildArrowIcon(),
                ),

                // End Time Split Box [ HH | MM ]
                Expanded(
                  flex: 5,
                  child: _buildSplitTimeBox(
                    rawTime: day.endTime,
                    hasError: isCourtTimeConflict,
                    onTap: () {
                      final minEndTime = day.startTime.isNotEmpty
                          ? _addMinutesToTime(day.startTime, 60)
                          : null;
                      pickTime(
                        currentValue: day.endTime,
                        minTime: minEndTime,
                        minInclusive: true, // can pick exactly 1 hour after start
                        title: 'Court End Time',
                        onSelected: (v) {
                          day.endTime = v;
                          // If privilege end is later than new court end, clamp it to new court end
                          if (day.preEndTime.isNotEmpty &&
                              _compareTimes(day.preEndTime, day.endTime) > 0) {
                            day.preEndTime = day.endTime;
                          }
                          // If privilege start is on or after new court end, reset privilege slot
                          if (day.preStartTime.isNotEmpty &&
                              _compareTimes(day.preStartTime, day.endTime) >= 0) {
                            day.preStartTime = '';
                            day.preEndTime = '';
                            day.isPrivilegeSlot = false;
                          }
                          onChanged();
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(width: 6),

                // Action Icon: Dark Navy Plus Circle if last row, otherwise Cyan Trash Circle
                if (isLastRow)
                  GestureDetector(
                    onTap: () {
                      schedule.days.add(DayTimeModel.empty());
                      onChanged();
                    },
                    child: Container(
                      width: 22,
                      height: 30,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E2E43),
                        borderRadius: BorderRadius.circular(11),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF1E3A8A,
                            ).withValues(alpha: 0.20),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.add,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  )
                else
                  GestureDetector(
                    onTap: () {
                      if (onDeleteSlot != null) {
                        onDeleteSlot!(
                          court: court,
                          schedule: schedule,
                          dayIndex: dayIndex,
                        );
                      } else {
                        schedule.days.removeAt(dayIndex);
                        onChanged();
                      }
                    },
                    child: Container(
                      width: 22,
                      height: 30,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF83A4D4), Color(0xFFB6FBFF)],
                        ),
                        borderRadius: BorderRadius.circular(11),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF1E3A8A,
                            ).withValues(alpha: 0.18),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Image.asset(
                          'assets/icons/delete_icon.png',
                          width: 14,
                          height: 14,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // Right Column (Privilege Slots Time Slot) - 35% Width
          Expanded(
            flex: 7,
            child: Row(
              children: [
                // Pre Start Time Split Box [ HH | MM ]
                Expanded(
                  child: _buildSplitTimeBox(
                    rawTime: day.preStartTime,
                    hasError: isPreStartConflict,
                    onTap: () {
                      // Upper limit for preStartTime: must leave at least 1 hour before court closing
                      final effectiveMax = day.endTime.isNotEmpty
                          ? _subtractMinutesFromTime(day.endTime, 60)
                          : '23:00';

                      pickTime(
                        currentValue: day.preStartTime,
                        minTime: day.startTime.isNotEmpty ? day.startTime : null,
                        minInclusive: true, // can start right at court opening
                        maxTime: effectiveMax,
                        maxInclusive: true, // must be at least 1 hr before court closing
                        title: 'Privilege Start Time',
                        onSelected: (v) { 
                          day.preStartTime = v;
                          if (!day.isPrivilegeSlot && v.isNotEmpty) {
                            day.isPrivilegeSlot = true;
                          }
                          // Do not auto-select preEndTime if empty.
                          // If preEndTime was already set but is invalid, clear it so user picks a valid one.
                          if (day.preEndTime.isNotEmpty) {
                            if (_timeToMinutes(day.preEndTime) - _timeToMinutes(v) < 60 ||
                                (day.endTime.isNotEmpty && _compareTimes(day.preEndTime, day.endTime) > 0)) {
                              day.preEndTime = '';
                            }
                          }
                          onChanged();
                        },
                      );
                    },
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: _buildArrowIcon(),
                ),

                // Pre End Time Split Box [ HH | MM ]
                Expanded(
                  child: _buildSplitTimeBox(
                    rawTime: day.preEndTime,
                    hasError: isPreEndConflict,
                    onTap: () { 
                      // Lower limit for preEndTime: must be at least 1 hour after preStartTime
                      final effectiveMin = day.preStartTime.isNotEmpty
                          ? _addMinutesToTime(day.preStartTime, 60)
                          : (day.startTime.isNotEmpty
                              ? _addMinutesToTime(day.startTime, 60)
                              : null);

                      pickTime(
                        currentValue: day.preEndTime,
                        minTime: effectiveMin,
                        minInclusive: true, // must be at least 1 hour after start
                        maxTime: day.endTime.isNotEmpty ? day.endTime : null,
                        maxInclusive: true, // can go up to court close time (e.g. 20:00 or 24:00)
                        title: 'Privilege End Time',
                        onSelected: (v) {
                          day.preEndTime = v;
                          if (!day.isPrivilegeSlot && v.isNotEmpty) {
                            day.isPrivilegeSlot = true;
                          }
                          onChanged();
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Break Settings Block Widget ──────────────────────────────────────────────

class _BreakSettingsBlock extends StatelessWidget {
  const _BreakSettingsBlock({required this.court, required this.onChanged});

  final CourtModel court;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Break After Each Booking',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 8),

        // Row 1: Minutes Checkbox & Explanation
        Row(
          children: [
            SizedBox(
              width: 100,
              child: Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: Checkbox(
                      value: court.breakAfterBooking,
                      activeColor: const Color(0xFF1E2E43),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      onChanged: (v) {
                        court.breakAfterBooking = v ?? false;
                        if (!court.breakAfterBooking) {
                          court.breakMinutes = '';
                        }
                        onChanged();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Minutes',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 48,
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: _whiteBoxDecoration(borderRadius: 6),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value:
                      [
                        '10',
                        '15',
                        '20',
                        '30',
                        '45',
                        '60',
                      ].contains(court.breakMinutes)
                      ? court.breakMinutes
                      : '20',
                  isExpanded: true,
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 14,
                    color: Color(0xFF64748B),
                  ),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF334155),
                  ),
                  items: ['10', '15', '20', '30', '45', '60']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      court.breakMinutes = v;
                      court.breakAfterBooking = true;
                      onChanged();
                    }
                  },
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'This Break Time Has Been Equally Distributed Between The Two Bookings.',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Row 2: Max Players & Max Teams Side-by-Side
        Row(
          children: [
            // Max Players group
            // Max Players group
            Expanded(
              child: InkWell(
                onTap: () {
                  court.isPlayerLimit = !court.isPlayerLimit;
                  if (!court.isPlayerLimit) court.maxPlayers = '';
                  onChanged();
                },
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: court.isPlayerLimit,
                        activeColor: const Color(0xFF1E2E43),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        onChanged: (v) {
                          court.isPlayerLimit = v ?? false;
                          if (!court.isPlayerLimit) court.maxPlayers = '';
                          onChanged();
                        },
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Max Players',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            _NumberSpinnerBox(
              value: court.maxPlayers,
              defaultValue: '10',
              onChanged: (v) {
                court.maxPlayers = v;
                if (v.isNotEmpty) court.isPlayerLimit = true;
                onChanged();
              },
            ),

            const SizedBox(width: 10),

            // Max Teams group
            // Max Teams group
            Expanded(
              child: InkWell(
                onTap: () {
                  court.isTeamLimit = !court.isTeamLimit;
                  if (!court.isTeamLimit) court.maxTeams = '';
                  onChanged();
                },
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: court.isTeamLimit,
                        activeColor: const Color(0xFF1E2E43),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        onChanged: (v) {
                          court.isTeamLimit = v ?? false;
                          if (!court.isTeamLimit) court.maxTeams = '';
                          onChanged();
                        },
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Max Teams',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            _NumberSpinnerBox(
              value: court.maxTeams,
              defaultValue: '10',
              onChanged: (v) {
                court.maxTeams = v;
                if (v.isNotEmpty) court.isTeamLimit = true;
                onChanged();
              },
            ),
          ],
        ),
      ],
    );
  }
}

// ─── Number Spinner Box Widget ───────────────────────────────────────────────

class _NumberSpinnerBox extends StatefulWidget {
  const _NumberSpinnerBox({
    required this.value,
    required this.onChanged,
    this.defaultValue = '10',
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String defaultValue;

  @override
  State<_NumberSpinnerBox> createState() => _NumberSpinnerBoxState();
}

class _NumberSpinnerBoxState extends State<_NumberSpinnerBox> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.value.isEmpty ? widget.defaultValue : widget.value,
    );
  }

  @override
  void didUpdateWidget(covariant _NumberSpinnerBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    final current = widget.value.isEmpty ? widget.defaultValue : widget.value;
    if (_controller.text != current) {
      _controller.text = current;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _increment() {
    int current =
        int.tryParse(_controller.text) ?? int.parse(widget.defaultValue);
    if (current < 999) {
      current++;
      final valStr = current.toString();
      _controller.text = valStr;
      widget.onChanged(valStr);
    }
  }

  void _decrement() {
    int current =
        int.tryParse(_controller.text) ?? int.parse(widget.defaultValue);
    if (current > 0) {
      current--;
      final valStr = current.toString();
      _controller.text = valStr;
      widget.onChanged(valStr);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 28,
      padding: const EdgeInsets.only(left: 2, right: 0),
      decoration: _whiteBoxDecoration(borderRadius: 6),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF334155),
              ),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
              onChanged: widget.onChanged,
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: _increment,
                child: const SizedBox(
                  height: 10,
                  child: Icon(
                    Icons.arrow_drop_up_rounded,
                    size: 15,
                    color: Color(0xFF334155),
                  ),
                ),
              ),
              GestureDetector(
                onTap: _decrement,
                child: const SizedBox(
                  height: 10,
                  child: Icon(
                    Icons.arrow_drop_down_rounded,
                    size: 15,
                    color: Color(0xFF334155),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Status Block Widget ──────────────────────────────────────────────────────

class _StatusBlock extends StatelessWidget {
  const _StatusBlock({required this.court, required this.onChanged});

  final CourtModel court;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text(
          'Status',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(width: 14),
        Container(
          width: 140,
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: _whiteBoxDecoration(borderRadius: 6),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value:
                  ['Available', 'Maintenance', 'Closed'].contains(court.status)
                  ? court.status
                  : 'Available',
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: Color(0xFF64748B),
              ),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
              items: const [
                DropdownMenuItem(value: 'Available', child: Text('Available')),
                DropdownMenuItem(
                  value: 'Maintenance',
                  child: Text('Maintenance'),
                ),
                DropdownMenuItem(value: 'Closed', child: Text('Closed')),
              ],
              onChanged: (v) {
                if (v != null) {
                  court.status = v;
                  onChanged();
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Maintenance & Shut Down Schedule Block Widget ───────────────────────────

class _MaintenanceAndShutdownBlock extends StatelessWidget {
  const _MaintenanceAndShutdownBlock({
    required this.court,
    required this.onChanged,
    required this.pickDate,
    required this.pickTime,
  });

  final CourtModel court;
  final VoidCallback onChanged;
  final PickDateCallback pickDate;
  final PickTimeCallback pickTime;

  String _getDatePart(String raw) {
    if (raw.trim().isEmpty) return '';
    return raw.split(' ').first;
  }

  String _formatDateForBlock(String raw, String fallback) {
    final dateStr = _getDatePart(raw);
    if (dateStr.trim().isEmpty) return fallback;
    final dt = DateTime.tryParse(dateStr);
    if (dt != null) {
      const months = [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ];
      return '${months[dt.month - 1]} ${dt.day.toString().padLeft(2, '0')}, ${dt.year}';
    }
    return dateStr;
  }

  String _getTimePart(String raw) {
    if (raw.contains(' ')) {
      final parts = raw.split(' ');
      if (parts.length > 1) return parts[1];
    }
    return '';
  }

  Widget _buildDateInputBox({
    required String value,
    required String placeholder,
    required VoidCallback onTap,
  }) {
    final hasValue = value.trim().isNotEmpty;
    final display = hasValue
        ? _formatDateForBlock(value, placeholder)
        : placeholder;
    final isPlaceholder = !hasValue || display == placeholder;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: _whiteBoxDecoration(borderRadius: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                display,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isPlaceholder ? 7.2 : 7.8,
                  color: isPlaceholder
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF334155),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Image.asset(
              'assets/icons/calender_icon.png',
              width: 14,
              height: 14,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniSplitTimeBox({
    required String rawDateTime,
    required String fallbackHh,
    required String fallbackMm,
    required VoidCallback onTap,
  }) {
    final rawTime = _getTimePart(rawDateTime);
    final parts = rawTime.trim().isEmpty
        ? [fallbackHh, fallbackMm]
        : rawTime.split(':');
    final hh = parts.isNotEmpty && parts[0].trim().isNotEmpty
        ? parts[0].padLeft(2, '0')
        : fallbackHh;
    final mm = parts.length > 1 && parts[1].trim().isNotEmpty
        ? parts[1].padLeft(2, '0')
        : fallbackMm;
    final isPlaceholder =
        (hh == 'HH' || (hh == fallbackHh && rawTime.trim().isEmpty));

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 32,
        decoration: _whiteBoxDecoration(borderRadius: 6),
        child: Row(
          children: [
            Expanded(
              child: Center(
                child: Text(
                  hh,
                  style: TextStyle(
                    fontSize: isPlaceholder ? 7.2 : 7.8,
                    fontWeight: FontWeight.w600,
                    color: isPlaceholder
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
            ),
            Container(
              width: 1.0,
              height: double.infinity,
              color: const Color(0xFFCBD5E1),
            ),
            Expanded(
              child: Center(
                child: Text(
                  mm,
                  style: TextStyle(
                    fontSize: isPlaceholder ? 7.2 : 7.8,
                    fontWeight: FontWeight.w600,
                    color: isPlaceholder
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Column 1: Maintenance Schedule
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Maintenance Schedule',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Start Date',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _buildDateInputBox(
                      value: court.scheduleType == 'Maintenance'
                          ? court.fromDateTime
                          : '',
                      placeholder: 'MM DD, YYYY',
                      onTap: () {
                        pickDate(
                          currentValue: court.fromDateTime,
                          onSelected: (v) {
                            court.fromDateTime = v;
                            court.scheduleType = 'Maintenance';
                            onChanged();
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _buildMiniSplitTimeBox(
                      rawDateTime: court.scheduleType == 'Maintenance'
                          ? court.fromDateTime
                          : '',
                      fallbackHh: 'HH',
                      fallbackMm: 'MM',
                      onTap: () {
                        pickTime(
                          currentValue: _getTimePart(court.fromDateTime),
                          onSelected: (v) {
                            final date = _getDatePart(court.fromDateTime);
                            court.fromDateTime = date.isNotEmpty
                                ? '$date $v'
                                : v;
                            court.scheduleType = 'Maintenance';
                            onChanged();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'End Date',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _buildDateInputBox(
                      value: court.scheduleType == 'Maintenance'
                          ? court.toDateTime
                          : '',
                      placeholder: 'MM DD, YYYY',
                      onTap: () {
                        pickDate(
                          currentValue: court.toDateTime,
                          onSelected: (v) {
                            court.toDateTime = v;
                            court.scheduleType = 'Maintenance';
                            onChanged();
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _buildMiniSplitTimeBox(
                      rawDateTime: court.scheduleType == 'Maintenance'
                          ? court.toDateTime
                          : '',
                      fallbackHh: 'HH',
                      fallbackMm: 'MM',
                      onTap: () {
                        pickTime(
                          currentValue: _getTimePart(court.toDateTime),
                          onSelected: (v) {
                            final date = _getDatePart(court.toDateTime);
                            court.toDateTime = date.isNotEmpty ? '$date $v' : v;
                            court.scheduleType = 'Maintenance';
                            onChanged();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        // Column 2: Shut Down Schedule
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Shut Down Schedule',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'From Date And Time',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _buildDateInputBox(
                      value: court.scheduleType == 'ShutDown'
                          ? court.fromDateTime
                          : '',
                      placeholder: 'MM DD, YYYY',
                      onTap: () {
                        pickDate(
                          currentValue: court.fromDateTime,
                          onSelected: (v) {
                            court.fromDateTime = v;
                            court.scheduleType = 'ShutDown';
                            onChanged();
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _buildMiniSplitTimeBox(
                      rawDateTime: court.scheduleType == 'ShutDown'
                          ? court.fromDateTime
                          : '',
                      fallbackHh: 'HH',
                      fallbackMm: 'MM',
                      onTap: () {
                        pickTime(
                          currentValue: _getTimePart(court.fromDateTime),
                          onSelected: (v) {
                            final date = _getDatePart(court.fromDateTime);
                            court.fromDateTime = date.isNotEmpty
                                ? '$date $v'
                                : v;
                            court.scheduleType = 'ShutDown';
                            onChanged();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'To Date And Time',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _buildDateInputBox(
                      value: court.scheduleType == 'ShutDown'
                          ? court.toDateTime
                          : '',
                      placeholder: 'MM DD, YYYY',
                      onTap: () {
                        pickDate(
                          currentValue: court.toDateTime,
                          onSelected: (v) {
                            court.toDateTime = v;
                            court.scheduleType = 'ShutDown';
                            onChanged();
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _buildMiniSplitTimeBox(
                      rawDateTime: court.scheduleType == 'ShutDown'
                          ? court.toDateTime
                          : '',
                      fallbackHh: 'HH',
                      fallbackMm: 'MM',
                      onTap: () {
                        pickTime(
                          currentValue: _getTimePart(court.toDateTime),
                          onSelected: (v) {
                            final date = _getDatePart(court.toDateTime);
                            court.toDateTime = date.isNotEmpty ? '$date $v' : v;
                            court.scheduleType = 'ShutDown';
                            onChanged();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Court Image Picker Widget ───────────────────────────────────────────────

class _CourtImagePickerWidget extends StatefulWidget {
  const _CourtImagePickerWidget({required this.court, required this.onChanged});

  final CourtModel court;
  final VoidCallback onChanged;

  @override
  State<_CourtImagePickerWidget> createState() =>
      _CourtImagePickerWidgetState();
}

class _CourtImagePickerWidgetState extends State<_CourtImagePickerWidget> {
  final _picker = ImagePicker();
  static const _allowed = ['jpg', 'jpeg', 'png'];

  Future<void> _pick() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    final ext = picked.name.split('.').last.toLowerCase();
    if (!_allowed.contains(ext)) {
      if (!mounted) return;
      _toast(
        summary: 'Invalid File Type',
        message: 'Only JPG, JPEG, and PNG files are allowed',
        color: Colors.orange,
      );
      return;
    }

    widget.court.newImageFile = File(picked.path);
    widget.onChanged();

    if (!mounted) return;
    _toast(
      summary: 'Image Ready',
      message: 'Image will be saved when you click Save button',
      color: const Color(0xFF2563EB),
    );
  }

  void _toast({
    required String summary,
    required String message,
    required Color color,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              summary,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontSize: 13,
              ),
            ),
            Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasNew = widget.court.newImageFile != null;
    final hasUrl = widget.court.existingImageUrl.isNotEmpty;

    return GestureDetector(
      onTap: _pick,
      child: Container(
        height: 106,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFCBD5E1)),
        ),
        clipBehavior: Clip.antiAlias,
        child: hasNew
            ? Image.file(
                widget.court.newImageFile!,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
              )
            : hasUrl
            ? Image.network(
                widget.court.existingImageUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (context, error, stackTrace) => _placeholder(),
              )
            : _placeholder(),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: Colors.white,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 32,
            color: Color(0xFF94A3B8),
          ),
          SizedBox(height: 4),
          Text(
            'Upload Image',
            style: TextStyle(
              fontSize: 9.5,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
