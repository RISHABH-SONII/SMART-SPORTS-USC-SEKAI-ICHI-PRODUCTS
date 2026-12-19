import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smart_sports/auth/screens/membership_plans/common_membership_plan.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/form/phone_code_dropdown.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/company_address_section.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/same_as_signup_checkbox.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';
import 'package:smart_sports/shared/widgets/form/sports_multi_select.dart';
import 'package:smart_sports/shared/widgets/form/sports_selection_field.dart';
import 'package:smart_sports/shared/widgets/form/time_picker_helper.dart';

import '../../../../../core/constants/registration_constants.dart';
import '../../../../../core/exceptions/api_exception.dart';
import '../../../../../core/services/auth_service.dart';
import '../../../../../core/services/storage_service.dart';
import '../../../../../core/utils/auth_utils.dart';
import '../../../../../core/utils/validators.dart';
import '../../../../../profile/widgets/profile_tabs/sub_widgets/club_stripe_onboarding_card.dart';
import '../../../../repository/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../utils/signup_details_helper.dart';
import 'club_income_payment_gateway_dialog.dart';

class ClubBranchRegistrationPage extends ConsumerStatefulWidget {
  final int? clubId;
  final int? userId;
  final int? noOfBranches;
  final bool? allSportsSame;
  final List<String>? branch1Sports;

  const ClubBranchRegistrationPage({
    super.key,
    this.clubId,
    this.userId,
    this.noOfBranches,
    this.allSportsSame,
    this.branch1Sports,
  });

  @override
  ConsumerState<ClubBranchRegistrationPage> createState() => _ClubBranchRegistrationPageState();
}

class _ClubBranchRegistrationPageState extends ConsumerState<ClubBranchRegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  bool _isLoading = false;

  int _clubId = 0;
  int _userId = 0;
  int _noOfBranches = 1;
  bool _allSportsSame = false;
  List<String> _branch1Sports = [];

  // Branches 2..n (or branch 1 when noOfBranches == 1)
  final List<Map<String, dynamic>> _branches = [];

  List<Sport> _allSports = [];
  bool _isLoadingSports = false;

  List<MstClubDay> _clubDays = [];
  bool _isLoadingClubDays = false;

  // Shared timezone list (loaded once)
  List<TimeZoneItem> _timeZones = [];
  bool _timeZonesLoading = false;

  final AuthRepository _authRepository = AuthRepository();

  @override
  void initState() {
    super.initState();
    _clubId = widget.clubId ?? 0;
    _userId = widget.userId ?? 0;
    _noOfBranches = widget.noOfBranches ?? 1;
    _allSportsSame = widget.allSportsSame ?? false;
    _branch1Sports = widget.branch1Sports != null
        ? List<String>.from(widget.branch1Sports!)
        : [];

    _initBranches();
    _loadSports();
    _loadClubDays();
    _loadTimeZones();
    _checkAndRestoreClubRegistrationData();
  }

  Future<void> _checkAndRestoreClubRegistrationData() async {
    final storage = StorageService();
    final currentStep = await storage.getString(
      RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
    );
    if (currentStep != '3' &&
        currentStep != '4' &&
        currentStep != '5' &&
        currentStep != 'End') {
      await AuthService().updateStoredRegistrationStep('2');
    }

    bool needsRebuild = false;
    if (_clubId == 0) {
      final storedClubId = await storage.getString('club_registration_club_id');
      if (storedClubId != null) {
        _clubId = int.tryParse(storedClubId) ?? 0;
      }
    }
    if (_userId == 0) {
      final storedUserId =
          await storage.getString('club_registration_user_id') ??
          await storage.getString('user_id');
      if (storedUserId != null) {
        _userId = int.tryParse(storedUserId) ?? 0;
      }
    }
    if (widget.noOfBranches == null) {
      final storedNoBranches = await storage.getString(
        'club_registration_no_of_branches',
      );
      if (storedNoBranches != null) {
        final parsed = int.tryParse(storedNoBranches) ?? 1;
        if (parsed != _noOfBranches) {
          _noOfBranches = parsed;
          needsRebuild = true;
        }
      }
    }
    if (widget.allSportsSame == null) {
      final storedAllSportsSame = await storage.getString(
        'club_registration_all_sports_same',
      );
      if (storedAllSportsSame != null) {
        _allSportsSame = storedAllSportsSame == 'true';
      }
    }
    if (_branch1Sports.isEmpty) {
      final storedSports = await storage.getString('club_registration_branch1_sports');
      if (storedSports != null && storedSports.isNotEmpty) {
        try {
          final decoded = jsonDecode(storedSports);
          if (decoded is List) {
            _branch1Sports = decoded.map((e) => e.toString()).toList();
            needsRebuild = true;
          }
        } catch (_) {}
      }
    }

    if (needsRebuild && mounted) {
      setState(() {
        _branches.clear();
        _initBranches();
      });
      _loadSports();
    }
  }

  void _initBranches() {
    for (int i = 1; i <= _noOfBranches; i++) {
      final branch = _createBranchData(i);
      _branches.add(branch);
      // Set up country listener for auto-timezone selection
      final countryCtrl =
          (branch['addressControllers']
              as Map<String, TextEditingController>)['country']!;
      void listener() => _onCountryChangedForBranch(branch);
      branch['countryListener'] = listener;
      countryCtrl.addListener(listener);
    }
  }

  void _onCountryChangedForBranch(Map<String, dynamic> branch) {
    if (_timeZones.isEmpty) return;
    final addr = branch['addressControllers'] as Map<String, TextEditingController>;
    final country = addr['country']!.text.trim();
    if (country.isEmpty) {
      if (mounted) setState(() => branch['selectedTimeZone'] = null);
      return;
    }
    TimeZoneItem? match;
    String? tzId = RegistrationConstants.countryToTimeZone[country];
    if (tzId == null) {
      final lower = country.toLowerCase();
      for (final e in RegistrationConstants.countryToTimeZone.entries) {
        if (e.key.toLowerCase() == lower) {
          tzId = e.value;
          break;
        }
      }
    }
    if (tzId != null) {
      for (final tz in _timeZones) {
        if (tz.timeZone == tzId) {
          match = tz;
          break;
        }
      }
    }
    if (match == null) {
      final lower = country.toLowerCase();
      for (final tz in _timeZones) {
        if (tz.displayName.toLowerCase().contains(lower)) {
          match = tz;
          break;
        }
      }
    }
    if (match == null && _timeZones.isNotEmpty) match = _timeZones.first;
    if (mounted) setState(() => branch['selectedTimeZone'] = match);
  }

  Future<void> _prefillBranchAddress(Map<String, dynamic> branchData) async {
    final addrMap = branchData['addressControllers'] as Map<String, TextEditingController>?;
    if (addrMap == null) return;
    final addr = await SignupDetailsHelper.getSignupAddress(ref);
    if (!mounted) return;
    if (addrMap['address1']!.text.trim().isEmpty && (addr['addressLine1']?.isNotEmpty ?? false)) {
      addrMap['address1']!.text = addr['addressLine1']!;
    }
    if (addrMap['address2']!.text.trim().isEmpty && (addr['addressLine2']?.isNotEmpty ?? false)) {
      addrMap['address2']!.text = addr['addressLine2']!;
    }
    if (addrMap['city']!.text.trim().isEmpty && (addr['city']?.isNotEmpty ?? false)) {
      addrMap['city']!.text = addr['city']!;
    }
    if (addrMap['state']!.text.trim().isEmpty && (addr['state']?.isNotEmpty ?? false)) {
      addrMap['state']!.text = addr['state']!;
    }
    if (addrMap['zip']!.text.trim().isEmpty && (addr['zipCode']?.isNotEmpty ?? false)) {
      addrMap['zip']!.text = addr['zipCode']!;
    }
    if (addrMap['country']!.text.trim().isEmpty && (addr['country']?.isNotEmpty ?? false)) {
      addrMap['country']!.text = addr['country']!;
      _onCountryChangedForBranch(branchData);
    }
    if (branchData['selectedTimeZone'] == null && (addr['timeZone']?.isNotEmpty ?? false)) {
      final tz = addr['timeZone']!;
      if (_timeZones.isNotEmpty) {
        final match = _timeZones.cast<TimeZoneItem?>().firstWhere(
              (t) => t?.timeZone.toLowerCase() == tz.toLowerCase(),
              orElse: () => null,
            );
        if (match != null) {
          setState(() => branchData['selectedTimeZone'] = match);
        }
      }
    }
  }

  Future<void> _prefillBranchContact(Map<String, dynamic> branchData) async {
    final contactMap = branchData['contactControllers'] as Map<String, TextEditingController>?;
    if (contactMap == null) return;
    final contact = await SignupDetailsHelper.getSignupContact(ref);
    if (!mounted) return;
    if (contactMap['designation']!.text.trim().isEmpty && (contact['designation']?.isNotEmpty ?? false)) {
      contactMap['designation']!.text = contact['designation']!;
    }
    if (contactMap['department']!.text.trim().isEmpty && (contact['department']?.isNotEmpty ?? false)) {
      contactMap['department']!.text = contact['department']!;
    }
    if (contactMap['officePhoneCode']!.text.trim().isEmpty && (contact['officePhoneExt']?.isNotEmpty ?? false)) {
      contactMap['officePhoneCode']!.text = contact['officePhoneExt']!;
    }
    if (contactMap['officeNumber']!.text.trim().isEmpty && (contact['officePhone']?.isNotEmpty ?? false)) {
      contactMap['officeNumber']!.text = contact['officePhone']!;
    }
    if (contactMap['mobilePhoneCode']!.text.trim().isEmpty && (contact['mobilePhoneExt']?.isNotEmpty ?? false)) {
      contactMap['mobilePhoneCode']!.text = contact['mobilePhoneExt']!;
    }
    if (contactMap['mobileNumber']!.text.trim().isEmpty && (contact['mobilePhone']?.isNotEmpty ?? false)) {
      contactMap['mobileNumber']!.text = contact['mobilePhone']!;
    }
    if (contactMap['website']!.text.trim().isEmpty && (contact['companyWebsite']?.isNotEmpty ?? false)) {
      contactMap['website']!.text = contact['companyWebsite']!;
    }
  }

  Future<void> _loadTimeZones() async {
    if (_timeZones.isNotEmpty) return;
    setState(() => _timeZonesLoading = true);
    try {
      final list = await _authRepository.getTimeZones();
      if (mounted) {
        setState(() {
          _timeZones = list;
          _timeZonesLoading = false;
        });
        for (final branch in _branches) {
          _onCountryChangedForBranch(branch);
        }
      }
    } catch (_) {
      if (mounted) setState(() => _timeZonesLoading = false);
    }
  }

  Map<String, dynamic> _createBranchData(int branchNumber) {
    return {
      'branchNumber': branchNumber,
      'nameController': TextEditingController(),
      'usersController': TextEditingController(),
      'addressSameAsSignup': true,
      'contactSameAsSignup': true,
      'addressControllers': {
        'address1': TextEditingController(),
        'address2': TextEditingController(),
        'city': TextEditingController(),
        'state': TextEditingController(),
        'zip': TextEditingController(),
        'country': TextEditingController(),
      },
      'contactControllers': {
        'designation': TextEditingController(),
        'department': TextEditingController(),
        'officePhoneCode': TextEditingController(),
        'officeNumber': TextEditingController(),
        'mobilePhoneCode': TextEditingController(),
        'mobileNumber': TextEditingController(),
        'website': TextEditingController(),
      },
      'operationalTimes': <Map<String, dynamic>>[
        {'day': null, 'startTime': null, 'endTime': null},
      ],
      'sports': List<String>.from(_branch1Sports),
      'selectedTimeZone': null, // TimeZoneItem?
      'contactDate': null, // DateTime?
      'image': null, // File? — picked via image picker, uploaded after branch signup
    };
  }

  @override
  void dispose() {
    for (var branch in _branches) {
      (branch['nameController'] as TextEditingController?)?.dispose();
      (branch['usersController'] as TextEditingController?)?.dispose();
      final addr = branch['addressControllers'] as Map<String, TextEditingController>?;
      final listener = branch['countryListener'] as VoidCallback?;
      if (listener != null) addr?['country']?.removeListener(listener);
      addr?.values.forEach((c) => c.dispose());
      final contact = branch['contactControllers'] as Map<String, TextEditingController>?;
      contact?.values.forEach((c) => c.dispose());
    }
    _scrollController.dispose();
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
      if (mounted) {
        setState(() {
          _clubDays = response.data.data;
          _isLoadingClubDays = false;
          // Update default day in existing branches
          for (var branch in _branches) {
            final times = branch['operationalTimes'] as List<Map<String, dynamic>>;
            for (var t in times) {
              if (_clubDays.isNotEmpty && t['day'] == 'Monday') {
                t['day'] = _clubDays.first.name;
              }
            }
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingClubDays = false);
    }
  }

  Future<void> _loadSports() async {
    if (!mounted) return;
    setState(() => _isLoadingSports = true);
    try {
      final response = await _authRepository.getSportsList(
        orderBy: 'id|ASC',
        isActive: 1,
      );
      if (mounted) {
        setState(() {
          _allSports = response.data
              .where(
                (s) => _branch1Sports.isEmpty || _branch1Sports.contains(s.sportsName),
              )
              .toList();
          _isLoadingSports = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingSports = false);
    }
  }

  List<OperationalDetail> _buildBranchOperationalDetails(
    List<Map<String, dynamic>> times,
  ) {
    return times.where((t) => t['startTime'] != null && t['endTime'] != null).map((t) {
      final start = t['startTime'] as TimeOfDay;
      final end = t['endTime'] as TimeOfDay;
      return OperationalDetail(
        openDays: t['day'] as String,
        clubStartTime:
            '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}',
        clubEndTime:
            '${end.hour.toString().padLeft(2, '0')}:${end.minute.toString().padLeft(2, '0')}',
      );
    }).toList();
  }

  Future<void> _submitBranches() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate each branch
    for (var branch in _branches) {
      final branchNum = branch['branchNumber'] as int;
      final nameController = branch['nameController'] as TextEditingController;
      if (nameController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please enter club name for Branch $branchNum'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final sports = (branch['sports'] as List<String>?) ?? [];
      final effectiveSports = _allSportsSame ? _branch1Sports : sports;
      if (effectiveSports.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please select at least one sport for Branch $branchNum'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final times = branch['operationalTimes'] as List<Map<String, dynamic>>;
      for (int i = 0; i < times.length; i++) {
        final slot = times[i];
        if (slot['day'] == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Please select open day for slot ${i + 1} (Branch $branchNum)',
              ),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
        if (slot['startTime'] == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Please select start time for slot ${i + 1} (Branch $branchNum)',
              ),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
        if (slot['endTime'] == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Please select end time for slot ${i + 1} (Branch $branchNum)',
              ),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
      }

      if (!(branch['addressSameAsSignup'] as bool)) {
        final addr = branch['addressControllers'] as Map<String, TextEditingController>;
        if (addr['address1']?.text.trim().isEmpty ?? true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Please enter Address line 1 for Branch $branchNum'),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
        if (addr['city']?.text.trim().isEmpty ?? true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Please select City for Branch $branchNum'),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
      }

      if (!(branch['contactSameAsSignup'] as bool)) {
        final contact =
            branch['contactControllers'] as Map<String, TextEditingController>;
        if ((contact['officeNumber']?.text.trim().isNotEmpty ?? false) &&
            (contact['officePhoneCode']?.text.trim().isEmpty ?? true)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Please select country code for Office number (Branch $branchNum)',
              ),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
        if ((contact['mobileNumber']?.text.trim().isNotEmpty ?? false) &&
            (contact['mobilePhoneCode']?.text.trim().isEmpty ?? true)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Please select country code for Mobile number (Branch $branchNum)',
              ),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
      }
    }

    setState(() => _isLoading = true);

    try {
      final List<ClubBranch> branchList = [];

      for (var branch in _branches) {
        final addr = branch['addressControllers'] as Map<String, TextEditingController>;
        final contact =
            branch['contactControllers'] as Map<String, TextEditingController>;
        final times = branch['operationalTimes'] as List<Map<String, dynamic>>;
        final nameController = branch['nameController'] as TextEditingController;
        final usersController = branch['usersController'] as TextEditingController;

        final branchSports = (branch['sports'] as List<String>?) ?? [];
        final effectiveSports = _allSportsSame
            ? _branch1Sports
            : (branchSports.isNotEmpty ? branchSports : _branch1Sports);

        branchList.add(
          ClubBranch(
            clubName: nameController.text.trim(),
            numberOfUsers: int.tryParse(usersController.text) ?? 1,
            isAddressSameAsUser: branch['addressSameAsSignup'] ? 1 : 0,
            addressLine1: addr['address1']?.text.trim().isNotEmpty == true
                ? addr['address1']!.text.trim()
                : null,
            addressLine2: addr['address2']?.text.trim().isNotEmpty == true
                ? addr['address2']!.text.trim()
                : null,
            city: addr['city']?.text.trim().isNotEmpty == true
                ? addr['city']!.text.trim()
                : null,
            state: addr['state']?.text.trim().isNotEmpty == true
                ? addr['state']!.text.trim()
                : null,
            zipCode: addr['zip']?.text.trim().isNotEmpty == true
                ? addr['zip']!.text.trim()
                : null,
            country: addr['country']?.text.trim().isNotEmpty == true
                ? addr['country']!.text.trim()
                : null,
            timeZone: (branch['selectedTimeZone'] as TimeZoneItem?)?.timeZone,
            isContactSameAsUser: branch['contactSameAsSignup'] ? 1 : 0,
            officePhoneExt: contact['officePhoneCode']?.text.trim().isNotEmpty == true
                ? contact['officePhoneCode']!.text.trim()
                : null,
            officePhone: contact['officeNumber']?.text.trim().isNotEmpty == true
                ? contact['officeNumber']!.text.trim()
                : null,
            mobilePhoneExt: contact['mobilePhoneCode']?.text.trim().isNotEmpty == true
                ? contact['mobilePhoneCode']!.text.trim()
                : null,
            mobilePhone: contact['mobileNumber']?.text.trim().isNotEmpty == true
                ? contact['mobileNumber']!.text.trim()
                : null,
            companyWebsite: Validators.normalizeUrl(contact['website']?.text),
            operationalDetails: _buildBranchOperationalDetails(times),
            sportsNames: effectiveSports,
          ),
        );
      }

      if (branchList.isNotEmpty) {
        final branchRequest = ClubSignupStep2Request(
          userId: _userId,
          clubId: _clubId,
          branches: branchList,
        );
        final signupResult = await _authRepository.clubBranchSignup(branchRequest);

        // Upload branch images for any branches that have one selected.
        // Parse branch IDs from the response:
        // expected shape: { data: { branches: [ { id: 315, ... }, ... ] } }
        final branchIds = _extractBranchIds(signupResult);
        final branchCountries = _extractBranchCountries(signupResult);
        for (int i = 0; i < _branches.length; i++) {
          final image = _branches[i]['image'] as File?;
          if (image == null) continue;
          final branchId = i < branchIds.length ? branchIds[i] : null;
          if (branchId == null) continue;
          try {
            await _authRepository.uploadClubBranchImage(
              branchId: branchId,
              imageFile: image,
            );
          } catch (_) {
            // Image upload failure is non-fatal; registration still succeeds.
          }
        }
        await _completeRegistration(
          branchIds: branchIds,
          branchCountries: branchCountries,
        );
        return;
      }

      await _completeRegistration();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.red));
      }
    } catch (e, stack) {
      debugPrint('Error submit branches: $e $stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registration failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Extracts ordered branch IDs from the clubBranchSignup API response.
  /// Handles multiple response shapes:
  ///   { data: { branches: [ {id: N}, ... ] } }
  ///   { data: [ {id: N}, ... ] }
  ///   { branches: [ {id: N}, ... ] }
  List<int> _extractBranchIds(Map<String, dynamic> result) {
    final List<int> ids = [];

    List<dynamic>? branches;
    final data = result['data'];
    if (data is Map) {
      final inner = data['branches'];
      if (inner is List) branches = inner;
    } else if (data is List) {
      branches = data;
    }
    branches ??= result['branches'] as List?;

    if (branches != null) {
      for (final b in branches) {
        if (b is Map) {
          final id = b['id'];
          if (id is num) ids.add(id.toInt());
        }
      }
    }
    return ids;
  }

  /// Extracts ordered branch countries from the clubBranchSignup API response.
  List<String?> _extractBranchCountries(Map<String, dynamic> result) {
    final List<String?> countries = [];

    List<dynamic>? branches;
    final data = result['data'];
    if (data is Map) {
      final inner = data['branches'];
      if (inner is List) branches = inner;
    } else if (data is List) {
      branches = data;
    }
    branches ??= result['branches'] as List?;

    if (branches != null) {
      for (final b in branches) {
        if (b is Map) {
          final direct = b['country']?.toString().trim();
          final addrCountry = b['address'] is Map
              ? b['address']['country']?.toString().trim()
              : null;
          final resolved = (direct != null && direct.isNotEmpty)
              ? direct
              : (addrCountry != null && addrCountry.isNotEmpty)
                  ? addrCountry
                  : null;
          countries.add(resolved);
        }
      }
    }
    return countries;
  }

  Future<void> _completeRegistration({
    List<int> branchIds = const [],
    List<String?> branchCountries = const [],
  }) async {
    if (!mounted) return;
    await StorageService().remove(RegistrationConstants.KEY_REGISTRATION_STEP);
    await StorageService().remove(RegistrationConstants.KEY_TEMP_ROLE);
    await StorageService().saveString('user_role', 'club');
    await StorageService().saveString('club_branch_details_submitted', 'true');
    await AuthService().updateStoredRegistrationStep('3');
    await StorageService().saveString(
      RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
      '3',
    );

    final signupAddr = await SignupDetailsHelper.getSignupAddress(ref);
    final storedClubCountry =
        (await StorageService().getString('club_registration_country') ?? '')
            .trim();
    final fallbackCountry = storedClubCountry.isNotEmpty
        ? storedClubCountry
        : (signupAddr['country'] ?? '').trim();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Club registration successful!'),
          backgroundColor: Colors.green,
        ),
      );

      final branchItems = _branches.asMap().entries.map((entry) {
        final index = entry.key;
        final bData = entry.value;
        final name = (bData['nameController'] as TextEditingController?)?.text.trim();
        final typedCountry =
            (bData['addressControllers'] as Map<String, TextEditingController>?)?['country']
                ?.text
                .trim();
        final serverCountry =
            (index < branchCountries.length ? branchCountries[index] : null)
                ?.trim();
        final branchCountry = (typedCountry != null && typedCountry.isNotEmpty)
            ? typedCountry
            : (serverCountry != null && serverCountry.isNotEmpty)
                ? serverCountry
                : fallbackCountry;
        final realId = (index < branchIds.length && branchIds[index] > 0)
            ? branchIds[index]
            : (index + 1);
        return ClubBranchStripeItem(
          id: realId,
          branchName: (name != null && name.isNotEmpty) ? name : 'Branch ${index + 1}',
          country: branchCountry,
        );
      }).toList();

      await ClubIncomePaymentGatewayDialog.show(
        context,
        initialBranches: branchItems,
        clubId: _clubId,
        userId: _userId,
        onNext: () {
          Navigator.of(context).pop(true);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const CommonMembershipPlan(role: 'club')),
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          AuthUtils.handleLogoutFromContext(context);
        }
      },
      child: Container(
        decoration: const BoxDecoration(gradient: AppTheme.profileBackgroundGradient),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: CustomAppBar(
            title: 'Branch Details',
            role: UserRole.club,
            backgroundColor: Colors.transparent,
            onBackTap: () => AuthUtils.handleLogoutFromContext(context),
          ),
          body: SafeArea(
            top: false,
            child: Form(
              key: _formKey,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    controller: _scrollController,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          children: [
                            const SizedBox(height: 16),
                            ..._branches.asMap().entries.map((entry) {
                              return Column(
                                children: [
                                  _buildBranchSection(entry.value),
                                  if (entry.key < _branches.length - 1)
                                    const SizedBox(height: 16),
                                ],
                              );
                            }),
                            const Spacer(),
                            const SizedBox(height: 24),
                            _buildBottomNavigation(),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBranchSection(Map<String, dynamic> branchData) {
    final branchNumber = branchData['branchNumber'] as int;
    final addr = branchData['addressControllers'] as Map<String, TextEditingController>;
    final contact =
        branchData['contactControllers'] as Map<String, TextEditingController>;

    return _buildSectionCard(
      title: 'Branch $branchNumber Details',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTextField(
            controller: branchData['nameController'] as TextEditingController,
            label: 'Branch Name',
            hint: 'Enter branch name',
            validator: (v) => Validators.required(v, field: 'Branch name'),
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: branchData['usersController'] as TextEditingController,
            label: 'Number Of Users',
            hint: 'Enter number of users',
            keyboardType: TextInputType.number,
            suffixText:
                '(It Is A Paid Service For More Than 1 User/Branch. You Will Be Allowed To Add Users From Your Admin Panel After Subscription.)',
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Please enter number of users';
              }
              final n = int.tryParse(v.trim());
              if (n == null || n < 1) return 'Please enter at least 1';
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildCheckboxOption(
            'Address Is Same As Sign Up Address',
            branchData['addressSameAsSignup'] as bool,
            (v) async {
              setState(() {
                branchData['addressSameAsSignup'] = v!;
              });
              if (!v!) {
                await _prefillBranchAddress(branchData);
              }
            },
          ),
          if (!(branchData['addressSameAsSignup'] as bool)) ...[
            const SizedBox(height: 16),
            _buildAddressSubSection(addr, branchData),
          ],
          const SizedBox(height: 16),
          _buildCheckboxOption(
            'Contact Details Are Same As Sign Up Contact Details',
            branchData['contactSameAsSignup'] as bool,
            (v) async {
              setState(() {
                branchData['contactSameAsSignup'] = v!;
              });
              if (!v!) {
                await _prefillBranchContact(branchData);
              }
            },
          ),
          if (!(branchData['contactSameAsSignup'] as bool)) ...[
            const SizedBox(height: 16),
            _buildContactDetailsSubSection(contact, branchData),
          ],
          const SizedBox(height: 16),
          _buildClubOperationalDetailsSubSection(branchData),
          const SizedBox(height: 16),
          _buildSportsSubSection(branchData),
          const SizedBox(height: 16),
          _buildClubImageSubSection(branchData),
        ],
      ),
    );
  }

  Future<void> _pickBranchImage(Map<String, dynamic> branchData) async {
    try {
      final XFile? picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (picked == null) return;
      final file = File(picked.path);
      final sizeMb = await file.length() / (1024 * 1024);
      if (sizeMb > 10) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Image must be less than 10 MB'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }
      setState(() => branchData['image'] = file);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error picking image: $e')));
      }
    }
  }

  Widget _buildClubImageSubSection(Map<String, dynamic> branchData) {
    final File? image = branchData['image'] as File?;
    final imageName = image?.path.split('/').last;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label row
        Row(
          children: [
            const Text(
              'Add Club Image',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 4),
            Text('(Optional)', style: TextStyle(fontSize: 12, color: Colors.grey[400])),
          ],
        ),
        const SizedBox(height: 10),
        // Filename row (shows when image is selected)
        GestureDetector(
          onTap: () => _pickBranchImage(branchData),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white, width: 1.0),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    imageName ?? 'No file chosen',
                    style: TextStyle(
                      fontSize: 14,
                      color: imageName != null ? Colors.black87 : Colors.grey,
                      fontWeight: imageName != null ? FontWeight.w500 : FontWeight.normal,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(Icons.attach_file, size: 20, color: Colors.grey[500]),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Image preview / upload zone
        Stack(
          children: [
            GestureDetector(
              onTap: () => _pickBranchImage(branchData),
              child: Container(
                width: double.infinity,
                height: 160,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 1.0),
                  color: const Color(0xFF2563EB).withValues(alpha: 0.03),
                ),
                child: image != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: Image.file(
                          image,
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image_outlined, size: 48, color: Colors.grey[300]),
                        ],
                      ),
              ),
            ),
            // Remove button (top-right)
            if (image != null)
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  onTap: () => setState(() => branchData['image'] = null),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFF2563EB),
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(4),
                    child: const Icon(Icons.close, size: 16, color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionCard({required String title, required Widget child}) {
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
              child: Text(
                title,
                style: const TextStyle(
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

  Widget _buildCheckboxOption(String title, bool value, Function(bool?) onChanged) {
    return SameAsSignupCheckbox(
      label: title,
      value: value,
      onChanged: (v) => onChanged(v),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    String? suffixText,
    String? Function(String?)? validator,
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
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: Colors.grey[400],
              fontSize: 16,
              fontWeight: FontWeight.w400,
            ),
            errorStyle: TextStyle(color: Colors.red.shade700, fontSize: 8),
            errorMaxLines: 2,
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!, width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[400]!, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
        if (suffixText != null) ...[
          const SizedBox(height: 4),
          Text(
            suffixText,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.red,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAddressSubSection(
    Map<String, TextEditingController> controllers,
    Map<String, dynamic> branchData,
  ) {
    return CompanyAddressSection(
      address1Controller: controllers['address1']!,
      address2Controller: controllers['address2']!,
      cityController: controllers['city']!,
      stateController: controllers['state']!,
      countryController: controllers['country']!,
      zipController: controllers['zip']!,
      timeZones: _timeZones,
      selectedTimeZone: branchData['selectedTimeZone'] as TimeZoneItem?,
      timeZonesLoading: _timeZonesLoading,
      onTimeZoneSelected: (tz) {
        setState(() {
          branchData['selectedTimeZone'] = tz;
        });
      },
      address1Validator: (v) =>
          (branchData['addressSameAsSignup'] as bool) ? null : Validators.addressLine(v),
      cityValidator: (v) {
        if (branchData['addressSameAsSignup'] as bool) return null;
        return (v == null || v.trim().isEmpty) ? 'Please select city' : null;
      },
      zipValidator: (v) {
        if (branchData['addressSameAsSignup'] as bool) return null;
        return Validators.zipCode(v, field: 'zip code');
      },
    );
  }

  Widget _buildContactDetailsSubSection(
    Map<String, TextEditingController> controllers,
    Map<String, dynamic> branchData,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'Contact Details',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildTextField(
          controller: controllers['designation']!,
          label: 'Designation',
          hint: 'Designation',
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: controllers['department']!,
          label: 'Department',
          hint: 'Department',
        ),
        const SizedBox(height: 16),
        const Text(
          'Office Number',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Builder(
                builder: (context) {
                  final ctrl = controllers['officePhoneCode'];
                  return PhoneCodeDropdown(
                    value: ctrl?.text.isNotEmpty == true ? ctrl!.text : null,
                    onChanged: (value) {
                      setState(() => controllers['officePhoneCode']!.text = value ?? '');
                    },
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: RoundedTextField(
                controller: controllers['officeNumber']!,
                hint: 'Enter office number',
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(12),
                ],
                validator: (v) => Validators.phone(
                  v,
                  countryCode: controllers['officePhoneCode']?.text,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        RichText(
          text: const TextSpan(
            text: 'Mobile Number',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF64748B),
            ),
            children: [
              TextSpan(
                text: ' *',
                style: TextStyle(color: Colors.red),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Builder(
                builder: (context) {
                  final ctrl = controllers['mobilePhoneCode'];
                  return PhoneCodeDropdown(
                    value: ctrl?.text.isNotEmpty == true ? ctrl!.text : null,
                    onChanged: (value) {
                      setState(() => controllers['mobilePhoneCode']!.text = value ?? '');
                    },
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: RoundedTextField(
                controller: controllers['mobileNumber']!,
                hint: 'Enter mobile number',
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(12),
                ],
                validator: (v) => branchData['contactSameAsSignup'] == true
                    ? null
                    : Validators.requiredPhone(
                        v,
                        field: 'Mobile number',
                        countryCode: controllers['mobilePhoneCode']?.text,
                      ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: controllers['website']!,
          label: 'Company Website',
          hint: 'Enter website URL',
          keyboardType: TextInputType.url,
          validator: (v) {
            final reqErr = Validators.required(v, field: 'Company website');
            if (reqErr != null) return reqErr;
            return Validators.url(v);
          },
        ),
        const SizedBox(height: 16),
        _buildBranchDateField(branchData),
      ],
    );
  }

  Widget _buildBranchDateField(Map<String, dynamic> branchData) {
    final date = branchData['contactDate'] as DateTime?;
    final value = date == null
        ? null
        : '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}/${date.year}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Date',
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: date ?? DateTime.now(),
              firstDate: DateTime(1900),
              lastDate: DateTime(2100),
              builder: (context, child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: const ColorScheme.light(
                      primary: Color(0xFF8BB6D9),
                      onPrimary: Colors.white,
                      onSurface: Colors.black,
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (picked != null && mounted) {
              setState(() => branchData['contactDate'] = picked);
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!, width: 1.5),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_today_outlined, size: 20, color: Colors.grey[600]),
                const SizedBox(width: 12),
                Text(
                  value ?? 'Select date',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: value != null ? Colors.black87 : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClubOperationalDetailsSubSection(Map<String, dynamic> branchData) {
    final times = branchData['operationalTimes'] as List<Map<String, dynamic>>;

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
              ...times.asMap().entries.map((entry) {
                return _buildServiceDayTimeRow(entry.value, times, entry.key);
              }),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      times.add({'day': null, 'startTime': null, 'endTime': null});
                    });
                  },
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: const Text(
                    'Add Days & Time',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF11998E),
                    side: const BorderSide(color: Color(0xFF11998E), width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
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
      ],
    );
  }

  Widget _buildServiceDayTimeRow(
    Map<String, dynamic> timeSlot,
    List<Map<String, dynamic>> times,
    int dayIndex,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _isLoadingClubDays
                    ? _buildDayLoadingPlaceholder()
                    : _clubDays.isEmpty
                    ? _buildDayEmptyPlaceholder()
                    : _buildDropdownField(
                        label: 'Open Days',
                        value: _clubDays.any((d) => d.name == timeSlot['day'])
                            ? timeSlot['day'] as String?
                            : null,
                        items: _clubDays.map((d) => d.name).toList(),
                        hint: 'Select day',
                        onChanged: (value) {
                          setState(() => timeSlot['day'] = value!);
                        },
                      ),
              ),
              const SizedBox(width: 12),
              if (times.length > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: InkWell(
                    onTap: () => setState(() => times.removeAt(dayIndex)),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                        size: 20,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: const TextSpan(
                        text: 'Start Time',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                        children: [
                          TextSpan(
                            text: ' *',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildTimePickerField(
                      time: timeSlot['startTime'] as TimeOfDay?,
                      onTimeSelected: (time) =>
                          setState(() => timeSlot['startTime'] = time),
                      validator: (v) => v == null ? 'Please select start time' : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: const TextSpan(
                        text: 'End Time',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                        children: [
                          TextSpan(
                            text: ' *',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildTimePickerField(
                      time: timeSlot['endTime'] as TimeOfDay?,
                      onTimeSelected: (time) =>
                          setState(() => timeSlot['endTime'] = time),
                      validator: (v) => v == null ? 'Please select end time' : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDayLoadingPlaceholder() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Open Days',
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: const Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Text('Loading...', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDayEmptyPlaceholder() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Open Days',
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: const Text('No days available', style: TextStyle(color: Colors.grey)),
        ),
      ],
    );
  }

  Widget _buildTimePickerField({
    String label = '',
    required TimeOfDay? time,
    required Function(TimeOfDay?) onTimeSelected,
    String? Function(TimeOfDay?)? validator,
  }) {
    return FormField<TimeOfDay>(
      initialValue: time,
      validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (FormFieldState<TimeOfDay> state) {
        // Sync state value if parent changes it
        if (state.value != time) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            state.didChange(time);
          });
        }

        final hasError = state.hasError;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (label.isNotEmpty) ...[
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
            ],
            InkWell(
              onTap: () async {
                final picked = await showAppTimePicker(
                  context: context,
                  initialTime: time ?? const TimeOfDay(hour: 9, minute: 0),
                );
                if (picked != null && mounted) {
                  onTimeSelected(picked);
                  state.didChange(picked);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: hasError ? Colors.red : Colors.grey[300]!,
                    width: hasError ? 1.5 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        time != null
                            ? '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}'
                            : 'HH:MM',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: time != null ? Colors.black87 : Colors.grey[400],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Icon(Icons.access_time, color: Colors.grey[600], size: 18),
                  ],
                ),
              ),
            ),
            if (hasError) ...[
              const SizedBox(height: 4),
              Text(
                state.errorText ?? '',
                style: TextStyle(color: Colors.red.shade700, fontSize: 10),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildSportsSubSection(Map<String, dynamic> branchData) {
    final isReadOnly = _allSportsSame;
    final displaySports = isReadOnly
        ? _branch1Sports
        : (branchData['sports'] as List<String>);

    return SportsSelectionField(
      label: 'Sports',
      isRequired: true,
      selectedSports: displaySports,
      isReadOnly: isReadOnly,
      isLoading: _isLoadingSports,
      placeholder: isReadOnly ? 'Same as main club' : 'Select sports',
      onTap: (_isLoadingSports || isReadOnly)
          ? null
          : () async {
              if (_allSports.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('No sports available. Please try again later.'),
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
                  initialSelected: displaySports,
                ),
              );
              if (result != null && mounted) {
                setState(() => branchData['sports'] = result);
              }
            },
      onRemoveSport: isReadOnly
          ? null
          : (sport) {
              setState(() {
                (branchData['sports'] as List<String>).remove(sport);
              });
            },
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String? value,
    required List<String> items,
    String hint = 'Select',
    required Function(String?) onChanged,
  }) {
    final validValue = value != null && value.isNotEmpty && items.contains(value)
        ? value
        : null;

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
        Container(
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[300]!, width: 1.5),
          ),
          child: DropdownButtonFormField<String>(
            initialValue: validValue,
            decoration: const InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
            hint: Text(hint, style: TextStyle(color: Colors.grey[400])),
            items: items
                .map((item) => DropdownMenuItem<String>(value: item, child: Text(item)))
                .toList(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      decoration: const BoxDecoration(color: Colors.transparent),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          // Cancel button
          Expanded(
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                gradient: AppTheme.selectionGradient,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: _isLoading
                      ? null
                      : () {
                          AuthUtils.handleLogoutFromContext(context);
                        },
                  child: const Center(
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B263B), // Dark navy text
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Next button
          Expanded(
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                gradient: AppTheme.branchOperationalHeaderGradient,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: _isLoading
                      ? null
                      : () async {
                          await _submitBranches();
                        },
                  child: Center(
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'Next',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
