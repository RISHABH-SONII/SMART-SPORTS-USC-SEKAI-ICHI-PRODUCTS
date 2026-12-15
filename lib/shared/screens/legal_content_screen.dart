import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/circular_back_button.dart';

enum LegalContentType { privacyPolicy, termsOfService }

class LegalContentScreen extends StatelessWidget {
  final LegalContentType type;

  const LegalContentScreen({super.key, required this.type});

  static const String sekaiAboutUrl = 'https://sekai-ichi.com/';

  bool get isPrivacy => type == LegalContentType.privacyPolicy;
  String get screenTitle => isPrivacy ? 'Privacy Policy' : 'Terms of Service';
  String get headerTitle => isPrivacy ? 'PRIVACY POLICY' : 'TERMS & CONDITIONS';
  String get webUrl => 'https://sekai-ichi.com/';

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections = isPrivacy ? _privacySections : _termsSections;
    final bulletPoints = isPrivacy ? _privacyHighlights : _termsHighlights;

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
          screenTitle,
          style: GoogleFonts.montserrat(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1E283B),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Open Web Version',
            icon: const Icon(Icons.open_in_browser_rounded, color: Color(0xFF1E40AF)),
            onPressed: () => _launchUrl(webUrl),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Main Header Card with Accent Line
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
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          headerTitle,
                          style: GoogleFonts.montserrat(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1E283B),
                            letterSpacing: 0.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 8.h),
                        Container(
                          width: 80.w,
                          height: 2.5.h,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E40AF),
                            borderRadius: BorderRadius.circular(2.r),
                          ),
                        ),
                        SizedBox(height: 12.h),
                        Text(
                          isPrivacy
                              ? 'We are committed to maintaining the confidentiality, integrity, and security of all personal data collected through the Smart Sports platform.'
                              : 'These terms and conditions govern your access to and participation in all services, turf reservations, coaching sessions, and community sports activities provided by Smart Sports.',
                          style: GoogleFonts.montserrat(
                            fontSize: 12.8.sp,
                            color: const Color(0xFF4B5563),
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 14.h),

                  // Sections Cards
                  ...sections.map(
                    (sec) => Container(
                      width: double.infinity,
                      margin: EdgeInsets.only(bottom: 12.h),
                      padding: EdgeInsets.all(16.r),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16.r),
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 4.w,
                                height: 16.h,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E40AF),
                                  borderRadius: BorderRadius.circular(2.r),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: Text(
                                  sec['title']!,
                                  style: GoogleFonts.montserrat(
                                    fontSize: 14.5.sp,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF1E283B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 10.h),
                          Text(
                            sec['body']!,
                            style: GoogleFonts.montserrat(
                              fontSize: 12.5.sp,
                              color: const Color(0xFF4B5563),
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Highlights / Key Points Card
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
                              padding: EdgeInsets.all(6.r),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: const Icon(
                                Icons.shield_outlined,
                                color: Color(0xFF1E40AF),
                                size: 18,
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Text(
                              isPrivacy
                                  ? 'Key Privacy Commitments'
                                  : 'Important Rules & Standards',
                              style: GoogleFonts.montserrat(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1E283B),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12.h),
                        ...bulletPoints.map(
                          (item) => Padding(
                            padding: EdgeInsets.symmetric(vertical: 6.h),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 24.r,
                                  height: 24.r,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(7.r),
                                  ),
                                  child: Image.asset(
                                    'assets/images/pointing_right.png',
                                    width: 15.r,
                                    height: 15.r,
                                    color: const Color(0xFF1E40AF),
                                    errorBuilder: (context, error, stackTrace) =>
                                        const Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      color: Color(0xFF1E40AF),
                                      size: 12,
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

                  // Action Link to Official Website
                  Center(
                    child: InkWell(
                      onTap: () => _launchUrl(webUrl),
                      borderRadius: BorderRadius.circular(10.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(color: const Color(0xFFBFDBFE)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.language_rounded,
                              color: Color(0xFF1E40AF),
                              size: 18,
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              'Official Web Link: www.sekai-ichi.com',
                              style: GoogleFonts.montserrat(
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1E40AF),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: 16.h),
                ],
              ),
            ),
          ),

          // Bottom Bar - Modernized SEKAI-ICHI Developer Card
          // Opens: https://sekai-ichi.com/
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

  static const List<Map<String, String>> _privacySections = [
    {
      'title': 'Information We Collect',
      'body':
          'We collect user information including your full name, email address, phone number, and location necessary to process court bookings and coach schedules.',
    },
    {
      'title': 'How We Protect Your Data',
      'body':
          'All payment and transaction information is secured via high-grade TLS encryption and compliant payment gateways. We never store credit card numbers on our local databases.',
    },
  ];

  static const List<String> _privacyHighlights = [
    'No sharing or selling of user personal information to unverified third parties.',
    'Transparent management of booking histories and player records.',
    'Full rights for users to request data correction or account deletion at any time.',
  ];

  static const List<Map<String, String>> _termsSections = [
    {
      'title': 'Account & Membership Usage',
      'body':
          'Users must maintain accurate account credentials. Club memberships and privilege booking slots are non-transferable unless permitted by facility policy.',
    },
    {
      'title': 'Cancellation & Facility Policies',
      'body':
          'Cancellations must be processed within the allowed cancellation window prior to court slot timing to be eligible for credits or refunds.',
    },
  ];

  static const List<String> _termsHighlights = [
    'Strict adherence to venue sportsmanship, safety rules, and fair court usage.',
    'Compliance with club schedule rules and coach appointment timings.',
    'Immediate reporting of unauthorized bookings or account discrepancies.',
  ];
}
