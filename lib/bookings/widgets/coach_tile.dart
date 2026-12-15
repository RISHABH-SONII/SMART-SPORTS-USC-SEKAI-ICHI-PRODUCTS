import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CoachTile extends StatelessWidget {
  final String name;
  final String email;
  final String imageUrl;
  final double size;

  const CoachTile({
    super.key,
    required this.name,
    required this.email,
    required this.imageUrl,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final displayImageUrl = imageUrl.isNotEmpty
        ? imageUrl
        : 'https://i.pravatar.cc/150?img=${(name.hashCode.abs() % 70) + 1}';
    return Row(
      children: [
        CircleAvatar(
          radius: size / 2,
          backgroundImage: NetworkImage(displayImageUrl),
          backgroundColor: Colors.grey.shade300,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                email,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
