import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FinancialSummaryCard extends StatelessWidget {
  final String title;
  final String amount;
  final Color cardColor;
  final bool isExpanded;
  final IconData? icon;

  const FinancialSummaryCard({
    super.key,
    required this.title,
    required this.amount,
    required this.cardColor,
    this.isExpanded = true,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    Widget card = Container(
      height: 95,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.25,
              letterSpacing: 0.2,
            ),
          ),
          Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );

    return isExpanded ? Expanded(child: card) : card;
  }
}
