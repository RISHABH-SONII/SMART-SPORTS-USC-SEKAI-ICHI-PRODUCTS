import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/auth/repository/auth_repository.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/common/models/club_item.dart';
import 'package:smart_sports/core/constants/registration_constants.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/onboarding/models/landing_data_model.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/sub_widgets/profile_company_address_section.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/widgets/booking_step_bar.dart';
import 'package:smart_sports/shared/widgets/form/phone_code_dropdown.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/same_as_signup_checkbox.dart';
import 'package:smart_sports/shared/widgets/form/sports_multi_select.dart';
import 'package:smart_sports/shared/widgets/nearest_clubs_map_widget.dart';

import 'practice_plan_card.dart';

class MemberCard extends StatefulWidget {
  final Color roleColor;
  final bool isMobile;
  final Map<String, dynamic> member;
  final int? memberIndex;
  final bool isHead;
  final bool useMembersGradient;
  final bool useBookingStepBar;
  final bool isEditMode;
  final ValueChanged<Map<String, dynamic>> onUpdate;
  final List<String> availableSports;
  final List<ClubItem> availableClubs;
  final Map<String, dynamic>? mainMemberPreferredClubs;
  final Map<String, dynamic>? mainMemberAddress;
  final List<Map<String, dynamic>>? mainMemberPracticePlans;
  final UserRole? role;

  const MemberCard({
    super.key,
    required this.roleColor,
    required this.isMobile,
    required this.member,
    this.memberIndex,
    required this.isHead,
    this.useMembersGradient = false,
    this.isEditMode = true,
    required this.onUpdate,
    this.availableSports = const [
      'Tennis',
      'Baseball',
      'Cricket',
      'Basketball',
      'Soccer',
      'Swimming',
      'Golf',
      'Volleyball',
    ],
    this.availableClubs = const [],
    this.mainMemberPreferredClubs,
    this.mainMemberAddress,
    this.mainMemberPracticePlans,
    this.useBookingStepBar = false,
    this.role,
  });

  @override
  State<MemberCard> createState() => _MemberCardState();
}

class _MemberCardState extends State<MemberCard> {
  late Map<String, dynamic> _member;
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _contactController = TextEditingController();
  final _medicalNotesController = TextEditingController();
  final _addressLine1Controller = TextEditingController();
  final _addressLine2Controller = TextEditingController();
  final _zipCodeController = TextEditingController();
  final _addressCityController = TextEditingController();
  final _addressStateController = TextEditingController();
  final _addressCountryController = TextEditingController();
  final _distanceController = TextEditingController();

  List<TimeZoneItem> _timeZones = [];
  bool _timeZonesLoading = false;
  List<String> _clubDays = [];
  bool _showMap = false;

  @override
  void initState() {
    super.initState();
    _showMap = widget.isHead;
    _member = Map<String, dynamic>.from(widget.member);
    _initializeControllers();
    _loadTimeZones();
    _loadClubDays();
    _addressCountryController.addListener(_onCountryChanged);
  }

  @override
  void didUpdateWidget(MemberCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.member != widget.member) {
      _member = Map<String, dynamic>.from(widget.member);
      _initializeControllers();
    }
  }

  Future<void> _loadClubDays() async {
    try {
      final response = await AuthRepository().getClubDays(
        perPage: 1000,
        orderBy: 'id|ASC',
        isActive: 1,
        page: 1,
      );
      if (mounted) {
        setState(() {
          _clubDays = response.data.data.map((d) => d.name).toList();
        });
      }
    } catch (_) {}
  }

  void _onCountryChanged() {
    final country = _addressCountryController.text.trim();
    if (country.isEmpty) return;

    String? tzId = RegistrationConstants.countryToTimeZone[country];
    if (tzId == null) {
      // Case-insensitive fallback
      final lower = country.toLowerCase();
      for (final e in RegistrationConstants.countryToTimeZone.entries) {
        if (e.key.toLowerCase() == lower) {
          tzId = e.value;
          break;
        }
      }
    }
    if (tzId == null || _timeZones.isEmpty) return;
    final tz = _timeZones.cast<TimeZoneItem?>().firstWhere(
      (e) => e!.timeZone == tzId,
      orElse: () => null,
    );
    if (tz != null) {
      setState(() {
        _member['_api_time_zone'] = tz.timeZone;
        _member['time_zone'] = tz.timeZone;
      });
      _updateMember();
    }
  }

  /// After the timezone list is loaded, resolve the stored value against it.
  /// Tries IANA identifier → display name → UTC offset (in order).
  void _matchTimeZone() {
    final raw = (_member['_api_time_zone'] ?? _member['time_zone'])?.toString();
    if (raw == null || raw.isEmpty || _timeZones.isEmpty) return;

    TimeZoneItem? match = _timeZones.cast<TimeZoneItem?>().firstWhere(
      (tz) => tz!.timeZone == raw,
      orElse: () => null,
    );
    match ??= _timeZones.cast<TimeZoneItem?>().firstWhere(
      (tz) => tz!.displayName == raw,
      orElse: () => null,
    );
    match ??= _timeZones.cast<TimeZoneItem?>().firstWhere(
      (tz) => tz!.currentUtcOffset == raw,
      orElse: () => null,
    );
    if (match != null && mounted) {
      setState(() {
        _member['_api_time_zone'] = match!.timeZone;
        _member['time_zone'] = match.timeZone;
      });
    }
  }

  Future<void> _loadTimeZones() async {
    if (mounted) setState(() => _timeZonesLoading = true);
    try {
      final list = await AuthRepository().getTimeZones();
      if (mounted) {
        setState(() {
          _timeZones = list;
          _timeZonesLoading = false;
        });
        // Always try to resolve the stored timezone value against the list.
        _matchTimeZone();
        // If still unresolved, fall back to deriving from selected country.
        if (_selectedTimeZone == null) {
          _onCountryChanged();
        }
      }
    } catch (_) {
      if (mounted) setState(() => _timeZonesLoading = false);
    }
  }

  TimeZoneItem? get _selectedTimeZone {
    final tzId = _member['_api_time_zone'] ?? _member['time_zone'];
    if (tzId == null || _timeZones.isEmpty) return null;
    // After _matchTimeZone() runs, _api_time_zone is always an IANA identifier.
    return _timeZones.cast<TimeZoneItem?>().firstWhere(
      (tz) => tz!.timeZone == tzId,
      orElse: () => null,
    );
  }

  void _initializeControllers() {
    _firstNameController.text = _member['firstName'] ?? '';
    _lastNameController.text = _member['lastName'] ?? '';
    _emailController.text = _member['email'] ?? '';
    final contact = (_member['contactNumber'] ?? '').toString();
    // We store contact number digits only (country code is stored separately).
    // For backward compatibility, if contact is in "code-number" format,
    // keep only the number part.
    if (contact.contains('-')) {
      _contactController.text = contact.split('-').last.replaceAll(RegExp(r'[^0-9]'), '');
    } else {
      _contactController.text = contact.replaceAll(RegExp(r'[^0-9]'), '');
    }
    final notes = (_member['medicalNotes'] ?? '').toString();
    if (_medicalNotesController.text != notes) {
      _medicalNotesController.text = notes;
    }
    _addressLine1Controller.text = _member['address']?['line1'] ?? '';
    _addressLine2Controller.text = _member['address']?['line2'] ?? '';
    _zipCodeController.text = _member['address']?['zipCode'] ?? '';
    _addressCityController.text = _member['address']?['city'] ?? '';
    _addressStateController.text = _member['address']?['state'] ?? '';
    _addressCountryController.text = _member['address']?['country'] ?? '';
    final incomingDist = (_member['distance'] ?? '').toString();
    final currentDist = _distanceController.text.trim();
    final incomingNum = double.tryParse(incomingDist);
    final currentNum = double.tryParse(currentDist);
    final sameNumeric =
        incomingNum != null && currentNum != null && incomingNum == currentNum;
    if (currentDist != incomingDist && !sameNumeric) {
      _distanceController.text = incomingDist;
    }
  }

  @override
  void dispose() {
    _addressCountryController.removeListener(_onCountryChanged);
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _contactController.dispose();
    _medicalNotesController.dispose();
    _addressLine1Controller.dispose();
    _addressLine2Controller.dispose();
    _zipCodeController.dispose();
    _addressCityController.dispose();
    _addressStateController.dispose();
    _addressCountryController.dispose();
    _distanceController.dispose();
    super.dispose();
  }

  void _updateMember() {
    _member['firstName'] = _firstNameController.text;
    _member['lastName'] = _lastNameController.text;
    _member['email'] = _emailController.text;
    // Store digits only; keep country code separately in `countryCode`.
    _member['contactNumber'] = _contactController.text;
    _member['medicalNotes'] = _medicalNotesController.text.trim();
    _member['address'] = {
      'line1': _addressLine1Controller.text,
      'line2': _addressLine2Controller.text,
      'city': _addressCityController.text,
      'state': _addressStateController.text,
      'zipCode': _zipCodeController.text,
      'country': _addressCountryController.text,
    };
    final distText = _distanceController.text.trim();
    _member['distance'] = distText.isEmpty ? '' : (double.tryParse(distText) ?? distText);
    widget.onUpdate(_member);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.useBookingStepBar) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookingStepBar(
              role: widget.role ?? UserRole.member,
              isNextActive: true,
              showCancel: false,
              showPrevious: false,
              showNextIcon: false,
              isLeftAligned: true,
              nextText: widget.isHead
                  ? 'Member 1 Details (Head)'
                  : 'Member ${(widget.memberIndex ?? (_member['id'] is int ? _member['id'] as int : 0)) + 1} Details',
              onPrevious: () {},
              onNext: () {},
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 20, 8, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildBasicDetailsSection(),
                  const SizedBox(height: 24),
                  _buildSportsInterestedSection(),
                  const SizedBox(height: 24),
                  _buildSkillAndMedicalSection(),
                  const SizedBox(height: 24),
                  _buildAddressSection(),
                  const SizedBox(height: 24),
                  _buildPracticePlanSection(),
                  const SizedBox(height: 24),
                  _buildPreferredClubsSection(),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final memberNumber =
        (widget.memberIndex ?? (_member['id'] is int ? _member['id'] as int : 0)) + 1;
    final isHead = widget.isHead;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 14),
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(8, 28, 8, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Basic Details Section
              _buildBasicDetailsSection(),
              const SizedBox(height: 24),
              // Sports Interested Section
              _buildSportsInterestedSection(),
              const SizedBox(height: 24),
              // Skill Level, Language Spoken & Medical Notes Section
              _buildSkillAndMedicalSection(),
              const SizedBox(height: 24),
              // Address Section
              _buildAddressSection(),
              const SizedBox(height: 24),
              // Practice Plan Section
              _buildPracticePlanSection(),
              const SizedBox(height: 24),
              // Preferred Clubs Section
              _buildPreferredClubsSection(),
            ],
          ),
        ),
        Positioned(
          left: 8,
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF1B263B),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white, width: 1.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              'Member $memberNumber Details${isHead ? ' (Head)' : ''}',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBasicDetailsSection() {
    final screenWidth = MediaQuery.of(context).size.width;
    final rowGap = screenWidth < 360 ? 8.0 : (screenWidth < 400 ? 10.0 : 16.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildFormField(
                  label: 'First Name',
                  controller: _firstNameController,
                  isRequired: true,
                  onChanged: (_) => _updateMember(),
                ),
              ),
              SizedBox(width: rowGap),
              Expanded(
                child: _buildFormField(
                  label: 'Last Name',
                  controller: _lastNameController,
                  isRequired: true,
                  onChanged: (_) => _updateMember(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildFormField(
          label: 'Email Address',
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          isRequired: true,
          onChanged: (_) => _updateMember(),
        ),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildDatePickerField(
                  label: 'Date of Birth',
                  value: _member['dateOfBirth'] as DateTime?,
                  isRequired: true,
                  onChanged: (date) {
                    setState(() {
                      _member['dateOfBirth'] = date;
                      _updateMember();
                    });
                  },
                ),
              ),
              SizedBox(width: rowGap),
              Expanded(
                child: _buildDropdownField(
                  label: 'Gender',
                  value: _member['gender'] as String,
                  items: const ['Select', 'Male', 'Female', 'Other'],
                  isRequired: true,
                  onChanged: (value) {
                    setState(() {
                      _member['gender'] = value;
                      _updateMember();
                    });
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildPhoneField(
                  label: 'Contact Number',
                  countryCode: _member['countryCode'] as String,
                  controller: _contactController,
                  isRequired: true,
                  onCodeChanged: (code) {
                    setState(() {
                      _member['countryCode'] = code;
                      _updateMember();
                    });
                  },
                  onChanged: (_) => _updateMember(),
                ),
              ),
              SizedBox(width: rowGap),
              Expanded(
                child: _buildDropdownField(
                  label: 'Membership Type',
                  hint: 'Membership Type',
                  value: _member['membershipType'] as String,
                  isRequired: true,
                  items: [
                    'Select',
                    'Adult(18 and Above)',
                    'Teenagers (13-17)',
                    'child (below 13)',
                    'Above 20',
                    'Below 20',
                    if ((_member['membershipType'] ?? '').toString().trim().isNotEmpty &&
                        _member['membershipType'] != 'Select' &&
                        !const [
                          'Select',
                          'Adult(18 and Above)',
                          'Teenagers (13-17)',
                          'child (below 13)',
                          'Above 20',
                          'Below 20',
                        ].contains(_member['membershipType']))
                      _member['membershipType'].toString(),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _member['membershipType'] = value;
                      _updateMember();
                    });
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Widget _buildSportsInterestedSection() {
  //   final selectedSports =
  //       (_member['sportsInterested'] as List<dynamic>?)
  //           ?.map((e) => e.toString())
  //           .toList() ??
  //       <String>[];
  //
  //   return SportsSelectionField(
  //     label: 'Sports',
  //     isRequired: true,
  //     selectedSports: selectedSports,
  //     isReadOnly: !widget.isEditMode,
  //     isLoading: false,
  //     placeholder: 'Select sports',
  //     onTap: (!widget.isEditMode)
  //         ? null
  //         : () async {
  //             final result = await showModalBottomSheet<List<String>>(
  //               context: context,
  //               isScrollControlled: true,
  //               backgroundColor: Colors.transparent,
  //               builder: (ctx) => SportsMultiSelect(
  //                 initialSelected: selectedSports,
  //                 asBottomSheet: true,
  //               ),
  //             );
  //
  //             if (result != null && mounted) {
  //               setState(() {
  //                 _member['sportsInterested'] = result;
  //                 _updateMember();
  //               });
  //             }
  //           },
  //     onRemoveSport: !widget.isEditMode
  //         ? null
  //         : (sport) {
  //             final updated = List<String>.from(selectedSports)..remove(sport);
  //             setState(() {
  //               _member['sportsInterested'] = updated;
  //               _updateMember();
  //             });
  //           },
  //   );
  // }

  Widget _buildSportsInterestedSection() {
    final selectedSports =
        (_member['sportsInterested'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    final screenWidth = MediaQuery.of(context).size.width;

    final isSmallScreen = screenWidth < 360;
    final isMediumScreen = screenWidth < 400;

    final double labelFontSize = isSmallScreen ? 10.0 : (isMediumScreen ? 11.0 : 12.0);

    final double valueFontSize = isSmallScreen ? 10.5 : (isMediumScreen ? 11.5 : 13.0);

    final double iconSize = isSmallScreen ? 16.0 : (isMediumScreen ? 18.0 : 20.0);

    final double hPadding = isSmallScreen ? 6.0 : (isMediumScreen ? 8.0 : 10.0);

    Future<void> openSportsSelection() async {
      if (!widget.isEditMode) return;

      final result = await showModalBottomSheet<List<String>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) =>
            SportsMultiSelect(initialSelected: selectedSports, asBottomSheet: true),
      );

      if (result != null && mounted) {
        setState(() {
          _member['sportsInterested'] = result;
          _updateMember();
        });
      }
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.profileCardBackground,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Field Label
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: RichText(
              text: TextSpan(
                text: 'Sports',
                style: GoogleFonts.poppins(
                  fontSize: labelFontSize,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF22284F),
                ),
                children: const [
                  TextSpan(
                    text: ' *',
                    style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 2),

          // Dropdown Selection
          InkWell(
            onTap: widget.isEditMode ? openSportsSelection : null,
            borderRadius: BorderRadius.circular(6),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: iconSize > 24 ? iconSize : 24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: selectedSports.isEmpty
                        ? Text(
                            'Select sports',
                            style: GoogleFonts.poppins(
                              fontSize: valueFontSize,
                              fontWeight: FontWeight.w400,
                              color: const Color(0xFF718096),
                            ),
                          )
                        : Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: selectedSports.map((sport) {
                              return _buildProfileSportChip(
                                sport: sport,
                                onRemove: widget.isEditMode
                                    ? () {
                                        final updated = List<String>.from(selectedSports)
                                          ..remove(sport);

                                        setState(() {
                                          _member['sportsInterested'] = updated;
                                          _updateMember();
                                        });
                                      }
                                    : null,
                              );
                            }).toList(),
                          ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: const Color(0xFF2D3748),
                    size: iconSize,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSportChip({
    required String sport,
    VoidCallback? onRemove,
  }) {
    return Padding(
      padding: EdgeInsets.only(
        top: onRemove != null ? 4 : 0,
        right: onRemove != null ? 4 : 0,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              gradient: AppTheme.collapseArrowGradient,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white,
                width: 1.0,
              ),
            ),
            child: Text(
              sport,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),

          // Remove Sport
          if (onRemove != null)
            Positioned(
              top: -4,
              right: -4,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onRemove,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Color(0xFF1E2E3D),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close,
                    size: 8,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSkillAndMedicalSection() {
    final screenWidth = MediaQuery.of(context).size.width;
    final rowGap = screenWidth < 360 ? 8.0 : (screenWidth < 400 ? 10.0 : 16.0);

    final rawSkill = _member['skillLevel']?.toString().trim();
    String? resolvedSkill;
    if (rawSkill != null && rawSkill.isNotEmpty && rawSkill.toLowerCase() != 'null') {
      for (final item in const ['Beginner', 'Intermediate', 'Advanced', 'Professional']) {
        if (item.toLowerCase() == rawSkill.toLowerCase()) {
          resolvedSkill = item;
          break;
        }
      }
      resolvedSkill ??= rawSkill;
    }

    final rawLang = _member['languageSpoken']?.toString().trim();
    String? resolvedLang;
    if (rawLang != null && rawLang.isNotEmpty && rawLang.toLowerCase() != 'null') {
      for (final item in const [
        'English',
        'Spanish',
        'French',
        'German',
        'Hindi',
        'Arabic',
        'Mandarin',
        'Other',
      ]) {
        if (item.toLowerCase() == rawLang.toLowerCase()) {
          resolvedLang = item;
          break;
        }
      }
      resolvedLang ??= rawLang;
    }

    final skillItems = [
      'Beginner',
      'Intermediate',
      'Advanced',
      'Professional',
      if (resolvedSkill != null &&
          resolvedSkill.isNotEmpty &&
          !const [
            'Beginner',
            'Intermediate',
            'Advanced',
            'Professional',
          ].contains(resolvedSkill))
        resolvedSkill,
    ];

    final langItems = [
      'English',
      'Spanish',
      'French',
      'German',
      'Hindi',
      'Arabic',
      'Mandarin',
      'Other',
      if (resolvedLang != null &&
          resolvedLang.isNotEmpty &&
          !const [
            'English',
            'Spanish',
            'French',
            'German',
            'Hindi',
            'Arabic',
            'Mandarin',
            'Other',
          ].contains(resolvedLang))
        resolvedLang,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildDropdownField(
                  label: 'Skill Level',
                  hint: 'Select Skill Level',
                  value: resolvedSkill ?? '',
                  items: skillItems,
                  onChanged: (value) {
                    setState(() {
                      _member['skillLevel'] = value;
                      _updateMember();
                    });
                  },
                ),
              ),
              SizedBox(width: rowGap),
              Expanded(
                child: _buildDropdownField(
                  label: 'Language Spoken',
                  hint: 'Select Language',
                  value: resolvedLang ?? '',
                  items: langItems,
                  onChanged: (value) {
                    setState(() {
                      _member['languageSpoken'] = value;
                      _updateMember();
                    });
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildFormField(
          label: 'Medical Notes',
          hint: 'Medical notes (allergies, conditions, etc.)',
          controller: _medicalNotesController,
          keyboardType: TextInputType.text,
          onChanged: (_) => _updateMember(),
        ),
      ],
    );
  }

  Widget _buildCardCheckbox({
    required bool value,
    required ValueChanged<bool?>? onChanged,
    required String label,
  }) {
    return SameAsSignupCheckbox(
      label: label,
      value: value,
      onChanged: widget.isEditMode ? (v) => onChanged?.call(v) : (_) {},
    );
  }

  Widget _buildAddressSection() {
    final addressSameAsSignUp = _member['addressSameAsSignUp'] as bool? ?? true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCardCheckbox(
          value: addressSameAsSignUp,
          onChanged: widget.isEditMode
              ? (value) {
                  final isSame = value ?? true;
                  setState(() {
                    _member['addressSameAsSignUp'] = isSame;
                    if (!isSame) {
                      _prefillAddressFromMainIfEmpty();
                    }
                    _updateMember();
                  });
                }
              : null,
          label: 'Address Is Same As Sign Up Address',
        ),
        if (!addressSameAsSignUp) ...[
          const SizedBox(height: 12),
          ProfileCompanyAddressSection(
            address1Controller: _addressLine1Controller,
            address2Controller: _addressLine2Controller,
            cityController: _addressCityController,
            stateController: _addressStateController,
            countryController: _addressCountryController,
            zipController: _zipCodeController,
            timeZones: _timeZones,
            timeZonesLoading: _timeZonesLoading,
            selectedTimeZone: _selectedTimeZone,
            showTimeZone: false,
            skipValidation: () => _member['addressSameAsSignUp'] as bool? ?? true,
            onChanged: _updateMember,
          ),
        ],
      ],
    );
  }

  Widget _buildPracticePlanSection() {
    final practicePlanSameAsMain = _member['practicePlanSameAsMain'] as bool? ?? true;
    final practicePlans = (_member['practicePlans'] as List<dynamic>?) ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCardCheckbox(
          value: practicePlanSameAsMain,
          onChanged: widget.isEditMode
              ? (value) {
                  final isSame = value ?? true;
                  setState(() {
                    _member['practicePlanSameAsMain'] = isSame;
                    if (!isSame) {
                      _prefillPracticePlansFromMainIfEmpty();
                    }
                    _updateMember();
                  });
                }
              : null,
          label: 'Practice Plan Same As Main Member',
        ),
        if (!practicePlanSameAsMain) ...[
          const SizedBox(height: 16),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 14),
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: AppTheme.selectionGradient,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(12, 28, 12, 16),
                child: Column(
                  children: [
                    if (practicePlans.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'No practice plan added yet. Tap + to add one.',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ...practicePlans.asMap().entries.map((entry) {
                      final index = entry.key;
                      final plan = entry.value as Map<String, dynamic>;
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: index == practicePlans.length - 1 ? 0 : 16,
                        ),
                        child: PracticePlanCard(
                          key: ObjectKey(plan),
                          roleColor: widget.roleColor,
                          plan: plan,
                          planIndex: index,
                          availableDays: _clubDays,
                          allPlans: practicePlans
                              .whereType<Map>()
                              .map((e) => Map<String, dynamic>.from(e))
                              .toList(),
                          onUpdate: (updatedPlan) {
                            setState(() {
                              practicePlans[index] = updatedPlan;
                              _member['practicePlans'] = practicePlans;
                              _updateMember();
                            });
                          },
                          onRemove: () {
                            setState(() {
                              practicePlans.removeAt(index);
                              _member['practicePlans'] = practicePlans;
                              _updateMember();
                            });
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
              Positioned(
                left: 16,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.roleChipActiveStart,
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Text(
                    'Practice Plan',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
              if (widget.isEditMode)
                Positioned(
                  right: 16,
                  top: 0,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        practicePlans.add({
                          'practiceDays': null,
                          'startTime': null,
                          'endTime': null,
                        });
                        _member['practicePlans'] = practicePlans;
                        _updateMember();
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.roleChipActiveStart,
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.add, color: Colors.white, size: 18),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  void _showClubSelectionDialog(List<String> selectedClubs) {
    final items = widget.availableClubs.map((c) => c.clubName).toList();
    showDialog(
      context: context,
      builder: (context) {
        final tempSelected = List<String>.from(selectedClubs);
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Preferred Club'),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final isSelected = tempSelected.contains(item);
                    return CheckboxListTile(
                      title: Text(item),
                      value: isSelected,
                      onChanged: (value) {
                        setDialogState(() {
                          if (value == true) {
                            tempSelected.add(item);
                          } else {
                            tempSelected.remove(item);
                          }
                        });
                      },
                      activeColor: widget.roleColor,
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _member['preferredClubs'] = tempSelected;
                      final matchedClubs = widget.availableClubs
                          .where((c) => tempSelected.contains(c.clubName))
                          .toList();
                      _member['_api_prefer_clubs'] = matchedClubs
                          .map(
                            (c) => <String, dynamic>{
                              'club_id': c.id,
                              'club_name': c.clubName,
                            },
                          )
                          .toList();
                      _member['selectedClubIds'] = matchedClubs.map((c) => c.id).toList();
                      _updateMember();
                    });
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.roleColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Done'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _prefillAddressFromMainIfEmpty() {
    final defaults = widget.mainMemberAddress;
    if (defaults == null) return;

    final isAllEmpty =
        _addressLine1Controller.text.trim().isEmpty &&
        _addressLine2Controller.text.trim().isEmpty &&
        _addressCityController.text.trim().isEmpty &&
        _addressStateController.text.trim().isEmpty &&
        _zipCodeController.text.trim().isEmpty &&
        _addressCountryController.text.trim().isEmpty;

    if (!isAllEmpty) return;

    _addressLine1Controller.text = (defaults['line1'] ?? '').toString();
    _addressLine2Controller.text = (defaults['line2'] ?? '').toString();
    _addressCityController.text = (defaults['city'] ?? '').toString();
    _addressStateController.text = (defaults['state'] ?? '').toString();
    _zipCodeController.text = (defaults['zipCode'] ?? '').toString();
    _addressCountryController.text = (defaults['country'] ?? '').toString();

    final tz = (defaults['timeZone'] ?? '').toString().trim();
    if (tz.isNotEmpty) {
      _member['_api_time_zone'] = tz;
      _member['time_zone'] = tz;
      _matchTimeZone();
    }
  }

  TimeOfDay? _parseTimeOfDay(dynamic v) {
    final s = (v ?? '').toString().trim();
    if (s.isEmpty) return null;
    final parts = s.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0].trim());
    final m = int.tryParse(parts[1].trim());
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  void _prefillPracticePlansFromMainIfEmpty() {
    final defaults = widget.mainMemberPracticePlans;
    if (defaults == null || defaults.isEmpty) return;

    final currentPlans = (_member['practicePlans'] as List?) ?? const [];
    if (currentPlans.isNotEmpty) return;

    _member['practicePlans'] = defaults
        .map(
          (p) => <String, dynamic>{
            'practiceDays': (p['practice_day'] ?? '').toString(),
            'startTime': _parseTimeOfDay(p['practice_start_time']),
            'endTime': _parseTimeOfDay(p['practice_end_time']),
          },
        )
        .toList();
  }

  void _prefillPreferredClubsFromMainIfEmpty() {
    final defaults = widget.mainMemberPreferredClubs;
    if (defaults == null) return;

    final currentClubs = (_member['preferredClubs'] as List?) ?? const [];
    final currentDist = (_member['distance'] ?? '').toString().trim();

    if (currentClubs.isEmpty) {
      final rawPreferClubs =
          (defaults['preferClubs'] as List?)
              ?.whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          <Map<String, dynamic>>[];

      if (rawPreferClubs.isNotEmpty) {
        final resolvedPreferClubs = <Map<String, dynamic>>[];
        final resolvedNames = <String>[];
        final resolvedIds = <int>[];

        for (final c in rawPreferClubs) {
          final id = int.tryParse('${c['club_id'] ?? ''}');
          if (id == null) continue;
          var name = (c['club_name'] ?? '').toString().trim();
          if (name.isEmpty) {
            final match = widget.availableClubs.where((ac) => ac.id == id).firstOrNull;
            name = match?.clubName ?? 'Club #$id';
          }
          resolvedIds.add(id);
          resolvedNames.add(name);
          resolvedPreferClubs.add(<String, dynamic>{'club_id': id, 'club_name': name});
        }

        _member['_api_prefer_clubs'] = resolvedPreferClubs;
        _member['preferredClubs'] = resolvedNames;
        _member['selectedClubIds'] = resolvedIds;
      }
    }

    if (currentDist.isEmpty) {
      final defaultDist = (defaults['distance'] ?? '').toString().trim();
      if (defaultDist.isNotEmpty) {
        _member['distance'] = defaultDist;
        _distanceController.text = defaultDist;
      }
    }

    final currentUnit = (_member['distanceUnit'] ?? '').toString().trim();
    if (currentUnit.isEmpty) {
      final defaultUnit = (defaults['distanceUnit'] ?? '').toString().trim();
      if (defaultUnit.isNotEmpty) {
        _member['distanceUnit'] = defaultUnit.toLowerCase();
      }
    }
  }

  Widget _buildPreferredClubsSection() {
    final preferredClubsSameAsMain = _member['preferredClubsSameAsMain'] as bool? ?? true;
    final selectedClubs =
        (_member['preferredClubs'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    final nearbyBranches = (_member['nearbyBranches'] as List<NearbyBranchItem>?) ?? [];
    final selectedClubIds = (_member['selectedClubIds'] as List<int>?) ?? [];
    final userLatitude = _member['userLatitude'] as double?;
    final userLongitude = _member['userLongitude'] as double?;

    List<MapData> mapDataList = nearbyBranches.map((branch) {
      return MapData(
        clubId: branch.clubId,
        branchId: branch.id,
        branchName: branch.branchName.isNotEmpty ? branch.branchName : branch.clubName,
        distanceMiles: branch.distance,
        coordinates: Coordinates(latitude: branch.latitude, longitude: branch.longitude),
      );
    }).toList();

    if (mapDataList.isEmpty && widget.availableClubs.isNotEmpty) {
      mapDataList = widget.availableClubs.map((club) {
        return MapData(
          clubId: club.id,
          branchId: club.id,
          branchName: club.clubName,
          distanceMiles: 0.0,
          coordinates: null,
        );
      }).toList();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCardCheckbox(
          value: preferredClubsSameAsMain,
          onChanged: widget.isEditMode
              ? (value) {
                  final isSame = value ?? true;
                  setState(() {
                    _member['preferredClubsSameAsMain'] = isSame;
                    if (!isSame) {
                      _prefillPreferredClubsFromMainIfEmpty();
                    }
                    _updateMember();
                  });
                }
              : null,
          label: 'Preferred Clubs Are Same As Main Member',
        ),
        if (!preferredClubsSameAsMain) ...[
          const SizedBox(height: 16),
          Stack(
            clipBehavior: Clip.none,
            children: [
              // Outer Gradient Container (Wrapper Card)
              Container(
                margin: const EdgeInsets.only(top: 14),
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: AppTheme.selectionGradient,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(12, 24, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Inner White Card with "Select Clubs" Floating Tab Badge
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 10),
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Selected Clubs Dashed Box
                              CustomPaint(
                                painter: DashedBorderPainter(
                                  color: const Color(0xFFCBD5E1),
                                  borderRadius: 8.0,
                                  dashLength: 4.0,
                                  gap: 3.0,
                                ),
                                child: GestureDetector(
                                  onTap: widget.isEditMode
                                      ? () => _showClubSelectionDialog(selectedClubs)
                                      : null,
                                  child: Container(
                                    width: double.infinity,
                                    constraints: const BoxConstraints(
                                      minHeight: 48,
                                      maxHeight: 155,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: const BoxDecoration(
                                      color: Colors.transparent,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: selectedClubs.isEmpty
                                              ? Text(
                                                  'Select Clubs',
                                                  style: TextStyle(
                                                    color: Colors.grey[400],
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w400,
                                                    fontStyle: FontStyle.italic,
                                                  ),
                                                )
                                              : SingleChildScrollView(
                                                  scrollDirection: Axis.horizontal,
                                                  physics: const BouncingScrollPhysics(),
                                                  child: ConstrainedBox(
                                                    constraints: const BoxConstraints(
                                                      maxHeight: 135,
                                                    ),
                                                    child: Wrap(
                                                      direction: Axis.vertical,
                                                      spacing: 6,
                                                      runSpacing: 8,
                                                      clipBehavior: Clip.none,
                                                      children: selectedClubs.map((
                                                        clubName,
                                                      ) {
                                                        return Stack(
                                                          clipBehavior: Clip.none,
                                                          children: [
                                                            Container(
                                                              margin:
                                                                  const EdgeInsets.only(
                                                                    top: 6,
                                                                    right: 6,
                                                                  ),
                                                              padding:
                                                                  const EdgeInsets.symmetric(
                                                                    horizontal: 14,
                                                                    vertical: 8,
                                                                  ),
                                                              decoration: BoxDecoration(
                                                                color: Colors.white,
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      20,
                                                                    ),
                                                                border: Border.all(
                                                                  color: const Color(
                                                                    0xFFCBD5E1,
                                                                  ),
                                                                  width: 1.0,
                                                                ),
                                                              ),
                                                              child: Text(
                                                                clubName,
                                                                style: const TextStyle(
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight.w500,
                                                                  color: Color(
                                                                    0xFF1E293B,
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                            if (widget.isEditMode)
                                                              Positioned(
                                                                right: 0,
                                                                top: 0,
                                                                child: GestureDetector(
                                                                  onTap: () {
                                                                    setState(() {
                                                                      final updatedList =
                                                                          List<String>.from(
                                                                            selectedClubs,
                                                                          )..remove(
                                                                            clubName,
                                                                          );
                                                                      _member['preferredClubs'] =
                                                                          updatedList;
                                                                      final matchedClubs = widget
                                                                          .availableClubs
                                                                          .where(
                                                                            (
                                                                              c,
                                                                            ) => updatedList
                                                                                .contains(
                                                                                  c.clubName,
                                                                                ),
                                                                          )
                                                                          .toList();
                                                                      _member['_api_prefer_clubs'] = matchedClubs
                                                                          .map(
                                                                            (c) =>
                                                                                <
                                                                                  String,
                                                                                  dynamic
                                                                                >{
                                                                                  'club_id':
                                                                                      c.id,
                                                                                  'club_name':
                                                                                      c.clubName,
                                                                                },
                                                                          )
                                                                          .toList();
                                                                      _member['selectedClubIds'] =
                                                                          matchedClubs
                                                                              .map(
                                                                                (c) =>
                                                                                    c.id,
                                                                              )
                                                                              .toList();
                                                                      _updateMember();
                                                                    });
                                                                  },
                                                                  child: Container(
                                                                    width: 16,
                                                                    height: 16,
                                                                    decoration:
                                                                        const BoxDecoration(
                                                                          color: Color(
                                                                            0xFFDC2626,
                                                                          ),
                                                                          shape: BoxShape
                                                                              .circle,
                                                                        ),
                                                                    child: const Center(
                                                                      child: Icon(
                                                                        Icons.close,
                                                                        size: 10,
                                                                        color:
                                                                            Colors.white,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                          ],
                                                        );
                                                      }).toList(),
                                                    ),
                                                  ),
                                                ),
                                        ),
                                        const Icon(
                                          Icons.arrow_drop_down,
                                          color: Color(0xFF1E293B),
                                          size: 24,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Custom Unified Distance Bar
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final isCompact = constraints.maxWidth < 460;
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Container(
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF1F7FC),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: const Color(0xFFCBE0F3),
                                            width: 1,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            // Distance Label Block
                                            Container(
                                              width: 70,
                                              alignment: Alignment.center,
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 4,
                                              ),
                                              decoration: const BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [
                                                    Color(0xFFD4E5F4),
                                                    Color(0xFFB5CFE6),
                                                  ],
                                                ),
                                                borderRadius: BorderRadius.only(
                                                  topLeft: Radius.circular(7),
                                                  bottomLeft: Radius.circular(7),
                                                ),
                                                border: Border(
                                                  right: BorderSide(
                                                    color: Color(0xFFCBE0F3),
                                                    width: 1,
                                                  ),
                                                ),
                                              ),
                                              child: const FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Text(
                                                  'Distance',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: Color(0xFF1E293B),
                                                  ),
                                                ),
                                              ),
                                            ),

                                            // Distance Input + Red Subtext
                                            Expanded(
                                              child: Padding(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 4,
                                                ),
                                                child: Row(
                                                  mainAxisAlignment: isCompact
                                                      ? MainAxisAlignment.center
                                                      : MainAxisAlignment.start,
                                                  children: [
                                                    Container(
                                                      width: isCompact ? 52 : 30,
                                                      height: 30,
                                                      alignment: Alignment.center,
                                                      decoration: BoxDecoration(
                                                        color: Colors.white,
                                                        borderRadius:
                                                            BorderRadius.circular(4),
                                                        border: Border.all(
                                                          color: const Color(0xFFB4CDE4),
                                                          width: 1,
                                                        ),
                                                      ),
                                                      child: TextFormField(
                                                        controller: _distanceController,
                                                        enabled: widget.isEditMode,
                                                        keyboardType:
                                                            const TextInputType.numberWithOptions(
                                                              decimal: true,
                                                            ),
                                                        inputFormatters: [
                                                          FilteringTextInputFormatter.allow(
                                                            RegExp(r'^\d*\.?\d*'),
                                                          ),
                                                        ],
                                                        textAlign: TextAlign.center,
                                                        style: const TextStyle(
                                                          fontSize: 13,
                                                          fontWeight: FontWeight.w700,
                                                          color: Color(0xFF1E293B),
                                                        ),
                                                        decoration: const InputDecoration(
                                                          isDense: true,
                                                          contentPadding: EdgeInsets.zero,
                                                          border: InputBorder.none,
                                                          enabledBorder: InputBorder.none,
                                                          focusedBorder: InputBorder.none,
                                                        ),
                                                        onChanged: (_) => _updateMember(),
                                                      ),
                                                    ),
                                                    if (!isCompact) ...[
                                                      const SizedBox(width: 4),
                                                      const Expanded(
                                                        child: Text(
                                                          '(You Can Select The Clubs Within Your Preferred Radius From Below Map Too)',
                                                          style: TextStyle(
                                                            fontSize: 8,
                                                            fontWeight: FontWeight.w600,
                                                            color: Colors.red,
                                                          ),
                                                          maxLines: 2,
                                                          overflow: TextOverflow.ellipsis,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                            ),

                                            // Unit Dropdown Block
                                            Container(
                                              width: 65,
                                              decoration: const BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [
                                                    Color(0xFFD4E5F4),
                                                    Color(0xFFB5CFE6),
                                                  ],
                                                ),
                                                borderRadius: BorderRadius.only(
                                                  topRight: Radius.circular(7),
                                                  bottomRight: Radius.circular(7),
                                                ),
                                                border: Border(
                                                  left: BorderSide(
                                                    color: Color(0xFFCBE0F3),
                                                    width: 1,
                                                  ),
                                                ),
                                              ),
                                              child: Center(
                                                child: DropdownButtonHideUnderline(
                                                  child: DropdownButton<String>(
                                                    borderRadius: BorderRadius.circular(
                                                      12,
                                                    ),
                                                    dropdownColor: Colors.white,
                                                    elevation: 4,
                                                    value: () {
                                                      final raw =
                                                          (_member['distanceUnit'] ??
                                                                  'km')
                                                              .toString()
                                                              .trim()
                                                              .toLowerCase();
                                                      const validCodes = [
                                                        'km',
                                                        'mi',
                                                        'm',
                                                        'yd',
                                                      ];
                                                      return validCodes.contains(raw)
                                                          ? raw
                                                          : 'km';
                                                    }(),
                                                    padding: EdgeInsets.zero,
                                                    icon: const Icon(
                                                      Icons.arrow_drop_down,
                                                      color: Color(0xFF1E293B),
                                                      size: 16,
                                                    ),
                                                    iconSize: 16,
                                                    isExpanded: false,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w700,
                                                      color: Color(0xFF1E293B),
                                                    ),
                                                    items: const [
                                                      DropdownMenuItem<String>(
                                                        value: 'km',
                                                        child: Text('KM'),
                                                      ),
                                                      DropdownMenuItem<String>(
                                                        value: 'mi',
                                                        child: Text('Miles'),
                                                      ),
                                                      DropdownMenuItem<String>(
                                                        value: 'm',
                                                        child: Text('Meters'),
                                                      ),
                                                      DropdownMenuItem<String>(
                                                        value: 'yd',
                                                        child: Text('Yards'),
                                                      ),
                                                    ],
                                                    onChanged: widget.isEditMode
                                                        ? (val) {
                                                            if (val == null) return;
                                                            setState(() {
                                                              _member['distanceUnit'] =
                                                                  val;
                                                            });
                                                            _updateMember();
                                                          }
                                                        : null,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isCompact) ...[
                                        const SizedBox(height: 6),
                                        const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 4),
                                          child: Text(
                                            '(You Can Select The Clubs Within Your Preferred Radius From Below Map Too)',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.red,
                                              height: 1.25,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 16),

                              // Map View
                              if (_showMap)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: SizedBox(
                                    height: 300,
                                    child: NearestClubsMapWidget(
                                      mapData: mapDataList,
                                      userLatitude: userLatitude,
                                      userLongitude: userLongitude,
                                      pushToDetails: false,
                                      showLegend: false,
                                      showOuterContainer: false,
                                      showGeofence: true,
                                      geofenceRadius:
                                          double.tryParse(
                                            _distanceController.text.trim(),
                                          ) ??
                                          5.0,
                                      geofenceUnit: (_member['distanceUnit'] ?? 'Km')
                                          .toString(),
                                      selectedClubIds: {
                                        ...selectedClubIds,
                                        ...nearbyBranches
                                            .where((branch) {
                                              if (selectedClubIds.contains(
                                                branch.clubId,
                                              )) {
                                                return true;
                                              }
                                              final matchingClubs = widget.availableClubs
                                                  .where(
                                                    (c) => selectedClubIds.contains(c.id),
                                                  );
                                              for (final club in matchingClubs) {
                                                if (club.branchIds.contains(branch.id)) {
                                                  return true;
                                                }
                                              }
                                              return false;
                                            })
                                            .map((b) => b.id),
                                      }.toList(),
                                      onSelectClub: (mapData) {
                                        final cId = mapData.clubId ?? mapData.branchId;
                                        if (cId != null && cId > 0) {
                                          final matchingClub = widget.availableClubs
                                              .where(
                                                (c) =>
                                                    c.id == cId ||
                                                    c.branchIds.contains(cId),
                                              )
                                              .firstOrNull;
                                          final clubName =
                                              matchingClub?.clubName ??
                                              mapData.branchName;
                                          if (clubName != null &&
                                              clubName.isNotEmpty &&
                                              !selectedClubs.contains(clubName)) {
                                            setState(() {
                                              final updatedList = List<String>.from(
                                                selectedClubs,
                                              )..add(clubName);
                                              _member['preferredClubs'] = updatedList;
                                              final matchedClubs = widget.availableClubs
                                                  .where(
                                                    (c) =>
                                                        updatedList.contains(c.clubName),
                                                  )
                                                  .toList();
                                              _member['_api_prefer_clubs'] = matchedClubs
                                                  .map(
                                                    (c) => <String, dynamic>{
                                                      'club_id': c.id,
                                                      'club_name': c.clubName,
                                                    },
                                                  )
                                                  .toList();
                                              _member['selectedClubIds'] = matchedClubs
                                                  .map((c) => c.id)
                                                  .toList();
                                              _updateMember();
                                            });
                                          }
                                        }
                                      },
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  width: double.infinity,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFFCBD5E1)),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () {
                                      setState(() {
                                        _showMap = true;
                                      });
                                    },
                                    child: const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.map_outlined,
                                          color: Color(0xFF0F172A),
                                          size: 20,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'Tap to view Preferred Clubs Map',
                                          style: TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),

                        // Inner White Container's floating badge: "Select Clubs"
                        Positioned(
                          left: 14,
                          top: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFFD4E5F4), Color(0xFFB5CFE6)],
                              ),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: const Color(0xFFCBE0F3),
                                width: 1,
                              ),
                            ),
                            child: const Text(
                              'Select Clubs',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 16,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF22284F),
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Text(
                    'Preferred Club',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildFormField({
    required String label,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    ValueChanged<String>? onChanged,
    bool enabled = true,
    bool readOnly = false,
    String? hint,
    bool isRequired = false,
  }) {
    return _MemberFormFieldCard(
      label: label,
      controller: controller,
      hintText: hint ?? label,
      keyboardType: keyboardType,
      enabled: widget.isEditMode && enabled,
      readOnly: !widget.isEditMode || !enabled || readOnly,
      isRequired: isRequired,
      onChanged: widget.isEditMode ? onChanged : null,
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
    String? hint,
    bool isRequired = false,
  }) {
    final validValue = items.contains(value) ? value : '';

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;
    final isMediumScreen = screenWidth < 400;
    final double labelFontSize = isSmallScreen ? 10.0 : (isMediumScreen ? 11.0 : 12.0);
    final double valueFontSize = isSmallScreen ? 10.5 : (isMediumScreen ? 11.5 : 13.0);
    final double iconSize = isSmallScreen ? 16.0 : (isMediumScreen ? 18.0 : 20.0);
    final double hPadding = isSmallScreen ? 6.0 : (isMediumScreen ? 8.0 : 10.0);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.profileCardBackground,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: RichText(
              text: TextSpan(
                text: label,
                style: GoogleFonts.poppins(
                  fontSize: labelFontSize,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF22284F),
                ),
                children: [
                  if (isRequired)
                    const TextSpan(
                      text: ' *',
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 2),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              borderRadius: BorderRadius.circular(12),
              dropdownColor: Colors.white,
              elevation: 4,
              value: validValue.isEmpty ? null : validValue,
              padding: EdgeInsets.zero,
              isExpanded: true,
              isDense: true,
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: const Color(0xFF2D3748),
                size: iconSize,
              ),
              hint: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  hint ?? 'Select $label',
                  maxLines: 1,
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF718096),
                    fontSize: valueFontSize,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              style: GoogleFonts.poppins(
                fontSize: valueFontSize,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF2D3748),
              ),
              selectedItemBuilder: (BuildContext context) {
                return items.map<Widget>((String item) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        item,
                        maxLines: 1,
                        style: GoogleFonts.poppins(
                          fontSize: valueFontSize,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF2D3748),
                        ),
                      ),
                    ),
                  );
                }).toList();
              },
              items: items.map((item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(
                    item,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: valueFontSize,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF2D3748),
                    ),
                  ),
                );
              }).toList(),
              onChanged: widget.isEditMode
                  ? (v) {
                      if (v != null) onChanged(v);
                    }
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDatePickerField({
    required String label,
    required DateTime? value,
    required ValueChanged<DateTime> onChanged,
    bool isRequired = false,
  }) {
    final dateStr = value == null
        ? 'MM-DD-YYYY'
        : '${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}-${value.year}';

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;
    final isMediumScreen = screenWidth < 400;
    final double labelFontSize = isSmallScreen ? 10.5 : (isMediumScreen ? 11.0 : 12.0);
    final double valueFontSize = isSmallScreen ? 11.0 : (isMediumScreen ? 12.0 : 13.0);
    final double iconSize = isSmallScreen ? 14.0 : 16.0;
    final double hPadding = isSmallScreen ? 8.0 : 10.0;

    return InkWell(
      onTap: widget.isEditMode
          ? () async {
              final date = await showDatePicker(
                context: context,
                initialDate: value ?? DateTime.now(),
                firstDate: DateTime(1900),
                lastDate: DateTime.now(),
                builder: (context, child) {
                  const primaryNavy = AppTheme.onboardingActiveNavy;
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(
                        primary: primaryNavy,
                        onPrimary: Colors.white,
                        surface: Colors.white,
                        onSurface: primaryNavy,
                      ),
                      datePickerTheme: const DatePickerThemeData(
                        backgroundColor: Colors.white,
                        headerBackgroundColor: primaryNavy,
                        headerForegroundColor: Colors.white,
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (date != null) {
                onChanged(date);
              }
            }
          : null,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.profileCardBackground,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.white, width: 1.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: RichText(
                text: TextSpan(
                  text: label,
                  style: GoogleFonts.poppins(
                    fontSize: labelFontSize,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF22284F),
                  ),
                  children: [
                    if (isRequired)
                      const TextSpan(
                        text: ' *',
                        style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      dateStr,
                      style: GoogleFonts.poppins(
                        fontSize: valueFontSize,
                        fontWeight: FontWeight.w500,
                        color: value == null
                            ? const Color(0xFF718096)
                            : const Color(0xFF2D3748),
                      ),
                      maxLines: 1,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.calendar_today_rounded,
                  color: const Color(0xFF2D3748),
                  size: iconSize,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneField({
    required String label,
    required String countryCode,
    required TextEditingController controller,
    required ValueChanged<String> onCodeChanged,
    ValueChanged<String>? onChanged,
    bool isRequired = false,
  }) {
    final normalizedCode = countryCode.replaceAll('+', '').trim();

    return _MemberFormFieldCard(
      label: label,
      controller: controller,
      hintText: 'Contact No.',
      keyboardType: TextInputType.phone,
      enabled: widget.isEditMode,
      readOnly: !widget.isEditMode,
      isRequired: isRequired,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(12),
      ],
      onChanged: widget.isEditMode ? onChanged : null,
      prefixIcon: PhoneCodeDropdown(
        value: normalizedCode.isNotEmpty ? normalizedCode : null,
        isPrefix: true,
        enabled: widget.isEditMode,
        onChanged: widget.isEditMode
            ? (value) {
                if (value == null) return;
                final parts = value.split('_');
                final code = parts.length >= 2 ? parts[1] : value;
                onCodeChanged(code);
              }
            : null,
      ),
    );
  }
}

class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;
  final double dashLength;
  final double borderRadius;

  DashedBorderPainter({
    this.color = Colors.grey,
    this.strokeWidth = 1.0,
    this.gap = 4.0,
    this.dashLength = 6.0,
    this.borderRadius = 8.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Radius.circular(borderRadius),
        ),
      );

    final dashPath = Path();
    double distance = 0.0;

    for (final pathMetric in path.computeMetrics()) {
      while (distance < pathMetric.length) {
        dashPath.addPath(
          pathMetric.extractPath(distance, distance + dashLength),
          Offset.zero,
        );
        distance += dashLength + gap;
      }
      distance = 0.0;
    }

    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(covariant DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.gap != gap ||
        oldDelegate.dashLength != dashLength ||
        oldDelegate.borderRadius != borderRadius;
  }
}

class _MemberFormFieldCard extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final bool enabled;
  final bool readOnly;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? hintText;
  final ValueChanged<String>? onChanged;
  final Widget? prefixIcon;
  final bool isRequired;

  const _MemberFormFieldCard({
    required this.label,
    required this.controller,
    this.enabled = true,
    this.readOnly = false,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.hintText,
    this.onChanged,
    this.prefixIcon,
    this.isRequired = false,
  });

  @override
  State<_MemberFormFieldCard> createState() => _MemberFormFieldCardState();
}

class _MemberFormFieldCardState extends State<_MemberFormFieldCard> {
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (_focusNode.hasFocus != _isFocused) {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;
    final isMediumScreen = screenWidth < 400;
    final double labelFontSize = isSmallScreen ? 10.5 : (isMediumScreen ? 11.0 : 12.0);
    final double valueFontSize = isSmallScreen ? 11.0 : (isMediumScreen ? 12.0 : 13.0);
    final double hPadding = isSmallScreen ? 8.0 : 10.0;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.profileCardBackground,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: _isFocused ? const Color(0xFF1D9BF0) : Colors.white,
          width: _isFocused ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: RichText(
              text: TextSpan(
                text: widget.label,
                style: GoogleFonts.poppins(
                  fontSize: labelFontSize,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF22284F),
                ),
                children: [
                  if (widget.isRequired)
                    const TextSpan(
                      text: ' *',
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              if (widget.prefixIcon != null) ...[
                widget.prefixIcon!,
                // const SizedBox(width: 4),
              ],
              Expanded(
                child: TextFormField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  enabled: widget.enabled && !widget.readOnly,
                  readOnly: widget.readOnly || !widget.enabled,
                  keyboardType: widget.keyboardType,
                  inputFormatters: widget.inputFormatters,
                  onChanged: widget.onChanged,
                  style: GoogleFonts.poppins(
                    fontSize: valueFontSize,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF2D3748),
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: widget.hintText ?? widget.label,
                    hintStyle: GoogleFonts.poppins(
                      fontSize: valueFontSize,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF718096),
                    ),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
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
