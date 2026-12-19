import 'package:flutter/material.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

/// A custom checkbox card used across registration forms.
///
/// Features a full-width container matching the card design system with a
/// square checkbox on the left and crisp dark text.
class SameAsSignupCheckbox extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final EdgeInsetsGeometry? margin;

  const SameAsSignupCheckbox({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        gradient: AppTheme.selectionGradient,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onChanged(!value),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                // Custom Square Checkbox
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: value ? const Color(0xFF1B263B) : Colors.transparent,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: value ? const Color(0xFF1B263B) : const Color(0xFF475569),
                      width: 1.8,
                    ),
                  ),
                  child: value
                      ? const Icon(Icons.check, size: 12, color: Colors.white)
                      : null,
                ),
                const SizedBox(width: 10),
                // Label Text
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1B263B),
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
