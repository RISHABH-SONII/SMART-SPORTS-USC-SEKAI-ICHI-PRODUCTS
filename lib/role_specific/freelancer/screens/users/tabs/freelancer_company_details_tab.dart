import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/for_all/users/providers/common_users_provider.dart';
import 'package:smart_sports/shared/widgets/role_sidebar_theme.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/common_user_card_shimmer.dart';

/// Freelancer role-specific Company Details tab (Read-Only / View-Only mode).
/// Custom black-pill UI structure matching exact design specs.
class FreelancerCompanyDetailsTab extends ConsumerStatefulWidget {
  final int? userId;
  final UserRole role;

  const FreelancerCompanyDetailsTab({
    super.key,
    required this.userId,
    required this.role,
  });

  @override
  ConsumerState<FreelancerCompanyDetailsTab> createState() =>
      _FreelancerCompanyDetailsTabState();
}

class _FreelancerCompanyDetailsTabState
    extends ConsumerState<FreelancerCompanyDetailsTab> {
  @override
  Widget build(BuildContext context) {
    if (widget.userId == null || widget.userId! <= 0) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text("Company details can only be viewed for existing users."),
        ),
      );
    }

    final asyncData = ref.watch(
      commonUserCompanyDetailsProvider(widget.userId!),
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
              const Text('Failed to load company details'),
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
                    commonUserCompanyDetailsProvider(widget.userId!),
                  );
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (payload) {
        return _FreelancerCompanyDetailsContent(
          payload: payload,
          role: widget.role,
          accentColor: accentColor,
        );
      },
    );
  }
}

class _FreelancerCompanyDetailsContent extends StatefulWidget {
  final Map<String, dynamic> payload;
  final UserRole role;
  final Color accentColor;

  const _FreelancerCompanyDetailsContent({
    required this.payload,
    required this.role,
    required this.accentColor,
  });

  @override
  State<_FreelancerCompanyDetailsContent> createState() =>
      _FreelancerCompanyDetailsContentState();
}

class _FreelancerCompanyDetailsContentState
    extends State<_FreelancerCompanyDetailsContent> {
  bool? _addressSame;
  bool? _contactSame;

  @override
  Widget build(BuildContext context) {
    // Number of users
    final noUsersVal = widget.payload['no_of_users'] ?? 0;

    // Company details object
    final details = widget.payload['company_details'] is Map
        ? widget.payload['company_details'] as Map
        : widget.payload;

    // Contact details
    final designationVal = (details['designation'] ?? '').toString();
    final departmentVal = (details['department'] ?? '').toString();
    final officePhoneVal = (details['office_phone'] ?? '')
        .toString();
    final mobilePhoneVal = (details['mobile_phone'] ?? '')
        .toString();
    final websiteVal = (details['company_website'] ?? '')
        .toString();

    _contactSame ??=
        (details['is_contact_details_is_same_user'] == 1) ||
        (details['is_contact_same_as_user'] == 1);

    // Address
    String addr1 = '',
        addr2 = '',
        cityVal = '',
        stateVal = '',
        zipVal = '',
        countryVal = '';

    final address = details['address'];
    if (_addressSame == null) {
      if (address is Map) {
        _addressSame =
            (address['is_address_is_same_as_user'] == 1) ||
            (address['is_address_same_as_user'] == 1);
      } else {
        _addressSame = false;
      }
    }

    if (address is Map) {
      addr1 = (address['address_line_1'] ?? '').toString();
      addr2 = (address['address_line_2'] ?? '').toString();
      cityVal = (address['city'] ?? '').toString();
      stateVal = (address['state'] ?? '').toString();
      zipVal = (address['zip_code'] ?? '').toString();
      countryVal = (address['country'] ?? '').toString();
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          // Number Of Users Card
          _buildOutlinedFieldBox(
            label: 'Number Of Users',
            child: Text(
              '$noUsersVal',
              style: GoogleFonts.poppins(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1E2B37),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Company Address & Contact Details Main Card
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
                  value: _addressSame ?? false,
                  onChanged: (v) => setState(() => _addressSame = v),
                ),

                // Company Address Nested Card (If unchecked)
                if (!(_addressSame ?? false)) ...[
                  const SizedBox(height: 12),
                  _buildNestedCard(
                    pillTitle: 'Company Address',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        _buildOutlinedFieldBox(
                          label: 'Address 1',
                          child: Text(
                            addr1,
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildOutlinedFieldBox(
                          label: 'Address 2',
                          child: Text(
                            addr2,
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildResponsiveFieldRow(
                          context,
                          _buildOutlinedFieldBox(
                            label: 'City',
                            child: Text(
                              cityVal,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF1F2937),
                              ),
                            ),
                          ),
                          _buildOutlinedFieldBox(
                            label: 'State',
                            child: Text(
                              stateVal,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF1F2937),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildResponsiveFieldRow(
                          context,
                          _buildOutlinedFieldBox(
                            label: 'Zip Code',
                            child: Text(
                              zipVal,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF1F2937),
                              ),
                            ),
                          ),
                          _buildOutlinedFieldBox(
                            label: 'Country',
                            child: Text(
                              countryVal,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF1F2937),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // View-Only Checkbox: Contact Details Are Same As Sign Up Contact Details
                _buildCheckboxRow(
                  label: 'Contact Details Are Same As Sign Up Contact Details',
                  value: _contactSame ?? false,
                  onChanged: (v) => setState(() => _contactSame = v),
                ),

                // Contact Details Nested Card (If unchecked)
                if (!(_contactSame ?? false)) ...[
                  const SizedBox(height: 12),
                  _buildNestedCard(
                    pillTitle: 'Contact Details',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        _buildResponsiveFieldRow(
                          context,
                          _buildOutlinedFieldBox(
                            label: 'Designation',
                            child: Text(
                              designationVal,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF1F2937),
                              ),
                            ),
                          ),
                          _buildOutlinedFieldBox(
                            label: 'Department',
                            child: Text(
                              departmentVal,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF1F2937),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildResponsiveFieldRow(
                          context,
                          _buildOutlinedFieldBox(
                            label: 'Office Number',
                            child: Text(
                              officePhoneVal,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF1F2937),
                              ),
                            ),
                          ),
                          _buildOutlinedFieldBox(
                            label: 'Mobile Number',
                            child: Text(
                              mobilePhoneVal,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF1F2937),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildOutlinedFieldBox(
                          label: 'Company Website',
                          child: Text(
                            websiteVal,
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                        ),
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

  Widget _buildOutlinedFieldBox({
    required String label,
    required Widget child,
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
    );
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

  Widget _buildCheckboxRow({
    required String label,
    required bool value,
    ValueChanged<bool>? onChanged,
  }) {
    return InkWell(
      onTap: onChanged == null ? null : () => onChanged(!value),
      borderRadius: BorderRadius.circular(4),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Checkbox(
              value: value,
              onChanged: onChanged == null
                  ? null
                  : (v) => onChanged(v ?? false),
              activeColor: const Color(0xFF1E2B37),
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
                color: const Color(0xFF1E2B37),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNestedCard({required String pillTitle, required Widget child}) {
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
