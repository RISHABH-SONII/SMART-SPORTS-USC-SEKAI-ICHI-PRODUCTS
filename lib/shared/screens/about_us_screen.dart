import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/circular_back_button.dart';

class AboutUsScreen extends StatelessWidget {
  final String? appVersion;

  const AboutUsScreen({super.key, this.appVersion});

  static const String sekaiAboutUrl = 'https://sekai-ichi.com/about-sekai-ichi.php';

  Future<void> _launchUrl(String urlString) async {
    final uri = Uri.parse(urlString);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final servicesItems = [
      'Innovative court and turf booking with real-time slot scheduling.',
      'Reaching active sports lovers, youth, and professional athletes of all age groups.',
      'A premium service with coaching, club memberships, and tournament opportunities.',
      'Certified trainers, verified partner venues, and competitive sports management.',
    ];

    return Scaffold(
      backgroundColor: AppTheme.pageBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: Padding(
          padding: EdgeInsets.only(left: 12.w),
          child: Center(
            child: CircularBackButton(
              size: 30.r,
              iconSize: 14.r,
              borderWidth: 1.5.r,
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
        ),
        title: Text(
          'About Us',
          style: GoogleFonts.montserrat(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1E283B),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Modern Banner Image Card with Overlay Badge
                  Container(
                    width: double.infinity,
                    height: 190.h,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16.r),
                            child: Image.asset(
                              'assets/images/landing_bg.jpg',
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        // Subtle gradient overlay for contrast
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16.r),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.65),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // App Name & Version Badge overlaid
                        Positioned(
                          left: 16.w,
                          bottom: 14.h,
                          right: 16.w,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Smart Sports',
                                    style: GoogleFonts.montserrat(
                                      fontSize: 20.sp,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    'Play. Connect. Excel.',
                                    style: GoogleFonts.montserrat(
                                      fontSize: 12.sp,
                                      color: Colors.white70,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              if (appVersion != null)
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10.w,
                                    vertical: 4.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(12.r),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.4),
                                    ),
                                  ),
                                  child: Text(
                                    'v$appVersion',
                                    style: GoogleFonts.montserrat(
                                      fontSize: 11.5.sp,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 16.h),

                  // Overview & Region Card (Modern styled card)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16.r),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: Colors.white, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(7.r),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: const Icon(
                                Icons.sports_tennis_rounded,
                                color: Color(0xFF1E40AF),
                                size: 18,
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Text(
                              'About Us',
                              style: GoogleFonts.montserrat(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1E283B),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12.h),
                        Text(
                          'Smart Sports is a leading sports platform committed to serving sports enthusiasts, clubs, coaches, and players. The features of our application are mainly player-centric and promote the values of fitness, fair play, equality, and athletic excellence.',
                          style: GoogleFonts.montserrat(
                            fontSize: 12.8.sp,
                            color: const Color(0xFF4B5563),
                            height: 1.55,
                          ),
                        ),
                        SizedBox(height: 14.h),
                        Text(
                          'Especially in The Region of Sports & Athletics',
                          style: GoogleFonts.montserrat(
                            fontSize: 14.5.sp,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1E283B),
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Container(
                          width: double.infinity,
                          height: 1.h,
                          color: const Color(0xFFF1F5F9),
                        ),
                        SizedBox(height: 10.h),
                        Text(
                          'We have a strong presence across partner venues and sports facilities. Our application is available for sports lovers of all skill levels. We have designed comprehensive features which promote fitness, active lifestyles, fair competition, and knowledge among the athletic community.',
                          style: GoogleFonts.montserrat(
                            fontSize: 12.8.sp,
                            color: const Color(0xFF4B5563),
                            height: 1.55,
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 14.h),

                  // Services Section Card (Modern styled with pointing indicators)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16.r),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: Colors.white, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(7.r),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: const Icon(
                                Icons.verified_rounded,
                                color: Color(0xFF16A34A),
                                size: 18,
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Text(
                              'Our Services',
                              style: GoogleFonts.montserrat(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1E283B),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10.h),
                        Text(
                          'We offer the ever best services for our players and partner clubs. Smart Sports brand name is known for quality offering the competitive edge in the sports industry.',
                          style: GoogleFonts.montserrat(
                            fontSize: 12.8.sp,
                            color: const Color(0xFF4B5563),
                            height: 1.5,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        Container(
                          width: double.infinity,
                          height: 1.h,
                          color: const Color(0xFFF1F5F9),
                        ),
                        SizedBox(height: 8.h),
                        ...servicesItems.map(
                          (item) => Padding(
                            padding: EdgeInsets.symmetric(vertical: 7.h),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Modern pointer pill with pointing_right icon
                                Container(
                                  width: 26.r,
                                  height: 26.r,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(8.r),
                                  ),
                                  child: Image.asset(
                                    'assets/images/pointing_right.png',
                                    width: 16.r,
                                    height: 16.r,
                                    color: const Color(0xFF1E40AF),
                                    errorBuilder: (context, error, stackTrace) =>
                                        const Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      color: Color(0xFF1E40AF),
                                      size: 13,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12.w),
                                Expanded(
                                  child: Text(
                                    item,
                                    style: GoogleFonts.montserrat(
                                      fontSize: 12.5.sp,
                                      color: const Color(0xFF334155),
                                      height: 1.4,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 16.h),
                ],
              ),
            ),
          ),

          // Bottom Bar - Modernized SEKAI-ICHI Developer Card
          // Opens: https://sekai-ichi.com/about-sekai-ichi.php
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 12.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(18.r)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () => _launchUrl(sekaiAboutUrl),
                  borderRadius: BorderRadius.circular(12.r),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Row(
                      children: [
                        // White badge for logo
                        Container(
                          width: 85.w,
                          height: 38.h,
                          padding: EdgeInsets.all(4.r),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Image.asset(
                            'assets/images/sekai_logo.png',
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) => Center(
                              child: Text(
                                'SEKAI-ICHI',
                                style: GoogleFonts.montserrat(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11.sp,
                                  color: const Color(0xFF1E40AF),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Developed by',
                                style: GoogleFonts.montserrat(
                                  fontSize: 10.5.sp,
                                  color: const Color(0xFF94A3B8),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                'SEKAI-ICHI Engineering and IT Solutions Pvt. Ltd.',
                                style: GoogleFonts.montserrat(
                                  fontSize: 11.2.sp,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.open_in_new_rounded,
                          color: Color(0xFF93C5FD),
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  '@ copyrights Smart Sports. All rights reserved',
                  style: GoogleFonts.montserrat(
                    fontSize: 10.sp,
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
