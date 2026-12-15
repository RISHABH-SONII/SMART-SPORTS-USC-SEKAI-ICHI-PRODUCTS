import 'package:flutter/material.dart';

import 'court_schedule_colors.dart';

class ScheduleTopActionBar extends StatelessWidget {
  const ScheduleTopActionBar({
    super.key,
    required this.onImport,
    required this.onExport,
    required this.onCancel,
    required this.onSave,
  });

  final VoidCallback onImport;
  final VoidCallback onExport;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.96),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CourtScheduleColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          _ActionButton(
            title: 'Import',
            icon: Icons.file_upload_outlined,
            color: const Color(0xFF7C3AED),
            onTap: onImport,
          ),
          const SizedBox(width: 8),
          _ActionButton(
            title: 'Export',
            icon: Icons.file_download_outlined,
            color: const Color(0xFF0891B2),
            onTap: onExport,
          ),
          const SizedBox(width: 8),
          _ActionButton(
            title: 'Cancel',
            icon: Icons.close_rounded,
            color: const Color(0xFF64748B),
            onTap: onCancel,
          ),
          const SizedBox(width: 8),
          _ActionButton(
            title: 'Save',
            icon: Icons.check_rounded,
            color: CourtScheduleColors.primaryBlue,
            onTap: onSave,
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 46,
          decoration: BoxDecoration(
            color: color.withOpacity(0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.24)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
