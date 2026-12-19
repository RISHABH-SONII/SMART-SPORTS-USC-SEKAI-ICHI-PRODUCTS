import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:geolocator/geolocator.dart';
// import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/auth/repository/auth_repository.dart';
import 'package:smart_sports/auth/screens/membership_plans/common_membership_plan.dart';
import 'package:smart_sports/auth/screens/registration/widgets/health_benefits_checkbox.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/common/models/club_item.dart';
import 'package:smart_sports/core/constants/registration_constants.dart';
import 'package:smart_sports/core/images/images.dart';
import 'package:smart_sports/core/services/map_service.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/core/utils/practice_plan_validation.dart';
import 'package:smart_sports/core/utils/profile_form_helpers.dart';
import 'package:smart_sports/onboarding/models/landing_data_model.dart';
import 'package:smart_sports/profile/widgets/profile_tab_components.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/bank_details_tab.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/financials_tab.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/member_profile_members_tab.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/profile_tab_content_builder.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/subscriptions_tab.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/form/club_selection_sheet.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';
import 'package:smart_sports/shared/widgets/form/time_picker_helper.dart';
import 'package:smart_sports/shared/widgets/nearest_clubs_map_widget.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/widgets/snack_bar_utils.dart';

class MemberProfilePage extends ConsumerStatefulWidget {
  final int? initialTabIndex;
  const MemberProfilePage({super.key, this.initialTabIndex});

  @override
  ConsumerState<MemberProfilePage> createState() => _MemberProfilePageState();
}

class _MemberProfilePageState extends ConsumerState<MemberProfilePage>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late TabController _tabController;
  final Color _roleColor = const Color(0xFF009A69); // Green for Member
  final _formKey = GlobalKey<FormState>();

  // Form controllers
  final _firstNameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _addressLine1Controller = TextEditingController();
  final _addressLine2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _pincodeController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _employerNameController = TextEditingController();
  final _hrFirstNameController = TextEditingController();
  final _hrLastNameController = TextEditingController();
  final _hrEmailController = TextEditingController();
  final _hrDesignationController = TextEditingController();
  final _hrDepartmentController = TextEditingController();
  int? _selectedEmployerId;
  bool _employerSupportsHealthBenefits = true;
  bool _employerSelectedFromApi = false;
  final _authRepository = AuthRepository();
  final _mapService = MapService();
  final _designationController = TextEditingController();
  final _departmentController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _faxController = TextEditingController();
  final _mobileController = TextEditingController();
  final _websiteController = TextEditingController();
  final _stateController = TextEditingController();
  final _countryController = TextEditingController();
  final _dateFormatController = TextEditingController();
  String _selectedTelephoneCode = '';
  String _selectedFaxCode = '';
  String _selectedMobileCode = '';
  String? _timeZone;
  final _distanceController = TextEditingController();
  List<Map<String, dynamic>> _practicePlansList = [];
  List<MstClubDay> _clubDays = [];
  List<DistanceUnit> _distanceUnits = [];
  DistanceUnit? _selectedDistanceUnit;
  String? _pendingDistanceUnit;
  List<ClubItem> _availableClubItems = [];
  List<int> _selectedClubIds = [];
  List<NearbyBranchItem> _nearbyBranches = [];
  List<MapData> _cachedMapData = const [];
  bool _showMap = false;
  bool _isLoadingClubDays = false;
  bool _isLoadingDistanceUnits = false;
  bool _isLoadingNearbyBranches = false;
  double? _userLatitude;
  double? _userLongitude;

  Timer? _saveDebounce;
  bool _isSaving = false;
  final _bankDetailsTabKey = GlobalKey<BankDetailsTabState>();
  final _membersTabKey = GlobalKey<MemberProfileMembersTabState>();
  bool _isPopulating = false;

  void _populateFromUser(UserProfile user) {
    _isPopulating = true;
    _passwordController.text = 'placeholder';
    final map = ProfileFormInitializer.toFormMap(user);
    _firstNameController.text = map[ProfileFormInitializer.keyFirstname] ?? '';
    _lastNameController.text = map[ProfileFormInitializer.keyLastname] ?? '';
    _addressLine1Controller.text = map[ProfileFormInitializer.keyAddressLine1] ?? '';
    _addressLine2Controller.text = map[ProfileFormInitializer.keyAddressLine2] ?? '';
    _cityController.text = map[ProfileFormInitializer.keyCity] ?? '';
    _pincodeController.text = map[ProfileFormInitializer.keyZipCode] ?? '';
    // Company / contact details
    _companyNameController.text = map[ProfileFormInitializer.keyCompanyName] ?? '';
    _designationController.text = map[ProfileFormInitializer.keyDesignation] ?? '';
    _departmentController.text = map[ProfileFormInitializer.keyDepartment] ?? '';
    _telephoneController.text = map[ProfileFormInitializer.keyOfficePhone] ?? '';
    _faxController.text = map[ProfileFormInitializer.keyFaxNumber] ?? '';
    _websiteController.text = map[ProfileFormInitializer.keyCompanyWebsite] ?? '';

    _mobileController.text =
        map[ProfileFormInitializer.keyMobilePhone] ??
        map[ProfileFormInitializer.keyPhone] ??
        '';
    _stateController.text = map[ProfileFormInitializer.keyState] ?? '';
    _countryController.text = map[ProfileFormInitializer.keyCountry] ?? '';
    _dateFormatController.text =
        map[ProfileFormInitializer.keyDefaultDateFormat] ??
        user.defaultDateFormat ??
        '';

    // Phone ext / country code
    final telExt = map[ProfileFormInitializer.keyOfficePhoneExt] ?? '';
    if (telExt.isNotEmpty) {
      _selectedTelephoneCode = telExt;
    }
    final faxExt = map[ProfileFormInitializer.keyFaxCodeExt] ?? '';
    if (faxExt.isNotEmpty) {
      _selectedFaxCode = faxExt;
    }
    final mobileExt = map[ProfileFormInitializer.keyMobilePhoneExt] ?? '';
    if (mobileExt.isNotEmpty) {
      _selectedMobileCode = mobileExt;
    }
    _timeZone = user.timeZone;

    _selectedEmployerId = user.employerId;
    final employerName = map[ProfileFormInitializer.keyEmployerName] ?? '';
    _employerNameController.text = employerName;
    _hrFirstNameController.text = map[ProfileFormInitializer.keyHrFirstname] ?? '';
    _hrLastNameController.text = map[ProfileFormInitializer.keyHrLastname] ?? '';
    _hrEmailController.text = map[ProfileFormInitializer.keyHrEmailid] ?? '';
    _employerSupportsHealthBenefits = (user.isEmployerSupportHealthBenefits ?? 0) == 1;
    if (employerName.isNotEmpty) {
      _employerSelectedFromApi = true;
      _hrDesignationController.text = 'HR Designation';
      _hrDepartmentController.text = 'HR Department';
    } else {
      _employerSelectedFromApi = false;
      _hrDesignationController.clear();
      _hrDepartmentController.clear();
    }

    // Preferred Clubs from user profile API
    if (user.preferClubs != null && user.preferClubs!.isNotEmpty) {
      _selectedClubIds = user.preferClubs!
          .where((c) => c.clubId != null)
          .map((c) => c.clubId!)
          .toList();
    }

    // Practice Plans from user profile API
    if (user.practicePlans != null && user.practicePlans!.isNotEmpty) {
      _practicePlansList = user.practicePlans!.map((plan) {
        return <String, dynamic>{
          'practice_day': plan.practiceDay,
          'practice_start_time': plan.practiceStartTime,
          'practice_end_time': plan.practiceEndTime,
        };
      }).toList();
    } else {
      _practicePlansList = [];
    }

    // Distance & Distance Unit from user profile API
    final rawDist = (user.distance ?? '').trim();
    if (rawDist.isNotEmpty) {
      _distanceController.text = rawDist;
    } else {
      _distanceController.clear();
    }
    _pendingDistanceUnit = user.distanceUnit;
    if (_distanceUnits.isNotEmpty) {
      _selectedDistanceUnit =
          _matchDistanceUnit(user.distanceUnit) ??
          _selectedDistanceUnit ??
          _distanceUnits.firstOrNull;
    }

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _isPopulating = false;
        });
      }
    });
  }

  bool _isInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      final user = ref.read(authStateProvider).user;
      if (user != null) {
        _populateFromUser(user);
        _isInitialized = true;
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTabIndex ?? 0,
    );
    _tabController.addListener(_handleTabChange);
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
    _loadClubDays();
    _loadClubs();
    _loadDistanceUnits();
    _addControllerListeners();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(authStateProvider.notifier).refreshProfile();
    });
  }

  void _addControllerListeners() {
    for (final ctrl in _allTextControllers()) {
      ctrl.addListener(_scheduleSave);
    }
  }

  List<TextEditingController> _allTextControllers() {
    return [
      _firstNameController,
      _lastNameController,
      _addressLine1Controller,
      _addressLine2Controller,
      _cityController,
      _pincodeController,
      _companyNameController,
      _employerNameController,
      _hrFirstNameController,
      _hrLastNameController,
      _hrEmailController,
      _designationController,
      _departmentController,
      _telephoneController,
      _faxController,
      _mobileController,
      _websiteController,
      _stateController,
      _countryController,
      _distanceController,
      _dateFormatController,
    ];
  }

  bool _hasIncompletePracticePlan() {
    for (final plan in _practicePlansList) {
      final day = plan['practice_day'] as String?;
      final start = plan['practice_start_time'] as String?;
      final end = plan['practice_end_time'] as String?;
      if (day == null ||
          day.trim().isEmpty ||
          start == null ||
          start.trim().isEmpty ||
          end == null ||
          end.trim().isEmpty) {
        return true;
      }
    }
    return false;
  }

  void _scheduleSave() {
    if (_isPopulating || _hasIncompletePracticePlan()) return;
    if (_employerSupportsHealthBenefits &&
        (_employerNameController.text.trim().isEmpty || !_employerSelectedFromApi)) {
      return;
    }
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 1500), _saveProfile);
  }

  void _handleTabChange() {
    if (!mounted) return;
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    _animationController.dispose();
    _tabController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _passwordController.dispose();
    _addressLine1Controller.dispose();
    _addressLine2Controller.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    _companyNameController.dispose();
    _employerNameController.dispose();
    _hrFirstNameController.dispose();
    _hrLastNameController.dispose();
    _hrEmailController.dispose();
    _hrDesignationController.dispose();
    _hrDepartmentController.dispose();
    _designationController.dispose();
    _departmentController.dispose();
    _telephoneController.dispose();
    _faxController.dispose();
    _mobileController.dispose();
    _websiteController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    _distanceController.dispose();
    _dateFormatController.dispose();
    super.dispose();
  }

  Future<void> _loadClubDays() async {
    if (!mounted) return;
    setState(() => _isLoadingClubDays = true);
    try {
      final response = await _authRepository.getClubDays(
        perPage: 1000,
        orderBy: 'id|ASC',
        isActive: 1,
        page: 1,
      );
      if (!mounted) return;
      setState(() {
        _clubDays = response.data.data;
        _isLoadingClubDays = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingClubDays = false);
    }
  }

  String _getClubNameForId(int clubId) {
    final user = ref.read(currentUserProvider);

    if (user?.preferClubs != null) {
      for (final pc in user!.preferClubs!) {
        if (pc.clubId == clubId &&
            pc.clubName != null &&
            pc.clubName!.trim().isNotEmpty) {
          return pc.clubName!.trim();
        }
      }
    }

    for (final club in _availableClubItems) {
      if (club.id == clubId && club.clubName.trim().isNotEmpty) {
        return club.clubName.trim();
      }
    }

    return 'Club #$clubId';
  }

  Future<void> _loadClubs() async {
    try {
      final clubs = await _authRepository.getClubsList();
      if (!mounted) return;
      setState(() => _availableClubItems = clubs);
    } catch (_) {}
  }

  DistanceUnit? _matchDistanceUnit(String? rawUnit) {
    if (rawUnit == null || rawUnit.trim().isEmpty || _distanceUnits.isEmpty) {
      return null;
    }
    final target = rawUnit.trim().toLowerCase();
    for (final u in _distanceUnits) {
      if (u.code.trim().toLowerCase() == target ||
          u.name.trim().toLowerCase() == target) {
        return u;
      }
    }
    return null;
  }

  Future<void> _loadDistanceUnits() async {
    if (!mounted) return;
    setState(() => _isLoadingDistanceUnits = true);
    try {
      final units = await _authRepository.getDistanceUnits();
      if (!mounted) return;
      setState(() {
        _distanceUnits = units;
        _selectedDistanceUnit =
            _matchDistanceUnit(_pendingDistanceUnit) ??
            _selectedDistanceUnit ??
            units.firstOrNull;
        _isLoadingDistanceUnits = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingDistanceUnits = false);
    }
  }

  void _showClubSelection() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => ClubSelectionSheet(
        availableClubs: _availableClubItems,
        initialSelectedIds: _selectedClubIds,
        onChanged: (updatedIds) {
          setState(() => _selectedClubIds = updatedIds);
          _scheduleSave();
        },
      ),
    );
  }

  void _addNewPracticePlan() {
    setState(() {
      _practicePlansList.add(<String, dynamic>{
        'practice_day': null,
        'practice_start_time': null,
        'practice_end_time': null,
      });
    });
  }

  void _removePracticePlan(int index) {
    if (index < 0 || index >= _practicePlansList.length) return;
    setState(() {
      _practicePlansList.removeAt(index);
    });
    if (!_hasIncompletePracticePlan()) {
      _saveDebounce?.cancel();
      _saveProfile();
    }
  }

  Future<void> _selectPracticeTime(int planIndex, bool isStartTime) async {
    if (planIndex >= _practicePlansList.length) return;
    final currentPlan = _practicePlansList[planIndex];
    final preError = PracticePlanValidation.validateBeforePickingTime(
      day: currentPlan['practice_day'] as String?,
      startTime: currentPlan['practice_start_time'],
      endTime: currentPlan['practice_end_time'],
      isStartTime: isStartTime,
    );
    if (preError != null) {
      SnackBarUtils.showWarning(context, message: preError);
      return;
    }
    final currentStr = isStartTime
        ? (_practicePlansList[planIndex]['practice_start_time'] as String?)
        : (_practicePlansList[planIndex]['practice_end_time'] as String?);

    TimeOfDay initialTime = TimeOfDay.now();
    if (currentStr != null && currentStr.contains(':')) {
      final parts = currentStr.split(':');
      final h = int.tryParse(parts[0].trim());
      final m = int.tryParse(parts[1].trim());
      if (h != null && m != null) {
        initialTime = TimeOfDay(hour: h, minute: m);
      }
    }

    final picked = await showAppTimePicker(context: context, initialTime: initialTime);
    if (picked == null || !mounted) return;
    final timeString =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    final plan = _practicePlansList[planIndex];
    final error = PracticePlanValidation.validateCandidate(
      allPlans: _practicePlansList,
      planIndex: planIndex,
      day: plan['practice_day'] as String?,
      startTime: isStartTime ? timeString : plan['practice_start_time'],
      endTime: isStartTime ? plan['practice_end_time'] : timeString,
    );
    if (error != null) {
      SnackBarUtils.showWarning(context, message: error);
      return;
    }
    setState(() {
      if (isStartTime) {
        _practicePlansList[planIndex]['practice_start_time'] = timeString;
      } else {
        _practicePlansList[planIndex]['practice_end_time'] = timeString;
      }
    });
    _scheduleSave();
  }

  List<String> get _displayClubDays {
    if (_clubDays.isNotEmpty) {
      return _clubDays.map((d) => d.name).toList();
    }
    return const [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
  }

  void _showPracticeDaysSelection(int planIndex) {
    if (planIndex >= _practicePlansList.length) return;
    final selectedDayStr = _practicePlansList[planIndex]['practice_day'] as String?;
    final daysList = _displayClubDays;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.65,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Select Day',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF22284F),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(color: Color(0xFFE2E8F0)),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: daysList.length,
                    itemBuilder: (context, index) {
                      final dayName = daysList[index];
                      final isSelected = selectedDayStr == dayName;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.roleChipActiveStart.withValues(alpha: 0.08)
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.roleChipActiveStart
                                : Colors.grey.shade200,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          title: Text(
                            dayName,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected
                                  ? AppTheme.roleChipActiveStart
                                  : const Color(0xFF1E293B),
                            ),
                          ),
                          trailing: Icon(
                            isSelected
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: isSelected
                                ? AppTheme.roleChipActiveStart
                                : Colors.grey.shade400,
                          ),
                          onTap: () {
                            final plan = _practicePlansList[planIndex];
                            final error = PracticePlanValidation.validateCandidate(
                              allPlans: _practicePlansList,
                              planIndex: planIndex,
                              day: dayName,
                              startTime: plan['practice_start_time'],
                              endTime: plan['practice_end_time'],
                            );
                            if (error != null) {
                              Navigator.pop(context);
                              SnackBarUtils.showWarning(context, message: error);
                              return;
                            }
                            setState(() {
                              _practicePlansList[planIndex]['practice_day'] = dayName;
                            });
                            _scheduleSave();
                            Navigator.pop(context);
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCustomPracticePlan() {
    return Stack(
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
              if (_practicePlansList.isEmpty)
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
              ..._practicePlansList.asMap().entries.map((entry) {
                final index = entry.key;
                final plan = entry.value;
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == _practicePlansList.length - 1 ? 0 : 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Plan ${index + 1}',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF22284F),
                            ),
                          ),
                          if (index > 0)
                            GestureDetector(
                              onTap: () => _removePracticePlan(index),
                              child: Image.asset(Images.deleteIcon, height: 20, width: 20),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _buildCustomPracticeDaysSectionForIndex(index, plan),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildCustomPracticeTimeSectionForIndex(index, plan),
                          ),
                        ],
                      ),
                    ],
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
        Positioned(
          right: 16,
          top: 0,
          child: GestureDetector(
            onTap: _addNewPracticePlan,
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
    );
  }

  Widget _buildCustomPracticeDaysSectionForIndex(
    int planIndex,
    Map<String, dynamic> plan,
  ) {
    final selectedDayStr = plan['practice_day'] as String?;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: _isLoadingClubDays ? null : () => _showPracticeDaysSelection(planIndex),
          child: Container(
            margin: const EdgeInsets.only(top: 16),
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            child: _isLoadingClubDays
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: ThemeRotatingLoader(size: 20, strokeWidth: 2.5),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          selectedDayStr ?? 'Select Day',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selectedDayStr != null
                                ? Colors.black87
                                : Colors.grey[400],
                            fontSize: 13,
                            fontWeight: selectedDayStr != null
                                ? FontWeight.w500
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Colors.black54,
                      ),
                    ],
                  ),
          ),
        ),
        Positioned(
          left: 10,
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppTheme.roleChipInactiveStart,
                  AppTheme.roleChipInactiveMiddle,
                  AppTheme.roleChipInactiveEnd,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.white, width: 0.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: const Text(
              'Practice Days',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF22284F),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomPracticeTimeSectionForIndex(
    int planIndex,
    Map<String, dynamic> plan,
  ) {
    final startTimeStr = plan['practice_start_time'] as String?;
    final endTimeStr = plan['practice_end_time'] as String?;

    final hasStart = startTimeStr != null && startTimeStr.isNotEmpty;
    final hasEnd = endTimeStr != null && endTimeStr.isNotEmpty;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 16),
          width: double.infinity,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _selectPracticeTime(planIndex, true),
                  child: Container(
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      hasStart ? startTimeStr.replaceAll(':', ' : ') : '00 : 00',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 18,
                height: 18,
                decoration: const BoxDecoration(
                  color: Color(0xFF0284C7),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.arrow_forward, color: Colors.white, size: 10),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: GestureDetector(
                  onTap: () => _selectPracticeTime(planIndex, false),
                  child: Container(
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      hasEnd ? endTimeStr.replaceAll(':', ' : ') : '00 : 00',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 10,
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppTheme.roleChipInactiveStart,
                  AppTheme.roleChipInactiveMiddle,
                  AppTheme.roleChipInactiveEnd,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.white, width: 0.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: const Text(
              'Practice Time',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF22284F),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _loadNearbyBranches() async {
    if (!mounted) return;
    double? lat = _userLatitude;
    double? lng = _userLongitude;
    if (lat == null || lng == null) {
      Position? position;
      try {
        final addressParts = <String>[];
        if (_addressLine1Controller.text.trim().isNotEmpty) {
          addressParts.add(_addressLine1Controller.text.trim());
        }
        if (_addressLine2Controller.text.trim().isNotEmpty) {
          addressParts.add(_addressLine2Controller.text.trim());
        }
        if (_cityController.text.trim().isNotEmpty) {
          addressParts.add(_cityController.text.trim());
        }
        if (_stateController.text.trim().isNotEmpty) {
          addressParts.add(_stateController.text.trim());
        }
        if (_countryController.text.trim().isNotEmpty) {
          addressParts.add(_countryController.text.trim());
        }
        if (_pincodeController.text.trim().isNotEmpty) {
          addressParts.add(_pincodeController.text.trim());
        }

        if (addressParts.isNotEmpty) {
          final fullAddress = addressParts.join(', ');
          position = await _mapService.addressToCoordinates(fullAddress);
        }
      } catch (e) {
        debugPrint('Error geocoding user profile address: $e');
      }

      // Fallback to current live GPS location if address geocoding fails or is empty
      position ??= await _mapService.getCurrentPosition();
      lat = position?.latitude;
      lng = position?.longitude;
    }

    setState(() => _isLoadingNearbyBranches = true);
    try {
      final distanceTo = double.tryParse(_distanceController.text.trim()) ?? 10;
      final result = await _authRepository.getNearbyBranches(
        distanceFrom: 0,
        distanceTo: distanceTo,
        type: 'all_clubs',
        userLatitude: lat,
        userLongitude: lng,
      );
      if (!mounted) return;
      setState(() {
        _userLatitude = lat;
        _userLongitude = lng;
        _nearbyBranches = result.branches;
        _cachedMapData = _nearbyBranches.map((branch) {
          return MapData(
            clubId: branch.clubId,
            branchId: branch.id,
            branchName: branch.branchName.isNotEmpty
                ? branch.branchName
                : branch.clubName,
            distanceMiles: branch.distance,
            coordinates: Coordinates(
              latitude: branch.latitude,
              longitude: branch.longitude,
            ),
          );
        }).toList();
        _isLoadingNearbyBranches = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingNearbyBranches = false);
    }
  }

  List<Marker> _buildBranchMarkers() {
    return _nearbyBranches
        .where((b) => b.latitude != null && b.longitude != null)
        .map(
          (branch) => Marker(
            markerId: MarkerId('member_profile_branch_${branch.id}'),
            position: LatLng(branch.latitude!, branch.longitude!),
            infoWindow: InfoWindow(
              title: branch.branchName.isNotEmpty ? branch.branchName : branch.clubName,
              onTap: () {
                if (branch.clubId > 0 && !_selectedClubIds.contains(branch.clubId)) {
                  setState(() => _selectedClubIds.add(branch.clubId));
                }
              },
            ),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              _selectedClubIds.contains(branch.clubId)
                  ? BitmapDescriptor.hueGreen
                  : BitmapDescriptor.hueRed,
            ),
          ),
        )
        .toList();
  }

  Future<void> _saveProfile() async {
    if (_hasIncompletePracticePlan()) return;
    final currentUser = ref.read(currentUserProvider);
    if (currentUser == null) return;

    if (_formKey.currentState != null && !_formKey.currentState!.validate()) {
      if (mounted) {
        SnackBarUtils.showWarning(
          context,
          message: 'Please fill all the required details',
        );
      }
      return;
    }

    if (_employerSupportsHealthBenefits &&
        (_employerNameController.text.trim().isEmpty || !_employerSelectedFromApi)) {
      _formKey.currentState?.validate();
      if (mounted) {
        SnackBarUtils.showWarning(
          context,
          message: _employerNameController.text.trim().isEmpty
              ? 'Employer name is required when Employer support health benifits is checked.'
              : 'Please select your employer from the search results (tap a company in the list, not just type partial text).',
          duration: const Duration(seconds: 4),
        );
      }
      return;
    }

    final preferClubsPayload = _selectedClubIds.map((clubId) {
      PreferClubItem? existingItem;
      if (currentUser.preferClubs != null) {
        for (final pc in currentUser.preferClubs!) {
          if (pc.clubId == clubId) {
            existingItem = pc;
            break;
          }
        }
      }

      ClubItem? availableClub;
      for (final c in _availableClubItems) {
        if (c.id == clubId) {
          availableClub = c;
          break;
        }
      }

      return <String, dynamic>{
        'member_club_id': existingItem?.memberClubId,
        'club_id': clubId,
        'club_name':
            existingItem?.clubName ??
            availableClub?.clubName ??
            _getClubNameForId(clubId),
        'sports_names':
            existingItem?.sportsNames ?? availableClub?.sportsNames ?? <String>[],
      };
    }).toList();

    final request = UpdateProfileRequest(
      firstname: _firstNameController.text,
      lastname: _lastNameController.text,
      role: currentUser.role ?? 'member',
      addressLine1: _addressLine1Controller.text,
      addressLine2: _addressLine2Controller.text,
      city: _cityController.text,
      state: _stateController.text,
      zipCode: _pincodeController.text,
      country: _countryController.text,
      companyName: _companyNameController.text,
      // employer_name is sent via new_employer_name in extraPayload instead,
      // because the API validates `employer_id required_without:new_employer_name`.
      employerName: null,
      hrFirstname:
          (_employerSupportsHealthBenefits &&
              _employerNameController.text.trim().isNotEmpty)
          ? _hrFirstNameController.text
          : null,
      hrLastname:
          (_employerSupportsHealthBenefits &&
              _employerNameController.text.trim().isNotEmpty)
          ? _hrLastNameController.text
          : null,
      hrEmailid:
          (_employerSupportsHealthBenefits &&
              _employerNameController.text.trim().isNotEmpty)
          ? _hrEmailController.text
          : null,
      designation: _designationController.text,
      department: _departmentController.text,
      officePhoneExt: _selectedTelephoneCode,
      officePhone: _telephoneController.text,
      faxCodeExt: _selectedFaxCode,
      faxNumber: _faxController.text,
      mobilePhoneExt: _selectedMobileCode,
      mobilePhone: _mobileController.text,
      companyWebsite: _websiteController.text,
      sportsNames: currentUser.sportsNames ?? [],
      defaultDateFormat: _dateFormatController.text.trim().isNotEmpty
          ? AppDateUtils.getApiFormat(_dateFormatController.text.trim())
          : null,
      timeZone: (_timeZone?.isNotEmpty == true)
          ? _timeZone!
          : (currentUser.timeZone?.isNotEmpty == true)
          ? currentUser.timeZone!
          : RegistrationConstants.countryToTimeZone[_countryController.text.trim()] ?? '',
      extraPayload: <String, dynamic>{
        'is_employer_support_health_benefits': _employerSupportsHealthBenefits ? 1 : 0,
        if (_selectedEmployerId != null) 'employer_id': _selectedEmployerId,
        if (_employerSupportsHealthBenefits) ...{
          if (_employerNameController.text.trim().isNotEmpty)
            'new_employer_name': _employerNameController.text.trim(),
          if (_hrFirstNameController.text.trim().isNotEmpty)
            'hr_firstname': _hrFirstNameController.text.trim(),
          if (_hrLastNameController.text.trim().isNotEmpty)
            'hr_lastname': _hrLastNameController.text.trim(),
          if (_hrEmailController.text.trim().isNotEmpty)
            'hr_emailid': _hrEmailController.text.trim(),
        },
        'prefer_clubs': preferClubsPayload,
        'distance': _distanceController.text.trim().isEmpty
            ? null
            : _distanceController.text.trim(),
        'distance_unit': _selectedDistanceUnit?.name,
        'practice_plans': _practicePlansList
            .where(
              (p) => p['practice_day'] != null && p['practice_day'].toString().isNotEmpty,
            )
            .map(
              (p) => <String, dynamic>{
                'practice_day': p['practice_day'],
                'practice_start_time': p['practice_start_time'] ?? '00:00',
                'practice_end_time': p['practice_end_time'] ?? '00:00',
              },
            )
            .toList(),
      }..removeWhere((_, value) => value == null),
    );

    setState(() => _isSaving = true);
    try {
      await ref.read(authStateProvider.notifier).updateProfile(request);

      // Also save members if available (member role specific)
      final subErrors = <String>[];
      final membersState = _membersTabKey.currentState;
      if (membersState != null) {
        try {
          await membersState.saveMembers();
        } catch (_) {
          subErrors.add('members');
        }
      }

      if (mounted) {
        if (subErrors.isEmpty) {
          SnackBarUtils.showSuccess(context, message: 'Profile updated successfully');
        } else {
          SnackBarUtils.showWarning(
            context,
            message: 'Profile updated. Could not save: ${subErrors.join(', ')}',
            duration: const Duration(seconds: 5),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, message: 'Failed to update: ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildEmployerSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        _buildCustomPracticePlan(),
        const SizedBox(height: 16),
        _buildCustomPreferredClub(),
        const SizedBox(height: 16),

        // Health Benefits Checkbox
        HealthBenefitsCheckbox(
          value: _employerSupportsHealthBenefits,
          isProfileStyle: false,
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              _employerSupportsHealthBenefits = value;
            });
            _formKey.currentState?.validate();
            _scheduleSave();
          },
        ),
        if (!_employerSupportsHealthBenefits) ...[
          const SizedBox(height: 12),
          const Text(
            'Employer details are not required for this member.',
            style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
          ),
        ],
        if (_employerSupportsHealthBenefits) ...[
          const SizedBox(height: 12),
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
                padding: const EdgeInsets.fromLTRB(12, 28, 12, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildEmployerSearchField(),
                    const SizedBox(height: 24),

                    // HR Manager Details Section
                    const Text(
                      'HR Manager Details',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B263B),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Row 1: First Name, Last Name, Mail ID
                    Row(
                      children: [
                        Expanded(
                          child: _buildFloatingLabelField(
                            label: 'First Name',
                            controller: _hrFirstNameController,
                            readOnly: true,
                            hintText: 'First Name',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildFloatingLabelField(
                            label: 'Last Name',
                            controller: _hrLastNameController,
                            readOnly: true,
                            hintText: 'Last Name',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildFloatingLabelField(
                            label: 'Mail ID',
                            controller: _hrEmailController,
                            readOnly: true,
                            keyboardType: TextInputType.emailAddress,
                            hintText: 'Mail ID',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Row 2: Designation, Department
                    Row(
                      children: [
                        Expanded(
                          child: _buildFloatingLabelField(
                            label: 'Designation',
                            controller: _hrDesignationController,
                            readOnly: true,
                            hintText: 'HR Designation',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildFloatingLabelField(
                            label: 'Department',
                            controller: _hrDepartmentController,
                            readOnly: true,
                            hintText: 'HR Department',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Floating Header Badge: Employer Detail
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
                    'Employer Detail',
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

  Widget _buildEmployerSearchField() {
    final searchField = _employerSelectedFromApi
        ? RoundedTextField(
            controller: _employerNameController,
            hint: 'Search Company Name',
            label: 'Employer',
            readOnly: true,
            enabled: true,
            fontSize: 12.0,
            validator: (value) {
              if (_employerSupportsHealthBenefits &&
                  (value == null || value.trim().isEmpty)) {
                return 'Employer name is required';
              }
              return null;
            },
            suffix: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                _saveDebounce?.cancel();
                setState(() {
                  _selectedEmployerId = null;
                  _employerSelectedFromApi = false;
                  _employerNameController.clear();
                  _hrFirstNameController.clear();
                  _hrLastNameController.clear();
                  _hrEmailController.clear();
                  _hrDesignationController.clear();
                  _hrDepartmentController.clear();
                });
                if (_employerSupportsHealthBenefits && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Please select your employer from the search results (tap a company in the list, not just type partial text).',
                      ),
                      backgroundColor: Colors.orange,
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(seconds: 4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                }
              },
              child: const Icon(Icons.close, size: 18, color: Color(0xFF64748B)),
            ),
          )
        : Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: TypeAheadField<CorporateSearchResult>(
                  direction: VerticalDirection.up,
                  controller: _employerNameController,
                  builder: (context, controller, focusNode) {
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      validator: (value) {
                        if (_employerSupportsHealthBenefits &&
                            (value == null || value.trim().isEmpty)) {
                          return 'Employer name is required';
                        }
                        return null;
                      },
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search Company Name',
                        hintStyle: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.75),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.white, width: 1.0),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.white, width: 1.0),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.white, width: 1.0),
                        ),
                        disabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.white, width: 1.0),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.red, width: 1.5),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.red, width: 1.5),
                        ),
                        errorStyle: const TextStyle(
                          color: Colors.red,
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                        ),
                        suffixIcon: Icon(
                          Icons.search,
                          color: Colors.grey.shade400,
                          size: 18,
                        ),
                        contentPadding: const EdgeInsets.only(
                          left: 12,
                          right: 10,
                          top: 12,
                          bottom: 12,
                        ),
                      ),
                    );
                  },
                  decorationBuilder: (context, child) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 26),
                      child: Material(
                        type: MaterialType.card,
                        elevation: 4,
                        borderRadius: BorderRadius.circular(16),
                        color: Colors.white,
                        child: child,
                      ),
                    );
                  },
                  suggestionsCallback: (query) async {
                    if (query.isEmpty) return [];
                    try {
                      final response = await _authRepository.searchCorporates(query);
                      return response.data;
                    } catch (_) {
                      return [];
                    }
                  },
                  itemBuilder: (context, result) {
                    return ListTile(
                      title: Text(
                        result.employerName,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        '${result.hrFirstname} ${result.hrLastname}',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          color: Colors.grey.shade600,
                          fontSize: 11,
                        ),
                      ),
                      dense: true,
                    );
                  },
                  onSelected: (result) {
                    setState(() {
                      _selectedEmployerId = result.userId;
                      _employerNameController.text = result.employerName;
                      _hrFirstNameController.text = result.hrFirstname;
                      _hrLastNameController.text = result.hrLastname;
                      _hrEmailController.text = result.hrEmailid;
                      _hrDesignationController.text = 'HR Designation';
                      _hrDepartmentController.text = 'HR Department';
                      _employerSelectedFromApi = true;
                    });
                    _saveProfile();
                  },
                  hideOnEmpty: false,
                  hideOnLoading: false,
                  loadingBuilder: (context) => const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: ThemeRotatingLoader(size: 32, strokeWidth: 3),
                    ),
                  ),
                  emptyBuilder: (context) => const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'No employers found — fill in details manually below',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: AppTheme.collapseArrowGradient,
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
                  child: const Text(
                    'Employer',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.onboardingActiveNavy,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
            ],
          );

    return searchField;
  }

  Widget _buildFloatingLabelField({
    required String label,
    required TextEditingController controller,
    required bool readOnly,
    TextInputType keyboardType = TextInputType.text,
    String? hintText,
  }) {
    return RoundedTextField(
      controller: controller,
      hint: hintText ?? label,
      label: label,
      keyboardType: keyboardType,
      enabled: !readOnly,
      readOnly: readOnly,
      fontSize: 12.0,
    );
  }

  Widget _buildHrField({
    required String label,
    required TextEditingController controller,
    required bool readOnly,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          readOnly: readOnly,
          enabled: !readOnly,
          keyboardType: keyboardType,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: readOnly ? Colors.grey[600] : Colors.black,
          ),
          decoration: InputDecoration(
            hintText: label,
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 16),
            filled: true,
            fillColor: readOnly ? Colors.grey[100] : Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!, width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!, width: 1.5),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[400]!, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileDropdown({
    required String label,
    required String? value,
    required String hint,
    required List<String> items,
    required ValueChanged<String?>? onChanged,
  }) {
    final enabled = onChanged != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: enabled ? Colors.grey.shade50 : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              isDense: true,
              hint: Text(
                hint,
                style: TextStyle(color: Colors.grey.shade400, fontSize: 15),
              ),
              style: TextStyle(
                fontSize: 15,
                color: enabled ? Colors.black87 : Colors.grey.shade600,
              ),
              items: items
                  .map((item) => DropdownMenuItem<String>(value: item, child: Text(item)))
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomPreferredClub() {
    return Stack(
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
                color: Colors.black.withOpacity(0.04),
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
                          color: Colors.black.withOpacity(0.02),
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
                            onTap: _showClubSelection,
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
                              decoration: const BoxDecoration(color: Colors.transparent),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _selectedClubIds.isEmpty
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
                                                children: _selectedClubIds.map((id) {
                                                  final name = _getClubNameForId(id);
                                                  return Stack(
                                                    clipBehavior: Clip.none,
                                                    children: [
                                                      Container(
                                                        margin: const EdgeInsets.only(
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
                                                              BorderRadius.circular(20),
                                                          border: Border.all(
                                                            color: const Color(
                                                              0xFFCBD5E1,
                                                            ),
                                                            width: 1.0,
                                                          ),
                                                        ),
                                                        child: Text(
                                                          name,
                                                          style: const TextStyle(
                                                            fontSize: 12,
                                                            fontWeight: FontWeight.w500,
                                                            color: Color(0xFF1E293B),
                                                          ),
                                                        ),
                                                      ),
                                                      Positioned(
                                                        right: 0,
                                                        top: 0,
                                                        child: GestureDetector(
                                                          onTap: () {
                                                            setState(() {
                                                              _selectedClubIds.remove(id);
                                                            });
                                                            _scheduleSave();
                                                          },
                                                          child: Container(
                                                            width: 16,
                                                            height: 16,
                                                            decoration:
                                                                const BoxDecoration(
                                                                  color: Color(
                                                                    0xFFDC2626,
                                                                  ),
                                                                  shape: BoxShape.circle,
                                                                ),
                                                            child: const Center(
                                                              child: Icon(
                                                                Icons.close,
                                                                size: 10,
                                                                color: Colors.white,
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
                                    border: Border.all(color: const Color(0xFFCBE0F3), width: 1),
                                  ),
                                  child: Row(
                                    children: [
                                      // Distance Label Block
                                      Container(
                                        width: 70,
                                        alignment: Alignment.center,
                                        padding: const EdgeInsets.symmetric(horizontal: 4),
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [Color(0xFFD4E5F4), Color(0xFFB5CFE6)],
                                          ),
                                          borderRadius: BorderRadius.only(
                                            topLeft: Radius.circular(7),
                                            bottomLeft: Radius.circular(7),
                                          ),
                                          border: Border(
                                            right: BorderSide(color: Color(0xFFCBE0F3), width: 1),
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
                                          padding: const EdgeInsets.symmetric(horizontal: 4),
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
                                                  borderRadius: BorderRadius.circular(4),
                                                  border: Border.all(
                                                    color: const Color(0xFFB4CDE4),
                                                    width: 1,
                                                  ),
                                                ),
                                                child: TextFormField(
                                                  controller: _distanceController,
                                                  keyboardType: TextInputType.number,
                                                  inputFormatters: [
                                                    FilteringTextInputFormatter.digitsOnly,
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
                                                  onChanged: (_) => _scheduleSave(),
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
                                            colors: [Color(0xFFD4E5F4), Color(0xFFB5CFE6)],
                                          ),
                                          borderRadius: BorderRadius.only(
                                            topRight: Radius.circular(7),
                                            bottomRight: Radius.circular(7),
                                          ),
                                          border: Border(
                                            left: BorderSide(color: Color(0xFFCBE0F3), width: 1),
                                          ),
                                        ),
                                        child: _isLoadingDistanceUnits
                                            ? const Center(
                                                child: ThemeRotatingLoader(
                                                  size: 16,
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : Center(
                                                child: DropdownButtonHideUnderline(
                                                  child: DropdownButton<String>(
                                                    borderRadius: BorderRadius.circular(12),
                                                    dropdownColor: Colors.white,
                                                    elevation: 4,
                                                    value: _selectedDistanceUnit?.name,
                                                    padding: EdgeInsets.zero,
                                                    hint: const Text(
                                                      'Km',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.w700,
                                                        color: Color(0xFF1E293B),
                                                      ),
                                                    ),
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
                                                    items: _distanceUnits.map((u) {
                                                      return DropdownMenuItem<String>(
                                                        value: u.name,
                                                        child: Text(
                                                          u.name,
                                                          style: const TextStyle(
                                                            fontSize: 12,
                                                            fontWeight: FontWeight.w700,
                                                            color: Color(0xFF1E293B),
                                                          ),
                                                        ),
                                                      );
                                                    }).toList(),
                                                    onChanged: (value) {
                                                      setState(() {
                                                        _selectedDistanceUnit = _distanceUnits
                                                            .where((u) => u.name == value)
                                                            .firstOrNull;
                                                      });
                                                      _scheduleSave();
                                                      _loadNearbyBranches();
                                                    },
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
                        _buildMapView(),
                      ],
                    ),
                  ),

                  // Inner White Container's floating badge: "Select Clubs"
                  Positioned(
                    left: 14,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFD4E5F4), Color(0xFFB5CFE6)],
                        ),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFCBE0F3), width: 1),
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
                  color: Colors.black.withOpacity(0.1),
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
    );
  }

  Widget _buildMapView() {
    if (!_showMap) {
      return Container(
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
            setState(() => _showMap = true);
            if (_nearbyBranches.isEmpty && !_isLoadingNearbyBranches) {
              _loadNearbyBranches();
            }
          },
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.map_outlined, color: Color(0xFF0F172A), size: 20),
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
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 300,
        child: NearestClubsMapWidget(
          mapData: _cachedMapData,
          userLatitude: _userLatitude,
          userLongitude: _userLongitude,
          onSelectClub: (selectedMapData) {
            final cId = selectedMapData.clubId;
            if (cId != null && cId > 0 && !_selectedClubIds.contains(cId)) {
              setState(() => _selectedClubIds.add(cId));
              _scheduleSave();
            }
          },
          pushToDetails: false,
          showLegend: false,
          showOuterContainer: false,
          showGeofence: true,
          geofenceRadius: double.tryParse(_distanceController.text.trim()) ?? 5.0,
          geofenceUnit: _selectedDistanceUnit?.name ?? 'Km',
          selectedClubIds: _selectedClubIds,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authStateProvider, (previous, next) {
      if (mounted && next.user != previous?.user && next.user != null) {
        _populateFromUser(next.user!);
        setState(() {});
      }
    });

    final screenSize = MediaQuery.of(context).size;
    final isMobile = screenSize.width < 768;
    final isTablet = screenSize.width >= 768 && screenSize.width < 1024;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: CustomAppBar(
        title: 'PROFILE',
        role: UserRole.member,
        actions: _isSaving
            ? [
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: ThemeRotatingLoader(size: 20, strokeWidth: 2.5),
                    ),
                  ),
                ),
              ]
            : null,
      ),
      drawer: Drawer(
        elevation: 0,
        child: SafeArea(
          child: RoleSidebar(
            role: UserRole.member,
            selectedIndex: -1,
            edgeToEdge: true,
            onSelectIndex: (i) {
              Navigator.of(context).pop();
              RoleNavigationManager.navigateToScreen(context, UserRole.member, i);
            },
            onProfileTap: () => Navigator.of(context).pop(),
            onSignOut: () {
              Navigator.of(context).pop();
              AuthUtils.handleLogoutFromContext(context);
            },
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.profileBackgroundGradient),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: isMobile
                          ? 10.0
                          : isTablet
                          ? 20.0
                          : 28.0,
                      right: isMobile
                          ? 10.0
                          : isTablet
                          ? 20.0
                          : 28.0,
                      top: 8.0,
                      bottom: 8.0,
                    ),
                    child: Column(
                      children: [
                        ProfilePillTabBar(
                          controller: _tabController,
                          roleColor: _roleColor,
                          isMobile: isMobile,
                          tabs: const [
                            Tab(text: 'Profile'),
                            Tab(text: 'Members'),
                            Tab(text: 'Bank Details'),
                            Tab(text: 'Financials'),
                            Tab(text: 'Subscriptions'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ];
            },
            body: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile
                    ? 10.0
                    : isTablet
                    ? 20.0
                    : 28.0,
              ),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    ProfileTabContentBuilder(
                      roleColor: _roleColor,
                      isMobile: isMobile,
                      isEditMode: true,
                      firstNameController: _firstNameController,
                      lastNameController: _lastNameController,
                      passwordController: _passwordController,
                      addressLine1Controller: _addressLine1Controller,
                      addressLine2Controller: _addressLine2Controller,
                      cityController: _cityController,
                      pincodeController: _pincodeController,
                      companyNameController: _companyNameController,
                      designationController: _designationController,
                      departmentController: _departmentController,
                      telephoneController: _telephoneController,
                      faxController: _faxController,
                      mobileController: _mobileController,
                      websiteController: _websiteController,
                      stateController: _stateController,
                      countryController: _countryController,
                      selectedTelephoneCode: _selectedTelephoneCode,
                      selectedFaxCode: _selectedFaxCode,
                      selectedMobileCode: _selectedMobileCode,
                      onTelephoneCodeChanged: (value) {
                        setState(() => _selectedTelephoneCode = value);
                        _scheduleSave();
                      },
                      onFaxCodeChanged: (value) {
                        setState(() => _selectedFaxCode = value);
                        _scheduleSave();
                      },
                      onMobileCodeChanged: (value) {
                        setState(() => _selectedMobileCode = value);
                        _scheduleSave();
                      },
                      roleLabel: 'Member',
                      userEmail: ref.read(authStateProvider).user?.email ?? '',
                      profileImageUrl:
                          (ref
                                  .watch(authStateProvider)
                                  .user
                                  ?.companyLogoUrl
                                  ?.isNotEmpty ==
                              true)
                          ? ref.watch(authStateProvider).user?.companyLogoUrl
                          : ref.watch(authStateProvider).user?.avatar,
                      hideInlineEditButton: true,
                      initialTimeZone: _timeZone,
                      onTimeZoneChanged: (tz) {
                        setState(() => _timeZone = tz);
                        _scheduleSave();
                      },
                      dateFormatController: _dateFormatController,
                      initialDateFormat:
                          ref.watch(authStateProvider).user?.defaultDateFormat,
                      onDateFormatChanged: (format) {
                        if (format != null && format.isNotEmpty) {
                          _dateFormatController.text = format;
                        }
                        _scheduleSave();
                      },
                      onImageUpload: (imageFile) async {
                        await ref
                            .read(authStateProvider.notifier)
                            .uploadProfileImage(imageFile);
                      },
                      onImageRemove: ref
                          .read(authStateProvider.notifier)
                          .removeProfileImage,
                      extraContent: _buildEmployerSection(),
                    ),
                    MemberProfileMembersTab(
                      key: _membersTabKey,
                      roleColor: _roleColor,
                      isMobile: isMobile,
                      isEditMode: true,
                    ),
                    BankDetailsTab(
                      key: _bankDetailsTabKey,
                      roleColor: _roleColor,
                      isMobile: isMobile,
                      isEditMode: true,
                    ),
                    FinancialsTab(
                      roleColor: _roleColor,
                      isMobile: isMobile,
                      isEditMode: true,
                    ),
                    SubscriptionsTab(
                      roleColor: _roleColor,
                      isMobile: isMobile,
                      isEditMode: true,
                      freeMembershipContent: const MemberFreeMembershipBenefits(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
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
