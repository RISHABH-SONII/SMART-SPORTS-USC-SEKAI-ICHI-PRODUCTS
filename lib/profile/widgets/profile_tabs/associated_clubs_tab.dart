import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/auth/repository/auth_repository.dart';
import 'package:smart_sports/core/exceptions/api_exception.dart';
import 'package:smart_sports/core/images/images.dart';
import 'package:smart_sports/core/services/storage_service.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/file_utils.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/sub_widgets/profile_company_address_section.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/sub_widgets/profile_contact_details_section.dart';
import 'package:smart_sports/shared/providers/associated_clubs_provider.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/same_as_signup_checkbox.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';
import 'package:smart_sports/shared/widgets/form/time_picker_helper.dart';
import 'package:smart_sports/shared/widgets/snack_bar_utils.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';
import 'package:smart_sports/courts/add_court_schedule/widgets/court_time_picker_sheet.dart';

class AssociatedClubsTab extends ConsumerStatefulWidget {
  final Color roleColor;
  final bool isMobile;
  final bool isEditMode;
  final ValueChanged<bool>? onBlockedScheduleDirtyChanged;

  const AssociatedClubsTab({
    super.key,
    required this.roleColor,
    required this.isMobile,
    this.isEditMode = false,
    this.onBlockedScheduleDirtyChanged,
  });

  @override
  ConsumerState<AssociatedClubsTab> createState() => AssociatedClubsTabState();
}

class AssociatedClubsTabState extends ConsumerState<AssociatedClubsTab> {
  final _formKey = GlobalKey<FormState>();
  final _authRepository = AuthRepository();
  final _imagePicker = ImagePicker();

  bool _initializedFromApi = false;

  // Coach experience
  String _selectedExperienceLevel = '';
  String _certificateUrl = '';
  XFile? _pickedCertificate;
  bool _isUploadingCertificate = false;

  // IDs from API (required in update payload)
  int? _coachId; // coach_id
  int? _userId; // user_id (the logged-in coach's user id)
  int? _addressId; // address_id
  int? _contactDetailsId; // contact_details_id

  // Master data
  bool _isLoadingExperienceLevels = false;
  List<String> _experienceLevels = [];

  bool _isLoadingClubDays = false;
  List<String> _clubDays = [];

  bool _isLoadingClubs = false;
  List<Map<String, dynamic>> _allClubs = []; // {id, name}

  // Coach preferences and limits
  final _noOfUsersController = TextEditingController();

  // Address (from API)
  bool _addressSameAsSignup = false;
  final _address1Controller = TextEditingController();
  final _address2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _zipController = TextEditingController();
  final _countryController = TextEditingController();

  // Contact details (from API)
  bool _contactSameAsSignup = false;
  final _designationController = TextEditingController();
  final _departmentController = TextEditingController();
  final _officePhoneCodeController = TextEditingController();
  final _officePhoneController = TextEditingController();
  final _mobilePhoneCodeController = TextEditingController();
  final _mobilePhoneController = TextEditingController();
  final _dateFormatController = TextEditingController(
    text: AppDateUtils.defaultFormatString,
  );
  String _faxCode = '';
  final _faxController = TextEditingController();
  final _websiteController = TextEditingController();

  final List<_AssociatedClubEditable> _clubs = [];
  final List<_BlockedScheduleEditable> _blockedSchedules = [];

  Timer? _autosaveDebounce;
  final Map<TextEditingController, String> _lastControllerValues = {};

  void _scheduleAutoSave() {
    if (!widget.isEditMode) return;
    _autosaveDebounce?.cancel();
    _autosaveDebounce = Timer(const Duration(milliseconds: 1500), () {
      if (mounted && widget.isEditMode) {
        saveAssociatedClubs(isAutoSave: true);
      }
    });
  }

  void _attachAutoSaveListeners() {
    final controllers = <TextEditingController>[
      _noOfUsersController,
      _address1Controller,
      _address2Controller,
      _cityController,
      _stateController,
      _zipController,
      _countryController,
      _designationController,
      _departmentController,
      _officePhoneCodeController,
      _officePhoneController,
      _mobilePhoneCodeController,
      _mobilePhoneController,
      _dateFormatController,
      _faxController,
      _websiteController,
      ..._clubs.map((c) => c.sportTypeController),
    ];

    for (final c in controllers) {
      if (!_lastControllerValues.containsKey(c)) {
        _lastControllerValues[c] = c.text;
        c.addListener(() {
          if (!widget.isEditMode) return;
          final currentText = c.text;
          if (_lastControllerValues[c] != currentText) {
            _lastControllerValues[c] = currentText;
            _scheduleAutoSave();
          }
        });
      }
    }
  }

  void resetToApi() {
    setState(() {
      _initializedFromApi = false;
      _selectedExperienceLevel = '';
      _certificateUrl = '';
      _pickedCertificate = null;
      _noOfUsersController.clear();
      _addressSameAsSignup = false;
      _contactSameAsSignup = false;
      _address1Controller.clear();
      _address2Controller.clear();
      _cityController.clear();
      _stateController.clear();
      _zipController.clear();
      _countryController.clear();
      _designationController.clear();
      _departmentController.clear();
      _officePhoneCodeController.clear();
      _officePhoneController.clear();
      _mobilePhoneCodeController.clear();
      _mobilePhoneController.clear();
      _dateFormatController.clear();
      _faxCode = '';
      _faxController.clear();
      _websiteController.clear();
      _clubs.clear();
      _blockedSchedules.clear();
      _lastControllerValues.clear();
    });
    ref.invalidate(associatedClubsProvider);
  }

  @override
  void dispose() {
    _autosaveDebounce?.cancel();
    _noOfUsersController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _zipController.dispose();
    _countryController.dispose();
    _designationController.dispose();
    _departmentController.dispose();
    _officePhoneCodeController.dispose();
    _officePhoneController.dispose();
    _mobilePhoneCodeController.dispose();
    _mobilePhoneController.dispose();
    _dateFormatController.dispose();
    _faxController.dispose();
    _websiteController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadMasterData();
    _fetchCoachAvailabilityBlocks();
  }

  Future<void> _loadMasterData() async {
    // Experience levels (for dropdown)
    setState(() => _isLoadingExperienceLevels = true);
    try {
      final resp = await _authRepository.getCoachExperienceLevels(
        perPage: 100,
        orderBy: 'id|ASC',
        isActive: 1,
      );
      final levels =
          resp.data.data
              .map((e) => e.name)
              .where((s) => s.trim().isNotEmpty)
              .toSet()
              .toList()
            ..sort();
      if (mounted) setState(() => _experienceLevels = levels);
    } catch (_) {
      // keep empty; UI still shows selected value if present
    } finally {
      if (mounted) setState(() => _isLoadingExperienceLevels = false);
    }

    // Club days (for service day dropdown)
    setState(() => _isLoadingClubDays = true);
    try {
      final resp = await _authRepository.getClubDays(
        perPage: 1000,
        orderBy: 'id|ASC',
        isActive: 1,
        page: 1,
      );
      final days = AppDateUtils.sortDayNames(
        resp.data.data.map((d) => d.name).where((s) => s.trim().isNotEmpty),
      );
      if (mounted) setState(() => _clubDays = days);
    } catch (_) {
      // keep fallback list
    } finally {
      if (mounted) setState(() => _isLoadingClubDays = false);
    }

    // Clubs list (for picker)
    setState(() => _isLoadingClubs = true);
    try {
      final resp = await _authRepository.getAllClubList();
      final list = resp.data
          .map((c) => {'id': c.id, 'name': c.clubName})
          .where(
            (m) =>
                (m['id'] is int) &&
                (m['name']?.toString().trim().isNotEmpty ?? false),
          )
          .toList();
      if (mounted) setState(() => _allClubs = list);
    } catch (_) {
      // ok
    } finally {
      if (mounted) setState(() => _isLoadingClubs = false);
    }
  }

  void _populateFromApi(Map<String, dynamic> payload) {
    if (_initializedFromApi) return;
    _initializedFromApi = true;

    // IDs needed for update payload
    _coachId =
        _parseIntField(payload, ['coach_id', 'id']) ??
        _parseIntField(
          payload['coach_details'] is Map
              ? Map<String, dynamic>.from(payload['coach_details'] as Map)
              : {},
          ['coach_id', 'id'],
        ) ??
        _parseIntField(
          payload['coach_experience'] is Map
              ? Map<String, dynamic>.from(payload['coach_experience'] as Map)
              : {},
          ['coach_id'],
        );

    if (_coachId == null &&
        payload['associated_clubs'] is List &&
        (payload['associated_clubs'] as List).isNotEmpty) {
      for (final club in payload['associated_clubs'] as List) {
        if (club is Map) {
          final cid = _parseIntField(Map<String, dynamic>.from(club), [
            'coach_id',
          ]);
          if (cid != null) {
            _coachId = cid;
            break;
          }
        }
      }
    }

    _userId =
        _parseIntField(payload, ['user_id']) ??
        _parseIntField(
          payload['user'] is Map
              ? Map<String, dynamic>.from(payload['user'] as Map)
              : {},
          ['id', 'user_id'],
        );

    if (_userId == null &&
        payload['associated_clubs'] is List &&
        (payload['associated_clubs'] as List).isNotEmpty) {
      for (final club in payload['associated_clubs'] as List) {
        if (club is Map) {
          final uid = _parseIntField(Map<String, dynamic>.from(club), [
            'user_id',
          ]);
          if (uid != null) {
            _userId = uid;
            break;
          }
        }
      }
    }

    _addressId =
        _parseIntField(payload, ['address_id']) ??
        _parseIntField(
          payload['address'] is Map
              ? Map<String, dynamic>.from(payload['address'] as Map)
              : {},
          ['id', 'address_id'],
        );

    _contactDetailsId =
        _parseIntField(payload, ['contact_details_id']) ??
        _parseIntField(
          payload['contact_details'] is Map
              ? Map<String, dynamic>.from(payload['contact_details'] as Map)
              : {},
          ['id', 'contact_details_id'],
        );

    // Coach experience
    final exp = (payload['coach_experience'] is Map)
        ? Map<String, dynamic>.from(payload['coach_experience'] as Map)
        : <String, dynamic>{};
    _selectedExperienceLevel = (exp['exp_level_name'] ?? '').toString();
    _certificateUrl = (exp['certi_filename'] ?? '').toString();

    final n = payload['no_of_users'];
    _noOfUsersController.text =
        ((n is num) ? n.toInt() : int.tryParse('$n') ?? 0).toString();

    // Address
    final address = (payload['address'] is Map)
        ? Map<String, dynamic>.from(payload['address'] as Map)
        : <String, dynamic>{};
    _addressSameAsSignup = (address['is_address_is_same_as_user'] == 1);
    _address1Controller.text = (address['address_line_1'] ?? '').toString();
    _address2Controller.text = (address['address_line_2'] ?? '').toString();
    _cityController.text = (address['city'] ?? '').toString();
    _stateController.text = (address['state'] ?? '').toString();
    _countryController.text = (address['country'] ?? '').toString();
    _zipController.text = (address['zip_code'] ?? '').toString();

    // Contact details
    final contact = (payload['contact_details'] is Map)
        ? Map<String, dynamic>.from(payload['contact_details'] as Map)
        : <String, dynamic>{};
    _contactSameAsSignup = (contact['is_contact_details_is_same_user'] == 1);
    _designationController.text = (contact['designation'] ?? '').toString();
    _departmentController.text = (contact['department'] ?? '').toString();
    _officePhoneCodeController.text = (contact['office_phone_ext'] ?? '')
        .toString();
    _officePhoneController.text = (contact['office_phone'] ?? '').toString();
    _mobilePhoneCodeController.text = (contact['mobile_phone_ext'] ?? '')
        .toString();
    _mobilePhoneController.text = (contact['mobile_phone'] ?? '').toString();
    _faxCode = (contact['fax_code_ext'] ?? '').toString();
    _faxController.text = (contact['fax_number'] ?? '').toString();
    _websiteController.text = (contact['company_website'] ?? '').toString();
    final dFmt = (contact['date_format'] ?? payload['date_format'] ?? '')
        .toString();
    _dateFormatController.text = dFmt.isNotEmpty
        ? dFmt
        : AppDateUtils.defaultFormatString;

    // Associated clubs
    _clubs.clear();
    final clubs = payload['associated_clubs'];
    if (clubs is List) {
      for (final raw in clubs) {
        if (raw is! Map) continue;
        final m = Map<String, dynamic>.from(raw);
        final club = _AssociatedClubEditable.fromApi(m);
        _clubs.add(club);
      }
    }

    // Ensure we always have at least one club card to match UX screenshot
    if (_clubs.isEmpty) {
      _clubs.add(_AssociatedClubEditable.blank(dayFallback: _clubDays));
    }

    // Blocked schedules (fetched via coach-availability/blocks API)
    _fetchCoachAvailabilityBlocks();

    _attachAutoSaveListeners();
  }

  /// Parses an int from [data] checking each key in [keys] in order.
  int? _parseIntField(Map<String, dynamic> data, List<String> keys) {
    for (final k in keys) {
      final v = data[k];
      if (v is num) return v.toInt();
      if (v is String) return int.tryParse(v);
    }
    return null;
  }

  Future<void> _pickCertificate() async {
    if (!widget.isEditMode) return;
    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (file == null) return;
      final isValidSize = await FileUtils.validateFileSize(file);
      if (!isValidSize) {
        if (mounted) {
          SnackBarUtils.showWarning(
            context,
            message: 'File size exceeds 2MB. Please select a smaller image.',
          );
        }
        return;
      }
      if (mounted) {
        setState(() => _pickedCertificate = file);
        _scheduleAutoSave();
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          message: 'Failed to pick file: ${e.toString()}',
        );
      }
    }
  }

  Future<void> _showClubPicker(_AssociatedClubEditable club) async {
    if (!widget.isEditMode) return;
    if (_allClubs.isEmpty) {
      SnackBarUtils.showWarning(
        context,
        message: 'Clubs list is not available right now.',
      );
      return;
    }

    final search = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final q = search.text.trim().toLowerCase();
            final filtered = q.isEmpty
                ? _allClubs
                : _allClubs
                      .where(
                        (c) => c['name'].toString().toLowerCase().contains(q),
                      )
                      .toList();
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 12,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 12,
                ),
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
                    const SizedBox(height: 12),
                    TextField(
                      controller: search,
                      decoration: InputDecoration(
                        hintText: 'Search clubs...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onChanged: (_) => setModalState(() {}),
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            Divider(height: 1, color: Colors.grey.shade200),
                        itemBuilder: (_, i) {
                          final c = filtered[i];
                          return ListTile(
                            title: Text(c['name'].toString()),
                            onTap: () {
                              setState(() {
                                club.clubId = c['id'] as int;
                                club.clubName = c['name'].toString();
                              });
                              _scheduleAutoSave();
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
      },
    );
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<bool> saveAssociatedClubs({bool isAutoSave = false}) async {
    if (!widget.isEditMode) return true;

    final isFormValid = _formKey.currentState?.validate() ?? true;

    bool addressSectionInvalid = false;
    if (!_addressSameAsSignup) {
      if (_address1Controller.text.trim().isEmpty ||
          _cityController.text.trim().isEmpty ||
          _zipController.text.trim().isEmpty) {
        addressSectionInvalid = true;
      }
    }

    bool contactSectionInvalid = false;
    if (!_contactSameAsSignup) {
      if (_mobilePhoneController.text.trim().isEmpty) {
        contactSectionInvalid = true;
      }
    }

    if (!isFormValid || addressSectionInvalid || contactSectionInvalid) {
      if (mounted) {
        _formKey.currentState?.validate();
        SnackBarUtils.showWarning(
          context,
          message: 'Please fill all the required details',
        );
      }
      return false;
    }

    final noOfUsers = int.tryParse(_noOfUsersController.text.trim());
    if (noOfUsers == null || noOfUsers < 1) {
      if (!isAutoSave && mounted) {
        SnackBarUtils.showWarning(
          context,
          message: 'Please enter a valid number of users (minimum 1).',
        );
      }
      return false;
    }

    // Upload certificate if user picked a new one.
    if (_pickedCertificate != null &&
        _selectedExperienceLevel.trim().isNotEmpty &&
        !_isUploadingCertificate) {
      setState(() => _isUploadingCertificate = true);
      try {
        await _authRepository.uploadCoachExperienceLevel(
          expLevelName: _selectedExperienceLevel.trim(),
          certificateFile: File(_pickedCertificate!.path),
        );
        _pickedCertificate = null;
      } catch (e) {
        if (!isAutoSave && mounted) {
          SnackBarUtils.showError(
            context,
            message: 'Failed to upload certificate: ${e.toString()}',
          );
        }
        setState(() => _isUploadingCertificate = false);
        return false;
      } finally {
        if (mounted) setState(() => _isUploadingCertificate = false);
      }
    }

    final authState = ref.read(authStateProvider);
    final currentUserId =
        _userId ?? authState.user?.id ?? authState.signInResponse?.user.id;
    var currentCoachId = _coachId;
    if (currentCoachId == null) {
      currentCoachId = await StorageService().getInt('coach_id');
    }
    final currentAddressId =
        _addressId ?? authState.signInResponse?.user.addressId;
    final currentContactDetailsId =
        _contactDetailsId ?? authState.signInResponse?.user.contactDetailsId;

    final body = <String, dynamic>{
      'exp_level_name': _selectedExperienceLevel.trim(),
      'no_of_users': noOfUsers,
      if (currentCoachId != null) 'coach_id': currentCoachId,
      if (currentAddressId != null) 'address_id': currentAddressId,
      if (currentContactDetailsId != null)
        'contact_details_id': currentContactDetailsId,
      'associated_clubs': _clubs
          .where((c) => c.clubId != null)
          .map((c) => c.toApiPayload(_formatTime, userId: currentUserId))
          .toList(),
      'is_address_same_as_user': _addressSameAsSignup ? 1 : 0,
      'is_contact_same_as_user': _contactSameAsSignup ? 1 : 0,
      // Address fields (sent even when same-as-signup so server can read them)
      'city': _cityController.text.trim(),
      'state': _stateController.text.trim(),
      'zip_code': _zipController.text.trim(),
      'country': _countryController.text.trim(),
      if (!_addressSameAsSignup) ...{
        'address_line_1': _address1Controller.text.trim(),
        'address_line_2': _address2Controller.text.trim(),
      },
      // Contact fields
      if (!_contactSameAsSignup) ...{
        'designation': _designationController.text.trim(),
        'department': _departmentController.text.trim(),
        'office_phone_ext': _officePhoneCodeController.text.trim(),
        'office_phone': _officePhoneController.text.trim(),
        'mobile_phone_ext': _mobilePhoneCodeController.text.trim(),
        'mobile_phone': _mobilePhoneController.text.trim(),
        if (_faxCode.trim().isNotEmpty) 'fax_code_ext': _faxCode.trim(),
        if (_faxController.text.trim().isNotEmpty)
          'fax_number': _faxController.text.trim(),
        if (_websiteController.text.trim().isNotEmpty)
          'company_website': _websiteController.text.trim(),
        'date_format': _dateFormatController.text.trim().isNotEmpty
            ? _dateFormatController.text.trim()
            : AppDateUtils.defaultFormatString,
      },
      // Timezone
      'time_zone': DateTime.now().timeZoneName.isNotEmpty
          ? DateTime.now().timeZoneName
          : 'UTC',
    }..removeWhere((_, value) => value == null);

    try {
      final authService = ref.read(authServiceProvider);
      final res = await authService.updateAssociatedClubs(body);
      ref.invalidate(associatedClubsProvider);

      if (mounted) {
        final msg =
            (res['message'] != null &&
                res['message'].toString().trim().isNotEmpty)
            ? res['message'].toString().trim()
            : 'Associated clubs updated successfully';
        SnackBarUtils.showSuccess(context, message: msg);
      }
      return true;
    } on ApiException catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, message: e.message);
      }
      return false;
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          message: 'Failed to save: ${e.toString()}',
        );
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(associatedClubsProvider);

    return asyncData.when(
      loading: () =>
          const Center(child: ThemeRotatingLoader(size: 48, strokeWidth: 4.5)),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 44, color: Colors.red),
              const SizedBox(height: 12),
              const Text('Failed to load associated clubs'),
              const SizedBox(height: 8),
              Text(
                e.toString(),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[700]),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => ref.invalidate(associatedClubsProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (raw) {
        final root = Map<String, dynamic>.from(raw);
        final dataNode = root['data'];
        final payload = (dataNode is Map)
            ? Map<String, dynamic>.from(dataNode)
            : (root['success'] == true && dataNode == null)
            ? root
            : <String, dynamic>{};

        _populateFromApi(payload);

        final dropdownItems = <String>{
          ..._experienceLevels,
          if (_selectedExperienceLevel.trim().isNotEmpty)
            _selectedExperienceLevel.trim(),
        }.toList()..sort();

        final daysItems = _clubDays.isNotEmpty
            ? _clubDays
            : AppDateUtils.defaultDaysList;

        return SafeArea(
          top: false,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 16, bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Coach Details Card ──────────────────────────────────────
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      margin: const EdgeInsets.fromLTRB(0, 14, 0, 16),
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                      decoration: BoxDecoration(
                        gradient: AppTheme.onboardingCardGradientSoft,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white, width: 1.0),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Experience Level
                          _buildExperienceLevelField(dropdownItems),
                          const SizedBox(height: 14),

                          // Number Of Users
                          RoundedTextField(
                            controller: _noOfUsersController,
                            label: 'Number Of Users',
                            hint: 'Number of users',
                            isRequired: true,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            enabled: widget.isEditMode,
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Please enter number of users';
                              }
                              final n = int.tryParse(v.trim());
                              if (n == null || n < 1)
                                return 'Please enter at least 1';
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
                          const SizedBox(height: 16),

                          // Address Same as Signup
                          SameAsSignupCheckbox(
                            label: 'Company Address Is Same As Sign Up Address',
                            value: _addressSameAsSignup,
                            onChanged: (v) {
                              if (widget.isEditMode) {
                                setState(() => _addressSameAsSignup = v);
                                if (!v) {
                                  WidgetsBinding.instance.addPostFrameCallback((
                                    _,
                                  ) {
                                    if (mounted) {
                                      _formKey.currentState?.validate();
                                      if (_address1Controller.text
                                              .trim()
                                              .isEmpty ||
                                          _cityController.text.trim().isEmpty ||
                                          _zipController.text.trim().isEmpty) {
                                        SnackBarUtils.showWarning(
                                          context,
                                          message:
                                              'Please fill all the required details',
                                        );
                                      }
                                    }
                                  });
                                } else {
                                  _scheduleAutoSave();
                                }
                              }
                            },
                          ),
                          if (!_addressSameAsSignup) ...[
                            const SizedBox(height: 12),
                            ProfileCompanyAddressSection(
                              address1Controller: _address1Controller,
                              address2Controller: _address2Controller,
                              cityController: _cityController,
                              stateController: _stateController,
                              countryController: _countryController,
                              zipController: _zipController,
                              showTimeZone: false,
                              showSectionHeader: false,
                              skipValidation: () => _addressSameAsSignup,
                              onChanged: _scheduleAutoSave,
                            ),
                          ],
                          const SizedBox(height: 16),

                          // Contact Same as Signup
                          SameAsSignupCheckbox(
                            label:
                                'Contact Details Are Same As Sign Up Contact Details',
                            value: _contactSameAsSignup,
                            onChanged: (v) {
                              if (widget.isEditMode) {
                                setState(() => _contactSameAsSignup = v);
                                if (!v) {
                                  WidgetsBinding.instance.addPostFrameCallback((
                                    _,
                                  ) {
                                    if (mounted) {
                                      _formKey.currentState?.validate();
                                      if (_mobilePhoneController.text
                                          .trim()
                                          .isEmpty) {
                                        SnackBarUtils.showWarning(
                                          context,
                                          message:
                                              'Please fill all the required details',
                                        );
                                      }
                                    }
                                  });
                                } else {
                                  _scheduleAutoSave();
                                }
                              }
                            },
                          ),
                          if (!_contactSameAsSignup) ...[
                            const SizedBox(height: 12),
                            ProfileContactDetailsSection(
                              isFromProfile: true,
                              designationController: _designationController,
                              departmentController: _departmentController,
                              officePhoneCodeController:
                                  _officePhoneCodeController,
                              officeNumberController: _officePhoneController,
                              mobilePhoneCodeController:
                                  _mobilePhoneCodeController,
                              mobileNumberController: _mobilePhoneController,
                              websiteController: _websiteController,
                              dateFormatController: _dateFormatController,
                              showSectionHeader: false,
                              skipValidation: () => _contactSameAsSignup,
                              onChanged: _scheduleAutoSave,
                            ),
                          ],
                        ],
                      ),
                    ),
                    // Header Badge: "Coach Details"
                    Positioned(
                      left: 10,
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

                // ── Clubs Section ──────────────────────────────────────────
                _buildClubsSection(daysItems),

                // ── My Blocked Schedule Section ─────────────────────────────
                _buildBlockedScheduleSection(),

                if (_isUploadingCertificate)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: ThemeRotatingLoader(size: 16, strokeWidth: 2),
                        ),
                        SizedBox(width: 12),
                        Text('Uploading certificate...'),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        );
      },
    );
  }

  // ── Helper: Experience Level Field ─────────────────────────────────────────
  Widget _buildExperienceLevelField(List<String> dropdownItems) {
    Widget dropdownContent;
    if (_isLoadingExperienceLevels) {
      dropdownContent = const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ThemeRotatingLoader(size: 14, strokeWidth: 2),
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
    } else if (dropdownItems.isEmpty) {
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
      final current = _selectedExperienceLevel.trim().isNotEmpty
          ? _selectedExperienceLevel.trim()
          : null;
      dropdownContent = Row(
        children: [
          Expanded(
            child: Text(
              current ?? 'Select experience level',
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: current != null ? FontWeight.w600 : FontWeight.w400,
                color: current != null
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
            gradient: AppTheme.collapseArrowGradient,
            // color: Colors.white.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.white, width: 1.0),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                onTap: () {
                  if (!widget.isEditMode ||
                      _isLoadingExperienceLevels ||
                      dropdownItems.isEmpty)
                    return;
                  _showBottomSheetDropdown(
                    context: context,
                    title: 'Select Coach Experience Level',
                    items: dropdownItems,
                    currentValue: _selectedExperienceLevel.trim().isNotEmpty
                        ? _selectedExperienceLevel
                        : null,
                    onSelect: (item) {
                      setState(() => _selectedExperienceLevel = item);
                      _scheduleAutoSave();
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
              _buildCertificateBlock(),
              const SizedBox(height: 10),
              // Upload Certificate
              InkWell(
                onTap: widget.isEditMode ? _pickCertificate : null,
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
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.upload,
                        size: 20,
                        color: AppTheme.courtActiveTrack,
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
                                color: AppTheme.courtActiveTrack,
                              ),
                              children: [
                                TextSpan(
                                  text: ' to validate level',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13,
                                    fontWeight: FontWeight.normal,
                                    color: AppTheme.courtActiveTrack,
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
            ],
          ),
        ),
        // Header badge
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
            child: const Text(
              'Experience Level *',
              style: TextStyle(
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

  // ── Helper: Certificate preview (compact) ─────────────────────────────────
  Widget _buildCertificateBlock() {
    final hasPicked = _pickedCertificate != null;
    final hasUrl = _certificateUrl.trim().isNotEmpty;
    if (!hasPicked && !hasUrl) return const SizedBox.shrink();

    Widget preview;
    if (hasPicked) {
      preview = Image.file(
        File(_pickedCertificate!.path),
        height: 140,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    } else {
      preview = Image.network(
        _certificateUrl,
        height: 140,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          height: 140,
          alignment: Alignment.center,
          color: Colors.grey.shade100,
          child: const Text(
            'Failed to load certificate preview',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(4),
      child: ClipRRect(borderRadius: BorderRadius.circular(10), child: preview),
    );
  }

  // ── Helper: Overlay dropdown field (like coach reg form) ────────────────────
  Widget _buildOverlayDropdownField({
    required String label,
    required String? value,
    required List<String> items,
    String hint = 'Select',
    bool isRequired = false,
    bool enabled = true,
    required Function(String?) onChanged,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: GestureDetector(
            onTap: () {
              if (!enabled) return;
              _showBottomSheetDropdown(
                context: context,
                title: 'Select $label',
                items: items,
                currentValue: value,
                onSelect: (item) => onChanged(item),
              );
            },
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: enabled ? 0.5 : 0.3),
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

  // ── Helper: Segmented field (label badge | input | suffix dropdown) ─────────
  Widget _buildSegmentedField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required Widget suffixDropdown,
    bool enabled = true,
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
                  enabled: enabled,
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

  // ── Helper: Bottom sheet dropdown ──────────────────────────────────────────
  void _showBottomSheetDropdown({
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
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (_, index) {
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

  Widget _buildClubsSection(List<String> dayItems) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(0, 14, 0, 16),
          padding: const EdgeInsets.fromLTRB(10, 24, 10, 10),
          decoration: BoxDecoration(
            gradient: AppTheme.onboardingCardGradientSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white, width: 1.0),
          ),
          child: Column(
            children: [
              if (_isLoadingClubs || _isLoadingClubDays)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      const ThemeRotatingLoader(size: 14, strokeWidth: 2),
                      const SizedBox(width: 8),
                      Text(
                        _isLoadingClubs
                            ? 'Loading clubs list...'
                            : 'Loading club days...',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ..._clubs.asMap().entries.map((entry) {
                final idx = entry.key;
                final club = entry.value;
                return _buildClubCard(idx + 1, club, idx, dayItems);
              }),
            ],
          ),
        ),
        // Header Badge: "Clubs"
        Positioned(
          left: 10,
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
        // Header Action: "+ Add Club"
        if (widget.isEditMode)
          Positioned(
            right: 10,
            top: 0,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _clubs.add(
                    _AssociatedClubEditable.blank(dayFallback: _clubDays),
                  );
                  _attachAutoSaveListeners();
                });
                _scheduleAutoSave();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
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

  Widget _buildClubCard(
    int clubNumber,
    _AssociatedClubEditable club,
    int clubIndex,
    List<String> dayItems,
  ) {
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
                // Row 1: Club Picker + Sport Type
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildOverlayClubPickerField(club)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildOverlayDropdownField(
                        label: 'Sport Type',
                        value: club.sportTypeController.text.trim().isNotEmpty
                            ? club.sportTypeController.text.trim()
                            : null,
                        items: const [
                          'Cricket',
                          'Football',
                          'Basketball',
                          'Tennis',
                          'Badminton',
                          'Hockey',
                          'Volleyball',
                          'Swimming',
                          'Athletics',
                          'Other',
                        ],
                        hint: 'Select sport',
                        isRequired: true,
                        enabled: widget.isEditMode,
                        onChanged: (val) {
                          setState(
                            () => club.sportTypeController.text = val ?? '',
                          );
                          _scheduleAutoSave();
                        },
                      ),
                    ),
                  ],
                ),

                // Service Day rows
                ...club.serviceDays.asMap().entries.map((entry) {
                  final dayIndex = entry.key;
                  final sd = entry.value;
                  return _buildServiceDayRow(club, dayIndex, sd, dayItems);
                }),
              ],
            ),
          ),

          // Sub-card Badge: "Club N"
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

          // Sub-card Top Right: "+ Day & Time" and delete
          Positioned(
            right: 10,
            top: 0,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.isEditMode && _clubs.length > 1) ...[
                  GestureDetector(
                    onTap: () {
                      setState(() => _clubs.removeAt(clubIndex));
                      _scheduleAutoSave();
                    },
                    child: Image.asset(
                      Images.deleteIcon,
                      height: 20,
                      width: 20,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (widget.isEditMode)
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        club.serviceDays.add(
                          _ServiceDayEditable.blank(dayFallback: _clubDays),
                        );
                      });
                      _scheduleAutoSave();
                    },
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

  Widget _buildOverlayClubPickerField(_AssociatedClubEditable club) {
    final display = club.clubName.trim().isNotEmpty
        ? club.clubName
        : (club.clubId != null ? 'Club #${club.clubId}' : null);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: GestureDetector(
            onTap: widget.isEditMode
                ? () {
                    FocusScope.of(context).unfocus();
                    _showClubPicker(club);
                  }
                : null,
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(
                  alpha: widget.isEditMode ? 0.5 : 0.3,
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.white, width: 1.0),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      display ??
                          (_isLoadingClubs
                              ? 'Loading clubs...'
                              : 'Select Club'),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: display != null
                            ? FontWeight.w500
                            : FontWeight.normal,
                        color: display != null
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
            child: const Text(
              'Club *',
              style: TextStyle(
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

  Widget _buildServiceDayRow(
    _AssociatedClubEditable club,
    int index,
    _ServiceDayEditable sd,
    List<String> dayItems,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Day dropdown
          Expanded(
            child: _buildOverlayDropdownField(
              label: 'Service Days',
              value: dayItems.contains(sd.day) ? sd.day : null,
              items: dayItems.isNotEmpty
                  ? dayItems
                  : const [
                      'Monday',
                      'Tuesday',
                      'Wednesday',
                      'Thursday',
                      'Friday',
                      'Saturday',
                      'Sunday',
                    ],
              hint: 'Select day',
              isRequired: true,
              enabled: widget.isEditMode,
              onChanged: (val) {
                setState(() => sd.day = val ?? '');
                _scheduleAutoSave();
              },
            ),
          ),
          const SizedBox(width: 8),
          // Time picker
          Expanded(
            child: _buildOverlayTimePickerField(
              label: 'Service Time',
              startTime: sd.startTime,
              endTime: sd.endTime,
              isRequired: true,
              enabled: widget.isEditMode,
              onStartTimeTap: () async {
                final picked = await showAppTimePicker(
                  context: context,
                  initialTime: sd.startTime,
                );
                if (picked != null && mounted) {
                  setState(() => sd.startTime = picked);
                  _scheduleAutoSave();
                }
              },
              onEndTimeTap: () async {
                final picked = await showAppTimePicker(
                  context: context,
                  initialTime: sd.endTime,
                );
                if (picked != null && mounted) {
                  setState(() => sd.endTime = picked);
                  _scheduleAutoSave();
                }
              },
            ),
          ),
          // Delete row button
          if (widget.isEditMode && index > 0) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () {
                setState(() => club.serviceDays.removeAt(index));
                _scheduleAutoSave();
              },
              child: Image.asset(Images.deleteIcon, height: 20, width: 20),
            ),
          ],
        ],
      ),
    );
  }

  // ── Helper: Overlay time picker field (like coach reg form) ─────────────────
  Widget _buildOverlayTimePickerField({
    required String label,
    required TimeOfDay startTime,
    required TimeOfDay endTime,
    bool isRequired = false,
    bool enabled = true,
    required VoidCallback onStartTimeTap,
    required VoidCallback onEndTimeTap,
  }) {
    String fmt(TimeOfDay t) {
      final h = t.hour.toString().padLeft(2, '0');
      final m = t.minute.toString().padLeft(2, '0');
      return '$h : $m';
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
              left: 6,
              right: 6,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: enabled ? 0.5 : 0.3),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.white, width: 1.0),
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: enabled ? onStartTimeTap : null,
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Text(
                        fmt(startTime),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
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
                  child: const Icon(
                    Icons.arrow_forward,
                    color: Colors.white,
                    size: 10,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: InkWell(
                    onTap: enabled ? onEndTimeTap : null,
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Text(
                        fmt(endTime),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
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

  // ── Blocked Schedule Handlers ──────────────────────────────────────────────
  bool _isLoadingBlockedSchedules = false;

  Future<void> _fetchCoachAvailabilityBlocks() async {
    try {
      if (mounted) setState(() => _isLoadingBlockedSchedules = true);
      final authService = ref.read(authServiceProvider);
      final res = await authService.getCoachAvailabilityBlocks();

      debugPrint('getCoachAvailabilityBlocks response: $res');

      final root = Map<String, dynamic>.from(res);
      final rawData = root['data'];

      if (rawData is List && mounted) {
        final newSchedules = <_BlockedScheduleEditable>[];
        for (final item in rawData) {
          if (item is Map) {
            newSchedules.add(
              _BlockedScheduleEditable.fromApi(Map<String, dynamic>.from(item)),
            );
          }
        }
        setState(() {
          _blockedSchedules.clear();
          _blockedSchedules.addAll(newSchedules);
        });
        _notifyDirtyState();
      }
    } catch (e) {
      debugPrint('Error calling getCoachAvailabilityBlocks: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingBlockedSchedules = false);
        _notifyDirtyState();
      }
    }
  }

  int _slotTimeToMinutes(String t) {
    final parts = t.split(':');
    if (parts.length < 2) return 0;
    return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
  }

  String _slotAddMinutes(String t, int addM) {
    final m = (_slotTimeToMinutes(t) + addM).clamp(0, 1440);
    final h = m ~/ 60;
    final mins = m % 60;
    return '${h.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}';
  }

  bool get _hasAnyUnsavedBlockedSchedule {
    return _blockedSchedules.any(
      (s) => s.timeSlots.any((slot) => slot.id == null),
    );
  }

  void _notifyDirtyState() {
    widget.onBlockedScheduleDirtyChanged?.call(_hasAnyUnsavedBlockedSchedule);
  }

  Future<bool> saveBlockedSchedules() async {
    return await _saveAllUnsavedSchedules();
  }

  Future<bool> _saveAllUnsavedSchedules() async {
    final unsaved = _blockedSchedules
        .where((s) => s.timeSlots.any((slot) => slot.id == null))
        .toList();
    if (unsaved.isEmpty) {
      _notifyDirtyState();
      return true;
    }

    bool allOk = true;
    for (int i = 0; i < unsaved.length; i++) {
      final schedule = unsaved[i];
      final isLast = i == unsaved.length - 1;
      final ok = await _saveBlockedSchedule(schedule, refreshAfter: isLast);
      if (!ok) {
        allOk = false;
        await _fetchCoachAvailabilityBlocks();
        break;
      }
    }
    _notifyDirtyState();
    return allOk;
  }

  Future<bool> _saveBlockedSchedule(
    _BlockedScheduleEditable schedule, {
    bool refreshAfter = true,
  }) async {
    final newSlots = schedule.timeSlots.where((s) => s.id == null).toList();
    if (newSlots.isEmpty) {
      return true;
    }

    final incomplete = newSlots.any(
      (s) => s.fromTime.trim().isEmpty || s.toTime.trim().isEmpty,
    );
    if (incomplete) {
      if (mounted) {
        SnackBarUtils.showWarning(
          context,
          message: 'Please select both From Time and To Time for all new slots.',
        );
      }
      return false;
    }

    setState(() => schedule.isSaving = true);

    try {
      final success = await _callBlockCoachAvailabilityApi(
        schedule,
        refreshAfter: refreshAfter,
      );
      if (success && mounted) {
        setState(() {
          schedule.hasChanges = false;
          schedule.isSaving = false;
        });
        if (refreshAfter) {
          SnackBarUtils.showSuccess(
            context,
            message: 'Blocked schedule saved successfully!',
          );
        }
        _notifyDirtyState();
        return true;
      }
    } catch (e) {
      debugPrint('Error saving blocked schedule: $e');
    } finally {
      if (mounted) {
        setState(() => schedule.isSaving = false);
      }
    }
    return false;
  }

  Future<bool> _callBlockCoachAvailabilityApi(
    _BlockedScheduleEditable schedule, {
    bool refreshAfter = true,
  }) async {
    try {
      final validSlots = schedule.timeSlots
          .where((slot) =>
              slot.id == null &&
              slot.fromTime.trim().isNotEmpty &&
              slot.toTime.trim().isNotEmpty)
          .toList();

      if (validSlots.isEmpty) {
        debugPrint(
          'Skipping blockCoachAvailability: No valid slots with both from and to time',
        );
        return true;
      }

      final dateStr = DateFormat('yyyy-MM-dd').format(schedule.date);
      final blocks = validSlots.map((slot) {
        return <String, String>{
          'start_time': slot.fromTime,
          'end_time': slot.toTime,
        };
      }).toList();
      final reason = schedule.reasonController.text.trim();

      final authService = ref.read(authServiceProvider);
      final res = await authService.blockCoachAvailability(
        slotDate: dateStr,
        blocks: blocks,
        reason: reason,
      );

      debugPrint('blockCoachAvailability response: $res');

      // On SUCCESS: Call GET API to refresh blocked schedules if requested
      if (refreshAfter) {
        await _fetchCoachAvailabilityBlocks();
      }

      return true;
    } catch (e) {
      debugPrint('Error calling blockCoachAvailability: $e');
      if (mounted) {
        SnackBarUtils.showError(context, message: e.toString());
      }
      return false;
    }
  }

  void _addBlockedSchedule() {
    if (!widget.isEditMode) return;
    DateTime newDate = DateTime.now();
    if (_blockedSchedules.isNotEmpty) {
      newDate = _blockedSchedules.last.date.add(const Duration(days: 1));
    }
    final newSchedule = _BlockedScheduleEditable.blank(
      initialDate: newDate,
      hasChanges: true,
    );
    setState(() {
      _blockedSchedules.add(newSchedule);
    });
    _notifyDirtyState();
  }

  void _addTimeSlotToSchedule(_BlockedScheduleEditable schedule) {
    if (!widget.isEditMode) return;
    setState(() {
      String newFrom = '00:00';
      if (schedule.timeSlots.isNotEmpty) {
        final lastSlot = schedule.timeSlots.last;
        newFrom =
            lastSlot.toTime.isNotEmpty ? lastSlot.toTime : lastSlot.fromTime;
      }
      schedule.timeSlots.add(
        _BlockedTimeSlotEditable(fromTime: newFrom, toTime: ''),
      );
      schedule.hasChanges = true;
    });
    _notifyDirtyState();
  }

  Future<void> _deleteTimeSlotFromSchedule(
    _BlockedScheduleEditable schedule,
    int slotIndex,
  ) async {
    if (!widget.isEditMode) return;
    if (slotIndex < 0 || slotIndex >= schedule.timeSlots.length) return;
    final slot = schedule.timeSlots[slotIndex];

    if (slot.isDeleting || schedule.isDeleting) return;

    // If slot has a server block_id, call unblock API
    if (slot.id != null) {
      setState(() => slot.isDeleting = true);
      try {
        final authService = ref.read(authServiceProvider);
        final dateStr = DateFormat('yyyy-MM-dd').format(schedule.date);
        await authService.unblockCoachAvailability(
          blockId: slot.id!,
          slotDate: dateStr,
        );

        // Refresh blocks from server
        await _fetchCoachAvailabilityBlocks();
        if (mounted) {
          SnackBarUtils.showSuccess(
            context,
            message: 'Slot deleted successfully!',
          );
        }
      } catch (e) {
        debugPrint('Error unblocking slot: $e');
        if (mounted) {
          setState(() => slot.isDeleting = false);
          SnackBarUtils.showError(context, message: e.toString());
        }
      }
      return;
    }

    // Otherwise, delete local unsaved slot
    setState(() {
      schedule.timeSlots.removeAt(slotIndex);
      if (schedule.timeSlots.isEmpty) {
        _blockedSchedules.remove(schedule);
      } else {
        schedule.hasChanges = true;
      }
    });
    _notifyDirtyState();
  }

  Future<void> _deleteBlockedSchedule(int index) async {
    if (!widget.isEditMode) return;
    if (index < 0 || index >= _blockedSchedules.length) return;
    final schedule = _blockedSchedules[index];

    if (schedule.isDeleting) return;

    final slotsWithId = schedule.timeSlots.where((s) => s.id != null).toList();

    // If no slots were saved to server yet (just local card)
    if (slotsWithId.isEmpty) {
      setState(() {
        _blockedSchedules.removeAt(index);
      });
      _notifyDirtyState();
      return;
    }

    // Call unblock API for each server block_id one by one
    setState(() => schedule.isDeleting = true);
    final dateStr = DateFormat('yyyy-MM-dd').format(schedule.date);
    final authService = ref.read(authServiceProvider);
    bool allSuccess = true;
    String? lastError;

    for (final slot in slotsWithId) {
      try {
        await authService.unblockCoachAvailability(
          blockId: slot.id!,
          slotDate: dateStr,
        );
      } catch (e) {
        allSuccess = false;
        lastError = e.toString();
        debugPrint('Error unblocking slot ${slot.id}: $e');
      }
    }

    // Refresh from API to get updated active blocks
    await _fetchCoachAvailabilityBlocks();

    if (mounted) {
      if (allSuccess) {
        SnackBarUtils.showSuccess(
          context,
          message: 'Blocked schedule deleted successfully!',
        );
      } else {
        SnackBarUtils.showError(
          context,
          message: lastError ?? 'Failed to delete some slots.',
        );
      }
    }
  }

  Future<void> _pickDateForSchedule(_BlockedScheduleEditable schedule) async {
    if (!widget.isEditMode) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: schedule.date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        final primaryNavy = AppTheme.onboardingActiveNavy;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryNavy,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: primaryNavy,
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: Colors.white,
              headerBackgroundColor: primaryNavy,
              headerForegroundColor: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        schedule.date = picked;
        schedule.hasChanges = true;
      });
      _notifyDirtyState();
    }
  }

  // ── Helper: My Blocked Schedule Section ────────────────────────────────────
  Widget _buildBlockedScheduleSection() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(0, 14, 0, 16),
          padding: const EdgeInsets.fromLTRB(10, 24, 10, 10),
          decoration: BoxDecoration(
            gradient: AppTheme.onboardingCardGradientSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white, width: 1.0),
          ),
          child: Column(
            children: [
              if (_isLoadingBlockedSchedules && _blockedSchedules.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  alignment: Alignment.center,
                  child: const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppTheme.onboardingActiveNavy,
                      ),
                    ),
                  ),
                )
              else if (_blockedSchedules.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  alignment: Alignment.center,
                  child: Text(
                    'No blocked schedules added yet.\nTap "+ Block Schedule" to add.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                )
              else
                ..._blockedSchedules.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final schedule = entry.value;
                  return _buildBlockedScheduleCard(schedule, idx);
                }),
            ],
          ),
        ),
        // Header Badge: "My Blocked Schedule"
        Positioned(
          left: 10,
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF1B263B),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white, width: 1.0),
            ),
            child: const Text(
              'My Blocked Schedule',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
        // Header Action: "+ Block Schedule"
        if (widget.isEditMode)
          Positioned(
            right: 10,
            top: 0,
            child: GestureDetector(
              onTap: _addBlockedSchedule,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B263B),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white, width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF43F5E).withValues(alpha: 0.3),
                      blurRadius: 6,
                      spreadRadius: 1,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Text(
                  '+ Block Schedule',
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

  Widget _buildBlockedScheduleCard(
    _BlockedScheduleEditable schedule,
    int scheduleIndex,
  ) {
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
                ...schedule.timeSlots.asMap().entries.map((entry) {
                  final slotIdx = entry.key;
                  final slot = entry.value;
                  return _buildBlockedTimeSlotRow(schedule, slot, slotIdx);
                }),
                const SizedBox(height: 4),
                _buildNotchedReasonField(
                  controller: schedule.reasonController,
                  enabled: widget.isEditMode &&
                      schedule.timeSlots.any((s) => s.id == null),
                  onChanged: (_) {
                    if (!schedule.hasChanges) {
                      setState(() => schedule.hasChanges = true);
                      _notifyDirtyState();
                    }
                  },
                ),
              ],
            ),
          ),

          // Sub-card Badge: Date pill (Wednesday October 28, 2026 + Calendar icon)
          Positioned(
            left: 10,
            top: 0,
            child: GestureDetector(
              onTap: (widget.isEditMode &&
                      schedule.timeSlots.every((s) => s.id == null))
                  ? () => _pickDateForSchedule(schedule)
                  : null,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B263B),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.white, width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      DateFormat('EEEE MMMM d, yyyy').format(schedule.date),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.calendar_month_outlined,
                      color: Colors.white,
                      size: 14,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Sub-card Top Right: "Delete" and "+ Time"
          Positioned(
            right: 10,
            top: 0,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.isEditMode) ...[
                  GestureDetector(
                    onTap: schedule.isDeleting
                        ? null
                        : () => _deleteBlockedSchedule(scheduleIndex),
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
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (schedule.isDeleting) ...[
                            const SizedBox(
                              width: 11,
                              height: 11,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppTheme.onboardingActiveNavy,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                          ] else ...[
                            const Icon(
                              Icons.delete_outline_rounded,
                              size: 13,
                              color: AppTheme.onboardingActiveNavy,
                            ),
                            const SizedBox(width: 3),
                          ],
                          const Text(
                            'Delete',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.onboardingActiveNavy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => _addTimeSlotToSchedule(schedule),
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
                        '+ Time',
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlockedTimeSlotRow(
    _BlockedScheduleEditable schedule,
    _BlockedTimeSlotEditable slot,
    int slotIndex,
  ) {
    // An existing saved slot (slot.id != null) CANNOT be updated.
    // Only newly added slots (slot.id == null) can be edited.
    final bool canEditSlot = widget.isEditMode && slot.id == null;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // From Time Field
          Expanded(
            child: _buildNotchedTimeField(
              label: 'From Time',
              time: slot.fromTime,
              enabled: canEditSlot,
              onTap: () async {
                final picked = await showCourtTimePickerSheet(
                  context: context,
                  initialTime:
                      slot.fromTime.isNotEmpty ? slot.fromTime : '00:00',
                  title: 'Select From Time',
                );
                if (picked != null && mounted) {
                  setState(() {
                    slot.fromTime = picked;
                    if (slot.toTime.isNotEmpty &&
                        _slotTimeToMinutes(slot.toTime) <=
                            _slotTimeToMinutes(picked)) {
                      slot.toTime = '';
                    }
                    schedule.hasChanges = true;
                  });
                  _notifyDirtyState();
                }
              },
            ),
          ),
          const SizedBox(width: 8),
          // To Time Field
          Expanded(
            child: _buildNotchedTimeField(
              label: 'To Time',
              time: slot.toTime,
              enabled: canEditSlot,
              onTap: () async {
                final minToTime = slot.fromTime.isNotEmpty
                    ? _slotAddMinutes(slot.fromTime, 30)
                    : null;
                final initialTo = slot.toTime.isNotEmpty
                    ? slot.toTime
                    : (minToTime ?? '00:30');
                final picked = await showCourtTimePickerSheet(
                  context: context,
                  initialTime: initialTo,
                  minTime: minToTime,
                  minInclusive: true,
                  title: 'Select To Time',
                );
                if (picked != null && mounted) {
                  setState(() {
                    slot.toTime = picked;
                    schedule.hasChanges = true;
                  });
                  _notifyDirtyState();
                }
              },
            ),
          ),
          // Delete icon button
          if (widget.isEditMode) ...[
            const SizedBox(width: 6),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: GestureDetector(
                onTap: (slot.isDeleting || schedule.isDeleting)
                    ? null
                    : () => _deleteTimeSlotFromSchedule(schedule, slotIndex),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    gradient: AppTheme.collapseArrowGradient,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 0.8),
                  ),
                  alignment: Alignment.center,
                  child: slot.isDeleting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppTheme.onboardingActiveNavy,
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: AppTheme.onboardingActiveNavy,
                        ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNotchedTimeField({
    required String label,
    required String time,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: GestureDetector(
            onTap: enabled ? onTap : null,
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: enabled ? 0.7 : 0.4),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFCBD5E1), width: 1.0),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      time.isNotEmpty ? time : '--:--',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: time.isNotEmpty
                            ? const Color(0xFF1E293B)
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                  if (enabled)
                    const Icon(
                      Icons.arrow_drop_down,
                      color: Colors.black87,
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
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              gradient: AppTheme.collapseArrowGradient,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.white, width: 0.8),
            ),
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
      ],
    );
  }

  Widget _buildNotchedReasonField({
    required TextEditingController controller,
    required bool enabled,
    ValueChanged<String>? onChanged,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: enabled ? 0.7 : 0.4),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFCBD5E1), width: 1.0),
            ),
            alignment: Alignment.centerLeft,
            child: enabled
                ? TextField(
                    controller: controller,
                    onChanged: onChanged,
                    textAlignVertical: TextAlignVertical.center,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      filled: false,
                      fillColor: Colors.transparent,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      hintText: 'Enter reason',
                      hintStyle: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  )
                : Text(
                    controller.text.isNotEmpty
                        ? controller.text
                        : 'Enter reason...',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: controller.text.isNotEmpty
                          ? const Color(0xFF1E293B)
                          : const Color(0xFF94A3B8),
                    ),
                  ),
          ),
        ),
        Positioned(
          top: 0,
          left: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              gradient: AppTheme.collapseArrowGradient,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.white, width: 0.8),
            ),
            child: const Text(
              'Reason',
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
    );
  }
}

class _AssociatedClubEditable {
  int? id;
  int? clubId;
  int? userId;
  String clubName;
  final TextEditingController sportTypeController;
  final List<_ServiceDayEditable> serviceDays;

  _AssociatedClubEditable({
    this.id,
    this.clubId,
    this.userId,
    required this.clubName,
    required this.sportTypeController,
    required this.serviceDays,
  });

  factory _AssociatedClubEditable.blank({required List<String> dayFallback}) {
    final day = dayFallback.isNotEmpty ? dayFallback.first : 'Monday';
    return _AssociatedClubEditable(
      clubName: '',
      sportTypeController: TextEditingController(),
      serviceDays: [
        _ServiceDayEditable(
          day: day,
          startTime: const TimeOfDay(hour: 9, minute: 0),
          endTime: const TimeOfDay(hour: 17, minute: 0),
        ),
      ],
    );
  }

  factory _AssociatedClubEditable.fromApi(Map<String, dynamic> api) {
    final days = <_ServiceDayEditable>[];
    final raw = api['service_days_list'];
    if (raw is List) {
      for (final r in raw) {
        if (r is! Map) continue;
        final m = Map<String, dynamic>.from(r);
        days.add(_ServiceDayEditable.fromApi(m));
      }
    }
    if (days.isEmpty) {
      days.add(
        _ServiceDayEditable(
          day: 'Monday',
          startTime: const TimeOfDay(hour: 0, minute: 0),
          endTime: const TimeOfDay(hour: 0, minute: 0),
        ),
      );
    }

    final rawUserId = api['user_id'];
    final parsedUserId = (rawUserId is num)
        ? rawUserId.toInt()
        : int.tryParse('$rawUserId');

    return _AssociatedClubEditable(
      id: (api['id'] is num) ? (api['id'] as num).toInt() : null,
      clubId: (api['club_id'] is num) ? (api['club_id'] as num).toInt() : null,
      userId: parsedUserId,
      clubName: (api['club_name'] ?? '').toString(),
      sportTypeController: TextEditingController(
        text: (api['sport_type'] ?? '').toString(),
      ),
      serviceDays: days,
    );
  }

  Map<String, dynamic> toApiPayload(
    String Function(TimeOfDay) fmt, {
    int? userId,
  }) {
    final effectiveUserId = this.userId ?? userId;
    return <String, dynamic>{
      if (id != null) 'id': id,
      'club_id': clubId,
      if (effectiveUserId != null) 'user_id': effectiveUserId,
      'sport_type': sportTypeController.text.trim(),
      'service_days_list': serviceDays.map((d) => d.toApiPayload(fmt)).toList(),
    }..removeWhere((k, v) => v == null);
  }
}

class _ServiceDayEditable {
  int? id;
  String day;
  TimeOfDay startTime;
  TimeOfDay endTime;

  _ServiceDayEditable({
    this.id,
    required this.day,
    required this.startTime,
    required this.endTime,
  });

  factory _ServiceDayEditable.blank({required List<String> dayFallback}) {
    final day = dayFallback.isNotEmpty ? dayFallback.first : 'Monday';
    return _ServiceDayEditable(
      day: day,
      startTime: const TimeOfDay(hour: 0, minute: 0),
      endTime: const TimeOfDay(hour: 0, minute: 0),
    );
  }

  factory _ServiceDayEditable.fromApi(Map<String, dynamic> api) {
    TimeOfDay parse(dynamic v) {
      final s = (v ?? '').toString().trim();
      final parts = s.split(':');
      if (parts.length < 2) return const TimeOfDay(hour: 0, minute: 0);
      final h = int.tryParse(parts[0]) ?? 0;
      final m = int.tryParse(parts[1]) ?? 0;
      return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
    }

    return _ServiceDayEditable(
      id: (api['id'] is num) ? (api['id'] as num).toInt() : null,
      day: (api['days'] ?? '').toString(),
      startTime: parse(api['start_time']),
      endTime: parse(api['end_time']),
    );
  }

  Map<String, dynamic> toApiPayload(String Function(TimeOfDay) fmt) {
    return <String, dynamic>{
      'id': id ?? 0,
      'days': day,
      'start_time': fmt(startTime),
      'end_time': fmt(endTime),
    };
  }
}

class _BlockedScheduleEditable {
  int? id;
  DateTime date;
  final TextEditingController reasonController;
  final List<_BlockedTimeSlotEditable> timeSlots;
  bool hasChanges;
  bool isSaving = false;
  bool isDeleting = false;

  _BlockedScheduleEditable({
    this.id,
    required this.date,
    String reason = '',
    required this.timeSlots,
    this.hasChanges = false,
  }) : reasonController = TextEditingController(text: reason);

  factory _BlockedScheduleEditable.blank({
    DateTime? initialDate,
    String reason = '',
    bool hasChanges = true,
  }) {
    return _BlockedScheduleEditable(
      date: initialDate ?? DateTime.now(),
      reason: reason,
      timeSlots: [_BlockedTimeSlotEditable.blank()],
      hasChanges: hasChanges,
    );
  }

  factory _BlockedScheduleEditable.fromApi(Map<String, dynamic> api) {
    DateTime parsedDate = DateTime.now();
    final rawDate = api['slot_date'] ?? api['date'];
    if (rawDate != null) {
      try {
        parsedDate = DateTime.parse(rawDate.toString());
      } catch (_) {}
    }
    final slots = <_BlockedTimeSlotEditable>[];
    final rawSlots = api['blocks'] ?? api['time_slots'] ?? api['slots'];
    String cardReason = (api['reason'] ?? '').toString().trim();

    if (rawSlots is List) {
      for (final s in rawSlots) {
        if (s is Map) {
          final slotEditable = _BlockedTimeSlotEditable.fromApi(
            Map<String, dynamic>.from(s),
          );
          slots.add(slotEditable);
          if (cardReason.isEmpty &&
              slotEditable.reason != null &&
              slotEditable.reason!.trim().isNotEmpty) {
            cardReason = slotEditable.reason!.trim();
          }
        }
      }
    }
    if (slots.isEmpty) {
      slots.add(_BlockedTimeSlotEditable.blank());
    }
    return _BlockedScheduleEditable(
      id: (api['id'] is num) ? (api['id'] as num).toInt() : null,
      date: parsedDate,
      reason: cardReason,
      timeSlots: slots,
    );
  }

  Map<String, dynamic> toApiPayload(String Function(TimeOfDay) fmt) {
    return <String, dynamic>{
      if (id != null) 'id': id,
      'date': DateFormat('yyyy-MM-dd').format(date),
      if (reasonController.text.trim().isNotEmpty)
        'reason': reasonController.text.trim(),
      'time_slots': timeSlots.map((d) => d.toApiPayload(fmt)).toList(),
    }..removeWhere((k, v) => v == null);
  }
}

class _BlockedTimeSlotEditable {
  int? id;
  String fromTime;
  String toTime;
  String? reason;
  bool isDeleting = false;

  _BlockedTimeSlotEditable({
    this.id,
    required this.fromTime,
    required this.toTime,
    this.reason,
  });

  factory _BlockedTimeSlotEditable.blank() {
    return _BlockedTimeSlotEditable(fromTime: '00:00', toTime: '');
  }

  factory _BlockedTimeSlotEditable.fromApi(Map<String, dynamic> api) {
    String parse(dynamic v, String fallback) {
      final s = (v ?? '').toString().trim();
      if (s.isEmpty) return fallback;
      if (s.length >= 5 && s.contains(':')) {
        final parts = s.split(':');
        if (parts.length >= 2) {
          final h = parts[0].padLeft(2, '0');
          final m = parts[1].padLeft(2, '0');
          return '$h:$m';
        }
      }
      return s;
    }

    final rawId = api['block_id'] ?? api['id'];
    final rawReason = api['reason']?.toString().trim();
    return _BlockedTimeSlotEditable(
      id: (rawId is num) ? rawId.toInt() : int.tryParse('$rawId'),
      fromTime: parse(api['start_time'] ?? api['from_time'], '00:00'),
      toTime: parse(api['end_time'] ?? api['to_time'], ''),
      reason: (rawReason != null && rawReason.isNotEmpty) ? rawReason : null,
    );
  }

  Map<String, dynamic> toApiPayload(String Function(TimeOfDay) fmt) {
    return <String, dynamic>{
      if (id != null) 'id': id,
      'from_time': fromTime,
      'to_time': toTime,
      if (reason != null && reason!.isNotEmpty) 'reason': reason,
    };
  }
}
