import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class MembershipTypeSelector extends StatelessWidget {
  final String selectedType; // 'Free' or 'Privilege'
  final ValueChanged<String> onChanged;

  const MembershipTypeSelector({
    super.key,
    required this.selectedType,
    required this.onChanged,
  });

  bool get _isFree => selectedType.toLowerCase().contains('free');

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. Slim background track capsule
          Container(
            height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 1),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFE8F2FA),
                  Color(0xFFB5D4EA),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),

          // 2. Taller active floating pill overlay & tab buttons
          Row(
            children: [
              // FREE MEMBERSHIP TAB
              Expanded(
                child: GestureDetector(
                  onTap: () => onChanged('Free'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: _isFree ? 46 : 34,
                    alignment: Alignment.center,
                    decoration: _isFree
                        ? BoxDecoration(
                            color: const Color(0xFF223048),
                            borderRadius: BorderRadius.circular(23),
                            border: Border.all(color: Colors.white, width: 1),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          )
                        : const BoxDecoration(color: Colors.transparent),
                    child: Text(
                      'FREE MEMBERSHIP',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.montserrat(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _isFree ? Colors.white : Colors.black,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
              ),

              // PRIVILEGE MEMBERSHIP TAB
              Expanded(
                child: GestureDetector(
                  onTap: () => onChanged('Privilege'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: !_isFree ? 46 : 34,
                    alignment: Alignment.center,
                    decoration: !_isFree
                        ? BoxDecoration(
                            color: const Color(0xFF223048),
                            borderRadius: BorderRadius.circular(23),
                            border: Border.all(color: Colors.white, width: 1),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          )
                        : const BoxDecoration(color: Colors.transparent),
                    child: Text(
                      'PRIVILEGE MEMBERSHIP',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.montserrat(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: !_isFree ? Colors.white : Colors.black,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
