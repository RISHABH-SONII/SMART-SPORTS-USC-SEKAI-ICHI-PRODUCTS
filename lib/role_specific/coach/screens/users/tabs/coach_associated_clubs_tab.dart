import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/for_all/users/providers/common_users_provider.dart';
import 'package:smart_sports/shared/widgets/role_sidebar_theme.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/common_user_card_shimmer.dart';

/// Coach role-specific Associated Clubs tab (Read-Only / View-Only mode).
/// Custom black-pill UI structure matching exact design specs & service_days_list API format.
class CoachAssociatedClubsTab extends ConsumerStatefulWidget {
  final int? userId;
  final UserRole role;

  const CoachAssociatedClubsTab({
    super.key,
    required this.userId,
    required this.role,
  });

  @override
  ConsumerState<CoachAssociatedClubsTab> createState() =>
      _CoachAssociatedClubsTabState();
}

class _CoachAssociatedClubsTabState
    extends ConsumerState<CoachAssociatedClubsTab> {
  @override
  Widget build(BuildContext context) {
    if (widget.userId == null || widget.userId! <= 0) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text("Associated clubs can only be viewed for existing users."),
        ),
      );
    }

    final asyncData = ref.watch(
      commonUserCoachAssociatedClubsProvider(widget.userId!),
    );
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
              const Text('Failed to load associated clubs'),
              const SizedBox(height: 8),
              Text(
                e.toString(),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[700]),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  ref.invalidate(
                    commonUserCoachAssociatedClubsProvider(widget.userId!),
                  );
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (payload) {
        return _CoachAssociatedClubsContent(
          payload: payload,
          role: widget.role,
          accentColor: accentColor,
        );
      },
    );
  }
}

class _CoachAssociatedClubsContent extends StatelessWidget {
  final Map<String, dynamic> payload;
  final UserRole role;
  final Color accentColor;

  const _CoachAssociatedClubsContent({
    required this.payload,
    required this.role,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    // Coach Experience & Certificate
    String experienceLevel = 'Experienced';
    String certFile = '';
    final exp = payload['coach_experience'];
    if (exp is Map) {
      if (exp['exp_level_name'] != null && exp['exp_level_name'].toString().isNotEmpty) {
        experienceLevel = exp['exp_level_name'].toString();
      }
      certFile = (exp['certificate_file'] ?? exp['certificate_url'] ?? exp['file'] ?? '').toString();
    }

    // Number of users
    final noUsersVal = payload['no_of_users'] ?? 0;

    // Address
    bool addressSame = true;
    String addr1 = '', addr2 = '', cityVal = '', stateVal = '', zipVal = '', countryVal = '';
    final address = payload['address'];
    if (address is Map) {
      addressSame = (address['is_address_is_same_as_user'] == 1) ||
          (address['is_address_same_as_user'] == 1);
      addr1 = (address['address_line_1'] ?? '').toString();
      addr2 = (address['address_line_2'] ?? '').toString();
      cityVal = (address['city'] ?? '').toString();
      stateVal = (address['state'] ?? '').toString();
      zipVal = (address['zip_code'] ?? '').toString();
      countryVal = (address['country'] ?? '').toString();
    }

    // Contact
    bool contactSame = true;
    String designationVal = '', departmentVal = '', officePhoneVal = '', mobilePhoneVal = '', websiteVal = '';
    final contact = payload['contact_details'];
    if (contact is Map) {
      contactSame = (contact['is_contact_details_is_same_user'] == 1) ||
          (contact['is_contact_same_as_user'] == 1);
      designationVal = (contact['designation'] ?? '').toString();
      departmentVal = (contact['department'] ?? '').toString();
      officePhoneVal = (contact['office_phone'] ?? '').toString();
      mobilePhoneVal = (contact['mobile_phone'] ?? '').toString();
      websiteVal = (contact['company_website'] ?? '').toString();
    }

    // Associated Clubs
    final rawClubs = payload['associated_clubs'];
    final parsedClubs = <Map<String, dynamic>>[];
    if (rawClubs is List) {
      for (final c in rawClubs) {
        if (c is Map) {
          parsedClubs.add(Map<String, dynamic>.from(c));
        }
      }
    }
    final clubsList = parsedClubs;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Coach Achievements & Goals Section Card
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white, width: 1),
              gradient: AppTheme.userCardGradient,
              boxShadow: [AppTheme.userCardShadow],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 16,
                  top: -14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E2B37),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      'Coach Achievements & Goals',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 26, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      // Experience Level Box
                      _buildOutlinedFieldBox(
                        label: 'Experience Level',
                        child: Text(
                          experienceLevel,
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1E2B37),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Certificate / File Box
                      _buildOutlinedFieldBox(
                        label: 'Certificate / Attachment',
                        child: Row(
                          children: [
                            const Icon(Icons.attach_file, size: 18, color: Color(0xFF1E2B37)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                certFile.isNotEmpty ? certFile.split('/').last : 'No certificate uploaded',
                                style: GoogleFonts.poppins(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF1E2B37),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Number Of Users Card
          _buildOutlinedFieldBox(
            label: 'Number Of Users',
            child: Text(
              '$noUsersVal',
              style: GoogleFonts.poppins(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Master Parent Card: Clubs
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white, width: 1),
              gradient: AppTheme.userCardGradient,
              boxShadow: [AppTheme.userCardShadow],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Dark Navy Pill Header Badge: Clubs
                Positioned(
                  left: 16,
                  top: -14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E2B37),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      'Clubs',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 24, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 6),
                      // Associated Clubs Cards List
                      ...List.generate(clubsList.length, (index) {
                        final club = clubsList[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: _CoachClubCardItem(
                            club: club,
                            index: index,
                            accentColor: accentColor,
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Company Address & Contact Details Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white, width: 1),
              gradient: AppTheme.userCardGradient,
              boxShadow: [AppTheme.userCardShadow],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // View-Only Checkbox: Company Address Is Same As Sign Up Address
                _buildCheckboxRow(
                  label: 'Company Address Is Same As Sign Up Address',
                  value: addressSame,
                ),

                // Company Address Nested Card (If unchecked)
                if (!addressSame) ...[
                  const SizedBox(height: 12),
                  _buildNestedCard(
                    pillTitle: 'Company Address',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        _buildOutlinedFieldBox(label: 'Address 1', child: Text(addr1, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600))),
                        const SizedBox(height: 16),
                        _buildOutlinedFieldBox(label: 'Address 2', child: Text(addr2, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600))),
                        const SizedBox(height: 16),
                        _buildResponsiveFieldRow(
                          context,
                          _buildOutlinedFieldBox(label: 'City', child: Text(cityVal, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600))),
                          _buildOutlinedFieldBox(label: 'State', child: Text(stateVal, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600))),
                        ),
                        const SizedBox(height: 16),
                        _buildResponsiveFieldRow(
                          context,
                          _buildOutlinedFieldBox(label: 'Zip Code', child: Text(zipVal, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600))),
                          _buildOutlinedFieldBox(label: 'Country', child: Text(countryVal, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600))),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // View-Only Checkbox: Contact Details Are Same As Sign Up Contact Details
                _buildCheckboxRow(
                  label: 'Contact Details Are Same As Sign Up Contact Details',
                  value: contactSame,
                ),

                // Contact Details Nested Card (If unchecked)
                if (!contactSame) ...[
                  const SizedBox(height: 12),
                  _buildNestedCard(
                    pillTitle: 'Contact Details',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        _buildResponsiveFieldRow(
                          context,
                          _buildOutlinedFieldBox(label: 'Designation', child: Text(designationVal, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600))),
                          _buildOutlinedFieldBox(label: 'Department', child: Text(departmentVal, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600))),
                        ),
                        const SizedBox(height: 16),
                        _buildResponsiveFieldRow(
                          context,
                          _buildOutlinedFieldBox(label: 'Office Number', child: Text(officePhoneVal, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600))),
                          _buildOutlinedFieldBox(label: 'Mobile Number', child: Text(mobilePhoneVal, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600))),
                        ),
                        const SizedBox(height: 16),
                        _buildOutlinedFieldBox(label: 'Company Website', child: Text(websiteVal, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600))),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _defaultClub(int index) => {
        'id': index,
        'club_name': '',
        'sports_names': <String>[],
        'service_days_list': <Map<String, dynamic>>[],
      };

  Widget _buildOutlinedFieldBox({required String label, required Widget child}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFEBF3FA),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 2),
              DefaultTextStyle(
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF1F2937),
                ),
                child: child,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResponsiveFieldRow(BuildContext context, Widget child1, Widget child2) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 360) {
      return Column(
        children: [
          child1,
          const SizedBox(height: 16),
          child2,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: child1),
        const SizedBox(width: 12),
        Expanded(child: child2),
      ],
    );
  }

  Widget _buildCheckboxRow({
    required String label,
    required bool value,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            value: value,
            onChanged: null,
            activeColor: const Color(0xFF1E2B37),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1E2B37),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNestedCard({
    required String pillTitle,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBED4E3), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 14,
            top: -13,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF1E2B37),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                pillTitle,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _CoachClubCardItem extends StatelessWidget {
  final Map<String, dynamic> club;
  final int index;
  final Color accentColor;

  const _CoachClubCardItem({
    required this.club,
    required this.index,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final title = 'Club ${index + 1}';

    final clubNameVal = (club['club_name'] ?? club['branch_name'] ?? club['name'] ?? '').toString();

    final sportsList = _parseSports(club['sports_names'] ?? club['sports'] ?? club['sport_type']);
    final sportTypeVal = sportsList.isNotEmpty ? sportsList.first : '';

    // Parse service_days_list / operational_details / service_details / services
    final rawOps = club['service_days_list'] ?? club['operational_details'] ?? club['service_details'] ?? club['services'];
    final opsList = <Map<String, dynamic>>[];
    if (rawOps is List) {
      for (final item in rawOps) {
        if (item is Map) {
          opsList.add(Map<String, dynamic>.from(item));
        }
      }
    }

    final serviceItems = opsList.isEmpty
        ? <Map<String, dynamic>>[]
        : opsList;

    return Container(
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBED4E3), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Dark Navy Pill Badge: Club 1, Club 2...
          Positioned(
            left: 14,
            top: -12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF1E2B37),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),

                // Club & Sport Type (Side-by-Side Responsive Row)
                _buildResponsiveFieldRow(
                  context,
                  _buildOutlinedBox(
                    label: 'Club',
                    value: clubNameVal,
                  ),
                  _buildOutlinedBox(
                    label: 'Sport Type',
                    value: sportTypeVal,
                  ),
                ),
                const SizedBox(height: 16),

                // Service Days & Service Time Rows
                ...List.generate(serviceItems.length, (opIndex) {
                  final op = serviceItems[opIndex];
                  final openDays = (op['days'] ?? op['open_days'] ?? op['service_days'] ?? op['day'] ?? 'Weekdays').toString();
                  final sTime = (op['start_time'] ?? op['club_start_time'] ?? op['service_start_time'] ?? op['start'] ?? '00:00').toString();
                  final eTime = (op['end_time'] ?? op['club_end_time'] ?? op['service_end_time'] ?? op['end'] ?? '00:00').toString();

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _buildResponsiveFieldRow(
                      context,
                      _buildOutlinedBox(
                        label: 'Service Days',
                        value: openDays,
                        trailingIcon: Icons.arrow_drop_down,
                      ),
                      _buildServiceTimeBox(
                        startTime: sTime,
                        endTime: eTime,
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<String> _parseSports(dynamic raw) {
    if (raw == null) return <String>[];
    if (raw is List) {
      final result = <String>[];
      for (final item in raw) {
        result.addAll(_cleanSportItem(item.toString()));
      }
      return result;
    }
    return _cleanSportItem(raw.toString());
  }

  List<String> _cleanSportItem(String text) {
    var cleaned = text.trim();
    while (cleaned.startsWith('[') || cleaned.startsWith('"') || cleaned.startsWith("'")) {
      cleaned = cleaned.substring(1).trim();
    }
    while (cleaned.endsWith(']') || cleaned.endsWith('"') || cleaned.endsWith("'")) {
      cleaned = cleaned.substring(0, cleaned.length - 1).trim();
    }
    final list = <String>[];
    for (var part in cleaned.split(',')) {
      var item = part.trim();
      while (item.startsWith('[') || item.startsWith('"') || item.startsWith("'")) {
        item = item.substring(1).trim();
      }
      while (item.endsWith(']') || item.endsWith('"') || item.endsWith("'")) {
        item = item.substring(0, item.length - 1).trim();
      }
      if (item.isNotEmpty) list.add(item);
    }
    return list;
  }

  Widget _buildResponsiveFieldRow(BuildContext context, Widget child1, Widget child2) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 360) {
      return Column(
        children: [
          child1,
          const SizedBox(height: 14),
          child2,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: child1),
        const SizedBox(width: 12),
        Expanded(child: child2),
      ],
    );
  }

  Widget _buildOutlinedBox({
    required String label,
    required String value,
    IconData? trailingIcon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF1F2937),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (trailingIcon != null)
                Icon(trailingIcon, size: 18, color: const Color(0xFF1E2B37)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServiceTimeBox({
    required String startTime,
    required String endTime,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF3FA),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Service Time',
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text(
                startTime,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF1F2937),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Color(0xFF1E2B37),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  size: 12,
                  color: Colors.white,
                ),
              ),
              Text(
                endTime,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF1F2937),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
