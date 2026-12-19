import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BuildSearchField extends StatelessWidget {
  final String label;
  final String value;
  final IconData? icon;
  final VoidCallback onTap;

  const BuildSearchField({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.black, width: 1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.grey.shade600, size: 20),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.keyboard_arrow_down, color: Colors.black, size: 24),
          ],
        ),
      ),
    );
  }
}
