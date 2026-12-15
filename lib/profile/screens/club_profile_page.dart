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
import 'package:smart_sports/profile/widgets/profile_tabs/branches_tab.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/financials_tab.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/profile_tab_content_builder.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/subscriptions_tab.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/widgets/snack_bar_utils.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

class ClubProfilePage extends ConsumerStatefulWidget {
  final int? initialTabIndex;
  const ClubProfilePage({super.key, this.initialTabIndex});

  @override
  ConsumerState<ClubProfilePage> createState() => _ClubProfilePageState();
}

class _ClubProfilePageState extends ConsumerState<ClubProfilePage>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late TabController _tabController;
  final Color _roleColor = const Color(0xFF1E40AF); // Blue for Club
  final _formKey = GlobalKey<FormState>();

  // Form controllers
  // Start empty; only show values from API (see DEV_UX_CHECKLIST.md)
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
  String _selectedTelephoneCode = '';
  String _selectedFaxCode = '';
  String _selectedMobileCode = '';
  String? _timeZone;

  Timer? _saveDebounce;
  bool _isSaving = false;
  final _bankDetailsTabKey = GlobalKey<BankDetailsTabState>();
  final _branchesTabKey = GlobalKey<BranchesTabState>();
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
    _mobileController.text = map[ProfileFormInitializer.keyPhone] ?? '';

    // Company details (from API)
    _companyNameController.text = map[ProfileFormInitializer.keyCompanyName] ?? '';
    _designationController.text = map[ProfileFormInitializer.keyDesignation] ?? '';
    _departmentController.text = map[ProfileFormInitializer.keyDepartment] ?? '';
    _telephoneController.text = map[ProfileFormInitializer.keyOfficePhone] ?? '';
    _faxController.text = map[ProfileFormInitializer.keyFaxNumber] ?? '';
    _websiteController.text = map[ProfileFormInitializer.keyCompanyWebsite] ?? '';
    _stateController.text = map[ProfileFormInitializer.keyState] ?? '';
    _countryController.text = map[ProfileFormInitializer.keyCountry] ?? '';
    _dateFormatController.text =
        map[ProfileFormInitializer.keyDefaultDateFormat] ??
        user.defaultDateFormat ??
        '';

    final telExt = map[ProfileFormInitializer.keyOfficePhoneExt] ?? '';
    _selectedTelephoneCode = telExt;
    final faxExt = map[ProfileFormInitializer.keyFaxCodeExt] ?? '';
    _selectedFaxCode = faxExt;
    final mobileExt = map[ProfileFormInitializer.keyMobilePhoneExt] ?? '';
    _selectedMobileCode = mobileExt;
    _timeZone = user.timeZone;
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
      role: currentUser.role ?? 'club',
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
    );

    setState(() => _isSaving = true);
    try {
      await ref.read(authStateProvider.notifier).updateProfile(request);

      // Save club branches
      final subErrors = <String>[];
      final branchesState = _branchesTabKey.currentState;
      if (branchesState != null) {
        try {
          await branchesState.saveBranches();
        } catch (_) {
          subErrors.add('branches');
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

  @override
  Widget build(BuildContext context) {
    // Re-populate form when auth state user updates (e.g. after refreshProfile())
    ref.listen<AuthState>(authStateProvider, (previous, next) {
      if (mounted && next.user != previous?.user) {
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
        role: UserRole.club,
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
            role: UserRole.club,
            selectedIndex: -1,
            edgeToEdge: true,
            onSelectIndex: (i) {
              Navigator.of(context).pop();
              RoleNavigationManager.navigateToScreen(context, UserRole.club, i);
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
                    child: ProfilePillTabBar(
                      controller: _tabController,
                      roleColor: _roleColor,
                      isMobile: isMobile,
                      tabs: const [
                        Tab(text: 'Profile'),
                        Tab(text: 'Branches'),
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
                      roleLabel: 'Club',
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
                    ),
                    BranchesTab(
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
                      freeMembershipContent: const ClubFreeMembershipBenefits(),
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
