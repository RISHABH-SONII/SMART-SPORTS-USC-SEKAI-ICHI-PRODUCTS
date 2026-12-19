import 'dart:async';

import 'package:flutter/material.dart';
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

class CorporateProfilePage extends ConsumerStatefulWidget {
  final int? initialTabIndex;
  const CorporateProfilePage({super.key, this.initialTabIndex});

  @override
  ConsumerState<CorporateProfilePage> createState() => _CorporateProfilePageState();
}

class _CorporateProfilePageState extends ConsumerState<CorporateProfilePage>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late TabController _tabController;
  final Color _roleColor = const Color(0xFF414384); // Blue for Corporate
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
  final _hrFirstNameController = TextEditingController();
  final _hrLastNameController = TextEditingController();
  final _hrMailIdController = TextEditingController();
  DateTime? _contactDate;

  final _stateController = TextEditingController();
  final _countryController = TextEditingController();
  final _dateFormatController = TextEditingController();

  String _selectedTelephoneCode = '';
  String _selectedFaxCode = '';
  String _selectedMobileCode = '';
  String? _timeZone;

  int? _invoiceType = 0;
  int? _isAllowedFamilyMembers;

  Timer? _saveDebounce;
  bool _isSaving = false;
  final _bankDetailsTabKey = GlobalKey<BankDetailsTabState>();
  bool _hasPopulatedFromUser = false;
  bool _hasTriggeredProfileRefresh = false;
  bool _isPopulating = false;

  void _populateForm() {
    _isPopulating = true;
    final user = ProviderScope.containerOf(context).read(authStateProvider).user;
    if (user == null) {
      _isPopulating = false;
      return;
    }
    _passwordController.text = 'placeholder';

    final map = ProfileFormInitializer.toFormMap(user);
    _firstNameController.text = map[ProfileFormInitializer.keyFirstname] ?? '';
    _lastNameController.text = map[ProfileFormInitializer.keyLastname] ?? '';
    _addressLine1Controller.text = map[ProfileFormInitializer.keyAddressLine1] ?? '';
    _addressLine2Controller.text = map[ProfileFormInitializer.keyAddressLine2] ?? '';
    _cityController.text = map[ProfileFormInitializer.keyCity] ?? '';
    _pincodeController.text = map[ProfileFormInitializer.keyZipCode] ?? '';
    final mobile =
        map[ProfileFormInitializer.keyMobilePhone] ??
        map[ProfileFormInitializer.keyPhone] ??
        '';
    _mobileController.text = mobile;
    _companyNameController.text = map[ProfileFormInitializer.keyCompanyName] ?? '';
    _designationController.text = map[ProfileFormInitializer.keyDesignation] ?? '';
    _departmentController.text = map[ProfileFormInitializer.keyDepartment] ?? '';
    _telephoneController.text = map[ProfileFormInitializer.keyOfficePhone] ?? '';
    _faxController.text = map[ProfileFormInitializer.keyFaxNumber] ?? '';
    _websiteController.text = map[ProfileFormInitializer.keyCompanyWebsite] ?? '';

    // Update state and country controllers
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

    _invoiceType = user.invoiceType ?? 0;
    _isAllowedFamilyMembers = user.isAllowedFamilyMembers;
    _timeZone = user.timeZone;

    _hrFirstNameController.text = map[ProfileFormInitializer.keyHrFirstname] ?? '';
    _hrLastNameController.text = map[ProfileFormInitializer.keyHrLastname] ?? '';
    _hrMailIdController.text = map[ProfileFormInitializer.keyHrEmailid] ?? '';
    _contactDate = _parseContactDate(user.contactDate);
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _isPopulating = false;
        });
      }
    });
  }

  DateTime? _parseContactDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(raw);
    if (parsed != null) return parsed;
    final parts = raw.split('/');
    if (parts.length == 3) {
      final month = int.tryParse(parts[0]);
      final day = int.tryParse(parts[1]);
      final year = int.tryParse(parts[2]);
      if (month != null && day != null && year != null) {
        return DateTime(year, month, day);
      }
    }
    return null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasPopulatedFromUser) return;
    final user = ProviderScope.containerOf(context).read(authStateProvider).user;
    if (user == null) return;
    _hasPopulatedFromUser = true;
    _passwordController.text = 'placeholder';
    _populateForm();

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
      length: 4,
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
      _hrFirstNameController,
      _hrLastNameController,
      _hrMailIdController,
      _stateController,
      _countryController,
      _dateFormatController,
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
    _stateController.dispose();
    _pincodeController.dispose();
    _countryController.dispose();
    _companyNameController.dispose();
    _designationController.dispose();
    _departmentController.dispose();
    _telephoneController.dispose();
    _faxController.dispose();
    _mobileController.dispose();
    _websiteController.dispose();
    _hrFirstNameController.dispose();
    _hrLastNameController.dispose();
    _hrMailIdController.dispose();
    _dateFormatController.dispose();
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
      role: currentUser.role ?? 'corporate',
      addressLine1: _addressLine1Controller.text,
      addressLine2: _addressLine2Controller.text,
      city: _cityController.text,
      state: _stateController.text,
      zipCode: _pincodeController.text,
      country: _countryController.text,
      companyName: _companyNameController.text,
      employerName: _companyNameController.text.trim().isNotEmpty
          ? _companyNameController.text.trim()
          : (currentUser.employerName?.isNotEmpty == true
                ? currentUser.employerName!
                : (currentUser.companyName?.isNotEmpty == true
                      ? currentUser.companyName!
                      : '')),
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
      invoiceType: _invoiceType,
      isAllowedFamilyMembers: _isAllowedFamilyMembers,
      hrFirstname: _hrFirstNameController.text.trim().isNotEmpty
          ? _hrFirstNameController.text.trim()
          : (currentUser.hrFirstname?.isNotEmpty == true ? currentUser.hrFirstname! : ''),
      hrLastname: _hrLastNameController.text.trim().isNotEmpty
          ? _hrLastNameController.text.trim()
          : (currentUser.hrLastname?.isNotEmpty == true ? currentUser.hrLastname! : ''),
      hrEmailid: _hrMailIdController.text.trim().isNotEmpty
          ? _hrMailIdController.text.trim()
          : (currentUser.hrEmailid?.isNotEmpty == true ? currentUser.hrEmailid! : ''),
      defaultDateFormat: _dateFormatController.text.trim().isNotEmpty
          ? AppDateUtils.getApiFormat(_dateFormatController.text.trim())
          : null,
      timeZone: (_timeZone?.isNotEmpty == true)
          ? _timeZone!
          : (currentUser.timeZone?.isNotEmpty == true)
          ? currentUser.timeZone!
          : RegistrationConstants.countryToTimeZone[_countryController.text.trim()] ?? '',
      extraPayload: <String, dynamic>{
        'contact_date': _contactDate?.toIso8601String().split('T').first,
      }..removeWhere((_, value) => value == null),
    );

    setState(() => _isSaving = true);
    try {
      await ref.read(authStateProvider.notifier).updateProfile(request);

      if (mounted) {
        SnackBarUtils.showSuccess(context, message: 'Profile updated successfully');
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, message: 'Failed to update: ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Re-populate form when auth state user updates (e.g. after refreshProfile())
    ref.listen<AuthState>(authStateProvider, (previous, next) {
      if (mounted && next.user != previous?.user) {
        _populateForm();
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
        role: UserRole.corporate,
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
            role: UserRole.corporate,
            selectedIndex: -1,
            edgeToEdge: true,
            onSelectIndex: (i) {
              Navigator.of(context).pop();
              RoleNavigationManager.navigateToScreen(context, UserRole.corporate, i);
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0.0),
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
                      child: ProfilePillTabBar(
                        controller: _tabController,
                        roleColor: _roleColor,
                        isMobile: isMobile,
                        tabs: const [
                          Tab(text: 'Profile'),
                          Tab(text: 'Bank Details'),
                          Tab(text: 'Financials'),
                          Tab(text: 'Subscriptions'),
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
                        roleLabel: 'Corporate',
                        userEmail: ref.watch(authStateProvider).user?.email ?? '',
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
                        showExtraSectionDivider: false,
                        extraContent: _buildExtraContent(),
                      ),
                      BankDetailsTab(
                        key: _bankDetailsTabKey,
                        roleColor: _roleColor,
                        isMobile: isMobile,
                        isEditMode: true,
                        isCorporate: true,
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
                        freeMembershipContent: const CorporateFreeMembershipBenefits(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExtraContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // HR First Name & HR Last Name Row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ProfileCardFormField(
                label: 'HR First Name',
                hint: 'Enter HR First Name',
                controller: _hrFirstNameController,
                isRequired: true,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'HR First Name is required';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ProfileCardFormField(
                label: 'HR Last Name',
                hint: 'Enter HR Last Name',
                controller: _hrLastNameController,
                isRequired: true,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'HR Last Name is required';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // HR Mail ID Field
        ProfileCardFormField(
          label: 'HR Mail ID',
          hint: 'Enter HR Mail ID',
          controller: _hrMailIdController,
          keyboardType: TextInputType.emailAddress,
          isRequired: true,
          validator: (val) {
            if (val == null || val.trim().isEmpty) {
              return 'HR Mail ID is required';
            }
            if (!val.contains('@')) {
              return 'Enter a valid email address';
            }
            return null;
          },
        ),
        const SizedBox(height: 8),

        // Invoice Field
        ProfileCardFormField(
          label: 'Invoice',
          child: RadioGroup<int>(
            groupValue: _invoiceType,
            onChanged: (val) {
              if (val != null) {
                setState(() => _invoiceType = val);
                _scheduleSave();
              }
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                InkWell(
                  onTap: () {
                    setState(() => _invoiceType = 0);
                    _scheduleSave();
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Radio<int>(
                        value: 0,
                        activeColor: AppTheme.profileCardText,
                        fillColor: WidgetStateProperty.resolveWith(
                          (states) => AppTheme.profileCardText,
                        ),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Employees Pay By Themselves',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.profileCardText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                InkWell(
                  onTap: () {
                    setState(() => _invoiceType = 1);
                    _scheduleSave();
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Radio<int>(
                        value: 1,
                        activeColor: AppTheme.profileCardText,
                        fillColor: WidgetStateProperty.resolveWith(
                          (states) => AppTheme.profileCardText,
                        ),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Company Pays for all employees',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.profileCardText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Family Members Field
        ProfileCardFormField(
          label: 'Family Members',
          child: Padding(
            padding: const EdgeInsets.only(top: 4.0, bottom: 2.0),
            child: InkWell(
              onTap: () {
                setState(
                  () => _isAllowedFamilyMembers = (_isAllowedFamilyMembers == 1) ? 0 : 1,
                );
                _scheduleSave();
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: Checkbox(
                      value: _isAllowedFamilyMembers == 1,
                      onChanged: (val) {
                        setState(() => _isAllowedFamilyMembers = (val == true) ? 1 : 0);
                        _scheduleSave();
                      },
                      activeColor: AppTheme.profileCardText,
                      checkColor: Colors.white,
                      side: const BorderSide(color: AppTheme.profileCardText, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Allowed',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.profileCardText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
