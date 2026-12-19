import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CourtScheduleSection extends StatelessWidget {
  final List<Map<String, dynamic>> courts;

  final VoidCallback onAddCourt;
  final Function(int) onDeleteCourt;
  final Function(int) onAddSchedule;
  final Function(int) onAddPrivilegeSlot;

  final Future<void> Function(Map<String, dynamic>, int, bool) onDeleteSchedule;

  final Future<bool> Function(Map<String, dynamic> court, String newStatus)
  onCourtStatusChange;

  final void Function(
    int courtIndex,
    int scheduleIndex,
    String key,
    dynamic value,
    bool isPrivilege,
  )
  onUpdateScheduleField;

  final void Function(int courtIndex, String key, dynamic value)
  onUpdateCourtField;

  const CourtScheduleSection({
    super.key,
    required this.courts,
    required this.onAddCourt,
    required this.onDeleteCourt,
    required this.onAddSchedule,
    required this.onAddPrivilegeSlot,
    required this.onDeleteSchedule,
    required this.onCourtStatusChange,
    required this.onUpdateScheduleField,
    required this.onUpdateCourtField,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(),
        const SizedBox(height: 16),
        if (courts.isEmpty)
          _emptyCourt()
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: courts.length,
            separatorBuilder: (_, __) => const SizedBox(height: 18),
            itemBuilder: (context, index) {
              return _courtCard(context, index, courts[index]);
            },
          ),
      ],
    );
  }

  Widget _sectionHeader() {
    return Row(
      children: [
        Text(
          "Court Schedule",
          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const Spacer(),
        ElevatedButton.icon(
          onPressed: onAddCourt,
          icon: const Icon(Icons.add, size: 18),
          label: const Text("Add Court"),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0D6EFD),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _courtCard(
    BuildContext context,
    int courtIndex,
    Map<String, dynamic> court,
  ) {
    final scheduleGroups = _extractScheduleGroups(court);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _courtTopHeader(court),

          const SizedBox(height: 18),

          _subTitle("Court Settings"),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _editableTextField(
                  label: "Court Number",
                  value: _value(court, ["court_no", "courtNumber"])?.toString(),
                  keyboardType: TextInputType.number,
                  onChanged: (v) =>
                      onUpdateCourtField(courtIndex, "court_no", v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: _courtTypeDropdown(courtIndex, court)),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _editableTextField(
                  label: "Discount %",
                  value: _value(court, ["discount"])?.toString(),
                  keyboardType: TextInputType.number,
                  onChanged: (v) =>
                      onUpdateCourtField(courtIndex, "discount", v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _editableTextField(
                  label: "Break Minutes",
                  value: _value(court, [
                    "break_after_each_booking",
                    "breakMinutes",
                  ])?.toString(),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => onUpdateCourtField(
                    courtIndex,
                    "break_after_each_booking",
                    v,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _editableTextField(
                  label: "Max Players",
                  value: _value(court, [
                    "max_players",
                    "maxPlayers",
                  ])?.toString(),
                  keyboardType: TextInputType.number,
                  onChanged: (v) =>
                      onUpdateCourtField(courtIndex, "max_players", v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _editableTextField(
                  label: "Max Teams",
                  value: _value(court, ["max_teams", "maxTeams"])?.toString(),
                  keyboardType: TextInputType.number,
                  onChanged: (v) =>
                      onUpdateCourtField(courtIndex, "max_teams", v),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          _statusDropdown(courtIndex, court),

          const SizedBox(height: 24),

          _subTitle("Full Day Service Time"),
          const SizedBox(height: 10),

          if (courts.length > 1)
            _repeatScheduleCourtDropdown(
              courtIndex: courtIndex,
              selectedValue: court["repeat_schedule_to_court"],
            ),

          if (courts.length > 1) const SizedBox(height: 12),

          if (scheduleGroups.isEmpty)
            _emptySmall("No schedule added")
          else
            Column(
              children: scheduleGroups.asMap().entries.map((entry) {
                return _scheduleGroupCard(
                  context: context,
                  courtIndex: courtIndex,
                  scheduleGroupIndex: entry.key,
                  scheduleGroup: entry.value,
                );
              }).toList(),
            ),

          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => onAddSchedule(courtIndex),
              icon: const Icon(Icons.add),
              label: const Text("Add Schedule"),
            ),
          ),

          const SizedBox(height: 12),

          OutlinedButton.icon(
            onPressed: () => onDeleteCourt(courtIndex),
            icon: const Icon(Icons.delete_outline),
            label: const Text("Delete Court"),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
              minimumSize: const Size(double.infinity, 46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _repeatScheduleCourtDropdown({
    required int courtIndex,
    required dynamic selectedValue,
  }) {
    final otherCourts = courts
        .asMap()
        .entries
        .where((entry) => entry.key != courtIndex)
        .toList();

    return DropdownButtonFormField<int>(
      initialValue: selectedValue is int ? selectedValue : null,
      isExpanded: true,
      decoration: _inputDecoration("Repeat same schedule for court"),
      hint: const Text("Select court"),
      items: otherCourts.map((entry) {
        final court = entry.value;
        final courtNo =
            _value(court, ["court_no", "courtNumber"]) ?? entry.key + 1;

        return DropdownMenuItem<int>(
          value: entry.key,
          child: Text("Court $courtNo"),
        );
      }).toList(),
      onChanged: (selectedCourtIndex) {
        if (selectedCourtIndex == null) return;

        onUpdateCourtField(
          courtIndex,
          "repeat_schedule_to_court",
          selectedCourtIndex,
        );
      },
    );
  }

  Widget _scheduleGroupCard({
    required BuildContext context,
    required int courtIndex,
    required int scheduleGroupIndex,
    required Map<String, dynamic> scheduleGroup,
  }) {
    final slots = List<Map<String, dynamic>>.from(scheduleGroup["slots"] ?? []);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event_note, size: 20, color: Color(0xFF0D6EFD)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Schedule ${scheduleGroupIndex + 1}",
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  onUpdateCourtField(
                    courtIndex,
                    "delete_schedule_group_index",
                    scheduleGroupIndex,
                  );
                },
                icon: const Icon(Icons.delete_outline, color: Colors.red),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _datePickerBox(
                  context: context,
                  label: "Start Date",
                  value: scheduleGroup["slot_start_date"],
                  onSelected: (value) {
                    _updateScheduleGroupField(
                      courtIndex,
                      scheduleGroupIndex,
                      "slot_start_date",
                      value,
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _datePickerBox(
                  context: context,
                  label: "End Date",
                  value: scheduleGroup["slot_end_date"],
                  onSelected: (value) {
                    _updateScheduleGroupField(
                      courtIndex,
                      scheduleGroupIndex,
                      "slot_end_date",
                      value,
                    );
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            "Day Wise Time",
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 10),

          if (slots.isEmpty)
            _emptySmall("No days added")
          else
            Column(
              children: slots.asMap().entries.map((entry) {
                return _dayTimeCard(
                  context: context,
                  courtIndex: courtIndex,
                  scheduleGroupIndex: scheduleGroupIndex,
                  scheduleIndex: entry.key,
                  slot: entry.value,
                );
              }).toList(),
            ),

          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                onUpdateCourtField(
                  courtIndex,
                  "add_day_to_schedule_group_index",
                  scheduleGroupIndex,
                );
              },
              icon: const Icon(Icons.add),
              label: const Text("Add Day"),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayTimeCard({
    required BuildContext context,
    required int courtIndex,
    required int scheduleGroupIndex,
    required int scheduleIndex,
    required Map<String, dynamic> slot,
  }) {
    final day = _value(slot, ["schedule_day", "day"]) ?? "Monday";
    final start = _value(slot, ["start_time", "startTime"]);
    final end = _value(slot, ["end_time", "endTime"]);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          DropdownButtonFormField<String>(
            initialValue: _safeDay(day),
            isExpanded: true,
            decoration: _inputDecoration("Select Day"),
            items:
                const [
                  "Monday",
                  "Tuesday",
                  "Wednesday",
                  "Thursday",
                  "Friday",
                  "Saturday",
                  "Sunday",
                  "Sunday And National Holiday",
                ].map((day) {
                  return DropdownMenuItem(value: day, child: Text(day));
                }).toList(),
            onChanged: (v) {
              if (v == null) return;

              onUpdateCourtField(courtIndex, "schedule_group_slot_update", {
                "scheduleGroupIndex": scheduleGroupIndex,
                "scheduleIndex": scheduleIndex,
                "key": "schedule_day",
                "value": v,
              });
            },
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _timePickerBox(
                  context: context,
                  label: "Start Time",
                  value: start,
                  onSelected: (v) {
                    onUpdateCourtField(
                      courtIndex,
                      "schedule_group_slot_update",
                      {
                        "scheduleGroupIndex": scheduleGroupIndex,
                        "scheduleIndex": scheduleIndex,
                        "key": "start_time",
                        "value": v,
                      },
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _timePickerBox(
                  context: context,
                  label: "End Time",
                  value: end,
                  onSelected: (v) {
                    onUpdateCourtField(
                      courtIndex,
                      "schedule_group_slot_update",
                      {
                        "scheduleGroupIndex": scheduleGroupIndex,
                        "scheduleIndex": scheduleIndex,
                        "key": "end_time",
                        "value": v,
                      },
                    );
                  },
                ),
              ),
              IconButton(
                onPressed: () {
                  onUpdateCourtField(courtIndex, "delete_day_from_schedule", {
                    "scheduleGroupIndex": scheduleGroupIndex,
                    "scheduleIndex": scheduleIndex,
                  });
                },
                icon: const Icon(Icons.delete_outline, color: Colors.red),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _courtTopHeader(Map<String, dynamic> court) {
    final courtNo = _value(court, ["court_no", "courtNumber"]) ?? "";
    final type = _value(court, ["sports_type", "sportsType"]) ?? "Court";
    final status = (_value(court, ["status"]) ?? "available").toString();

    return Row(
      children: [
        Container(
          height: 48,
          width: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.sports, color: Color(0xFF0D6EFD)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Court $courtNo",
                style: GoogleFonts.poppins(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                _capitalize(type.toString()),
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
        _statusChip(status),
      ],
    );
  }

  Widget _courtTypeDropdown(int courtIndex, Map<String, dynamic> court) {
    const types = ["indoor", "outdoor"];

    final value = (_value(court, ["sports_type", "sportsType"]) ?? "indoor")
        .toString()
        .toLowerCase();

    return DropdownButtonFormField<String>(
      initialValue: types.contains(value) ? value : "indoor",
      decoration: _inputDecoration("Court Type"),
      items: types.map((e) {
        return DropdownMenuItem(value: e, child: Text(_capitalize(e)));
      }).toList(),
      onChanged: (v) {
        if (v == null) return;
        onUpdateCourtField(courtIndex, "sports_type", v);
      },
    );
  }

  Widget _statusDropdown(int courtIndex, Map<String, dynamic> court) {
    const statuses = ["available", "unavailable", "maintenance"];

    final value = (_value(court, ["status"]) ?? "available")
        .toString()
        .toLowerCase();

    return DropdownButtonFormField<String>(
      initialValue: statuses.contains(value) ? value : "available",
      decoration: _inputDecoration("Status"),
      items: statuses.map((e) {
        return DropdownMenuItem(value: e, child: Text(_capitalize(e)));
      }).toList(),
      onChanged: (v) async {
        if (v == null) return;

        final allowed = await onCourtStatusChange(court, v);
        if (!allowed) return;

        onUpdateCourtField(courtIndex, "status", v);
      },
    );
  }

  Widget _editableTextField({
    required String label,
    required String? value,
    required TextInputType keyboardType,
    required ValueChanged<String> onChanged,
  }) {
    return TextFormField(
      initialValue: value ?? "",
      keyboardType: keyboardType,
      decoration: _inputDecoration(label),
      onChanged: onChanged,
    );
  }

  Widget _datePickerBox({
    required BuildContext context,
    required String label,
    required dynamic value,
    required ValueChanged<String> onSelected,
  }) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _parseDate(value),
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
        );

        if (picked != null) {
          final formatted =
              "${picked.year.toString().padLeft(4, "0")}-${picked.month.toString().padLeft(2, "0")}-${picked.day.toString().padLeft(2, "0")}";
          onSelected(formatted);
        }
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: _inputBoxDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _inputLabel(label),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value == null || value.toString().isEmpty
                        ? "Select Date"
                        : value.toString(),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _timePickerBox({
    required BuildContext context,
    required String label,
    required dynamic value,
    required ValueChanged<String> onSelected,
  }) {
    return InkWell(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: _parseTime(value),
        );

        if (picked != null) {
          final time =
              "${picked.hour.toString().padLeft(2, "0")}:${picked.minute.toString().padLeft(2, "0")}:00";
          onSelected(time);
        }
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: _inputBoxDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _inputLabel(label),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.access_time, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _formatTime(value),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _checkboxCard({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFD6E8FF)),
        ),
        child: Row(
          children: [
            Checkbox(
              value: value,
              activeColor: const Color(0xFF0D6EFD),
              onChanged: (v) => onChanged(v ?? false),
            ),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _subTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF111827),
      ),
    );
  }

  Widget _statusChip(String status) {
    final s = status.toLowerCase();
    final isAvailable = s == "available";

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isAvailable ? const Color(0xFFE7F8EF) : const Color(0xFFFFEEEE),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        _capitalize(status),
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isAvailable ? Colors.green : Colors.red,
        ),
      ),
    );
  }

  Widget _emptyCourt() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          const Icon(Icons.sports, size: 42, color: Colors.grey),
          const SizedBox(height: 8),
          Text(
            "No courts available",
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _emptySmall(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
      ),
    );
  }

  Widget _inputLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600]),
    );
  }

  BoxDecoration _inputBoxDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.grey.shade300),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Colors.grey.shade200),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.06),
          blurRadius: 14,
          offset: const Offset(0, 5),
        ),
      ],
    );
  }

  void _updateScheduleGroupField(
    int courtIndex,
    int scheduleGroupIndex,
    String key,
    dynamic value,
  ) {
    onUpdateCourtField(courtIndex, "schedule_group_update", {
      "scheduleGroupIndex": scheduleGroupIndex,
      "key": key,
      "value": value,
    });
  }

  dynamic _value(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      if (map.containsKey(key)) return map[key];
    }
    return null;
  }

  List<Map<String, dynamic>> _extractScheduleGroups(
    Map<String, dynamic> court,
  ) {
    final slotDetails = court["slot_details"];

    if (slotDetails is List) {
      return List<Map<String, dynamic>>.from(slotDetails);
    }

    return [];
  }

  String _safeDay(dynamic value) {
    const days = [
      "Monday",
      "Tuesday",
      "Wednesday",
      "Thursday",
      "Friday",
      "Saturday",
      "Sunday",
      "Sunday And National Holiday",
    ];

    final day = value?.toString() ?? "Monday";
    return days.contains(day) ? day : "Monday";
  }

  DateTime _parseDate(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return DateTime.now();
    }

    return DateTime.tryParse(value.toString()) ?? DateTime.now();
  }

  TimeOfDay _parseTime(dynamic value) {
    if (value == null) return TimeOfDay.now();

    final parts = value.toString().split(":");

    if (parts.length >= 2) {
      return TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 9,
        minute: int.tryParse(parts[1]) ?? 0,
      );
    }

    return TimeOfDay.now();
  }

  String _formatTime(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return "Select Time";
    }

    final parts = value.toString().split(":");

    if (parts.length >= 2) {
      return "${parts[0].padLeft(2, "0")}:${parts[1].padLeft(2, "0")}";
    }

    return value.toString();
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}
