import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smart_sports/auth/screens/membership_plans/common_membership_plan.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/company_address_section.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/contact_details_section.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/same_as_signup_checkbox.dart';
import 'package:smart_sports/core/images/images.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';
import 'package:smart_sports/shared/widgets/form/time_picker_helper.dart';

import '../../../../core/constants/registration_constants.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/file_utils.dart';
import '../../../../core/utils/validators.dart';
import '../../../controllers/registration_controller.dart';
import '../../../repository/auth_repository.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../utils/signup_details_helper.dart';
import '../widgets/standard_income_payment_gateway_dialog.dart';

// Helper class for club data
class ClubData {
  Club? selectedClub; // selected from available clubs list
  String? selectedSport;
  final List<ServiceDayTime> serviceDays;

  ClubData({this.selectedClub, this.selectedSport, required this.serviceDays});

  void dispose() {}
}

// Helper class for service day and time
class ServiceDayTime {
  String day;
  TimeOfDay? startTime;
  TimeOfDay? endTime;

  ServiceDayTime({this.day = '', this.startTime, this.endTime});
}

class CoachRegistrationPage extends ConsumerStatefulWidget {
  final bool isNested;
  final RegistrationController? controller;

  const CoachRegistrationPage({
    super.key,
    this.isNested = false,
    this.controller,
  });

  @override
  ConsumerState<CoachRegistrationPage> createState() =>
      _CoachRegistrationPageState();
}

class _CoachRegistrationPageState extends ConsumerState<CoachRegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _authRepository = AuthRepository();
  final ImagePicker _imagePicker = ImagePicker();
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

  void _log(String message) {
    final ts = DateTime.now().toIso8601String();
    debugPrint('[CoachRegistration $ts] $message');
  }

  String _formatError(Object e) {
    if (e is ApiException) {
      return '${e.message} (Status: ${e.statusCode})';
    }
    return e.toString();
  }

  // Coach Details Controllers
  final _numberOfUsersController = TextEditingController();

  // Experience Level & Certificates
  bool _isLoadingExperienceLevels = false;
  List<MstCoachExperienceLevel> _experienceLevels = [];
  String? _experienceLevel;
  final List<XFile> _certificateFiles = [];

  // Gender Preference & Language Spoken (above Distance)
  String? _genderPreference;
  String? _languageSpoken;

  // Distance & Hourly Session Rate
  final _distanceController = TextEditingController();
  List<DistanceUnit> _distanceUnits = [];
  bool _isLoadingDistanceUnits = false;
  DistanceUnit? _selectedDistanceUnit;
  final _hourlyRateController = TextEditingController();
  String _hourlyRateCurrency = 'USD';

  static const List<String> _genderPreferenceOptions = [
    'Male',
    'Female',
    'Other',
    'Prefer not to say',
  ];
  static const List<String> _languageSpokenOptions = [
    'English',
    'Spanish',
    'French',
    'German',
    'Hindi',
    'Arabic',
    'Mandarin',
    'Other',
  ];

  final StorageService _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    if (widget.isNested) {
      widget.controller?.onSubmit = _submitCoachRegistration;
      widget.controller?.isLoading.value = _isLoading;
    }
    _countryController.addListener(_onCountryChanged);
    _loadTimeZones();
    // Add one initial club
    _addClub();
    _loadClubDays();
    _loadExperienceLevels();
    _loadAvailableClubs();
    _loadSports();
    _loadDistanceUnits();
    _addDraftListeners();
    _loadDraftData();
  }

  Future<void> _saveDraft(String key, String value) async {
    await _storageService.saveString(key, value);
  }

  void _addDraftListeners() {
    _numberOfUsersController.addListener(
      () => _saveDraft('coach_num_users', _numberOfUsersController.text),
    );
    _distanceController.addListener(
      () => _saveDraft('coach_distance', _distanceController.text),
    );
    _hourlyRateController.addListener(
      () => _saveDraft('coach_hourly_rate', _hourlyRateController.text),
    );
    _address1Controller.addListener(
      () => _saveDraft('coach_addr1', _address1Controller.text),
    );
    _address2Controller.addListener(
      () => _saveDraft('coach_addr2', _address2Controller.text),
    );
    _cityController.addListener(
      () => _saveDraft('coach_city', _cityController.text),
    );
    _stateController.addListener(
      () => _saveDraft('coach_state', _stateController.text),
    );
    _zipController.addListener(
      () => _saveDraft('coach_zip', _zipController.text),
    );
    _countryController.addListener(
      () => _saveDraft('coach_country', _countryController.text),
    );
    _designationController.addListener(
      () => _saveDraft('coach_designation', _designationController.text),
    );
    _departmentController.addListener(
      () => _saveDraft('coach_department', _departmentController.text),
    );
    _officeNumberController.addListener(
      () => _saveDraft('coach_office_num', _officeNumberController.text),
    );
    _mobileNumberController.addListener(
      () => _saveDraft('coach_mobile_num', _mobileNumberController.text),
    );
    _websiteController.addListener(
      () => _saveDraft('coach_website', _websiteController.text),
    );
    _dateFormatController.addListener(
      () => _saveDraft('coach_date_format', _dateFormatController.text),
    );
  }

  Future<void> _loadDraftData() async {
    final numU = await _storageService.getString('coach_num_users');
    if (numU != null &&
        numU.isNotEmpty &&
        _numberOfUsersController.text.isEmpty)
      _numberOfUsersController.text = numU;

    final dist = await _storageService.getString('coach_distance');
    if (dist != null && dist.isNotEmpty && _distanceController.text.isEmpty)
      _distanceController.text = dist;

    final hr = await _storageService.getString('coach_hourly_rate');
    if (hr != null && hr.isNotEmpty && _hourlyRateController.text.isEmpty)
      _hourlyRateController.text = hr;

    final a1 = await _storageService.getString('coach_addr1');
    if (a1 != null && a1.isNotEmpty && _address1Controller.text.isEmpty)
      _address1Controller.text = a1;

    final a2 = await _storageService.getString('coach_addr2');
    if (a2 != null && a2.isNotEmpty && _address2Controller.text.isEmpty)
      _address2Controller.text = a2;

    final ct = await _storageService.getString('coach_city');
    if (ct != null && ct.isNotEmpty && _cityController.text.isEmpty)
      _cityController.text = ct;

    final st = await _storageService.getString('coach_state');
    if (st != null && st.isNotEmpty && _stateController.text.isEmpty)
      _stateController.text = st;

    final zp = await _storageService.getString('coach_zip');
    if (zp != null && zp.isNotEmpty && _zipController.text.isEmpty)
      _zipController.text = zp;

    final cn = await _storageService.getString('coach_country');
    if (cn != null && cn.isNotEmpty && _countryController.text.isEmpty)
      _countryController.text = cn;

    final des = await _storageService.getString('coach_designation');
    if (des != null && des.isNotEmpty && _designationController.text.isEmpty)
      _designationController.text = des;

    final dep = await _storageService.getString('coach_department');
    if (dep != null && dep.isNotEmpty && _departmentController.text.isEmpty)
      _departmentController.text = dep;

    final offN = await _storageService.getString('coach_office_num');
    if (offN != null && offN.isNotEmpty && _officeNumberController.text.isEmpty)
      _officeNumberController.text = offN;

    final mobN = await _storageService.getString('coach_mobile_num');
    if (mobN != null && mobN.isNotEmpty && _mobileNumberController.text.isEmpty)
      _mobileNumberController.text = mobN;

    final web = await _storageService.getString('coach_website');
    if (web != null && web.isNotEmpty && _websiteController.text.isEmpty)
      _websiteController.text = web;

    final dFmt = await _storageService.getString('coach_date_format');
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

    if (!_companyAddressSameAsSignup) {
      await _prefillAddressFromSignup();
    }
    if (!_contactDetailsSameAsSignup) {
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

  /// Country name -> time_zone identifier for auto-selection (same as corporate/merchandiser).

  void _onCountryChanged() {
    if (_timeZones.isEmpty) return;
    final country = _countryController.text.trim();
    if (country.isEmpty) {
      if (mounted) setState(() => _selectedTimeZone = null);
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
    if (match == null && _timeZones.isNotEmpty) {
      match = _timeZones.first;
    }
    if (mounted) setState(() => _selectedTimeZone = match);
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
        _onCountryChanged();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _timeZonesLoading = false);
      }
    }
  }

  Future<void> _loadExperienceLevels() async {
    _log(
      'Loading coach experience levels (perPage=10, orderBy=id|ASC, is_active=1)',
    );
    setState(() => _isLoadingExperienceLevels = true);
    try {
      final response = await _authRepository.getCoachExperienceLevels(
        isActive: 1,
        perPage: 10,
        orderBy: 'id|ASC',
      );
      if (mounted) {
        final sortedLevels = List<MstCoachExperienceLevel>.from(
          response.data.data,
        )..sort((a, b) {
          final orderCompare = _experienceLevelSortOrder(
            a.name,
          ).compareTo(_experienceLevelSortOrder(b.name));
          return orderCompare != 0 ? orderCompare : a.id.compareTo(b.id);
        });
        setState(() {
          _experienceLevels = sortedLevels;
          _isLoadingExperienceLevels = false;
        });
        final preview = _experienceLevels
            .take(3)
            .map((e) => e.name)
            .where((s) => s.trim().isNotEmpty)
            .join(', ');
        _log(
          'Loaded ${_experienceLevels.length} experience levels'
          '${preview.isNotEmpty ? ' (e.g. $preview)' : ''}',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingExperienceLevels = false);
        _log('Failed to load experience levels: ${_formatError(e)}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Failed to load coach experience levels. Please retry.',
            ),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _loadExperienceLevels,
            ),
          ),
        );
      }
    }
  }

  Future<void> _pickCertificateFile() async {
    try {
      final XFile? file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 1200,
        maxHeight: 1200,
      );
      if (file != null) {
        _log('Picked certificate file: ${file.name}');
        final isValidSize = await FileUtils.validateFileSize(file);
        if (!isValidSize) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'File size exceeds 2MB. Please select a smaller image.',
                ),
                backgroundColor: Colors.orange,
              ),
            );
          }
          return;
        }

        setState(() {
          _certificateFiles.add(file);
        });
        _log(
          'Certificate added. Total certificates: ${_certificateFiles.length}',
        );
      }
    } catch (e) {
      _log('Error picking certificate file: ${_formatError(e)}');
    }
  }

  // Club days from API
  List<MstClubDay> _clubDays = [];
  // ignore: unused_field
  bool _isLoadingClubDays = false;

  // Available clubs from API (for club selection dropdown)
  List<Club> _availableClubs = [];
  bool _isLoadingAvailableClubs = false;

  // Sports from API (for sport type dropdown per club)
  List<Sport> _availableSports = [];
  // ignore: unused_field
  bool _isLoadingSports = false;

  // Clubs Data - Dynamic structure
  final List<ClubData> _clubs = [];

  // Address and Contact Options
  bool _companyAddressSameAsSignup = true;
  bool _contactDetailsSameAsSignup = true;

  // Address Controllers
  final _address1Controller = TextEditingController();
  final _address2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _zipController = TextEditingController();
  final _countryController = TextEditingController();

  // Company Address time zone (same as corporate/merchandiser)
  List<TimeZoneItem> _timeZones = [];
  TimeZoneItem? _selectedTimeZone;
  bool _timeZonesLoading = false;

  // Contact Details Controllers
  final _designationController = TextEditingController();
  final _departmentController = TextEditingController();
  final _dateFormatController = TextEditingController(text: AppDateUtils.defaultFormatString);
  final _officePhoneCodeController = TextEditingController();
  final _officeNumberController = TextEditingController();
  final _mobilePhoneCodeController = TextEditingController();
  final _mobileNumberController = TextEditingController();
  final _websiteController = TextEditingController();

  Future<void> _loadClubDays() async {
    if (!mounted) return;

    setState(() {
      _isLoadingClubDays = true;
    });

    try {
      _log(
        'Loading club days (perPage=1000, orderBy=id|ASC, is_active=1, page=1)',
      );
      final response = await _authRepository.getClubDays(
        perPage: 1000,
        orderBy: 'id|ASC',
        isActive: 1,
        page: 1,
      );

      if (mounted) {
        final sortedList = AppDateUtils.sortClubDays(response.data.data);
        setState(() {
          _clubDays = sortedList;
          _isLoadingClubDays = false;
        });
        final preview = _clubDays
            .take(3)
            .map((e) => e.name)
            .where((s) => s.trim().isNotEmpty)
            .join(', ');
        _log(
          'Loaded ${_clubDays.length} club days'
          '${preview.isNotEmpty ? ' (e.g. $preview)' : ''}',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingClubDays = false;
        });
        _log('Failed to load club days: ${_formatError(e)}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to load club days. Please retry.'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _loadClubDays,
            ),
          ),
        );
      }
    }
  }

  Future<void> _loadAvailableClubs() async {
    if (!mounted) return;
    setState(() => _isLoadingAvailableClubs = true);
    try {
      final branches = await _authRepository.getAllClubBranchList();
      if (mounted) {
        setState(() {
          _availableClubs = branches;
          _isLoadingAvailableClubs = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingAvailableClubs = false);
        _log('Failed to load clubs: ${_formatError(e)}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to load clubs. Please retry.'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _loadAvailableClubs,
            ),
          ),
        );
      }
    }
  }

  Future<void> _loadDistanceUnits() async {
    if (!mounted) return;
    setState(() => _isLoadingDistanceUnits = true);
    try {
      final units = await _authRepository.getDistanceUnits();
      if (mounted) {
        setState(() {
          _distanceUnits = units;
          _selectedDistanceUnit = units.isNotEmpty ? units.first : null;
          _isLoadingDistanceUnits = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingDistanceUnits = false);
        _log('Failed to load distance units: ${_formatError(e)}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to load distance units. Please retry.'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _loadDistanceUnits,
            ),
          ),
        );
      }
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
          _availableSports = response.data;
          _isLoadingSports = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingSports = false);
        _log('Failed to load sports: ${_formatError(e)}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to load sports. Please retry.'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _loadSports,
            ),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _countryController.removeListener(_onCountryChanged);
    _numberOfUsersController.dispose();
    _distanceController.dispose();
    _hourlyRateController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _zipController.dispose();
    _countryController.dispose();
    _designationController.dispose();
    _departmentController.dispose();
    _dateFormatController.dispose();
    _officeNumberController.dispose();
    _mobileNumberController.dispose();
    _websiteController.dispose();
    // Dispose all clubs
    for (var club in _clubs) {
      club.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  void _addClub() {
    setState(() {
      _clubs.add(ClubData(serviceDays: [ServiceDayTime()]));
    });
  }

  void _removeClub(int index) {
    if (_clubs.length > 1) {
      setState(() {
        _clubs[index].dispose();
        _clubs.removeAt(index);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('At least one club is required'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  void _addServiceDayTime(int clubIndex) {
    setState(() {
      _clubs[clubIndex].serviceDays.add(ServiceDayTime());
    });
  }

  void _removeServiceDayTime(int clubIndex, int dayIndex) {
    if (_clubs[clubIndex].serviceDays.length > 1) {
      setState(() {
        _clubs[clubIndex].serviceDays.removeAt(dayIndex);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('At least one service day is required'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  void didUpdateWidget(CoachRegistrationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isNested && widget.controller != null) {
      widget.controller?.onSubmit = _submitCoachRegistration;
      widget.controller?.isLoading.value = _isLoading;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isNested && widget.controller != null) {
      widget.controller?.onSubmit = _submitCoachRegistration;
      widget.controller?.isLoading.value = _isLoading;
    }
    final formBody = Column(
      children: [
        const SizedBox(height: 16),

        // Coach Details Section
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(8, 14, 8, 12),
              padding: const EdgeInsets.fromLTRB(8, 22, 8, 12),
              decoration: BoxDecoration(
                gradient: AppTheme.onboardingCardGradientSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white, width: 1.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Coach Experience Level Card (contains Experience dropdown + Upload Certificate box)
                  _buildCoachExperienceLevelCard(),
                  const SizedBox(height: 14),

                  // Number Of Users field
                  RoundedTextField(
                    controller: _numberOfUsersController,
                    label: 'Number Of Users',
                    hint: 'Enter Number Of Users',
                    isRequired: true,
                    keyboardType: TextInputType.number,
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
                  const SizedBox(height: 4),
                  Text(
                    '(You Will Be Allowed To Add Users From Your Admin Panel After Subscription.)',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: Colors.red[700],
                      fontWeight: FontWeight.w500,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Row 1: Gender Preference & Language Spoken (Side by side)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildOverlayDropdownField(
                          label: 'Gender Preference',
                          value: _genderPreference,
                          items: _genderPreferenceOptions,
                          hint: 'Select Gender',
                          onChanged: (value) =>
                              setState(() => _genderPreference = value),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildOverlayDropdownField(
                          label: 'Language Spoken',
                          value: _languageSpoken,
                          items: _languageSpokenOptions,
                          hint: 'Select Language',
                          onChanged: (value) =>
                              setState(() => _languageSpoken = value),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Distance Field (Separate full-width row)
                  _buildSegmentedField(
                    label: 'Distance',
                    controller: _distanceController,
                    hint: '10',
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    suffixDropdown: _isLoadingDistanceUnits
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : DropdownButtonHideUnderline(
                            child: DropdownButton<DistanceUnit>(
                              value: _selectedDistanceUnit,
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
                              items: _distanceUnits
                                  .map(
                                    (u) => DropdownMenuItem(
                                      value: u,
                                      child: Text(
                                        u.code.isNotEmpty
                                            ? u.code.toUpperCase()
                                            : u.name,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _selectedDistanceUnit = v),
                            ),
                          ),
                  ),
                  const SizedBox(height: 14),

                  // Hourly Session Rate Field (Separate full-width row)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSegmentedField(
                        label: 'Hourly Session Rate',
                        controller: _hourlyRateController,
                        hint: '50.00',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d+\.?\d{0,2}'),
                          ),
                        ],
                        suffixDropdown: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _hourlyRateCurrency,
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
                              DropdownMenuItem(
                                value: 'USD',
                                child: Text('USD'),
                              ),
                              DropdownMenuItem(
                                value: 'EUR',
                                child: Text('EUR'),
                              ),
                              DropdownMenuItem(
                                value: 'GBP',
                                child: Text('GBP'),
                              ),
                              DropdownMenuItem(
                                value: 'AED',
                                child: Text('AED'),
                              ),
                              DropdownMenuItem(
                                value: 'INR',
                                child: Text('INR'),
                              ),
                            ],
                            onChanged: (v) =>
                                setState(() => _hourlyRateCurrency = v!),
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
                  ),
                  const SizedBox(height: 16),

                  // Company Address Section (Same as Sign up)
                  _buildAddressCheckboxSection(),
                  if (!_companyAddressSameAsSignup) ...[
                    const SizedBox(height: 14),
                    _buildCompanyAddressSection(),
                  ],
                  const SizedBox(height: 16),

                  // Contact Details Section (Same as Sign up)
                  _buildContactDetailsCheckboxSection(),
                  if (!_contactDetailsSameAsSignup) ...[
                    const SizedBox(height: 14),
                    ContactDetailsSection(
                      designationController: _designationController,
                      departmentController: _departmentController,
                      officePhoneCodeController: _officePhoneCodeController,
                      officeNumberController: _officeNumberController,
                      mobilePhoneCodeController: _mobilePhoneCodeController,
                      mobileNumberController: _mobileNumberController,
                      websiteController: _websiteController,
                      dateFormatController: _dateFormatController,
                      skipValidation: () => _contactDetailsSameAsSignup,
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Clubs Section (Below Same as Sign up sections inside Coach Details)
                  _buildClubsSection(),
                ],
              ),
            ),
            // Header Tag: "Coach Details" on top left
            Positioned(
              left: 28,
              top: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B263B),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.white, width: 1.0),
                ),
                child: const Text(
                  'Coach Details',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),

        if (!widget.isNested) ...[
          const SizedBox(height: 32),
          _buildBottomNavigation(),
          const SizedBox(height: 20),
        ],
      ],
    );

    final formWidget = Form(
      key: _formKey,
      autovalidateMode: _validationAttempted
          ? AutovalidateMode.onUserInteraction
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
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: const Color(0xFF16A34A),
          elevation: 2,
          shadowColor: Colors.black26,
          leading: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          title: const Text(
            'Coach Registration',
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

  Widget _buildSegmentedField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required Widget suffixDropdown,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    double labelWidth = 125.0,
    double suffixWidth = 60.0,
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
          // Left Badge Label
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
          // Middle Input Box Area
          Expanded(
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Container(
                width: 44,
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
                    contentPadding: const EdgeInsets.symmetric(vertical: 6),
                    isDense: true,
                  ),
                ),
              ),
            ),
          ),
          // Right Dropdown Segment (Equal fixed width: 60.0)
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

  int _experienceLevelSortOrder(String name) {
    final normalized = name.trim().toLowerCase();
    if (normalized.startsWith('beginner')) return 0;
    if (normalized.startsWith('intermediate')) return 1;
    if (normalized.startsWith('experienced')) return 2;
    if (normalized.startsWith('professional')) return 3;
    if (normalized.startsWith('recognized')) return 4;
    return 5;
  }

  String _formatExperienceLevelLabel(String name) {
    final cleaned = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.isEmpty) return cleaned;
    return cleaned.replaceAllMapped(
      RegExp(r'\b([a-zA-Z])([a-zA-Z]*)'),
      (m) => '${m.group(1)!.toUpperCase()}${m.group(2)!.toLowerCase()}',
    );
  }

  Widget _buildCoachExperienceLevelCard() {
    final hasError =
        _validationAttempted &&
        (_experienceLevel == null || _experienceLevel!.isEmpty);

    Widget dropdownContent;
    if (_isLoadingExperienceLevels) {
      dropdownContent = const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 8),
          Text(
            'Loading experience levels...',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ],
      );
    } else if (_experienceLevels.isEmpty) {
      dropdownContent = const Center(
        child: Text(
          'No experience levels available',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      );
    } else {
      dropdownContent = Row(
        children: [
          Expanded(
            child: Text(
              _experienceLevel != null
                  ? _formatExperienceLevelLabel(_experienceLevel!)
                  : 'Select Experience Level',
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: _experienceLevel != null
                    ? FontWeight.w600
                    : FontWeight.w400,
                color: _experienceLevel != null
                    ? const Color(0xFF1E293B)
                    : Colors.grey.shade400,
              ),
            ),
          ),
          const Icon(Icons.arrow_drop_down, color: Colors.black87, size: 20),
        ],
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasError ? Colors.red : AppTheme.white,
              width: hasError ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Experience level dropdown selector
              GestureDetector(
                onTap: () {
                  if (_isLoadingExperienceLevels || _experienceLevels.isEmpty)
                    return;
                  final formattedItems = _experienceLevels
                      .map((level) => _formatExperienceLevelLabel(level.name))
                      .toList();
                  _showOverlayDropdownBottomSheet(
                    context: context,
                    title: 'Select Coach Experience Level',
                    items: formattedItems,
                    currentValue: _experienceLevel != null
                        ? _formatExperienceLevelLabel(_experienceLevel!)
                        : null,
                    onSelect: (selectedItem) {
                      final index = formattedItems.indexOf(selectedItem);
                      setState(() {
                        _experienceLevel = index >= 0
                            ? _experienceLevels[index].name
                            : selectedItem;
                      });
                    },
                  );
                },
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F1F8).withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1.0),
                  ),
                  child: dropdownContent,
                ),
              ),
              const SizedBox(height: 10),

              // Upload Certificate container
              InkWell(
                onTap: _pickCertificateFile,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFCBD5E1),
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.upload,
                        size: 20,
                        color: Color(0xFF11998E),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: RichText(
                            text: const TextSpan(
                              text: 'Upload Certificate',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF11998E),
                              ),
                              children: [
                                TextSpan(
                                  text: ' to validate level',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13,
                                    fontWeight: FontWeight.normal,
                                    color: Color(0xFF11998E),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Display uploaded certificates if any
              if (_certificateFiles.isNotEmpty) ...[
                const SizedBox(height: 10),
                ..._certificateFiles.asMap().entries.map((entry) {
                  final index = entry.key;
                  final file = entry.value;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(9),
                            topRight: Radius.circular(9),
                          ),
                          child: Image.file(
                            File(file.path),
                            width: double.infinity,
                            height: 140,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: double.infinity,
                                height: 100,
                                color: Colors.grey[100],
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.description,
                                      size: 36,
                                      color: Color(0xFF11998E),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'No preview available',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        const Divider(height: 1, color: Color(0xFFE2E8F0)),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  file.name,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF334155),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () {
                                  setState(() {
                                    _certificateFiles.removeAt(index);
                                  });
                                },
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                splashRadius: 18,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
        // Floating label badge "Coach Experience Level *" on top left
        Positioned(
          top: 0,
          left: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
            child: RichText(
              text: const TextSpan(
                text: 'Coach Experience Level',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  color: AppTheme.onboardingActiveNavy,
                  fontWeight: FontWeight.bold,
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
          ),
        ),
      ],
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

  Widget _buildOverlayClubPickerField({
    required String label,
    required Club? selectedClub,
    bool isRequired = false,
    bool hasError = false,
    required VoidCallback? onTap,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: GestureDetector(
            onTap: onTap,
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
                      selectedClub?.clubName ??
                          (_isLoadingAvailableClubs
                              ? 'Loading clubs...'
                              : 'Select Club'),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: selectedClub != null
                            ? FontWeight.w500
                            : FontWeight.normal,
                        color: selectedClub != null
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

  Widget _buildClubsSection() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 14, bottom: 16),
          padding: const EdgeInsets.fromLTRB(10, 24, 10, 10),
          decoration: BoxDecoration(
            gradient: AppTheme.onboardingCardGradientSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white, width: 1.0),
          ),
          child: Column(
            children: [
              ..._clubs.asMap().entries.map((entry) {
                int index = entry.key;
                ClubData club = entry.value;
                return _buildClubCard(index + 1, club, index);
              }),
            ],
          ),
        ),
        // Header Tag: "Clubs" on top left
        Positioned(
          left: 14,
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF1B263B),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white, width: 1.0),
            ),
            child: const Text(
              'Clubs',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
        // Header Action: "+ Add Club" on top right
        Positioned(
          right: 14,
          top: 0,
          child: GestureDetector(
            onTap: _addClub,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF1B263B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white, width: 1.0),
              ),
              child: const Text(
                '+ Add Club',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClubCard(int clubNumber, ClubData club, int clubIndex) {
    final hasClubError = _validationAttempted && club.selectedClub == null;
    final hasSportError =
        _validationAttempted &&
        (club.selectedSport == null || club.selectedSport!.isEmpty);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white, width: 1.0),
            ),
            child: Column(
              children: [
                // Row 1: Club Selection + Sport Type Selection
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildOverlayClubPickerField(
                        label: 'Club',
                        selectedClub: club.selectedClub,
                        isRequired: true,
                        hasError: hasClubError,
                        onTap: _isLoadingAvailableClubs
                            ? null
                            : () async {
                                FocusScope.of(context).unfocus();
                                final selected =
                                    await showModalBottomSheet<Club>(
                                      context: context,
                                      isScrollControlled: true,
                                      backgroundColor: Colors.transparent,
                                      shape: const RoundedRectangleBorder(
                                        borderRadius: BorderRadius.vertical(
                                          top: Radius.circular(24),
                                        ),
                                      ),
                                      builder: (_) => _ClubPickerSheet(
                                        clubs: _availableClubs,
                                        selected: club.selectedClub,
                                      ),
                                    );
                                if (selected != null) {
                                  setState(() => club.selectedClub = selected);
                                }
                              },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildOverlayDropdownField(
                        label: 'Sport Type',
                        value: club.selectedSport,
                        items: _availableSports
                            .map((s) => s.sportsName)
                            .toList(),
                        hint: 'Select Sport',
                        isRequired: true,
                        hasError: hasSportError,
                        onChanged: (val) {
                          setState(() => club.selectedSport = val);
                        },
                      ),
                    ),
                  ],
                ),

                // Service Day & Time Rows
                ...club.serviceDays.asMap().entries.map((entry) {
                  int dayIndex = entry.key;
                  ServiceDayTime serviceDay = entry.value;
                  return _buildServiceDayTimeRow(
                    serviceDay,
                    clubIndex,
                    dayIndex,
                  );
                }),
              ],
            ),
          ),

          // Sub-card Header Pill: "Club N"
          Positioned(
            left: 10,
            top: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF1B263B),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white, width: 0.8),
              ),
              child: Text(
                'Club $clubNumber',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),

          // Sub-card Top Right: "+ Day & Time" (and Trash icon if _clubs.length > 1)
          Positioned(
            right: 10,
            top: 0,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_clubs.length > 1) ...[
                  GestureDetector(
                    onTap: () => _removeClub(clubIndex),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Icon(
                        Icons.delete,
                        color: Colors.white,
                        size: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                GestureDetector(
                  onTap: () => _addServiceDayTime(clubIndex),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      gradient: AppTheme.collapseArrowGradient,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white, width: 0.8),
                    ),
                    child: const Text(
                      '+ Day & Time',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.onboardingActiveNavy,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceDayTimeRow(
    ServiceDayTime serviceDay,
    int clubIndex,
    int dayIndex,
  ) {
    final hasDayError = _validationAttempted && serviceDay.day.trim().isEmpty;
    final hasTimeError =
        _validationAttempted &&
        (serviceDay.startTime == null || serviceDay.endTime == null);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 5,
            child: _buildOverlayDropdownField(
              label: 'Service Day',
              value: serviceDay.day.isNotEmpty &&
                      _clubDays.any((d) =>
                          d.name.toLowerCase() == serviceDay.day.toLowerCase())
                  ? _clubDays
                      .firstWhere((d) =>
                          d.name.toLowerCase() == serviceDay.day.toLowerCase())
                      .name
                  : (serviceDay.day.isNotEmpty
                      ? AppDateUtils.formatDayName(serviceDay.day)
                      : null),
              items: _clubDays.isNotEmpty
                  ? _clubDays.map((d) => d.name).toList()
                  : AppDateUtils.defaultDaysList,
              hint: 'Select Day',
              isRequired: true,
              hasError: hasDayError,
              onChanged: (val) {
                setState(() => serviceDay.day = val ?? '');
              },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 6,
            child: _buildOverlayTimePickerField(
              label: 'Service Time',
              startTime: serviceDay.startTime,
              endTime: serviceDay.endTime,
              isRequired: true,
              hasError: hasTimeError,
              onStartTimeTap: () async {
                final picked = await showAppTimePicker(
                  context: context,
                  initialTime:
                      serviceDay.startTime ??
                      const TimeOfDay(hour: 9, minute: 0),
                );
                if (picked != null && mounted) {
                  setState(() => serviceDay.startTime = picked);
                }
              },
              onEndTimeTap: () async {
                final picked = await showAppTimePicker(
                  context: context,
                  initialTime:
                      serviceDay.endTime ??
                      const TimeOfDay(hour: 18, minute: 0),
                );
                if (picked != null && mounted) {
                  setState(() => serviceDay.endTime = picked);
                }
              },
            ),
          ),
          if (dayIndex > 0) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () => _removeServiceDayTime(clubIndex, dayIndex),
              child: Image.asset(Images.deleteIcon, height: 20, width: 20),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCheckboxCard(
    String label,
    bool value,
    Function(bool) onChanged,
  ) {
    return SameAsSignupCheckbox(
      label: label,
      value: value,
      onChanged: (val) => onChanged(val),
    );
  }

  Widget _buildAddressCheckboxSection() {
    return _buildCheckboxCard(
      'Company Address Is Same As Sign Up Address',
      _companyAddressSameAsSignup,
      (value) async {
        setState(() {
          _companyAddressSameAsSignup = value;
        });
        if (!value) {
          await _prefillAddressFromSignup();
        }
      },
    );
  }

  Widget _buildContactDetailsCheckboxSection() {
    return _buildCheckboxCard(
      'Contact Details Are Same As Sign Up Contact Details',
      _contactDetailsSameAsSignup,
      (value) async {
        setState(() {
          _contactDetailsSameAsSignup = value;
        });
        if (!value) {
          await _prefillContactFromSignup();
        }
      },
    );
  }

  Widget _buildCompanyAddressSection() {
    return CompanyAddressSection(
      address1Controller: _address1Controller,
      address2Controller: _address2Controller,
      cityController: _cityController,
      stateController: _stateController,
      countryController: _countryController,
      zipController: _zipController,
      timeZones: _timeZones,
      selectedTimeZone: _selectedTimeZone,
      timeZonesLoading: _timeZonesLoading,
      onTimeZoneSelected: (tz) => setState(() => _selectedTimeZone = tz),
      address1Validator: (v) {
        if (_companyAddressSameAsSignup) return null;
        return Validators.addressLine(v);
      },
      cityValidator: (v) {
        if (_companyAddressSameAsSignup) return null;
        return (v == null || v.trim().isEmpty) ? 'Please select city' : null;
      },
      zipValidator: (v) {
        if (_companyAddressSameAsSignup) return null;
        return Validators.zipCode(v, field: 'zip code');
      },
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
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                side: BorderSide(color: Colors.grey[300]!, width: 1.5),
                backgroundColor: Colors.grey[50],
              ),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: _isLoading ? null : _submitCoachRegistration,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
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
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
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

  Future<void> _submitCoachRegistration() async {
    setState(() => _validationAttempted = true);
    if (!_formKey.currentState!.validate()) return;
    if (!mounted) return;

    // Validate clubs
    if (_clubs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one club'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    for (int i = 0; i < _clubs.length; i++) {
      final club = _clubs[i];
      if (club.selectedClub == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please select club for Club ${i + 1}'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      if (club.selectedSport == null || club.selectedSport!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please select sport type for Club ${i + 1}'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      for (int j = 0; j < club.serviceDays.length; j++) {
        final sd = club.serviceDays[j];
        if (sd.day.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Please select service day for Club ${i + 1}'),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
        if (sd.startTime == null || sd.endTime == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Please select service start and end time for Club ${i + 1}',
              ),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
      }
    }

    // Validate experience levels (certificates)
    if (_certificateFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload at least one certificate'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (!_companyAddressSameAsSignup) {
      if (_cityController.text.trim().isEmpty ||
          _countryController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select City and Country for company address'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      if (_selectedTimeZone == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please select a valid City and Country to determine Time Zone',
            ),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    _setLoading(true);

    try {
      _log(
        'Submitting coach registration '
        '(users=${_numberOfUsersController.text.trim()}, '
        'clubs=${_clubs.length}, '
        'certificates=${_certificateFiles.length}, '
        'experienceLevel=${_experienceLevel ?? ''})',
      );
      // Extract phone codes from dropdown values
      String? extractPhoneCode(String value) {
        if (value.isEmpty) return null;
        try {
          // Format is "id_phonecode", extract phonecode part
          final parts = value.split('_');
          if (parts.length >= 2) {
            return parts[1]; // Return the phonecode part
          }
        } catch (e) {
          _log('Error extracting phone code: ${_formatError(e)}');
        }
        return null;
      }

      final officePhoneExt = extractPhoneCode(
        _officePhoneCodeController.text.trim(),
      );
      final officePhoneNumber = _officeNumberController.text.trim();
      final mobilePhoneExt = extractPhoneCode(
        _mobilePhoneCodeController.text.trim(),
      );
      final mobilePhoneNumber = _mobileNumberController.text.trim();

      // Transform clubs data to API format
      final clubs = _clubs.map((club) {
        final serviceDays = <CoachServiceDay>[];

        // Validate club selection and sport type
        if (club.selectedClub == null) {
          throw Exception('Please select a club for all club entries');
        }
        if (club.selectedSport == null || club.selectedSport!.trim().isEmpty) {
          throw Exception('Please select a sport type for all clubs');
        }

        // Map service days and times
        for (final serviceDay in club.serviceDays) {
          if (serviceDay.day.isEmpty) {
            throw Exception('Please select a service day for all entries');
          }
          if (serviceDay.startTime == null || serviceDay.endTime == null) {
            throw Exception(
              'Please select start and end time for all service days',
            );
          }

          serviceDays.add(
            CoachServiceDay(
              day: serviceDay.day,
              timeSlotsStart:
                  '${serviceDay.startTime!.hour.toString().padLeft(2, "0")}:${serviceDay.startTime!.minute.toString().padLeft(2, "0")}',
              timeSlotsEnd:
                  '${serviceDay.endTime!.hour.toString().padLeft(2, "0")}:${serviceDay.endTime!.minute.toString().padLeft(2, "0")}',
            ),
          );
        }

        return CoachClub(
          clubId: club.selectedClub!.id.toString(),
          sportType: club.selectedSport!,
          serviceDays: serviceDays,
        );
      }).toList();

      // Build request
      final request = CoachSignupRequest(
        noOfUsers: int.tryParse(_numberOfUsersController.text) ?? 0,
        isAddressIsSameAsUser: _companyAddressSameAsSignup ? 1 : 0,
        addressLine1: _companyAddressSameAsSignup
            ? null
            : _address1Controller.text.trim().isNotEmpty
            ? _address1Controller.text.trim()
            : null,
        addressLine2: _companyAddressSameAsSignup
            ? null
            : _address2Controller.text.trim().isNotEmpty
            ? _address2Controller.text.trim()
            : null,
        city: _companyAddressSameAsSignup
            ? null
            : _cityController.text.trim().isNotEmpty
            ? _cityController.text.trim()
            : null,
        state: _companyAddressSameAsSignup
            ? null
            : _stateController.text.trim().isNotEmpty
            ? _stateController.text.trim()
            : null,
        zipcode: _companyAddressSameAsSignup
            ? null
            : _zipController.text.trim().isNotEmpty
            ? _zipController.text.trim()
            : null,
        country: _companyAddressSameAsSignup
            ? null
            : _countryController.text.trim().isNotEmpty
            ? _countryController.text.trim()
            : null,
        isContactDetailsIsSameUser: _contactDetailsSameAsSignup ? 1 : 0,
        designation: _contactDetailsSameAsSignup
            ? null
            : _designationController.text.trim().isNotEmpty
            ? _designationController.text.trim()
            : null,
        department: _contactDetailsSameAsSignup
            ? null
            : _departmentController.text.trim().isNotEmpty
            ? _departmentController.text.trim()
            : null,
        officePhoneExt: _contactDetailsSameAsSignup
            ? null
            : (officePhoneExt?.isNotEmpty == true ? officePhoneExt : null),
        officePhone: _contactDetailsSameAsSignup
            ? null
            : (officePhoneNumber.isNotEmpty ? officePhoneNumber : null),
        mobilePhoneExt: _contactDetailsSameAsSignup
            ? null
            : (mobilePhoneExt?.isNotEmpty == true ? mobilePhoneExt : null),
        mobilePhone: _contactDetailsSameAsSignup
            ? null
            : (mobilePhoneNumber.isNotEmpty ? mobilePhoneNumber : null),
        companyWebsite: _contactDetailsSameAsSignup
            ? null
            : Validators.normalizeUrl(_websiteController.text),
        timeZone: _companyAddressSameAsSignup
            ? null
            : _selectedTimeZone?.timeZone,
        extraPayload: <String, dynamic>{
          'default_date_format': _dateFormatController.text.trim().isNotEmpty
              ? _dateFormatController.text.trim()
              : null,
          'gender_preference': _genderPreference,
          'language_spoken': _languageSpoken,
          'distance': _distanceController.text.trim().isNotEmpty
              ? _distanceController.text.trim()
              : null,
          'distance_unit': _selectedDistanceUnit != null
              ? (_selectedDistanceUnit!.code.isNotEmpty
                  ? _selectedDistanceUnit!.code.toUpperCase()
                  : _selectedDistanceUnit!.name)
              : null,
          'hourly_session_rate': _hourlyRateController.text.trim().isNotEmpty
              ? _hourlyRateController.text.trim()
              : null,
          'currency': _hourlyRateCurrency,
        }..removeWhere((_, value) => value == null),
        clubs: clubs,
      );

      // Call API
      _log('Calling coach signup API');
      final signupData = await _authRepository.coachSignup(request);
      _log('Coach signup API completed successfully');

      // Persist coach_id for membership plan (getAllCoachClubs, etc.)
      final coachId = signupData['coach_id'];
      if (coachId != null) {
        await StorageService().saveInt(
          'coach_id',
          coachId is int ? coachId : (coachId as num).toInt(),
        );
      }

      // After successful signup, upload experience levels
      for (int i = 0; i < _certificateFiles.length; i++) {
        final file = _certificateFiles[i];
        try {
          _log(
            'Uploading certificate ${i + 1}/${_certificateFiles.length}: ${file.name} '
            '(expLevelName=${_experienceLevel ?? ''})',
          );
          await _authRepository.uploadCoachExperienceLevel(
            expLevelName: _experienceLevel!,
            certificateFile: File(file.path),
          );
          _log('Certificate uploaded successfully: ${file.name}');
        } catch (e) {
          _log('Failed to upload certificate ${file.name}: ${_formatError(e)}');
          // For now, we continue uploading other files even if one fails
          // But we should probably alert the user
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Failed to upload ${file.name}, but registration was successful.',
                ),
                backgroundColor: Colors.orange,
              ),
            );
          }
        }
      }

      if (mounted) {
        await StorageService().saveString('user_role', 'coach');
        await AuthService().updateStoredRegistrationStep('2');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Coach registration successful!'),
            backgroundColor: Colors.green,
          ),
        );

        await StandardIncomePaymentGatewayDialog.show(
          context,
          role: 'coach',
          onNext: () {
            Navigator.of(context).pop(true);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const CommonMembershipPlan(role: 'coach'),
              ),
            );
          },
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        _log('Coach registration failed (API): ${_formatError(e)}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _log('Coach registration failed (unexpected): ${_formatError(e)}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registration failed: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        _setLoading(false);
      }
    }
  }
}

/// Single-select club picker bottom sheet used in coach registration.
class _ClubPickerSheet extends StatefulWidget {
  final List<Club> clubs;
  final Club? selected;

  const _ClubPickerSheet({required this.clubs, this.selected});

  @override
  State<_ClubPickerSheet> createState() => _ClubPickerSheetState();
}

class _ClubPickerSheetState extends State<_ClubPickerSheet> {
  late TextEditingController _searchController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchController.addListener(
      () => setState(
        () => _searchQuery = _searchController.text.trim().toLowerCase(),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Club> get _filtered {
    if (_searchQuery.isEmpty) return widget.clubs;
    return widget.clubs
        .where((c) => c.clubName.toLowerCase().contains(_searchQuery))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Select Club',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.roleChipActiveStart,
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
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search clubs...',
                  hintStyle: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    color: Colors.grey,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 22,
                    color: Color(0xFF475569),
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear,
                            size: 18,
                            color: Colors.grey,
                          ),
                          onPressed: () => _searchController.clear(),
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppTheme.roleChipActiveStart,
                      width: 1.5,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  isDense: true,
                  fillColor: Colors.grey[50],
                  filled: true,
                ),
                style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
              ),
              const SizedBox(height: 8),
              const Divider(color: Color(0xFFE2E8F0)),
              const SizedBox(height: 8),
              Expanded(
                child: _filtered.isEmpty
                    ? Center(
                        child: Text(
                          _searchQuery.isNotEmpty
                              ? 'No clubs matching "$_searchQuery"'
                              : 'No clubs available',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filtered.length,
                        itemBuilder: (context, i) {
                          final club = _filtered[i];
                          final isSelected = widget.selected?.id == club.id;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppTheme.roleChipActiveStart.withValues(
                                      alpha: 0.08,
                                    )
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? AppTheme.roleChipActiveStart
                                    : Colors.grey.shade200,
                                width: 1,
                              ),
                            ),
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              title: Text(
                                club.clubName,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 14,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppTheme.roleChipActiveStart
                                      : Colors.black87,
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
                              onTap: () => Navigator.pop(context, club),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
