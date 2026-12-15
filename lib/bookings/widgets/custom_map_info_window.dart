import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:smart_sports/common/models/nearby_club_branch.dart';

class CustomMapInfoWindow extends StatelessWidget {
  final NearbyClubBranch branch;
  final VoidCallback onSelectClub;

  const CustomMapInfoWindow({
    super.key,
    required this.branch,
    required this.onSelectClub,
  });

  @override
  Widget build(BuildContext context) {
    final String statusText = branch.mapStatusLabel;
    final Color statusColor = branch.mapMarkerCode == 'A'
        ? const Color(0xFF34C759)
        : (branch.mapMarkerCode == 'R' ? Colors.amber : Colors.red);
    final String rating = branch.rating.toStringAsFixed(1);
    final int discountVal = branch.maxDiscount;
    final String discount = discountVal > 0 ? '$discountVal% Off' : '';

    return Positioned(
      bottom: 20,
      left: 16,
      right: 16,
      child: PointerInterceptor(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Main Card
            Container(
              margin: const EdgeInsets.only(left: 12),
              padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Row: Title, Available Pill, Dots
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          branch.branchName,
                          style: GoogleFonts.poppins(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                            height: 1.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          statusText,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      SizedBox(width: 1.w),
                      Icon(Icons.more_vert, color: const Color(0xFF007BFF), size: 20.sp),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Location Pill
                  Container(
                    width: 80.w,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8AB4F8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      branch.fullAddress,
                      style: GoogleFonts.poppins(
                        fontSize: 9.sp,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  // Bottom Row: Rating vs Discount & Button
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Rating Section
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rating',
                            style: GoogleFonts.poppins(
                              color: Colors.grey.shade500,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(width: 12.w),
                              Text(
                                rating,
                                style: GoogleFonts.poppins(
                                  fontSize: 36.sp,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black87,
                                  height: 1.1,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: List.generate(5, (index) {
                              final double ratingVal = double.tryParse(rating) ?? 0.0;
                              if (ratingVal >= index + 1) {
                                return Icon(Icons.star_rounded, color: Colors.amber, size: 16.sp);
                              } else if (ratingVal > index) {
                                return Icon(Icons.star_half_rounded, color: Colors.amber, size: 16.sp);
                              } else {
                                return Icon(Icons.star_outline_rounded, color: Colors.amber, size: 16.sp);
                              }
                            }),
                          ),
                        ],
                      ),
                      const Spacer(),
                      // Discount & Button Section
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (discountVal > 0) ...[
                            Text(
                              discount,
                              style: GoogleFonts.poppins(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1B263B),
                                height: 1.2,
                              ),
                            ),
                            Text(
                              'SPECIAL DISCOUNT',
                              style: GoogleFonts.poppins(
                                fontSize: 9.5.sp,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF1B263B),
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          SizedBox(
                            width: 120,
                            child: ElevatedButton(
                              onPressed: onSelectClub,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF007BFF),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                elevation: 0,
                              ),
                              child: Text(
                                'Select Club',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.sp,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
