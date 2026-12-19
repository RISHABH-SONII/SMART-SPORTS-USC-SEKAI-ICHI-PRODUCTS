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

/// Merchandiser role-specific Branches tab (Read-Only / View-Only mode).
/// Custom black-pill UI structure matching exact design specs.
class MerchandiserBranchesTab extends ConsumerStatefulWidget {
  final int? userId;
  final UserRole role;

  const MerchandiserBranchesTab({
    super.key,
    required this.userId,
    required this.role,
  });

  @override
  ConsumerState<MerchandiserBranchesTab> createState() =>
      _MerchandiserBranchesTabState();
}

class _MerchandiserBranchesTabState
    extends ConsumerState<MerchandiserBranchesTab> {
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

        return _MerchandiserBranchesContent(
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

class _MerchandiserBranchesContent extends StatelessWidget {
  final List<Map<String, dynamic>> branches;
  final int noOfBranches;
  final UserRole role;
  final Color accentColor;

  const _MerchandiserBranchesContent({
    required this.branches,
    required this.noOfBranches,
    required this.role,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    if (branches.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildOutlinedFieldBox(
              label: 'Number Of Branches',
              child: Text(
                '$noOfBranches',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600, 
                  color: Colors.black87,
                ),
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Number of Branches Header Card (Without Red Notice Text)
          _buildOutlinedFieldBox(
            label: 'Number Of Branches',
            child: Text(
              '${noOfBranches > 0 ? noOfBranches : list.length}',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Branch Cards List
          ...List.generate(list.length, (index) {
            final branch = list[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: _MerchandiserBranchCardItem(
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
    'branch_name': 'Xyz',
    'no_of_users': 1,
    'is_address_is_same_as_user': 1,
    'is_contact_details_is_same_user': 1,
    'address_line_1': 'Xyz',
    'address_line_2': 'Xyz',
    'city': 'Xyz',
    'state': 'Xyz',
    'zip_code': 'Xyz',
    'country': 'Xyz',
    'designation': '',
    'department': '',
    'office_phone': '+91 9876543210',
    'mobile_phone': '+91 9876543210',
    'company_website': 'https://abc.com',
    'sports_names': <String>['Tennis', 'Baseball', 'Cricket', 'Basketball'],
  };

  Widget _buildOutlinedFieldBox({
    required String label,
    required Widget child,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300, width: 1),
          ),
          child: child,
        ),
        Positioned(
          left: 12,
          top: -8.5,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            color: Colors.white,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MerchandiserBranchCardItem extends StatelessWidget {
  final Map<String, dynamic> branch;
  final int index;
  final Color accentColor;

  const _MerchandiserBranchCardItem({
    required this.branch,
    required this.index,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final title = 'Branch ${index + 1} Details';

    final branchNameVal =
        (branch['branch_name'] ??
                branch['club_name'] ??
                branch['branchName'] ??
                'Xyz')
            .toString();
    final noOfUsersVal =
        (branch['no_of_users'] ?? branch['numberOfUsers'] ?? 1);
    final usersCount = (noOfUsersVal is num)
        ? noOfUsersVal.toInt()
        : (int.tryParse('$noOfUsersVal') ?? 1);

    final addressSame =
        (branch['is_address_is_same_as_user'] == 1) ||
        (branch['is_address_same_as_user'] == 1) ||
        (branch['addressSameAsSignUp'] == true);

    final contactSame =
        (branch['is_contact_details_is_same_user'] == 1) ||
        (branch['is_contact_same_as_user'] == 1) ||
        (branch['contactSameAsSignUp'] == true);

    final sportsList = _parseSports(branch['sports_names'] ?? branch['sports']);

    final addr1 = (branch['address_line_1'] ?? branch['line1'] ?? 'Xyz')
        .toString();
    final addr2 = (branch['address_line_2'] ?? branch['line2'] ?? 'Xyz')
        .toString();
    final cityVal = (branch['city'] ?? 'Xyz').toString();
    final stateVal = (branch['state'] ?? 'Xyz').toString();
    final zipVal = (branch['zip_code'] ?? branch['zipCode'] ?? 'Xyz')
        .toString();
    final countryVal = (branch['country'] ?? 'Xyz').toString();

    final designationVal = (branch['designation'] ?? '').toString();
    final departmentVal = (branch['department'] ?? '').toString();
    final officePhoneVal =
        (branch['office_phone'] ?? branch['officeNumber'] ?? '+91 9876543210')
            .toString();
    final mobilePhoneVal =
        (branch['mobile_phone'] ?? branch['mobileNumber'] ?? '+91 9876543210')
            .toString();
    final websiteVal =
        (branch['company_website'] ?? branch['website'] ?? 'https://abc.com')
            .toString();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Sleek Black Pill Header Badge
          Positioned(
            left: 16,
            top: -14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(16),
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

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 26, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),

                // Branch Name
                _buildOutlinedBox(
                  label: 'Branch Name',
                  value: branchNameVal.isNotEmpty ? branchNameVal : 'Xyz',
                ),
                const SizedBox(height: 16),

                // Number Of Users (Without Red Notice Text)
                _buildOutlinedBox(
                  label: 'Number Of Users',
                  value: '$usersCount',
                ),
                const SizedBox(height: 16),

                // View-Only Checkbox: Address Is Same As Sign Up Address
                _buildCheckboxRow(
                  label: 'Address Is Same As Sign Up Address',
                  value: addressSame,
                ),

                // Address Nested Card (If unchecked in target profile)
                if (!addressSame) ...[
                  const SizedBox(height: 12),
                  _buildNestedCard(
                    pillTitle: 'Address',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        _buildOutlinedBox(
                          label: 'Address 1',
                          value: addr1.isNotEmpty ? addr1 : 'Xyz',
                        ),
                        const SizedBox(height: 16),
                        _buildOutlinedBox(
                          label: 'Address 2',
                          value: addr2.isNotEmpty ? addr2 : 'Xyz',
                        ),
                        const SizedBox(height: 16),
                        _buildResponsiveFieldRow(
                          context,
                          _buildOutlinedBox(
                            label: 'City',
                            value: cityVal.isNotEmpty ? cityVal : 'Xyz',
                            trailingIcon: Icons.arrow_drop_down,
                          ),
                          _buildOutlinedBox(
                            label: 'State',
                            value: stateVal.isNotEmpty ? stateVal : 'Xyz',
                            trailingIcon: Icons.arrow_drop_down,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildResponsiveFieldRow(
                          context,
                          _buildOutlinedBox(
                            label: 'Zip Code',
                            value: zipVal.isNotEmpty ? zipVal : 'Xyz',
                          ),
                          _buildOutlinedBox(
                            label: 'Country',
                            value: countryVal.isNotEmpty ? countryVal : 'Xyz',
                            trailingIcon: Icons.arrow_drop_down,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // View-Only Checkbox: Contact Details Are Same As Sign Up Contact Details
                _buildCheckboxRow(
                  label: 'Contact Details Are Same As Sign Up Contact Details',
                  value: contactSame,
                ),

                // Contact Details Nested Card (If unchecked in target profile)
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
                          _buildOutlinedBox(
                            label: 'Designation',
                            value: designationVal,
                          ),
                          _buildOutlinedBox(
                            label: 'Department',
                            value: departmentVal,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildResponsiveFieldRow(
                          context,
                          _buildOutlinedBox(
                            label: 'Office Number',
                            value: officePhoneVal.isNotEmpty
                                ? officePhoneVal
                                : '+91 9876543210',
                          ),
                          _buildOutlinedBox(
                            label: 'Mobile Number',
                            value: mobilePhoneVal.isNotEmpty
                                ? mobilePhoneVal
                                : '+91 9876543210',
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildOutlinedBox(
                          label: 'Company Website',
                          value: websiteVal.isNotEmpty
                              ? websiteVal
                              : 'https://abc.com',
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // Sports Chips (Cleaned without [] brackets)
                _buildOutlinedBoxWithChips(
                  label: 'Sports',
                  chips: sportsList.isNotEmpty
                      ? sportsList
                      : <String>['Tennis', 'Baseball', 'Cricket', 'Basketball'],
                ),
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
      return Column(children: [child1, const SizedBox(height: 16), child2]);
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
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300, width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (trailingIcon != null)
                Icon(trailingIcon, size: 18, color: Colors.grey.shade500),
            ],
          ),
        ),
        Positioned(
          left: 12,
          top: -8.5,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            color: Colors.white,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOutlinedBoxWithChips({
    required String label,
    required List<String> chips,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300, width: 1),
          ),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: chips.map((chip) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        chip,
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Icon(
                Icons.arrow_drop_down,
                color: Colors.grey.shade500,
                size: 20,
              ),
            ],
          ),
        ),
        Positioned(
          left: 12,
          top: -8.5,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            color: Colors.white,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCheckboxRow({required String label, required bool value}) {
    return Row(
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            value: value,
            onChanged: null, // Read-Only view mode
            activeColor: Colors.black,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNestedCard({required String pillTitle, required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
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
                color: Colors.black,
                borderRadius: BorderRadius.circular(14),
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
