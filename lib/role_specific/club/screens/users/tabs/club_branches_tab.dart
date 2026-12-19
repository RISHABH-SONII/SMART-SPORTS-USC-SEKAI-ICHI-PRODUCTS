import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/shared/widgets/booking_step_bar.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/for_all/users/providers/common_users_provider.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/common_user_card_shimmer.dart';
import 'package:smart_sports/shared/widgets/role_sidebar_theme.dart';
import 'package:smart_sports/shared/widgets/section_header_with_line.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

/// Club role-specific Branches tab (Read-Only / View-Only mode).
/// High-fidelity design matching exact Figma specs and user screenshots.
class ClubBranchesTab extends ConsumerStatefulWidget {
  final int? userId;
  final UserRole role;

  const ClubBranchesTab({super.key, required this.userId, required this.role});

  @override
  ConsumerState<ClubBranchesTab> createState() => _ClubBranchesTabState();
}

class _ClubBranchesTabState extends ConsumerState<ClubBranchesTab> {
  @override
  Widget build(BuildContext context) {
    if (widget.userId == null || widget.userId! <= 0) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text("Branches can only be viewed for existing users."),
        ),
      );
    }

    final asyncData = ref.watch(commonUserBranchesProvider(widget.userId!));
    final theme = RoleSidebarThemes.of(widget.role);
    final accentColor = theme.background.colors.last;

    return asyncData.when(
      loading: () => const BranchesTabShimmer(),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 44, color: Colors.red),
              const SizedBox(height: 12),
              const Text('Failed to load branch details'),
              const SizedBox(height: 8),
              Text(
                e.toString(),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[700]),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  ref.invalidate(commonUserBranchesProvider(widget.userId!));
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (payload) {
        final rawBranches = payload['branches'];
        final parsedBranches = <Map<String, dynamic>>[];

        if (rawBranches is List) {
          for (final b in rawBranches) {
            if (b is Map) {
              parsedBranches.add(Map<String, dynamic>.from(b));
            }
          }
        }

        return _ClubBranchesContent(
          branches: parsedBranches,
          noOfBranches: payload['no_of_branches'] is int
              ? payload['no_of_branches'] as int
              : (int.tryParse(
                      '${payload['no_of_branches'] ?? parsedBranches.length}',
                    ) ??
                    parsedBranches.length),
          role: widget.role,
          accentColor: accentColor,
        );
      },
    );
  }
}

class _ClubBranchesContent extends StatelessWidget {
  final List<Map<String, dynamic>> branches;
  final int noOfBranches;
  final UserRole role;
  final Color accentColor;

  const _ClubBranchesContent({
    required this.branches,
    required this.noOfBranches,
    required this.role,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    if (branches.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F3FA),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Number Of Branches',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$noOfBranches',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '(It Will Be Paid Service To Use This Platform For More Than 1 Branch)',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFFF3B30),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Column(
                  children: [
                    Icon(Icons.storefront_outlined, size: 48, color: Colors.grey[400]),
                    const SizedBox(height: 12),
                    Text(
                      'No branches available',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final list = branches;

    final allSportsSame = list.every((b) {
      final val = b['is_sports_same_for_each_branch'] ?? b['allSportsSame'];
      return val == 1 || val == true;
    });

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Number of Branches Header Card with Red Notice
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F3FA),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Number Of Branches',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${noOfBranches > 0 ? noOfBranches : list.length}',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '(It Will Be Paid Service To Use This Platform For More Than 1 Branch)',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFFF3B30),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Checkbox Box: All Sports Are Same For Each Branch
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F3FA),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: allSportsSame,
                    onChanged: null,
                    activeColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    side: const BorderSide(color: Colors.black87, width: 1.5),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'All Sports Are Same For Each Branch',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Branch Cards List
          ...List.generate(list.length, (index) {
            final branch = list[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: _ClubBranchCardItem(
                branch: branch,
                index: index,
                accentColor: accentColor,
              ),
            );
          }),
        ],
      ),
    );
  }

  Map<String, dynamic> _defaultBranch(int index) => {
    'id': index,
    'club_name': 'Stan Proko',
    'no_of_users': 1,
    'user_type': 'Internal User',
    'is_address_is_same_as_user': 1,
    'is_contact_details_is_same_user': 1,
    'address_line_1': 'Xyz',
    'address_line_2': 'Xyz',
    'city': 'Xyz',
    'state': 'Xyz',
    'zip_code': 'Xyz',
    'country': 'Xyz',
    'office_phone': '+91 9876543210',
    'mobile_phone': '+91 9876543210',
    'company_website': 'https://abc.com',
    'sports_names': <String>['Tennis', 'Baseball', 'Cricket', 'Basketball'],
    'operational_details': <Map<String, dynamic>>[
      {
        'open_days': 'Weekdays',
        'club_start_time': '00:00',
        'club_end_time': '00:00',
      },
      {
        'open_days': 'Weekdays',
        'club_start_time': '00:00',
        'club_end_time': '00:00',
      },
    ],
  };
}

class _ClubBranchCardItem extends StatelessWidget {
  final Map<String, dynamic> branch;
  final int index;
  final Color accentColor;

  const _ClubBranchCardItem({
    required this.branch,
    required this.index,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final title = 'Branch ${index + 1} Details';

    final clubNameVal =
        (branch['club_name'] ??
                branch['branch_name'] ??
                branch['clubName'] ??
                'Stan Proko')
            .toString();
    final userTypeVal =
        (branch['user_type'] ?? branch['role'] ?? 'Internal User').toString();

    final addressSame =
        (branch['is_address_is_same_as_user'] == 1) ||
        (branch['is_address_same_as_user'] == 1) ||
        (branch['addressSameAsSignUp'] == true);

    final contactSame =
        (branch['is_contact_details_is_same_user'] == 1) ||
        (branch['is_contact_same_as_user'] == 1) ||
        (branch['contactSameAsSignUp'] == true);

    final sportsList = _parseSports(branch['sports_names'] ?? branch['sports']);

    final addr1 = (branch['address_line_1'] ?? branch['addressLine1'] ?? '').toString();
    final addr2 = (branch['address_line_2'] ?? branch['addressLine2'] ?? '').toString();
    final cityVal = (branch['city'] ?? '').toString();
    final stateVal = (branch['state'] ?? '').toString();
    final zipVal = (branch['zip_code'] ?? branch['zipCode'] ?? '').toString();
    final countryVal = (branch['country'] ?? '').toString();

    final officePhoneVal =
        (branch['office_phone'] ?? branch['officePhone'] ?? '').toString();
    final mobilePhoneVal =
        (branch['mobile_phone'] ?? branch['mobilePhone'] ?? '').toString();
    final websiteVal =
        (branch['company_website'] ?? branch['companyWebsite'] ?? '').toString();

    final rawOps = branch['operational_details'] ?? branch['operationalDetails'];
    final opsList = (rawOps is List && rawOps.isNotEmpty)
        ? rawOps
        : [
            {
              'open_days': 'Weekdays',
              'club_start_time': '00:00',
              'club_end_time': '00:00',
            },
            {
              'open_days': 'Weekdays',
              'club_start_time': '00:00',
              'club_end_time': '00:00',
            },
          ];

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Outer Card Container with Light Aqua Gradient
        Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: AppTheme.branchCardBackgroundGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 14),

              // Club Name Box
              _buildFieldBox(
                label: 'Club Name',
                value: clubNameVal.isNotEmpty ? clubNameVal : 'Stan Proko',
              ),
              const SizedBox(height: 10),

              // Number Of Users Box
              _buildFieldBox(
                label: 'Number Of Users',
                value: userTypeVal.isNotEmpty ? userTypeVal : 'Internal User',
              ),
              const SizedBox(height: 10),

              // Address Section Header Divider Line & Checkbox Box
              _buildSectionHeaderPill('Address'),
              const SizedBox(height: 10),
              _buildCheckboxBox(
                label: 'Address Is Same As Sign Up Address',
                value: addressSame,
              ),
              const SizedBox(height: 10),

              // Address Nested Sub-fields (If unchecked)
              if (!addressSame) ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFieldBox(
                      label: 'Address 1',
                      value: addr1.isNotEmpty ? addr1 : 'Xyz',
                    ),
                    const SizedBox(height: 10),
                    _buildFieldBox(
                      label: 'Address 2',
                      value: addr2.isNotEmpty ? addr2 : 'Xyz',
                    ),
                    const SizedBox(height: 10),
                    _buildResponsiveFieldRow(
                      context,
                      _buildFieldBox(
                        label: 'City',
                        value: cityVal.isNotEmpty ? cityVal : 'Xyz',
                      ),
                      _buildFieldBox(
                        label: 'State',
                        value: stateVal.isNotEmpty ? stateVal : 'Xyz',
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildResponsiveFieldRow(
                      context,
                      _buildFieldBox(
                        label: 'Zip Code',
                        value: zipVal.isNotEmpty ? zipVal : 'Xyz',
                      ),
                      _buildFieldBox(
                        label: 'Country',
                        value: countryVal.isNotEmpty ? countryVal : 'Xyz',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 14),

              // Contact Details Section Header Divider Line & Checkbox Box
              _buildSectionHeaderPill('Contact Details'),
              const SizedBox(height: 10),
              _buildCheckboxBox(
                label: 'Contact Details Are Same As Sign Up Contact Details',
                value: contactSame,
              ),
              const SizedBox(height: 10),

              // Contact Details Nested Sub-fields (If unchecked)
              if (!contactSame) ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildResponsiveFieldRow(
                      context,
                      _buildFieldBox(
                        label: 'Office Number',
                        value: officePhoneVal.isNotEmpty
                            ? officePhoneVal
                            : '+91 9876543210',
                      ),
                      _buildFieldBox(
                        label: 'Mobile Number',
                        value: mobilePhoneVal.isNotEmpty
                            ? mobilePhoneVal
                            : '+91 9876543210',
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildFieldBox(
                      label: 'Company Website',
                      value: websiteVal.isNotEmpty
                          ? websiteVal
                          : 'https://abc.com',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 14),

              // Club Operational Details Header Section
              _buildOperationalHeader(),
              const SizedBox(height: 12),

              // Operational Details Rows
              ...List.generate(opsList.length, (opIndex) {
                final op = opsList[opIndex];
                final openDays =
                    (op['open_days'] ?? op['openDays'] ?? 'Weekdays').toString();
                final sTime =
                    (op['club_start_time'] ?? op['startTime'] ?? '00 : 00')
                        .toString();
                final eTime =
                    (op['club_end_time'] ?? op['endTime'] ?? '00 : 00')
                        .toString();

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Black Badge (Time 1, Time 2)
                      Container(
                        width: 38,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E2638),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Time',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              '${opIndex + 1}',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Open Days Box
                      Expanded(
                        child: _buildFieldBox(
                          label: 'Open Days',
                          value: openDays,
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Club Time Box
                      Expanded(
                        child: _buildClubTimeBox(
                          startTime: sTime,
                          endTime: eTime,
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 10),

              // Sports Section Box
              _buildSportsBox(
                chips: sportsList.isNotEmpty
                    ? sportsList
                    : ['Tennis', 'Baseball', 'Cricket', 'Basketball'],
              ),
            ],
          ),
        ),

        // Dark Navy/Slate Pill Badge at Top-Left of Card
        Positioned(
          left: 20,
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              title,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOperationalHeader() {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Stack(
        clipBehavior: Clip.none,
      alignment: Alignment.centerLeft,
      children: [
        // Full Width Continuous Horizontal Navy Line Behind Pills (Edge-to-Edge)
        Positioned(
          left: -14,
          right: -14,
          top: 0,
          bottom: 0,
          child: Center(
            child: Container(
              height: 2.5,
              color: AppTheme.sectionDividerLine,
            ),
          ),
        ),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Left Pill Badge: Club Operational Details
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.sectionDividerLine,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                'Club Operational Details',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),

            // Right Pill Badge (+ Days & Time)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                gradient: AppTheme.branchOperationalHeaderGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                '+ Days & Time',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

  Widget _buildClubTimeBox({
    required String startTime,
    required String endTime,
  }) {
    final cleanStart = startTime.replaceAll(' ', '').contains(':')
        ? startTime
        : '00 : 00';
    final cleanEnd = endTime.replaceAll(' ', '').contains(':')
        ? endTime
        : '00 : 00';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFC8EAFA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Club Time',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Start Time Box
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.grey.shade300, width: 1),
                  ),
                  child: Text(
                    cleanStart,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ),
                const SizedBox(width: 3),

                // Blue Circle Right-Arrow Icon
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Color(0xFF283B5E),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward,
                    color: Colors.white,
                    size: 9,
                  ),
                ),
                const SizedBox(width: 3),

                // End Time Box
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.grey.shade300, width: 1),
                  ),
                  child: Text(
                    cleanEnd,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSportsBox({required List<String> chips}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFC8EAFA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sports',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: chips.map((chip) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text(
                  chip,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  List<String> _parseSports(dynamic raw) {
    if (raw == null) return [];
    if (raw is List) {
      final result = <String>[];
      for (var item in raw) {
        if (item is Map) {
          result.add((item['sport_name'] ?? item['name'] ?? '').toString());
        } else {
          result.addAll(_cleanSportItem(item.toString()));
        }
      }
      return result;
    }
    return _cleanSportItem(raw.toString());
  }

  List<String> _cleanSportItem(String text) {
    var cleaned = text.trim();
    while (cleaned.startsWith('[') ||
        cleaned.startsWith('"') ||
        cleaned.startsWith("'")) {
      cleaned = cleaned.substring(1).trim();
    }
    while (cleaned.endsWith(']') ||
        cleaned.endsWith('"') ||
        cleaned.endsWith("'")) {
      cleaned = cleaned.substring(0, cleaned.length - 1).trim();
    }
    final list = <String>[];
    for (var part in cleaned.split(',')) {
      var item = part.trim();
      while (item.startsWith('[') ||
          item.startsWith('"') ||
          item.startsWith("'")) {
        item = item.substring(1).trim();
      }
      while (item.endsWith(']') || item.endsWith('"') || item.endsWith("'")) {
        item = item.substring(0, item.length - 1).trim();
      }
      if (item.isNotEmpty) list.add(item);
    }
    return list;
  }

  Widget _buildResponsiveFieldRow(
    BuildContext context,
    Widget child1,
    Widget child2,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 360) {
      return Column(children: [child1, const SizedBox(height: 10), child2]);
    }
    return Row(
      children: [
        Expanded(child: child1),
        const SizedBox(width: 10),
        Expanded(child: child2),
      ],
    );
  }

  Widget _buildFieldBox({
    required String label,
    required String value,
    IconData? trailingIcon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFC8EAFA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (trailingIcon != null)
            Icon(trailingIcon, size: 20, color: Colors.black54),
        ],
      ),
    );
  }

  Widget _buildCheckboxBox({required String label, required bool value}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFC8EAFA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: Checkbox(
              value: value,
              onChanged: null,
              activeColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              side: const BorderSide(color: Colors.black87, width: 1.5),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNestedSection({
    required String pillTitle,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeaderPill(pillTitle),
        const SizedBox(height: 10),
        child,
      ],
    );
  }

  Widget _buildSectionHeaderPill(String title) {
    return SectionHeaderWithLine(title: title);
  }
}
