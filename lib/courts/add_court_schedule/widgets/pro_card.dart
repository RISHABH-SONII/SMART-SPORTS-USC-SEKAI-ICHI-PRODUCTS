import 'package:flutter/material.dart';
import 'package:smart_sports/courts/add_court_schedule/widgets/court_schedule_colors.dart';

class ProCard extends StatelessWidget {
  const ProCard({
    super.key,
    required this.title,
    required this.child,
    this.action,
    this.icon = Icons.grid_view_rounded,
    this.usePrimaryGradient = false,
  });

  final String title;
  final Widget child;
  final Widget? action;
  final IconData icon;
  final bool usePrimaryGradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: CourtScheduleColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              gradient: usePrimaryGradient
                  ? const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF60A5FA)])
                  : const LinearGradient(colors: [Color(0xFFF8FAFC), Color(0xFFEFF6FF)]),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Row(
              children: [
                Container(
                  height: 34,
                  width: 34,
                  decoration: BoxDecoration(
                    color: usePrimaryGradient
                        ? Colors.white.withOpacity(0.2)
                        : CourtScheduleColors.primaryBlue.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: usePrimaryGradient
                        ? Colors.white
                        : CourtScheduleColors.primaryBlue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: usePrimaryGradient
                          ? Colors.white
                          : CourtScheduleColors.darkText,
                    ),
                  ),
                ),
                if (action != null) action!,
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    );
  }
}
