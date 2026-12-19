import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ChangeScheduleSection extends StatefulWidget {
  final String scheduleType;
  final String? fromDate;
  final String? toDate;
  final String note;

  final ValueChanged<String?> onTypeChanged;
  final VoidCallback onSelectFromDate;
  final VoidCallback onSelectToDate;
  final ValueChanged<String> onNoteChanged;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const ChangeScheduleSection({
    super.key,
    required this.scheduleType,
    required this.fromDate,
    required this.toDate,
    required this.note,
    required this.onTypeChanged,
    required this.onSelectFromDate,
    required this.onSelectToDate,
    required this.onNoteChanged,
    required this.onCancel,
    required this.onSave,
  });

  @override
  State<ChangeScheduleSection> createState() =>
      _ChangeScheduleSectionState();
}

class _ChangeScheduleSectionState
    extends State<ChangeScheduleSection> {

  late TextEditingController fromController;
  late TextEditingController toController;
  late TextEditingController noteController;

  @override
  void initState() {
    super.initState();

    fromController =
        TextEditingController(text: widget.fromDate ?? '');

    toController =
        TextEditingController(text: widget.toDate ?? '');

    noteController =
        TextEditingController(text: widget.note);
  }

  @override
  void didUpdateWidget(covariant ChangeScheduleSection oldWidget) {
    super.didUpdateWidget(oldWidget);

    // 🔥 THIS FIXES UI NOT UPDATING

    if (oldWidget.fromDate != widget.fromDate) {
      fromController.text = widget.fromDate ?? '';
    }

    if (oldWidget.toDate != widget.toDate) {
      toController.text = widget.toDate ?? '';
    }

    if (oldWidget.note != widget.note) {
      noteController.text = widget.note;
    }
  }

  @override
  void dispose() {
    fromController.dispose();
    toController.dispose();
    noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isMaintenance =
        widget.scheduleType == 'Maintenance';

    return Container(
      decoration: _boxDecoration(),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Text(
              'Change Schedule',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 16),

            Row(
              children: [

                // ================= TYPE =================
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: widget.scheduleType,
                    decoration: _inputDecoration(),
                    items: ['Closure', 'Maintenance']
                        .map(
                          (value) => DropdownMenuItem(
                        value: value,
                        child: Text(value),
                      ),
                    )
                        .toList(),
                    onChanged: widget.onTypeChanged,
                  ),
                ),

                const SizedBox(width: 16),

                // ================= FROM =================
                Expanded(
                  child: TextFormField(
                    controller: fromController,
                    readOnly: true,
                    decoration: _inputDecoration(
                      suffixIcon: const Icon(Icons.calendar_today),
                    ),
                    onTap: widget.onSelectFromDate,
                  ),
                ),

                if (isMaintenance) ...[
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: toController,
                      readOnly: true,
                      decoration: _inputDecoration(
                        suffixIcon:
                        const Icon(Icons.calendar_today),
                      ),
                      onTap: widget.onSelectToDate,
                    ),
                  ),
                ],
              ],
            ),

            const SizedBox(height: 16),

            // ================= NOTE =================
            TextFormField(
              controller: noteController,
              maxLines: 3,
              decoration: _inputDecoration(label: 'Note'),
              onChanged: widget.onNoteChanged,
            ),

            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: widget.onCancel,
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: widget.onSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                    const Color(0xFF1E40AF),
                  ),
                  child: Text(
                    widget.scheduleType == 'Closure'
                        ? 'Close'
                        : 'Save',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
      {Widget? suffixIcon, String? label}) {
    return InputDecoration(
      labelText: label,
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }

  BoxDecoration _boxDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
    );
  }
}