import 'package:flutter/material.dart';

class HealthBenefitsCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool?> onChanged;
  final String label;
  final bool isPlain;
  final bool isProfileStyle;
  final Color? activeColor;

  const HealthBenefitsCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'Employer Supports Health Benefits',
    this.isPlain = false,
    this.isProfileStyle = false,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    if (isProfileStyle) {
      final greenColor = activeColor ?? const Color(0xFF2E7D32);
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        child: Row(
          children: [
            SizedBox(
              height: 20,
              width: 20,
              child: Checkbox(
                value: value,
                onChanged: onChanged,
                activeColor: greenColor,
                checkColor: Colors.white,
                side: BorderSide(
                  color: value ? greenColor : Colors.grey.shade400,
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: const VisualDensity(
                  horizontal: -4,
                  vertical: -4,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Employer supports health benefits',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade800,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 24,
          width: 24,
          child: Theme(
            data: ThemeData(
              unselectedWidgetColor: const Color(0xFF1B263B),
            ),
            child: Checkbox(
              value: value,
              onChanged: onChanged,
              activeColor: const Color(0xFF1B263B), // Dark navy
              checkColor: Colors.white,
              side: const BorderSide(
                color: Color(0xFF1B263B),
                width: 1.5,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(3),
              ),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: const VisualDensity(
                horizontal: -4,
                vertical: -4,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1B263B),
          ),
        ),
      ],
    );

    if (isPlain) {
      return Align(
        alignment: Alignment.centerLeft,
        child: row,
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        child: row,
      ),
    );
  }
}
