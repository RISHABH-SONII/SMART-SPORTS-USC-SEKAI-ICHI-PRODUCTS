import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/images/images.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/company_address_section.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/contact_details_section.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/same_as_signup_checkbox.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';
import 'package:smart_sports/shared/widgets/form/sports_multi_select.dart';
import 'package:smart_sports/shared/widgets/form/time_picker_helper.dart';

import '../../../../../core/constants/registration_constants.dart';
import '../../../../../core/exceptions/api_exception.dart';
import '../../../../../core/services/auth_service.dart';
import '../../../../../core/services/storage_service.dart';
import '../../../../../core/utils/auth_utils.dart';
import '../../../../../core/utils/validators.dart';
import '../../../../controllers/registration_controller.dart';
import '../../../../providers/auth_provider.dart';
import '../../../../repository/auth_repository.dart';
import '../../../../../core/utils/app_date_utils.dart';
import '../../../../utils/signup_details_helper.dart';
import 'club_branch_registration_page.dart';

class ClubRegistrationPage extends ConsumerStatefulWidget {
  final bool isNested;
  final RegistrationController? controller;

  const ClubRegistrationPage({
    super.key,
    this.isNested = false,
    this.controller,
  });

  @override
  ConsumerState<ClubRegistrationPage> createState() =>
      _ClubRegistrationPageState();
}

class _ClubRegistrationPageState extends ConsumerState<ClubRegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  bool _isLoading = false;
  void _setLoading(bool val) {
    if (!mounted) return;
    setState(() {
      _isLoading = val;
    });
    if (widget.isNested) {
      widget.controller?.isLoading.value = val;
    }
  }

  bool _validationAttempted = false;

  // Club-level settings
  final _branchesController = TextEditingController();
  bool _allSportsSameForBranches = false;
  bool _multipleBranches = false;

  // Main club / Branch 1 data
  final _clubNameController = TextEditingController();
  final _usersController = TextEditingController();
  bool _addressSameAsSignup = true;
  bool _contactSameAsSignup = true;

  // Address Controllers
  final _address1Controller = TextEditingController();
  final _address2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _zipController = TextEditingController();
  final _countryController = TextEditingController();

  // Time zone
  List<TimeZoneItem> _timeZones = [];
  TimeZoneItem? _selectedTimeZone;
  bool _timeZonesLoading = false;

  // Contact Details Controllers
  final _designationController = TextEditingController();
  final _departmentController = TextEditingController();
  final _officePhoneCodeController = TextEditingController();
  final _officeNumberController = TextEditingController();
  final _mobilePhoneCodeController = TextEditingController();
  final _mobileNumberController = TextEditingController();
  final _websiteController = TextEditingController();
  final _dateFormatController = TextEditingController(text: AppDateUtils.defaultFormatString);

  // Operational times
  final List<Map<String, dynamic>> _operationalTimes = [
    {'day': null, 'startTime': null, 'endTime': null},
  ];

  // Sports
  List<String> _selectedSports = [];
  List<Sport> _allSports = [];
  bool _isLoadingSports = false;

  // Club days
  List<MstClubDay> _clubDays = [];
  bool _isLoadingClubDays = false;

  final AuthRepository _authRepository = AuthRepository();
  final StorageService _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    if (widget.isNested) {
      widget.controller?.onSubmit = _proceedToNextStep;
      widget.controller?.isLoading.value = _isLoading;
    }
    _branchesController.addListener(_onBranchesChanged);
    _countryController.addListener(_onCountryChanged);

    // Pre-populate sports from the global sign-up selection
    final signUpSports = ref.read(authStateProvider).user?.sportsNames;
    if (signUpSports != null && signUpSports.isNotEmpty) {
      _selectedSports = List<String>.from(signUpSports);
    }
    _loadSports();
    _loadClubDays();
    _loadTimeZones();
    _addDraftListeners();
    _loadDraftData();
  }

  Future<void> _saveDraft(String key, String value) async {
    await _storageService.saveString(key, value);
  }

  void _addDraftListeners() {
    _clubNameController.addListener(
      () => _saveDraft('club_name', _clubNameController.text),
    );
    _branchesController.addListener(
      () => _saveDraft('club_branches', _branchesController.text),
    );
    _usersController.addListener(
      () => _saveDraft('club_users', _usersController.text),
    );
    _address1Controller.addListener(
      () => _saveDraft('club_addr1', _address1Controller.text),
    );
    _address2Controller.addListener(
      () => _saveDraft('club_addr2', _address2Controller.text),
    );
    _cityController.addListener(
      () => _saveDraft('club_city', _cityController.text),
    );
    _stateController.addListener(
      () => _saveDraft('club_state', _stateController.text),
    );
    _zipController.addListener(
      () => _saveDraft('club_zip', _zipController.text),
    );
    _countryController.addListener(
      () => _saveDraft('club_country', _countryController.text),
    );
    _designationController.addListener(
      () => _saveDraft('club_designation', _designationController.text),
    );
    _departmentController.addListener(
      () => _saveDraft('club_department', _departmentController.text),
    );
    _officeNumberController.addListener(
      () => _saveDraft('club_office_num', _officeNumberController.text),
    );
    _mobileNumberController.addListener(
      () => _saveDraft('club_mobile_num', _mobileNumberController.text),
    );
    _websiteController.addListener(
      () => _saveDraft('club_website', _websiteController.text),
    );
    _dateFormatController.addListener(
      () => _saveDraft('club_date_format', _dateFormatController.text),
    );
  }

  Future<void> _loadDraftData() async {
    final cName = await _storageService.getString('club_name');
    if (cName != null && cName.isNotEmpty && _clubNameController.text.isEmpty) {
      _clubNameController.text = cName;
    }

    final brs = await _storageService.getString('club_branches');
    if (brs != null && brs.isNotEmpty) {
      _branchesController.text = brs;
    }

    final usr = await _storageService.getString('club_users');
    if (usr != null && usr.isNotEmpty) {
      _usersController.text = usr;
    }

    final a1 = await _storageService.getString('club_addr1');
    if (a1 != null && a1.isNotEmpty && _address1Controller.text.isEmpty) {
      _address1Controller.text = a1;
    }

    final a2 = await _storageService.getString('club_addr2');
    if (a2 != null && a2.isNotEmpty && _address2Controller.text.isEmpty) {
      _address2Controller.text = a2;
    }

    final ct = await _storageService.getString('club_city');
    if (ct != null && ct.isNotEmpty && _cityController.text.isEmpty) {
      _cityController.text = ct;
    }

    final st = await _storageService.getString('club_state');
    if (st != null && st.isNotEmpty && _stateController.text.isEmpty) {
      _stateController.text = st;
    }

    final zp = await _storageService.getString('club_zip');
    if (zp != null && zp.isNotEmpty && _zipController.text.isEmpty) {
      _zipController.text = zp;
    }

    final cn = await _storageService.getString('club_country');
    if (cn != null && cn.isNotEmpty && _countryController.text.isEmpty) {
      _countryController.text = cn;
    }

    final des = await _storageService.getString('club_designation');
    if (des != null && des.isNotEmpty && _designationController.text.isEmpty) {
      _designationController.text = des;
    }

    final dep = await _storageService.getString('club_department');
    if (dep != null && dep.isNotEmpty && _departmentController.text.isEmpty) {
      _departmentController.text = dep;
    }

    final offN = await _storageService.getString('club_office_num');
    if (offN != null &&
        offN.isNotEmpty &&
        _officeNumberController.text.isEmpty) {
      _officeNumberController.text = offN;
    }

    final mobN = await _storageService.getString('club_mobile_num');
    if (mobN != null &&
        mobN.isNotEmpty &&
        _mobileNumberController.text.isEmpty) {
      _mobileNumberController.text = mobN;
    }

    final web = await _storageService.getString('club_website');
    if (web != null && web.isNotEmpty && _websiteController.text.isEmpty) {
      _websiteController.text = web;
    }

    final dFmt = await _storageService.getString('club_date_format');
    if (dFmt != null && dFmt.isNotEmpty) {
      _dateFormatController.text = dFmt;
    } else {
      try {
        final initialFmt = await AppDateUtils.getInitialDateFormat(ref);
        if (mounted && initialFmt.isNotEmpty) {
          _dateFormatController.text = initialFmt;
        }
      } catch (_) {}
    }

    if (!_addressSameAsSignup) {
      await _prefillAddressFromSignup();
    }
    if (!_contactSameAsSignup) {
      await _prefillContactFromSignup();
    }
  }

  Future<void> _prefillAddressFromSignup() async {
    final addr = await SignupDetailsHelper.getSignupAddress(ref);
    if (!mounted) return;
    if (_address1Controller.text.trim().isEmpty && (addr['addressLine1']?.isNotEmpty ?? false)) {
      _address1Controller.text = addr['addressLine1']!;
    }
    if (_address2Controller.text.trim().isEmpty && (addr['addressLine2']?.isNotEmpty ?? false)) {
      _address2Controller.text = addr['addressLine2']!;
    }
    if (_cityController.text.trim().isEmpty && (addr['city']?.isNotEmpty ?? false)) {
      _cityController.text = addr['city']!;
    }
    if (_stateController.text.trim().isEmpty && (addr['state']?.isNotEmpty ?? false)) {
      _stateController.text = addr['state']!;
    }
    if (_zipController.text.trim().isEmpty && (addr['zipCode']?.isNotEmpty ?? false)) {
      _zipController.text = addr['zipCode']!;
    }
    if (_countryController.text.trim().isEmpty && (addr['country']?.isNotEmpty ?? false)) {
      _countryController.text = addr['country']!;
      _onCountryChanged();
    }
    if (_selectedTimeZone == null && (addr['timeZone']?.isNotEmpty ?? false)) {
      final tz = addr['timeZone']!;
      if (_timeZones.isNotEmpty) {
        final match = _timeZones.cast<TimeZoneItem?>().firstWhere(
              (t) => t?.timeZone.toLowerCase() == tz.toLowerCase(),
              orElse: () => null,
            );
        if (match != null) {
          setState(() => _selectedTimeZone = match);
        }
      }
    }
  }

  Future<void> _prefillContactFromSignup() async {
    final contact = await SignupDetailsHelper.getSignupContact(ref);
    if (!mounted) return;
    if (_officePhoneCodeController.text.trim().isEmpty && (contact['officePhoneExt']?.isNotEmpty ?? false)) {
      _officePhoneCodeController.text = contact['officePhoneExt']!;
    }
    if (_officeNumberController.text.trim().isEmpty && (contact['officePhone']?.isNotEmpty ?? false)) {
      _officeNumberController.text = contact['officePhone']!;
    }
    if (_mobilePhoneCodeController.text.trim().isEmpty && (contact['mobilePhoneExt']?.isNotEmpty ?? false)) {
      _mobilePhoneCodeController.text = contact['mobilePhoneExt']!;
    }
    if (_mobileNumberController.text.trim().isEmpty && (contact['mobilePhone']?.isNotEmpty ?? false)) {
      _mobileNumberController.text = contact['mobilePhone']!;
    }
    if (_websiteController.text.trim().isEmpty && (contact['companyWebsite']?.isNotEmpty ?? false)) {
      _websiteController.text = contact['companyWebsite']!;
    }
    if ((_dateFormatController.text.trim().isEmpty || _dateFormatController.text == AppDateUtils.defaultFormatString) &&
        (contact['defaultDateFormat']?.isNotEmpty ?? false)) {
      _dateFormatController.text = contact['defaultDateFormat']!;
    }
    if (_designationController.text.trim().isEmpty && (contact['designation']?.isNotEmpty ?? false)) {
      _designationController.text = contact['designation']!;
    }
    if (_departmentController.text.trim().isEmpty && (contact['department']?.isNotEmpty ?? false)) {
      _departmentController.text = contact['department']!;
    }
  }

  void _onBranchesChanged() {
    final text = _branchesController.text.trim();
    final count = int.tryParse(text) ?? 1;
    setState(() {
      _multipleBranches = count > 1;
      if (!_multipleBranches) {
        _allSportsSameForBranches = false;
      }
    });
  }

  void _onCountryChanged() {
    final country = _countryController.text.trim();
    if (country.isNotEmpty && _selectedTimeZone == null) {
      final mappedTz = RegistrationConstants.countryToTimeZone[country];
      if (mappedTz != null && _timeZones.isNotEmpty) {
        final found = _timeZones.firstWhere(
          (t) => t.timeZone == mappedTz,
          orElse: () => _timeZones.first,
        );
        setState(() => _selectedTimeZone = found);
      }
    }
  }

  Future<void> _loadTimeZones() async {
    setState(() => _timeZonesLoading = true);
    try {
      final list = await _authRepository.getTimeZones();
      if (mounted) {
        setState(() {
          _timeZones = list;
          _timeZonesLoading = false;
        });
        _onCountryChanged();
      }
    } catch (_) {
      if (mounted) setState(() => _timeZonesLoading = false);
    }
  }

  Future<void> _loadSports() async {
    setState(() => _isLoadingSports = true);
    try {
      final response = await _authRepository.getSportsList(
        orderBy: 'id|ASC',
        isActive: 1,
      );
      if (mounted) {
        setState(() {
          _allSports = response.data;
          _isLoadingSports = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingSports = false);
    }
  }

  Future<void> _loadClubDays() async {
    setState(() => _isLoadingClubDays = true);
    try {
      final response = await _authRepository.getClubDays(
        perPage: 1000,
        orderBy: 'id|ASC',
        isActive: 1,
        page: 1,
      );
      if (mounted) {
        setState(() {
          _clubDays = response.data.data;
          _isLoadingClubDays = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingClubDays = false);
    }
  }

  @override
  void dispose() {
    _branchesController.removeListener(_onBranchesChanged);
    _countryController.removeListener(_onCountryChanged);
    _branchesController.dispose();
    _clubNameController.dispose();
    _usersController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _zipController.dispose();
    _countryController.dispose();
    _designationController.dispose();
    _departmentController.dispose();
    _officePhoneCodeController.dispose();
    _officeNumberController.dispose();
    _mobilePhoneCodeController.dispose();
    _mobileNumberController.dispose();
    _websiteController.dispose();
    _dateFormatController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<ClubOperationalDetail> _buildOperationalDetails() {
    return _operationalTimes
        .where((t) {
          return t['day'] != null &&
              t['startTime'] != null &&
              t['endTime'] != null;
        })
        .map((t) {
          final start = t['startTime'] as TimeOfDay;
          final end = t['endTime'] as TimeOfDay;
          return ClubOperationalDetail(
            openDays: t['day'] as String,
            clubStartTime:
                '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}',
            clubEndTime:
                '${end.hour.toString().padLeft(2, '0')}:${end.minute.toString().padLeft(2, '0')}',
          );
        })
        .toList();
  }

  Future<void> _proceedToNextStep() async {
    if (!_validationAttempted) {
      setState(() => _validationAttempted = true);
    }

    final isValid = _formKey.currentState?.validate() ?? false;
    String? firstError;

    if (_clubNameController.text.trim().isEmpty) {
      firstError ??= 'Please enter club name';
    } else if (_branchesController.text.trim().isEmpty) {
      firstError ??= 'Please enter number of branches';
    } else if ((int.tryParse(_branchesController.text.trim()) ?? 0) < 1) {
      firstError ??= 'Please enter at least 1 branch';
    } else if (_usersController.text.trim().isEmpty) {
      firstError ??= 'Please enter number of users';
    } else if ((int.tryParse(_usersController.text.trim()) ?? 0) < 1) {
      firstError ??= 'Please enter at least 1 user';
    }

    if (!_addressSameAsSignup) {
      if (_address1Controller.text.trim().isEmpty) {
        firstError ??= 'Please enter Address line 1';
      } else if (_cityController.text.trim().isEmpty) {
        firstError ??= 'Please select a City';
      } else if (_zipController.text.trim().isEmpty) {
        firstError ??= 'Please enter Zip code';
      }
    }

    if (!_contactSameAsSignup) {
      if (_designationController.text.trim().isEmpty) {
        firstError ??= 'Please enter Designation';
      } else if (_departmentController.text.trim().isEmpty) {
        firstError ??= 'Please enter Department';
      } else if (_mobileNumberController.text.trim().isEmpty) {
        firstError ??= 'Please enter Mobile number';
      } else if (_officeNumberController.text.trim().isNotEmpty &&
          _officePhoneCodeController.text.trim().isEmpty) {
        firstError ??= 'Please select country code for Office number';
      } else if (_mobileNumberController.text.trim().isNotEmpty &&
          _mobilePhoneCodeController.text.trim().isEmpty) {
        firstError ??= 'Please select country code for Mobile number';
      } else if (_websiteController.text.trim().isEmpty) {
        firstError ??= 'Please enter Company website';
      }
    }

    for (int i = 0; i < _operationalTimes.length; i++) {
      final slot = _operationalTimes[i];
      if (slot['day'] == null || (slot['day'] as String).trim().isEmpty) {
        firstError ??= 'Please select open day for Time ${i + 1}';
        break;
      }
      if (slot['startTime'] == null) {
        firstError ??= 'Please select start time for Time ${i + 1}';
        break;
      }
      if (slot['endTime'] == null) {
        firstError ??= 'Please select end time for Time ${i + 1}';
        break;
      }
    }

    if (_selectedSports.isEmpty) {
      firstError ??= 'Please select at least one sport';
    }

    if (!isValid || firstError != null) {
      if (firstError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(firstError),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
      return;
    }

    _setLoading(true);

    try {
      final clubRequest = ClubSignupRequest(
        clubName: _clubNameController.text.trim(),
        noOfUsers: int.tryParse(_usersController.text) ?? 1,
        isAddressSameAsUser: _addressSameAsSignup ? 1 : 0,
        addressLine1: _address1Controller.text.trim().isNotEmpty
            ? _address1Controller.text.trim()
            : null,
        addressLine2: _address2Controller.text.trim().isNotEmpty
            ? _address2Controller.text.trim()
            : null,
        city: _cityController.text.trim().isNotEmpty
            ? _cityController.text.trim()
            : null,
        state: _stateController.text.trim().isNotEmpty
            ? _stateController.text.trim()
            : null,
        zipcode: _zipController.text.trim().isNotEmpty
            ? _zipController.text.trim()
            : null,
        country: _countryController.text.trim().isNotEmpty
            ? _countryController.text.trim()
            : null,
        isContactDetailsSameAsUser: _contactSameAsSignup ? 1 : 0,
        designation: _designationController.text.trim().isNotEmpty
            ? _designationController.text.trim()
            : null,
        department: _departmentController.text.trim().isNotEmpty
            ? _departmentController.text.trim()
            : null,
        officePhoneExt: _officePhoneCodeController.text.trim().isNotEmpty
            ? _officePhoneCodeController.text.trim()
            : null,
        officePhone: _officeNumberController.text.trim().isNotEmpty
            ? _officeNumberController.text.trim()
            : null,
        mobilePhoneExt: _mobilePhoneCodeController.text.trim().isNotEmpty
            ? _mobilePhoneCodeController.text.trim()
            : null,
        mobilePhone: _mobileNumberController.text.trim().isNotEmpty
            ? _mobileNumberController.text.trim()
            : null,
        companyWebsite: Validators.normalizeUrl(_websiteController.text) ?? '',
        sportsIsSameAsUser: 0,
        sportsNames: _selectedSports,
        operationalDetails: _buildOperationalDetails(),
        noOfBranches: _branchesController.text,
        timeZone: _selectedTimeZone?.timeZone,
      );

      final clubResponse = await _authRepository.clubSignup(clubRequest);

      final realClubId =
          clubResponse['club_id'] ??
          clubResponse['id'] ??
          clubResponse['user_id'];

      dynamic userIdFromResponse = clubResponse['user_id'];
      if (userIdFromResponse == null && clubResponse['user'] is Map) {
        userIdFromResponse = clubResponse['user']['id'];
      }

      final clubIdInt = realClubId is int
          ? realClubId
          : int.tryParse(realClubId?.toString() ?? '') ?? 0;
      final userIdInt = userIdFromResponse is int
          ? userIdFromResponse
          : int.tryParse(userIdFromResponse?.toString() ?? '') ?? 0;
      final noOfBranchesInt = int.tryParse(_branchesController.text) ?? 1;

      // Update local storage and step forward to 2 (Club Branch Registration)
      await AuthService().updateStoredRegistrationStep('2');
      await StorageService().saveString(
        RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
        '2',
      );
      await StorageService().saveString('user_role', 'club');
      await StorageService().saveString(
        'club_registration_club_id',
        clubIdInt.toString(),
      );
      await StorageService().saveString(
        'club_registration_user_id',
        userIdInt.toString(),
      );
      await StorageService().saveString(
        'club_registration_no_of_branches',
        noOfBranchesInt.toString(),
      );
      await StorageService().saveString(
        'club_registration_all_sports_same',
        _allSportsSameForBranches.toString(),
      );
      await StorageService().saveString(
        'club_registration_branch1_sports',
        jsonEncode(_selectedSports),
      );
      final signupAddr = await SignupDetailsHelper.getSignupAddress(ref);
      final effectiveClubCountry = !_addressSameAsSignup &&
              _countryController.text.trim().isNotEmpty
          ? _countryController.text.trim()
          : (signupAddr['country'] ?? '').trim();
      if (effectiveClubCountry.isNotEmpty) {
        await StorageService().saveString(
          'club_registration_country',
          effectiveClubCountry,
        );
      }

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ClubBranchRegistrationPage(
              clubId: clubIdInt,
              userId: userIdInt,
              noOfBranches: noOfBranchesInt,
              allSportsSame: _allSportsSameForBranches,
              branch1Sports: List<String>.from(_selectedSports),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red),
        );
      }
    } catch (e, stack) {
      debugPrint('Error submit club: $e $stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registration failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) _setLoading(false);
    }
  }

  @override
  void didUpdateWidget(ClubRegistrationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isNested && widget.controller != null) {
      widget.controller?.onSubmit = _proceedToNextStep;
      widget.controller?.isLoading.value = _isLoading;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isNested && widget.controller != null) {
      widget.controller?.onSubmit = _proceedToNextStep;
      widget.controller?.isLoading.value = _isLoading;
    }

    final formBody = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        // Main Single Outer Card matching exact screenshot design
        _buildMainCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Club Name
              RoundedTextField(
                controller: _clubNameController,
                label: 'Club Name',
                hint: 'Enter club name',
                isRequired: true,
                validator: (v) => Validators.required(v, field: 'Club name'),
              ),
              const SizedBox(height: 16),

              // Number Of Branches
              _buildBranchesField(),
              const SizedBox(height: 16),

              // Number Of Users
              RoundedTextField(
                controller: _usersController,
                label: 'Number Of Users',
                hint: 'Enter number of users',
                keyboardType: TextInputType.number,
                isRequired: true,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Please enter number of users';
                  }
                  final n = int.tryParse(v.trim());
                  if (n == null || n < 1) {
                    return 'Please enter at least 1';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Checkbox 1: Address Is Same As Sign Up Address
              SameAsSignupCheckbox(
                label: 'Address Is Same As Sign Up Address',
                value: _addressSameAsSignup,
                onChanged: (v) async {
                  setState(() => _addressSameAsSignup = v);
                  if (!v) {
                    await _prefillAddressFromSignup();
                  }
                },
              ),
              if (!_addressSameAsSignup) ...[
                const SizedBox(height: 12),
                CompanyAddressSection(
                  address1Controller: _address1Controller,
                  address2Controller: _address2Controller,
                  cityController: _cityController,
                  stateController: _stateController,
                  countryController: _countryController,
                  zipController: _zipController,
                  timeZones: _timeZones,
                  selectedTimeZone: _selectedTimeZone,
                  timeZonesLoading: _timeZonesLoading,
                  onTimeZoneSelected: (tz) =>
                      setState(() => _selectedTimeZone = tz),
                  address1Validator: (v) {
                    if (_addressSameAsSignup) return null;
                    return Validators.addressLine(v);
                  },
                  cityValidator: (v) {
                    if (_addressSameAsSignup) return null;
                    return (v == null || v.trim().isEmpty)
                        ? 'Please select city'
                        : null;
                  },
                  zipValidator: (v) {
                    if (_addressSameAsSignup) return null;
                    if (v == null || v.trim().isEmpty)
                      return 'Please enter zip code';
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 16),

              // Checkbox 2: Contact Details Are Same As Sign Up Contact Details
              SameAsSignupCheckbox(
                label: 'Contact Details Are Same As Sign Up Contact Details',
                value: _contactSameAsSignup,
                onChanged: (v) async {
                  setState(() => _contactSameAsSignup = v);
                  if (!v) {
                    await _prefillContactFromSignup();
                  }
                },
              ),
              if (!_contactSameAsSignup) ...[
                const SizedBox(height: 12),
                ContactDetailsSection(
                  designationController: _designationController,
                  departmentController: _departmentController,
                  officePhoneCodeController: _officePhoneCodeController,
                  officeNumberController: _officeNumberController,
                  mobilePhoneCodeController: _mobilePhoneCodeController,
                  mobileNumberController: _mobileNumberController,
                  websiteController: _websiteController,
                  dateFormatController: _dateFormatController,
                  skipValidation: () => _contactSameAsSignup,
                ),
              ],
              const SizedBox(height: 16),

              // Nested Card: Club Operational Details
              _buildOperationalDetailsSubCard(),
              const SizedBox(height: 16),

              // Checkbox 3: All Sports Are Same For Each Branch
              SameAsSignupCheckbox(
                label: 'All Sports Are Same For Each Branch',
                value: _allSportsSameForBranches,
                onChanged: (v) => setState(() => _allSportsSameForBranches = v),
              ),
              const SizedBox(height: 16),

              // Sports Selection Field
              _buildSportsSelectField(),
            ],
          ),
        ),
        if (!widget.isNested) ...[
          const SizedBox(height: 24),
          _buildBottomNavigation(),
          const SizedBox(height: 20),
        ],
      ],
    );

    final formWidget = Form(
      key: _formKey,
      autovalidateMode: _validationAttempted
          ? AutovalidateMode.always
          : AutovalidateMode.disabled,
      child: widget.isNested
          ? formBody
          : SingleChildScrollView(
              controller: _scrollController,
              child: formBody,
            ),
    );

    if (widget.isNested) {
      return formWidget;
    }

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _formKey.currentState?.reset();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFE8F2FA),
        appBar: AppBar(
          backgroundColor: const Color(0xFF1E40AF),
          elevation: 2,
          shadowColor: Colors.black26,
          leading: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          title: const Text(
            'Club Registration',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          centerTitle: true,
        ),
        body: formWidget,
      ),
    );
  }

  // Main Card Shell with "Club Details" Header Pill centered at top
  Widget _buildMainCard({required Widget child}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 14, left: 8, right: 8),
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: AppTheme.selectionGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(10, 26, 10, 16),
          child: child,
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 6),
              decoration: BoxDecoration(
                gradient: AppTheme.collapseArrowGradient,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white, width: 1.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Text(
                'Club Details',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.onboardingActiveNavy,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBranchesField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RoundedTextField(
          controller: _branchesController,
          label: 'Number Of Branches',
          hint: 'Enter number of branches',
          keyboardType: TextInputType.number,
          isRequired: true,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: (v) {
            if (v == null || v.trim().isEmpty) {
              return 'Please enter number of branches';
            }
            final n = int.tryParse(v.trim());
            if (n == null || n < 1) {
              return 'Please enter at least 1';
            }
            return null;
          },
        ),
        const SizedBox(height: 4),
        const Padding(
          padding: EdgeInsets.only(left: 4),
          child: Text(
            '(It Will Be Paid Service To Use This Platform For More Than 1 Branch)',
            style: TextStyle(
              fontSize: 11,
              color: Colors.red,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  // Nested Card: Club Operational Details
  Widget _buildOperationalDetailsSubCard() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 14),
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: AppTheme.selectionGradient,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(8, 28, 8, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ..._operationalTimes.asMap().entries.map((entry) {
                return _buildServiceDayTimeRow(entry.value, entry.key);
              }),
            ],
          ),
        ),
        // Header Tag: "Club Operational Details" on top left
        Positioned(
          left: 12,
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1B263B),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white, width: 1.0),
            ),
            child: const Text(
              'Club Operational Details',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
        // Top Right Button: "+ Days & Time"
        Positioned(
          right: 12,
          top: 0,
          child: GestureDetector(
            onTap: () {
              setState(() {
                _operationalTimes.add({
                  'day': null,
                  'startTime': null,
                  'endTime': null,
                });
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white, width: 1.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Text(
                '+ Days & Time',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildServiceDayTimeRow(Map<String, dynamic> timeSlot, int dayIndex) {
    final startTime = timeSlot['startTime'] as TimeOfDay?;
    final endTime = timeSlot['endTime'] as TimeOfDay?;
    final dayValue = timeSlot['day'] as String?;
    final hasDayError =
        _validationAttempted && (dayValue == null || dayValue.trim().isEmpty);
    final hasTimeError =
        _validationAttempted && (startTime == null || endTime == null);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Badge on left: Time 1, Time 2, etc.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF1B263B),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'Time ${dayIndex + 1}',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 7.0,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 6),

          // Open Days Dropdown
          Expanded(
            flex: 5,
            child: _buildOverlayDropdownField(
              label: 'Open Days',
              value: _clubDays.any((d) => d.name == dayValue) ? dayValue : null,
              items: _clubDays.map((d) => d.name).toList(),
              hint: 'Select day',
              isRequired: true,
              hasError: hasDayError,
              onChanged: (value) {
                setState(() => timeSlot['day'] = value);
              },
            ),
          ),
          const SizedBox(width: 6),

          // Club Time TimePicker Box
          Expanded(
            flex: 6,
            child: _buildOverlayTimePickerField(
              label: 'Club Time',
              startTime: startTime,
              endTime: endTime,
              isRequired: true,
              hasError: hasTimeError,
              onStartTimeTap: () async {
                final picked = await showAppTimePicker(
                  context: context,
                  initialTime: startTime ?? const TimeOfDay(hour: 9, minute: 0),
                );
                if (picked != null && mounted) {
                  setState(() => timeSlot['startTime'] = picked);
                }
              },
              onEndTimeTap: () async {
                final picked = await showAppTimePicker(
                  context: context,
                  initialTime: endTime ?? const TimeOfDay(hour: 18, minute: 0),
                );
                if (picked != null && mounted) {
                  setState(() => timeSlot['endTime'] = picked);
                }
              },
            ),
          ),

          // Delete Icon Button (for dayIndex > 0, not row 1)
          if (dayIndex > 0) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () {
                setState(() => _operationalTimes.removeAt(dayIndex));
              },
              child: Image.asset(Images.deleteIcon, height: 20, width: 20),

              // Container(
              //   padding: const EdgeInsets.all(7),
              //   decoration: BoxDecoration(
              //     color: const Color(0xFF1B263B),
              //     borderRadius: BorderRadius.circular(6),
              //   ),
              //   child: const Icon(
              //     Icons.delete,
              //     color: Colors.white,
              //     size: 15,
              //   ),
              // ),
            ),
          ],
        ],
      ),
    );
  }

  void _showOverlayDropdownBottomSheet({
    required BuildContext context,
    required String title,
    required List<String> items,
    required String? currentValue,
    required Function(String) onSelect,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1B263B),
                    ),
                  ),
                ),
                const Divider(),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final isSelected = item == currentValue;
                      return ListTile(
                        title: Text(
                          item,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected
                                ? const Color(0xFF1B263B)
                                : Colors.black87,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle,
                                color: Color(0xFF1B263B),
                                size: 20,
                              )
                            : null,
                        onTap: () {
                          onSelect(item);
                          Navigator.pop(ctx);
                        },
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

  Widget _buildOverlayDropdownField({
    required String label,
    required String? value,
    required List<String> items,
    String hint = 'Select',
    bool isRequired = false,
    bool hasError = false,
    required Function(String?) onChanged,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: GestureDetector(
            onTap: () {
              _showOverlayDropdownBottomSheet(
                context: context,
                title: 'Select $label',
                items: items,
                currentValue: value,
                onSelect: (selectedItem) {
                  onChanged(selectedItem);
                },
              );
            },
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasError ? Colors.red : AppTheme.white,
                  width: hasError ? 1.5 : 1.0,
                ),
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
                        fontWeight: value != null
                            ? FontWeight.w500
                            : FontWeight.normal,
                        color: value != null
                            ? Colors.black
                            : Colors.grey.shade400,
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
            child: RichText(
              text: TextSpan(
                text: label,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppTheme.onboardingActiveNavy,
                  fontWeight: FontWeight.bold,
                ),
                children: [
                  if (isRequired)
                    const TextSpan(
                      text: ' *',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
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

  Widget _buildOverlayTimePickerField({
    required String label,
    required TimeOfDay? startTime,
    required TimeOfDay? endTime,
    bool isRequired = false,
    bool hasError = false,
    required VoidCallback onStartTimeTap,
    required VoidCallback onEndTimeTap,
  }) {
    String formatTime(TimeOfDay? t) {
      if (t == null) return '00\u00A0:\u00A000';
      final h = t.hour.toString().padLeft(2, '0');
      final m = t.minute.toString().padLeft(2, '0');
      return '$h\u00A0:\u00A0$m';
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Container(
            height: 44,
            padding: const EdgeInsets.only(
              top: 10,
              bottom: 4,
              left: 4,
              right: 4,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: hasError ? Colors.red : AppTheme.white,
                width: hasError ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: onStartTimeTap,
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      height: 24,
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: Text(
                          formatTime(startTime),
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: startTime != null
                                ? Colors.black
                                : Colors.grey.shade400,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 16,
                  height: 16,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0284C7),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.arrow_forward,
                    color: Colors.white,
                    size: 9,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: InkWell(
                    onTap: onEndTimeTap,
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      height: 24,
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: Text(
                          formatTime(endTime),
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: endTime != null
                                ? Colors.black
                                : Colors.grey.shade400,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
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
            child: RichText(
              text: TextSpan(
                text: label,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppTheme.onboardingActiveNavy,
                  fontWeight: FontWeight.bold,
                ),
                children: [
                  if (isRequired)
                    const TextSpan(
                      text: ' *',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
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

  Widget _buildSportChip(String sport) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, right: 4),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              gradient: AppTheme.collapseArrowGradient,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white, width: 1.0),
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
          Positioned(
            top: -4,
            right: -4,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedSports.remove(sport);
                });
              },
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Color(0xFF1E2E3D),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 8, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSportsSelectField() {
    final hasError = _validationAttempted && _selectedSports.isEmpty;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: InkWell(
            onTap: _isLoadingSports
                ? null
                : () async {
                    if (_allSports.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'No sports available. Please try again later.',
                          ),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }
                    final result = await showModalBottomSheet<List<String>>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => SportsMultiSelect(
                        allSports: _allSports,
                        initialSelected: _selectedSports,
                      ),
                    );
                    if (result != null && mounted) {
                      setState(() => _selectedSports = result);
                    }
                  },
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasError ? Colors.red : AppTheme.white,
                  width: 1.0,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _isLoadingSports
                        ? const Text(
                            'Loading sports...',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          )
                        : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: _selectedSports.isEmpty
                                ? [
                                    const Text(
                                      'Select sports',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ]
                                : _selectedSports
                                    .map((s) => _buildSportChip(s))
                                    .toList(),
                          ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_drop_down,
                    color: Colors.black,
                    size: 20,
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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              gradient: AppTheme.collapseArrowGradient,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: hasError ? Colors.red : Colors.white,
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: RichText(
              text: const TextSpan(
                text: 'Sports',
                style: TextStyle(
                  fontSize: 11,
                  color: AppTheme.onboardingActiveNavy,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                ),
                children: [
                  TextSpan(
                    text: ' *',
                    style: TextStyle(color: Colors.red),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _isLoading
                  ? null
                  : () => AuthUtils.handleLogoutFromContext(context),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                side: const BorderSide(color: Colors.red, width: 1.5),
                backgroundColor: Colors.red.shade50,
              ),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.red,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: _isLoading ? null : _proceedToNextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E40AF),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 2,
                shadowColor: Colors.black26,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Next',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(
                          Icons.arrow_forward,
                          color: Colors.white,
                          size: 20,
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
