import 'package:flutter/material.dart';

class CourtScheduleHeader extends StatelessWidget {
  const CourtScheduleHeader({super.key, required this.onAddCourt});

  final VoidCallback? onAddCourt;

  @override
  Widget build(BuildContext context) {
    final isDisabled = onAddCourt == null;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Court Schedule',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF212529),
            fontFamily: 'Montserrat',
          ),
        ),
        GestureDetector(
          onTap: onAddCourt,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isDisabled
                  ? const Color(0xFF22284F).withOpacity(0.5)
                  : const Color(0xFF22284F),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.add, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text(
                  'Add Court',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    fontFamily: 'Montserrat',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
