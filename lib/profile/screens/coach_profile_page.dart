import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/auth/screens/membership_plans/common_membership_plan.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/constants/registration_constants.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/core/utils/profile_form_helpers.dart';
import 'package:smart_sports/profile/widgets/profile_tab_components.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/associated_clubs_tab.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/bank_details_tab.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/financials_tab.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/profile_tab_content_builder.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/subscriptions_tab.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/widgets/snack_bar_utils.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

class CoachProfilePage extends ConsumerStatefulWidget {
  final int? initialTabIndex;
  const CoachProfilePage({super.key, this.initialTabIndex});

  @override
  ConsumerState<CoachProfilePage> createState() => _CoachProfilePageState();
}

class _CoachProfilePageState extends ConsumerState<CoachProfilePage>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late TabController _tabController;
  final Color _roleColor = const Color(0xFF10B981); // Green for Coach
  final _formKey = GlobalKey<FormState>();

  // Form controllers
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _addressLine1Controller = TextEditingController();
  final _addressLine2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _pincodeController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _designationController = TextEditingController();
  final _departmentController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _faxController = TextEditingController();
  final _mobileController = TextEditingController();
  final _websiteController = TextEditingController();
  final _stateController = TextEditingController();
  final _countryController = TextEditingController();
  final _dateFormatController = TextEditingController();
  final _distanceController = TextEditingController();
  final _hourlyRateController = TextEditingController();
  String _selectedTelephoneCode = '';
  String _selectedFaxCode = '';
  String _selectedMobileCode = '';
  String? _timeZone;
  String? _genderPreference;
  String? _languageSpoken;
  String _distanceUnit = 'KM';
  String _hourlyRateCurrency = 'USD';

  static const List<String> _genderPreferenceOptions = <String>[
    'Male',
    'Female',
    'Other',
    'Prefer not to say',
  ];
  static const List<String> _languageSpokenOptions = <String>[
    'English',
    'Spanish',
    'French',
    'German',
    'Hindi',
    'Arabic',
    'Mandarin',
    'Other',
  ];
  static const List<String> _currencyOptions = <String>[
    'USD',
    'EUR',
    'GBP',
    'AED',
    'INR',
  ];

  Timer? _saveDebounce;
  bool _isSaving = false;
  bool _isBlockedScheduleDirty = false;
  bool _isSavingBlockedSchedule = false;
  final _bankDetailsTabKey = GlobalKey<BankDetailsTabState>();
  final _associatedClubsTabKey = GlobalKey<AssociatedClubsTabState>();
  bool _hasPopulatedFromUser = false;
  bool _hasTriggeredProfileRefresh = false;
  bool _isPopulating = false;

  void _populateFromCurrentUser() {
    _isPopulating = true;
    final user = ProviderScope.containerOf(context).read(authStateProvider).user;
    if (user == null) {
      _isPopulating = false;
      return;
    }
    final map = ProfileFormInitializer.toFormMap(user);
    _firstNameController.text = map[ProfileFormInitializer.keyFirstname] ?? '';
    _lastNameController.text = map[ProfileFormInitializer.keyLastname] ?? '';
    _addressLine1Controller.text = map[ProfileFormInitializer.keyAddressLine1] ?? '';
    _addressLine2Controller.text = map[ProfileFormInitializer.keyAddressLine2] ?? '';
    _cityController.text = map[ProfileFormInitializer.keyCity] ?? '';
    _pincodeController.text = map[ProfileFormInitializer.keyZipCode] ?? '';
    _stateController.text = map[ProfileFormInitializer.keyState] ?? '';
    _countryController.text = map[ProfileFormInitializer.keyCountry] ?? '';
    _dateFormatController.text =
        map[ProfileFormInitializer.keyDefaultDateFormat] ??
        user.defaultDateFormat ??
        '';
    _companyNameController.text = map[ProfileFormInitializer.keyCompanyName] ?? '';
    _designationController.text = map[ProfileFormInitializer.keyDesignation] ?? '';
    _departmentController.text = map[ProfileFormInitializer.keyDepartment] ?? '';
    _telephoneController.text = map[ProfileFormInitializer.keyOfficePhone] ?? '';
    _faxController.text = map[ProfileFormInitializer.keyFaxNumber] ?? '';
    _websiteController.text = map[ProfileFormInitializer.keyCompanyWebsite] ?? '';
    _mobileController.text =
        (map[ProfileFormInitializer.keyMobilePhone] ??
            map[ProfileFormInitializer.keyPhone]) ??
        '';
    _selectedTelephoneCode = map[ProfileFormInitializer.keyOfficePhoneExt] ?? '';
    _selectedFaxCode = map[ProfileFormInitializer.keyFaxCodeExt] ?? '';
    _selectedMobileCode = map[ProfileFormInitializer.keyMobilePhoneExt] ?? '';
    _timeZone = user.timeZone;

    final rawGender = (user.genderPreference ?? '').trim();
    _genderPreference = rawGender.isNotEmpty ? rawGender : null;

    final rawLang = (user.languageSpoken ?? '').trim();
    _languageSpoken = rawLang.isNotEmpty ? rawLang : null;

    _distanceController.text = (user.distance ?? '').trim();
    final rawDistUnit = (user.distanceUnit ?? '').trim().toUpperCase();
    _distanceUnit =
        (rawDistUnit == 'MILES' || rawDistUnit == 'MILE' || rawDistUnit == 'MI')
            ? 'MILES'
            : 'KM';

    _hourlyRateController.text = (user.hourlySessionRate ?? '').trim();
    final rawCurrency = (user.currency ?? '').trim().toUpperCase();
    _hourlyRateCurrency =
        _currencyOptions.contains(rawCurrency) ? rawCurrency : 'USD';

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _isPopulating = false;
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasPopulatedFromUser) return;
    final user = ProviderScope.containerOf(context).read(authStateProvider).user;
    if (user == null) return;
    _hasPopulatedFromUser = true;
    _passwordController.text = 'placeholder';
    _populateFromCurrentUser();

    // After first paint, fetch full profile from API so form has complete data
    // (fixes blank profile after registration when getProfile was never called)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_hasTriggeredProfileRefresh && mounted) {
        _hasTriggeredProfileRefresh = true;
        ref.read(authStateProvider.notifier).refreshProfile();
      }
    });

    if (mounted) setState(() {});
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
    _addControllerListeners();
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
      _designationController,
      _departmentController,
      _telephoneController,
      _faxController,
      _mobileController,
      _websiteController,
      _stateController,
      _countryController,
      _dateFormatController,
      _distanceController,
      _hourlyRateController,
    ];
  }

  void _scheduleSave() {
    if (_isPopulating) return;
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
    _designationController.dispose();
    _departmentController.dispose();
    _telephoneController.dispose();
    _faxController.dispose();
    _mobileController.dispose();
    _websiteController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    _dateFormatController.dispose();
    _distanceController.dispose();
    _hourlyRateController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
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

    final request = UpdateProfileRequest(
      firstname: _firstNameController.text,
      lastname: _lastNameController.text,
      role: currentUser.role ?? 'coach',
      addressLine1: _addressLine1Controller.text,
      addressLine2: _addressLine2Controller.text,
      city: _cityController.text,
      state: _stateController.text,
      zipCode: _pincodeController.text,
      country: _countryController.text,
      companyName: _companyNameController.text,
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
        if (_genderPreference != null && _genderPreference!.isNotEmpty)
          'gender_preference': _genderPreference,
        if (_languageSpoken != null && _languageSpoken!.isNotEmpty)
          'language_spoken': _languageSpoken,
        if (_distanceController.text.trim().isNotEmpty)
          'distance': _distanceController.text.trim(),
        'distance_unit': _distanceUnit == 'MILES' ? 'Miles' : 'KM',
        if (_hourlyRateController.text.trim().isNotEmpty)
          'hourly_session_rate': _hourlyRateController.text.trim(),
        'currency': _hourlyRateCurrency,
      },
    );

    setState(() => _isSaving = true);
    try {
      await ref.read(authStateProvider.notifier).updateProfile(request);

      // Also save associated clubs (coach-specific) when present.
      final subErrors = <String>[];
      final assocState = _associatedClubsTabKey.currentState;
      if (assocState != null) {
        try {
          await assocState.saveAssociatedClubs();
        } catch (_) {
          subErrors.add('associated clubs');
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

  Future<void> _handleAppBarSave() async {
    if (_isSaving || _isSavingBlockedSchedule) return;

    if (_isBlockedScheduleDirty) {
      final assocState = _associatedClubsTabKey.currentState;
      if (assocState != null) {
        setState(() => _isSavingBlockedSchedule = true);
        try {
          final ok = await assocState.saveBlockedSchedules();
          if (ok && mounted) {
            setState(() => _isBlockedScheduleDirty = false);
          }
        } finally {
          if (mounted) setState(() => _isSavingBlockedSchedule = false);
        }
        return;
      }
    }

    await _saveProfile();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authStateProvider, (previous, next) {
      if (mounted && next.user != previous?.user && next.user != null) {
        _populateFromCurrentUser();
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
        role: UserRole.coach,
        actionText: _isBlockedScheduleDirty ? 'Save' : null,
        onActionTap: _handleAppBarSave,
        isLoading: _isSavingBlockedSchedule,
        actions: (_isSaving && !_isBlockedScheduleDirty)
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
            role: UserRole.coach,
            selectedIndex: -1,
            edgeToEdge: true,
            onSelectIndex: (i) {
              Navigator.of(context).pop();
              RoleNavigationManager.navigateToScreen(context, UserRole.coach, i);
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
                            Tab(text: 'Associated Clubs'),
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
                      roleLabel: 'Coach',
                      userEmail:
                          ProviderScope.containerOf(
                            context,
                          ).read(authStateProvider).user?.email ??
                          '',
                      profileImageUrl:
                          (ref
                                  .watch(authStateProvider)
                                  .user
                                  ?.companyLogoUrl
                                  ?.isNotEmpty ==
                              true)
                          ? ref.watch(authStateProvider).user?.companyLogoUrl
                          : ref.watch(authStateProvider).user?.avatar,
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
                      personalDetailsExtraContent:
                          _buildCoachPersonalPreferencesSection(),
                    ),
                    AssociatedClubsTab(
                      key: _associatedClubsTabKey,
                      roleColor: _roleColor,
                      isMobile: isMobile,
                      isEditMode: true,
                      onBlockedScheduleDirtyChanged: (isDirty) {
                        if (mounted && _isBlockedScheduleDirty != isDirty) {
                          setState(() => _isBlockedScheduleDirty = isDirty);
                        }
                      },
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
                      freeMembershipContent: const CoachFreeMembershipBenefits(),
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

  Widget _buildCoachPersonalPreferencesSection() {
    final genderItems = <String>[
      ..._genderPreferenceOptions,
      if (_genderPreference != null &&
          _genderPreference!.isNotEmpty &&
          !_genderPreferenceOptions.contains(_genderPreference))
        _genderPreference!,
    ];
    final langItems = <String>[
      ..._languageSpokenOptions,
      if (_languageSpoken != null &&
          _languageSpoken!.isNotEmpty &&
          !_languageSpokenOptions.contains(_languageSpoken))
        _languageSpoken!,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildCoachOverlayDropdown(
                label: 'Gender Preference',
                value: _genderPreference,
                items: genderItems,
                hint: 'Select Gender',
                onChanged: (value) {
                  setState(() => _genderPreference = value);
                  _scheduleSave();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildCoachOverlayDropdown(
                label: 'Language Spoken',
                value: _languageSpoken,
                items: langItems,
                hint: 'Select Language',
                onChanged: (value) {
                  setState(() => _languageSpoken = value);
                  _scheduleSave();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildCoachSegmentedField(
          label: 'Distance',
          controller: _distanceController,
          hint: '10',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          suffixDropdown: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: ['KM', 'MILES'].contains(_distanceUnit)
                  ? _distanceUnit
                  : 'KM',
              isDense: true,
              icon: const Icon(
                Icons.arrow_drop_down,
                color: Colors.black87,
                size: 16,
              ),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              items: const [
                DropdownMenuItem(value: 'KM', child: Text('KM')),
                DropdownMenuItem(value: 'MILES', child: Text('Miles')),
              ],
              onChanged: (v) {
                setState(() => _distanceUnit = v ?? 'KM');
                _scheduleSave();
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildCoachSegmentedField(
          label: 'Hourly Session Rate',
          controller: _hourlyRateController,
          hint: '50.00',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          suffixDropdown: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _currencyOptions.contains(_hourlyRateCurrency)
                  ? _hourlyRateCurrency
                  : 'USD',
              isDense: true,
              icon: const Icon(
                Icons.arrow_drop_down,
                color: Colors.black87,
                size: 16,
              ),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              items: _currencyOptions
                  .map(
                    (c) => DropdownMenuItem(value: c, child: Text(c)),
                  )
                  .toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() => _hourlyRateCurrency = v);
                _scheduleSave();
              },
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '(Booking Slots Are Of 30minutes)',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 10,
            color: Colors.red[700],
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildCoachOverlayDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required String hint,
    required ValueChanged<String?> onChanged,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: GestureDetector(
            onTap: () {
              FocusScope.of(context).unfocus();
              showModalBottomSheet<void>(
                context: context,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                builder: (ctx) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Text(
                          'Select $label',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          children: items.map((item) {
                            final selected = item == value;
                            return ListTile(
                              title: Text(
                                item,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 14,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                  color: selected ? _roleColor : Colors.black87,
                                ),
                              ),
                              trailing: selected
                                  ? Icon(Icons.check, color: _roleColor)
                                  : null,
                              onTap: () {
                                Navigator.of(ctx).pop();
                                onChanged(item);
                              },
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.white, width: 1.0),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value ?? hint,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight:
                            value != null ? FontWeight.w500 : FontWeight.normal,
                        color:
                            value != null ? Colors.black : Colors.grey.shade400,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_drop_down,
                    color: Colors.black54,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              gradient: AppTheme.collapseArrowGradient,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white, width: 1.0),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: AppTheme.onboardingActiveNavy,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCoachSegmentedField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required Widget suffixDropdown,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    double labelWidth = 125.0,
    double suffixWidth = 65.0,
  }) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1.0),
      ),
      child: Row(
        children: [
          Container(
            width: labelWidth,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              gradient: AppTheme.collapseArrowGradient,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(9),
                bottomLeft: Radius.circular(9),
              ),
              border: Border.all(color: Colors.white, width: 1.0),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.onboardingActiveNavy,
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Container(
                width: 60,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: const Color(0xFFCBD5E1),
                    width: 0.8,
                  ),
                ),
                child: TextFormField(
                  controller: controller,
                  keyboardType: keyboardType,
                  inputFormatters: inputFormatters,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: TextStyle(
                      fontFamily: 'Poppins',
                      color: Colors.grey.shade400,
                      fontSize: 11,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 6),
                    isDense: true,
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: suffixWidth,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            decoration: BoxDecoration(
              gradient: AppTheme.collapseArrowGradient,
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(9),
                bottomRight: Radius.circular(9),
              ),
              border: Border.all(color: Colors.white, width: 1.0),
            ),
            alignment: Alignment.center,
            child: suffixDropdown,
          ),
        ],
      ),
    );
  }
}
