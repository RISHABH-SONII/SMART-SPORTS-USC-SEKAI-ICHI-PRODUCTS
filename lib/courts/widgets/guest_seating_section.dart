import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GuestSeatingSection extends StatelessWidget {
  final bool guestSeatingAvailable;
  final String capacity;
  final ValueChanged<bool> onAvailabilityChanged;
  final ValueChanged<String> onCapacityChanged;

  const GuestSeatingSection({
    super.key,
    required this.guestSeatingAvailable,
    required this.capacity,
    required this.onAvailabilityChanged,
    required this.onCapacityChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _boxDecoration(),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Guest Seating',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Checkbox(
                  value: guestSeatingAvailable,
                  onChanged: (value) =>
                      onAvailabilityChanged(value ?? false),
                  activeColor: const Color(0xFF1E40AF),
                ),
                Text(
                  'Available',
                  style: GoogleFonts.poppins(fontSize: 14),
                ),

                const SizedBox(width: 16),

                Checkbox(
                  value: !guestSeatingAvailable,
                  onChanged: (value) =>
                      onAvailabilityChanged(!(value ?? false)),
                  activeColor: const Color(0xFF1E40AF),
                ),
                Text(
                  'Not Available',
                  style: GoogleFonts.poppins(fontSize: 14),
                ),
              ],
            ),

            const SizedBox(height: 16),

            TextFormField(
              initialValue: capacity,
              decoration: InputDecoration(
                labelText: 'Capacity',
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              onChanged: onCapacityChanged,
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _boxDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withOpacity(0.1),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }
}