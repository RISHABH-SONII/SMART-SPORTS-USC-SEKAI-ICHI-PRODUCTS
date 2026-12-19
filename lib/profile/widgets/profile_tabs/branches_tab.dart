import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smart_sports/auth/repository/auth_repository.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/images/images.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/sub_widgets/profile_company_address_section.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/sub_widgets/profile_contact_details_section.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/common_user_card_shimmer.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/same_as_signup_checkbox.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';
import 'package:smart_sports/shared/widgets/form/sports_multi_select.dart';
import 'package:smart_sports/shared/widgets/form/sports_selection_field.dart';
import 'package:smart_sports/shared/widgets/form/time_picker_helper.dart';
import 'package:smart_sports/shared/widgets/snack_bar_utils.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';

class BranchesTab extends StatefulWidget {
  final Color roleColor;
  final bool isMobile;
  final bool isEditMode;
  final bool showAllSportsSameCheckbox;
  final bool showClubImageSection;
  final bool showClubOperationalSection;

  const BranchesTab({
    super.key,
    required this.roleColor,
    required this.isMobile,
    this.isEditMode = true,
    this.showAllSportsSameCheckbox = true,
    this.showClubImageSection = true,
    this.showClubOperationalSection = true,
  });

  @override
  State<BranchesTab> createState() => BranchesTabState();
}

class BranchesTabState extends State<BranchesTab> {
  final _formKey = GlobalKey<FormState>();
  final AuthRepository _authRepository = AuthRepository();
  final ImagePicker _imagePicker = ImagePicker();

  bool _isLoadingSports = false;
  String? _sportsLoadError;
  List<Sport> _allSports = [];

  bool _isLoadingBranches = false;
  String? _branchesLoadError;
  bool _syncingBranchCount = false;

  // No hardcoded “fake” defaults.
  int _numberOfBranches = 0;
  bool _allSportsSameForBranches = false;
  final _numberOfBranchesController = TextEditingController(text: '0');
  final List<Map<String, dynamic>> _branches = [];

  final List<String> _openDaysOptions = [
    'Weekdays',
    'Weekend',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  Timer? _autosaveDebounce;
  String _lastNumberOfBranchesText = '';
  final Map<TextEditingController, String> _lastControllerValues = {};

  List<TimeZoneItem> _timeZones = [];

  Future<void> _loadTimeZones() async {
    if (_timeZones.isNotEmpty) return;
    try {
      final list = await _authRepository.getTimeZones();
      if (mounted) {
        setState(() {
          _timeZones = list;
        });
      }
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _lastNumberOfBranchesText = _numberOfBranchesController.text.trim();
    _numberOfBranchesController.addListener(_onNumberOfBranchesChanged);
    _loadSports();
    _loadTimeZones();
    _loadBranchesFromApi();
  }

  @override
  void didUpdateWidget(covariant BranchesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Capture a snapshot when entering edit mode so Cancel can discard edits.
    if (widget.isEditMode && !oldWidget.isEditMode) {
      _captureSnapshot();
    }
  }

  @override
  void dispose() {
    _autosaveDebounce?.cancel();
    _lastControllerValues.clear();
    _numberOfBranchesController.dispose();
    for (var branch in _branches) {
      _disposeBranchControllers(branch);
    }
    super.dispose();
  }

  void _scheduleAutoSave() {
    if (!widget.isEditMode || _isLoadingBranches || _syncingBranchCount) return;
    _autosaveDebounce?.cancel();
    _autosaveDebounce = Timer(const Duration(milliseconds: 1500), () {
      if (mounted && widget.isEditMode && !_isLoadingBranches && !_syncingBranchCount) {
        saveBranches(isAutoSave: true);
      }
    });
  }

  void _attachBranchListeners(Map<String, dynamic> branch) {
    final controllers = [
      branch['clubNameController'] as TextEditingController?,
      branch['numberOfUsersController'] as TextEditingController?,
      branch['addressLine1Controller'] as TextEditingController?,
      branch['addressLine2Controller'] as TextEditingController?,
      branch['cityController'] as TextEditingController?,
      branch['stateController'] as TextEditingController?,
      branch['zipCodeController'] as TextEditingController?,
      branch['countryController'] as TextEditingController?,
      branch['designationController'] as TextEditingController?,
      branch['departmentController'] as TextEditingController?,
      branch['officePhoneCodeController'] as TextEditingController?,
      branch['officeNumberController'] as TextEditingController?,
      branch['mobilePhoneCodeController'] as TextEditingController?,
      branch['mobileNumberController'] as TextEditingController?,
      branch['websiteController'] as TextEditingController?,
      branch['dateFormatController'] as TextEditingController?,
      branch['imageController'] as TextEditingController?,
    ];
    for (final c in controllers) {
      if (c == null) continue;
      _lastControllerValues[c] = c.text;
      c.addListener(() {
        if (_syncingBranchCount || _isLoadingBranches) return;
        final currentText = c.text;
        if (_lastControllerValues[c] != currentText) {
          _lastControllerValues[c] = currentText;
          _scheduleAutoSave();
        }
      });
    }
  }

  List<Map<String, dynamic>>? _snapshot;

  void _captureSnapshot() {
    _snapshot = _branches.map((b) {
      return {
        'clubName': (b['clubNameController'] as TextEditingController).text,
        'numberOfUsers': (b['numberOfUsersController'] as TextEditingController).text,
        'addressSameAsSignUp': b['addressSameAsSignUp'] as bool? ?? true,
        'contactSameAsSignUp': b['contactSameAsSignUp'] as bool? ?? true,
        'address1': (b['addressLine1Controller'] as TextEditingController).text,
        'address2': (b['addressLine2Controller'] as TextEditingController).text,
        'city': (b['cityController'] as TextEditingController).text,
        'state': (b['stateController'] as TextEditingController).text,
        'zip': (b['zipCodeController'] as TextEditingController).text,
        'country': (b['countryController'] as TextEditingController).text,
        'designation': (b['designationController'] as TextEditingController).text,
        'department': (b['departmentController'] as TextEditingController).text,
        'officePhoneCode': (b['officePhoneCodeController'] as TextEditingController).text,
        'office': (b['officeNumberController'] as TextEditingController).text,
        'mobilePhoneCode': (b['mobilePhoneCodeController'] as TextEditingController).text,
        'mobile': (b['mobileNumberController'] as TextEditingController).text,
        'website': (b['websiteController'] as TextEditingController).text,
        'dateFormat': (b['dateFormatController'] as TextEditingController).text,
        'selectedTimeZone': b['selectedTimeZone'],
        'sports': List<String>.from((b['sports'] as List<String>? ?? const [])),
        'imageUrl': b['imageUrl'],
        'imageFile': b['imageFile'],
        'imageText': (b['imageController'] as TextEditingController).text,
        'operationalDetails': List<Map<String, dynamic>>.from(
          b['operationalDetails'] as List,
        ),
        'allSportsSameForBranches': _allSportsSameForBranches,
      };
    }).toList();
  }

  void resetToSnapshot() {
    final snap = _snapshot;
    if (snap == null) return;
    setState(() {
      _allSportsSameForBranches =
          (snap.firstOrNull?['allSportsSameForBranches'] as bool?) ?? false;
      for (int i = 0; i < _branches.length && i < snap.length; i++) {
        final b = _branches[i];
        final s = snap[i];
        (b['clubNameController'] as TextEditingController).text = (s['clubName'] ?? '')
            .toString();
        (b['numberOfUsersController'] as TextEditingController).text =
            (s['numberOfUsers'] ?? '').toString();
        b['addressSameAsSignUp'] = s['addressSameAsSignUp'] == true;
        b['contactSameAsSignUp'] = s['contactSameAsSignUp'] == true;
        (b['addressLine1Controller'] as TextEditingController).text =
            (s['address1'] ?? '').toString();
        (b['addressLine2Controller'] as TextEditingController).text =
            (s['address2'] ?? '').toString();
        (b['cityController'] as TextEditingController).text = (s['city'] ?? '')
            .toString();
        (b['stateController'] as TextEditingController).text = (s['state'] ?? '')
            .toString();
        (b['zipCodeController'] as TextEditingController).text = (s['zip'] ?? '')
            .toString();
        (b['countryController'] as TextEditingController).text = (s['country'] ?? '')
            .toString();
        (b['designationController'] as TextEditingController).text =
            (s['designation'] ?? '').toString();
        (b['departmentController'] as TextEditingController).text =
            (s['department'] ?? '').toString();
        (b['officePhoneCodeController'] as TextEditingController).text =
            (s['officePhoneCode'] ?? '').toString();
        (b['officeNumberController'] as TextEditingController).text = (s['office'] ?? '')
            .toString();
        (b['mobilePhoneCodeController'] as TextEditingController).text =
            (s['mobilePhoneCode'] ?? '').toString();
        (b['mobileNumberController'] as TextEditingController).text = (s['mobile'] ?? '')
            .toString();
        (b['websiteController'] as TextEditingController).text = (s['website'] ?? '')
            .toString();
        (b['dateFormatController'] as TextEditingController).text =
            (s['dateFormat'] ?? '').toString();
        b['selectedTimeZone'] = s['selectedTimeZone'];
        b['sports'] = List<String>.from((s['sports'] as List?) ?? const []);
        b['imageUrl'] = s['imageUrl'];
        b['imageFile'] = s['imageFile'];
        (b['imageController'] as TextEditingController).text = (s['imageText'] ?? '')
            .toString();
        b['operationalDetails'] = List<Map<String, dynamic>>.from(
          s['operationalDetails'] as List,
        );
      }
      _snapshot = null;
    });
  }

  Future<void> _loadSports() async {
    if (_isLoadingSports) return;
    setState(() => _isLoadingSports = true);
    try {
      final response = await _authRepository.getSportsList(
        orderBy: 'id|ASC',
        isActive: 1,
      );
      if (mounted) {
        setState(() {
          _allSports = response.data;
          _sportsLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _sportsLoadError = e
              .toString()
              .replaceAll('Exception: ', '')
              .replaceAll('ApiException: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _isLoadingSports = false);
    }
  }

  void _onNumberOfBranchesChanged() {
    if (_syncingBranchCount) return;
    final text = _numberOfBranchesController.text.trim();
    if (text == _lastNumberOfBranchesText) return;
    _lastNumberOfBranchesText = text;

    if (text.isEmpty) return;

    final count = int.tryParse(text);
    if (count != null && count >= 0 && count <= 10 && count != _numberOfBranches) {
      _applyBranchCountPreserve(count);
      _scheduleAutoSave();
    }
  }

  Map<String, dynamic> _blankBranch({int id = 0}) {
    final branch = {
      'id': id,
      'address_id': null,
      'contact_details_id': null,
      'operational_id': null,
      'office_phone_ext': null,
      'mobile_phone_ext': null,
      'fax_code_ext': null,
      'fax_number': null,
      'clubNameController': TextEditingController(),
      'numberOfUsersController': TextEditingController(text: '1'),
      'addressSameAsSignUp': true,
      'contactSameAsSignUp': true,
      'addressLine1Controller': TextEditingController(),
      'addressLine2Controller': TextEditingController(),
      'cityController': TextEditingController(),
      'stateController': TextEditingController(),
      'zipCodeController': TextEditingController(),
      'countryController': TextEditingController(),
      'designationController': TextEditingController(),
      'departmentController': TextEditingController(),
      'officePhoneCodeController': TextEditingController(),
      'officeNumberController': TextEditingController(),
      'mobilePhoneCodeController': TextEditingController(),
      'mobileNumberController': TextEditingController(),
      'websiteController': TextEditingController(),
      'dateFormatController': TextEditingController(text: AppDateUtils.defaultFormatString),
      'imageController': TextEditingController(),
      'imageFile': null,
      'imageUrl': null,
      'selectedTimeZone': null,
      // Each entry: {id, openDays, startTime: TimeOfDay, endTime: TimeOfDay}
      'operationalDetails': <Map<String, dynamic>>[],
      'sports': _allSportsSameForBranches && _branches.isNotEmpty
          ? List<String>.from(_branches.first['sports'] as List? ?? const [])
          : <String>[],
    };
    _attachBranchListeners(branch);
    return branch;
  }

  void _disposeBranchControllers(Map<String, dynamic> branch) {
    (branch['clubNameController'] as TextEditingController?)?.dispose();
    (branch['numberOfUsersController'] as TextEditingController?)?.dispose();
    (branch['addressLine1Controller'] as TextEditingController?)?.dispose();
    (branch['addressLine2Controller'] as TextEditingController?)?.dispose();
    (branch['cityController'] as TextEditingController?)?.dispose();
    (branch['stateController'] as TextEditingController?)?.dispose();
    (branch['zipCodeController'] as TextEditingController?)?.dispose();
    (branch['countryController'] as TextEditingController?)?.dispose();
    (branch['designationController'] as TextEditingController?)?.dispose();
    (branch['departmentController'] as TextEditingController?)?.dispose();
    (branch['officePhoneCodeController'] as TextEditingController?)?.dispose();
    (branch['officeNumberController'] as TextEditingController?)?.dispose();
    (branch['mobilePhoneCodeController'] as TextEditingController?)?.dispose();
    (branch['mobileNumberController'] as TextEditingController?)?.dispose();
    (branch['websiteController'] as TextEditingController?)?.dispose();
    (branch['dateFormatController'] as TextEditingController?)?.dispose();
    (branch['imageController'] as TextEditingController?)?.dispose();
  }

  void _applyBranchCountPreserve(int count) {
    setState(() {
      if (count < _branches.length) {
        // Dispose removed branches
        for (int i = count; i < _branches.length; i++) {
          _disposeBranchControllers(_branches[i]);
        }
        _branches.removeRange(count, _branches.length);
      } else if (count > _branches.length) {
        while (_branches.length < count) {
          _branches.add(_blankBranch(id: 0));
        }
      }
      _numberOfBranches = count;
    });
  }

  TimeOfDay _parseTime(String? raw) {
    final s = (raw ?? '').trim();
    if (s.isEmpty) return const TimeOfDay(hour: 0, minute: 0);
    final parts = s.split(':');
    final h = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 0;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  String _cleanSportName(String name) {
    var s = name.trim();
    while (s.length >= 2 && s.startsWith('"') && s.endsWith('"')) {
      try {
        final decoded = jsonDecode(s);
        if (decoded is String) {
          s = decoded.trim();
        } else {
          break;
        }
      } catch (_) {
        break;
      }
    }
    const junk = ['[', ']', '"', "'", r'\'];
    bool changed = true;
    while (changed && s.isNotEmpty) {
      changed = false;
      while (s.isNotEmpty && junk.any((c) => s.startsWith(c))) {
        s = s.substring(1).trim();
        changed = true;
      }
      while (s.isNotEmpty && junk.any((c) => s.endsWith(c))) {
        s = s.substring(0, s.length - 1).trim();
        changed = true;
      }
    }
    return s.trim();
  }

  List<String> _parseSportsNames(dynamic raw) {
    if (raw == null) return <String>[];
    final List<String> result = [];

    void extract(dynamic item) {
      if (item == null) return;
      if (item is List) {
        for (final e in item) {
          extract(e);
        }
      } else {
        var str = item.toString().trim();
        if (str.isEmpty) return;

        if ((str.startsWith('[') && str.endsWith(']')) ||
            (str.startsWith('"') && str.endsWith('"'))) {
          try {
            final decoded = jsonDecode(str);
            if (decoded is List) {
              for (final e in decoded) {
                extract(e);
              }
              return;
            } else if (decoded is String && decoded != str) {
              extract(decoded);
              return;
            }
          } catch (_) {}
        }

        if (str.contains(',')) {
          final parts = str.split(',');
          for (final p in parts) {
            final cleaned = _cleanSportName(p);
            if (cleaned.isNotEmpty) result.add(cleaned);
          }
        } else {
          final cleaned = _cleanSportName(str);
          if (cleaned.isNotEmpty) result.add(cleaned);
        }
      }
    }

    extract(raw);
    return result.toSet().toList();
  }

  Future<void> _loadBranchesFromApi() async {
    if (_isLoadingBranches) return;
    setState(() {
      _isLoadingBranches = true;
      _branchesLoadError = null;
    });
    try {
      final payload = await _authRepository.getProfileBranches();
      final allSameRaw =
          payload['is_all_sports_same'] ??
          payload['all_sports_same'] ??
          payload['is_all_sports_are_same_for_each_branch'];
      final allSame = (allSameRaw == 1) || (allSameRaw == true) || (allSameRaw == '1');
      final no = payload['no_of_branches'] is int
          ? payload['no_of_branches'] as int
          : int.tryParse('${payload['no_of_branches'] ?? 0}') ?? 0;
      final rawBranches = payload['branches'];
      final parsed = <Map<String, dynamic>>[];
      if (rawBranches is List) {
        for (final b in rawBranches) {
          if (b is! Map) continue;
          final m = Map<String, dynamic>.from(b);
          final id = (m['id'] is num)
              ? (m['id'] as num).toInt()
              : int.tryParse('${m['id']}') ?? 0;
          final clubName = (m['club_name'] ?? '').toString();
          final users = (m['no_of_users'] is num)
              ? (m['no_of_users'] as num).toInt()
              : int.tryParse('${m['no_of_users'] ?? 1}') ?? 1;
          final addressSame =
              (m['is_address_is_same_as_user'] == 1) ||
              (m['is_address_same_as_user'] == 1);
          final contactSame =
              (m['is_contact_details_is_same_user'] == 1) ||
              (m['is_contact_same_as_user'] == 1);
          final sports = _parseSportsNames(m['sports_names']);

          final branch = _blankBranch(id: id);
          branch['address_id'] = m['address_id'];
          branch['contact_details_id'] = m['contact_details_id'];
          branch['operational_id'] = m['operational_id'];
          branch['office_phone_ext'] = m['office_phone_ext'];
          branch['mobile_phone_ext'] = m['mobile_phone_ext'];
          branch['fax_code_ext'] = m['fax_code_ext'];
          branch['fax_number'] = m['fax_number'];

          (branch['clubNameController'] as TextEditingController).text = clubName;
          (branch['numberOfUsersController'] as TextEditingController).text = users
              .toString();
          branch['addressSameAsSignUp'] = addressSame;
          branch['contactSameAsSignUp'] = contactSame;
          (branch['addressLine1Controller'] as TextEditingController).text =
              (m['address_line_1'] ?? '').toString();
          (branch['addressLine2Controller'] as TextEditingController).text =
              (m['address_line_2'] ?? '').toString();
          (branch['cityController'] as TextEditingController).text = (m['city'] ?? '')
              .toString();
          (branch['stateController'] as TextEditingController).text = (m['state'] ?? '')
              .toString();
          (branch['zipCodeController'] as TextEditingController).text =
              (m['zip_code'] ?? '').toString();
          (branch['countryController'] as TextEditingController).text =
              (m['country'] ?? '').toString();
          (branch['designationController'] as TextEditingController).text =
              (m['designation'] ?? '').toString();
          (branch['departmentController'] as TextEditingController).text =
              (m['department'] ?? '').toString();
          (branch['officePhoneCodeController'] as TextEditingController).text =
              (m['office_phone_ext'] ?? '').toString();
          (branch['officeNumberController'] as TextEditingController).text =
              (m['office_phone'] ?? '').toString();
          (branch['mobilePhoneCodeController'] as TextEditingController).text =
              (m['mobile_phone_ext'] ?? '').toString();
          (branch['mobileNumberController'] as TextEditingController).text =
              (m['mobile_phone'] ?? '').toString();
          (branch['websiteController'] as TextEditingController).text =
              (m['company_website'] ?? '').toString();
          final dFmt = (m['date_format'] ?? '').toString();
          (branch['dateFormatController'] as TextEditingController).text =
              dFmt.isNotEmpty ? dFmt : AppDateUtils.defaultFormatString;

          final imgUrl = (m['club_branch_image_url'] ?? '').toString().trim();
          final imgName = (m['club_branch_image'] ?? '').toString().trim();
          if (imgUrl.isNotEmpty) {
            branch['imageUrl'] = imgUrl;
          }
          if (imgName.isNotEmpty) {
            (branch['imageController'] as TextEditingController).text = imgName;
          } else if (imgUrl.isNotEmpty) {
            (branch['imageController'] as TextEditingController).text = imgUrl;
          }

          final tzName = (m['time_zone'] ?? m['timezone'] ?? '').toString();
          if (tzName.isNotEmpty && _timeZones.isNotEmpty) {
            for (final tz in _timeZones) {
              if (tz.timeZone == tzName ||
                  tz.displayName.toLowerCase() == tzName.toLowerCase()) {
                branch['selectedTimeZone'] = tz;
                break;
              }
            }
          }
          branch['sports'] = sports;

          final ops = <Map<String, dynamic>>[];
          final rawOps = m['operational_details'];
          if (rawOps is List) {
            for (final o in rawOps) {
              if (o is! Map) continue;
              final om = Map<String, dynamic>.from(o);
              final rawDays =
                  (om['open_days'] ?? om['open_day'] ?? om['openDays'] ?? 'Weekdays')
                      .toString()
                      .trim();
              ops.add({
                'id': om['id'],
                'openDays': rawDays,
                'startTime': _parseTime(
                  (om['club_start_time'] ?? om['start_time'])?.toString(),
                ),
                'endTime': _parseTime(
                  (om['club_end_time'] ?? om['end_time'])?.toString(),
                ),
              });
            }
          }
          branch['operationalDetails'] = ops;
          parsed.add(branch);
        }
      }

      if (!mounted) return;
      setState(() {
        _allSportsSameForBranches = allSame;
        // Dispose existing controllers before replacing.
        for (final b in _branches) {
          _disposeBranchControllers(b);
        }
        _branches
          ..clear()
          ..addAll(parsed);
        _numberOfBranches = no;
        _syncingBranchCount = true;
        _numberOfBranchesController.text = no.toString();
        _lastNumberOfBranchesText = _numberOfBranchesController.text.trim();
        _syncingBranchCount = false;
        // If API count is larger than branches array, fill blanks.
        if (_branches.length < no) {
          while (_branches.length < no) {
            _branches.add(_blankBranch(id: 0));
          }
        } else if (_branches.length > no) {
          for (int i = no; i < _branches.length; i++) {
            _disposeBranchControllers(_branches[i]);
          }
          _branches.removeRange(no, _branches.length);
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _branchesLoadError = e
            .toString()
            .replaceAll('Exception: ', '')
            .replaceAll('ApiException: ', '');
      });
    } finally {
      if (mounted) setState(() => _isLoadingBranches = false);
    }
  }

  Future<bool> saveBranches({bool isAutoSave = false}) async {
    final isFormValid = _formKey.currentState?.validate() ?? true;

    bool hasInvalidUncheckedRequiredFields = false;
    for (final b in _branches) {
      final clubName = (b['clubNameController'] as TextEditingController).text.trim();
      if (clubName.isEmpty) {
        hasInvalidUncheckedRequiredFields = true;
        break;
      }
      final addressSame = (b['addressSameAsSignUp'] as bool?) ?? true;
      if (!addressSame) {
        final a1 = (b['addressLine1Controller'] as TextEditingController).text.trim();
        final city = (b['cityController'] as TextEditingController).text.trim();
        final zip = (b['zipCodeController'] as TextEditingController).text.trim();
        if (a1.isEmpty || city.isEmpty || zip.isEmpty) {
          hasInvalidUncheckedRequiredFields = true;
          break;
        }
      }
      final contactSame = (b['contactSameAsSignUp'] as bool?) ?? true;
      if (!contactSame) {
        final mobile = (b['mobileNumberController'] as TextEditingController).text.trim();
        final website = (b['websiteController'] as TextEditingController).text.trim();
        if (mobile.isEmpty || website.isEmpty) {
          hasInvalidUncheckedRequiredFields = true;
          break;
        }
      }
    }

    if (!isFormValid || hasInvalidUncheckedRequiredFields) {
      if (mounted) {
        _formKey.currentState?.validate();
        SnackBarUtils.showWarning(
          context,
          message: 'Please fill all the required details',
        );
      }
      return false;
    }
    final reqBranches = _branches.map((b) {
      final id = (b['id'] is num)
          ? (b['id'] as num).toInt()
          : int.tryParse('${b['id']}') ?? 0;
      final users =
          int.tryParse((b['numberOfUsersController'] as TextEditingController).text) ?? 1;
      final addressSame = (b['addressSameAsSignUp'] as bool?) ?? true;
      final contactSame = (b['contactSameAsSignUp'] as bool?) ?? true;
      final sports = List<String>.from(b['sports'] as List? ?? const []);
      final ops = (b['operationalDetails'] as List?) ?? const [];
      final officeCode = (b['officePhoneCodeController'] as TextEditingController).text
          .trim();
      final mobileCode = (b['mobilePhoneCodeController'] as TextEditingController).text
          .trim();

      return <String, dynamic>{
        'id': id,
        'club_name': (b['clubNameController'] as TextEditingController).text.trim(),
        'number_of_users': users,
        // backend naming inconsistencies exist; send both
        'is_address_same_as_user': addressSame ? 1 : 0,
        'is_address_is_same_as_user': addressSame ? 1 : 0,
        'address_id': b['address_id'],
        'address_line_1': addressSame
            ? null
            : (b['addressLine1Controller'] as TextEditingController).text.trim(),
        'address_line_2': addressSame
            ? null
            : (b['addressLine2Controller'] as TextEditingController).text.trim(),
        'city': addressSame
            ? null
            : (b['cityController'] as TextEditingController).text.trim(),
        'state': addressSame
            ? null
            : (b['stateController'] as TextEditingController).text.trim(),
        'zip_code': addressSame
            ? null
            : (b['zipCodeController'] as TextEditingController).text.trim(),
        'country': addressSame
            ? null
            : (b['countryController'] as TextEditingController).text.trim(),
        'time_zone': addressSame
            ? null
            : (b['selectedTimeZone'] as TimeZoneItem?)?.timeZone,
        'is_contact_same_as_user': contactSame ? 1 : 0,
        'is_contact_details_is_same_user': contactSame ? 1 : 0,
        'contact_details_id': b['contact_details_id'],
        'designation': contactSame
            ? null
            : (b['designationController'] as TextEditingController).text.trim(),
        'department': contactSame
            ? null
            : (b['departmentController'] as TextEditingController).text.trim(),
        'office_phone_ext': officeCode.isNotEmpty ? officeCode : b['office_phone_ext'],
        'office_phone': contactSame
            ? null
            : (b['officeNumberController'] as TextEditingController).text.trim(),
        'mobile_phone_ext': mobileCode.isNotEmpty ? mobileCode : b['mobile_phone_ext'],
        'mobile_phone': contactSame
            ? null
            : (b['mobileNumberController'] as TextEditingController).text.trim(),
        'fax_code_ext': b['fax_code_ext'],
        'fax_number': b['fax_number'],
        'company_website': contactSame
            ? null
            : (b['websiteController'] as TextEditingController).text.trim(),
        'sports_names': sports,
        'operational_details': ops
            .map((o) {
              if (o is! Map) return <String, dynamic>{};
              final om = Map<String, dynamic>.from(o);
              final st = om['startTime'] is TimeOfDay
                  ? om['startTime'] as TimeOfDay
                  : const TimeOfDay(hour: 0, minute: 0);
              final et = om['endTime'] is TimeOfDay
                  ? om['endTime'] as TimeOfDay
                  : const TimeOfDay(hour: 0, minute: 0);
              return <String, dynamic>{
                'id': om['id'] ?? 0,
                'open_days': (om['openDays'] ?? 'Weekdays').toString(),
                'club_start_time': _formatTime(st),
                'club_end_time': _formatTime(et),
              };
            })
            .where((m) => m.isNotEmpty)
            .toList(),
      };
    }).toList();

    final branchCountText = _numberOfBranchesController.text.trim();
    final branchCount = int.tryParse(branchCountText) ?? _branches.length;
    final response = await _authRepository.saveProfileBranches(
      reqBranches,
      noOfBranches: branchCount,
      allSportsSame: _allSportsSameForBranches,
    );
    if (mounted) {
      final msg = response.message.trim().isNotEmpty
          ? response.message
          : (response.success
                ? 'Branches updated successfully'
                : 'Failed to update branches');

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: response.success ? widget.roleColor : Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }

    if (response.success) {
      if (!isAutoSave) {
        await _loadBranchesFromApi();
      }
      return true;
    }
    return false;
  }

  void _addTimeSlot(int branchIndex) {
    setState(() {
      (_branches[branchIndex]['operationalDetails'] as List<Map<String, dynamic>>).add({
        'openDays': 'Weekdays',
        'startTime': TimeOfDay(hour: 0, minute: 0),
        'endTime': TimeOfDay(hour: 0, minute: 0),
      });
    });
    _scheduleAutoSave();
  }

  void _removeTimeSlot(int branchIndex, int timeIndex) {
    setState(() {
      (_branches[branchIndex]['operationalDetails'] as List<Map<String, dynamic>>)
          .removeAt(timeIndex);
    });
    _scheduleAutoSave();
  }

  BoxDecoration get _cardDecoration => BoxDecoration(
    gradient: AppTheme.userCardGradient,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: Colors.white, width: 1.0),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.04),
        blurRadius: 8,
        offset: const Offset(0, 4),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    if (_isLoadingBranches) {
      return const BranchesTabShimmer();
    }

    return SafeArea(
      top: false,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_branchesLoadError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(_branchesLoadError!, style: const TextStyle(color: Colors.red)),
            ),
          // Number Of Branches Section
          _buildNumberOfBranchesSection(),
          if (widget.showAllSportsSameCheckbox) ...[
            const SizedBox(height: 14),
            SameAsSignupCheckbox(
              label: 'All Sports Are Same For Each Branch',
              value: _allSportsSameForBranches,
              onChanged: (v) {
                if (widget.isEditMode) {
                  setState(() {
                    _allSportsSameForBranches = v;
                    if (v && _branches.isNotEmpty) {
                      final firstSports = List<String>.from(
                        _branches.first['sports'] as List? ?? const [],
                      );
                      for (int i = 1; i < _branches.length; i++) {
                        _branches[i]['sports'] = List<String>.from(firstSports);
                      }
                    }
                  });
                  _scheduleAutoSave();
                }
              },
            ),
          ],
          const SizedBox(height: 24),
          ...List.generate(_branches.length, (index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: _buildMerchStyleBranchCard(index),
            );
          }),
          const SizedBox(height: 24),
        ],
      ),
      ),
    ),
    );
  }

  Widget _buildNumberOfBranchesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            gradient: AppTheme.selectionGradient,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Number Of Branches',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: widget.isEditMode
                    ? TextField(
                        controller: _numberOfBranchesController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          hintText: 'Enter number of branches',
                          hintStyle: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: Colors.grey.shade400,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                        ),
                      )
                    : Text(
                        _numberOfBranchesController.text.isEmpty
                            ? '0'
                            : _numberOfBranchesController.text,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            '(It Will Be Paid Service To Use This Platform For More Than 1 Branch)',
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: const Color(0xFFFF3B30),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMerchStyleBranchCard(int branchIndex) {
    final branch = _branches[branchIndex];
    final clubNameCtrl = branch['clubNameController'] as TextEditingController;
    final usersCtrl = branch['numberOfUsersController'] as TextEditingController;
    final numberOfUsers = int.tryParse(usersCtrl.text) ?? 1;
    final addressSame = branch['addressSameAsSignUp'] as bool? ?? true;
    final contactSame = branch['contactSameAsSignUp'] as bool? ?? true;
    final sports = List<String>.from(branch['sports'] as List? ?? const []);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
          decoration: _cardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BranchFormFieldCard(
                controller: clubNameCtrl,
                label: 'Club Name',
                hintText: 'Enter club name',
                enabled: widget.isEditMode,
                isRequired: true,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Club name is required' : null,
              ),
              const SizedBox(height: 16),
              _BranchFormFieldCard(
                controller: usersCtrl,
                label: 'Number Of Users',
                hintText: 'Enter number of users',
                enabled: widget.isEditMode,
                keyboardType: TextInputType.number,
                isRequired: true,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Number of users is required'
                    : null,
                onChanged: (_) => setState(() {}),
              ),
              if (numberOfUsers > 1) ...[
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(
                    '(It Is A Paid Service For More Than 1 User/Branch. You Will Be Allowed To Add Users From Your Admin Panel After Subscription.)',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.red.shade700,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              SameAsSignupCheckbox(
                label: 'Address Is Same As Sign Up Address',
                value: addressSame,
                onChanged: (v) {
                  if (widget.isEditMode) {
                    setState(() => branch['addressSameAsSignUp'] = v);
                    if (!v) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          _formKey.currentState?.validate();
                          final a1 = (branch['addressLine1Controller'] as TextEditingController).text.trim();
                          final city = (branch['cityController'] as TextEditingController).text.trim();
                          final zip = (branch['zipCodeController'] as TextEditingController).text.trim();
                          if (a1.isEmpty || city.isEmpty || zip.isEmpty) {
                            SnackBarUtils.showWarning(
                              context,
                              message: 'Please fill all the required details',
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
              if (!addressSame) ...[
                const SizedBox(height: 12),
                ProfileCompanyAddressSection(
                  address1Controller:
                      branch['addressLine1Controller'] as TextEditingController,
                  address2Controller:
                      branch['addressLine2Controller'] as TextEditingController,
                  cityController: branch['cityController'] as TextEditingController,
                  stateController: branch['stateController'] as TextEditingController,
                  countryController: branch['countryController'] as TextEditingController,
                  zipController: branch['zipCodeController'] as TextEditingController,
                  showTimeZone: false,
                  skipValidation: () => branch['addressSameAsSignUp'] as bool? ?? true,
                  onChanged: _scheduleAutoSave,
                ),
              ],
              const SizedBox(height: 14),
              SameAsSignupCheckbox(
                label: 'Contact Details Are Same As Sign Up Contact Details',
                value: contactSame,
                onChanged: (v) {
                  if (widget.isEditMode) {
                    setState(() => branch['contactSameAsSignUp'] = v);
                    if (!v) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          _formKey.currentState?.validate();
                          final mobile = (branch['mobileNumberController'] as TextEditingController).text.trim();
                          final website = (branch['websiteController'] as TextEditingController).text.trim();
                          if (mobile.isEmpty || website.isEmpty) {
                            SnackBarUtils.showWarning(
                              context,
                              message: 'Please fill all the required details',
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
              if (!contactSame) ...[
                const SizedBox(height: 12),
                ProfileContactDetailsSection(
                  designationController:
                      branch['designationController'] as TextEditingController,
                  departmentController:
                      branch['departmentController'] as TextEditingController,
                  officePhoneCodeController:
                      branch['officePhoneCodeController'] as TextEditingController,
                  officeNumberController:
                      branch['officeNumberController'] as TextEditingController,
                  mobilePhoneCodeController:
                      branch['mobilePhoneCodeController'] as TextEditingController,
                  mobileNumberController:
                      branch['mobileNumberController'] as TextEditingController,
                  websiteController: branch['websiteController'] as TextEditingController,
                  dateFormatController:
                      branch['dateFormatController'] as TextEditingController,
                  skipValidation: () => branch['contactSameAsSignUp'] as bool? ?? true,
                  onChanged: _scheduleAutoSave,
                ),
              ],
              if (widget.showClubOperationalSection) ...[
                const SizedBox(height: 16),
                _buildOperationalDetails(branchIndex),
              ],
              const SizedBox(height: 16),
              _buildSportsFieldForBranch(branch, sports),
              if (widget.showClubImageSection) ...[
                const SizedBox(height: 16),
                // Add Club Image Section
                _buildBranchImageSection(branch),
              ],
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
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
              'Branch ${branchIndex + 1} Details',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSportsFieldForBranch(Map<String, dynamic> branch, List<String> sports) {
    return SportsSelectionField(
      label: 'Sports',
      isRequired: true,
      selectedSports: sports,
      isReadOnly: !widget.isEditMode,
      isLoading: _isLoadingSports,
      placeholder: 'Select sports',
      onTap: (!widget.isEditMode || _isLoadingSports)
          ? null
          : () async {
              if (_allSports.isEmpty) {
                await _loadSports();
                if (!mounted) return;
                if (_allSports.isEmpty) {
                  final msg =
                      (_sportsLoadError == null || _sportsLoadError!.trim().isEmpty)
                      ? 'No sports available. Please try again later.'
                      : 'Failed to load sports: $_sportsLoadError';
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(msg), backgroundColor: Colors.orange),
                  );
                  return;
                }
              }

              final result = await showModalBottomSheet<List<String>>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (ctx) =>
                    SportsMultiSelect(allSports: _allSports, initialSelected: sports),
              );

              if (result != null && mounted) {
                setState(() {
                  if (_allSportsSameForBranches) {
                    for (final b in _branches) {
                      b['sports'] = List<String>.from(result);
                    }
                  } else {
                    branch['sports'] = result;
                  }
                });
                _scheduleAutoSave();
              }
            },
      onRemoveSport: !widget.isEditMode
          ? null
          : (sport) {
              final updated = List<String>.from(sports)..remove(sport);
              setState(() {
                if (_allSportsSameForBranches) {
                  for (final b in _branches) {
                    b['sports'] = List<String>.from(updated);
                  }
                } else {
                  branch['sports'] = updated;
                }
              });
              _scheduleAutoSave();
            },
    );
  }

  Widget _buildOperationalDetails(int branchIndex) {
    final branch = _branches[branchIndex];
    final operationalDetails = branch['operationalDetails'] as List<Map<String, dynamic>>;

    if (operationalDetails.isEmpty) {
      operationalDetails.add({
        'id': 0,
        'openDays': _openDaysOptions.isNotEmpty ? _openDaysOptions.first : 'Monday',
        'startTime': const TimeOfDay(hour: 0, minute: 0),
        'endTime': const TimeOfDay(hour: 0, minute: 0),
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Section Header with horizontal line, Club Operational Details pill badge & + Days & Time button
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14.0),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 3.0,
                decoration: const BoxDecoration(
                  gradient: AppTheme.sectionDividerLineGradient,
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Left Pill Badge: "Club Operational Details"
                  Container(
                    margin: const EdgeInsets.only(left: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(50),
                      boxShadow: const [AppTheme.sectionHeaderPillShadow],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(50),
                      child: Stack(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: const BoxDecoration(
                              gradient: AppTheme.sectionHeaderPillGradient,
                            ),
                            child: Text(
                              'Club Operational Details',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.profileCardText,
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Container(
                                decoration: const BoxDecoration(
                                  gradient: AppTheme.sectionHeaderPillInnerShadowGradient,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Right Pill Button: "+ Days & Time"
                  if (widget.isEditMode)
                    Container(
                      margin: const EdgeInsets.only(right: 4),
                      child: GestureDetector(
                        onTap: () => _addTimeSlot(branchIndex),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1B263B),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white, width: 1.0),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            '+ Days & Time',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        ...operationalDetails.asMap().entries.map((entry) {
          return _buildServiceDayTimeRow(
            branchIndex: branchIndex,
            timeSlot: entry.value,
            dayIndex: entry.key,
            totalSlots: operationalDetails.length,
          );
        }),
      ],
    );
  }

  Widget _buildServiceDayTimeRow({
    required int branchIndex,
    required Map<String, dynamic> timeSlot,
    required int dayIndex,
    required int totalSlots,
  }) {
    final startTime = timeSlot['startTime'] is TimeOfDay
        ? timeSlot['startTime'] as TimeOfDay
        : null;
    final endTime = timeSlot['endTime'] is TimeOfDay
        ? timeSlot['endTime'] as TimeOfDay
        : null;
    final dayValue = (timeSlot['openDays'] ?? '').toString().trim();

    String? matchedDay;
    if (dayValue.isNotEmpty) {
      for (final opt in _openDaysOptions) {
        if (opt.toLowerCase() == dayValue.toLowerCase()) {
          matchedDay = opt;
          break;
        }
      }
    }
    final displayDay = matchedDay ?? (dayValue.isNotEmpty ? dayValue : null);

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
              value: displayDay,
              items: _openDaysOptions,
              hint: 'Select day',
              isRequired: true,
              enabled: widget.isEditMode,
              onChanged: (value) {
                if (value != null && widget.isEditMode) {
                  setState(() => timeSlot['openDays'] = value);
                  _scheduleAutoSave();
                }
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
              enabled: widget.isEditMode,
              onStartTimeTap: !widget.isEditMode
                  ? () {}
                  : () async {
                      final picked = await showAppTimePicker(
                        context: context,
                        initialTime: startTime ?? const TimeOfDay(hour: 9, minute: 0),
                      );
                      if (picked != null && mounted) {
                        setState(() => timeSlot['startTime'] = picked);
                        _scheduleAutoSave();
                      }
                    },
              onEndTimeTap: !widget.isEditMode
                  ? () {}
                  : () async {
                      final picked = await showAppTimePicker(
                        context: context,
                        initialTime: endTime ?? const TimeOfDay(hour: 18, minute: 0),
                      );
                      if (picked != null && mounted) {
                        setState(() => timeSlot['endTime'] = picked);
                        _scheduleAutoSave();
                      }
                    },
            ),
          ),

          // Delete Icon Button (starts from second index, i.e. dayIndex > 0)
          if (widget.isEditMode && dayIndex > 0) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () => _removeTimeSlot(branchIndex, dayIndex),
              child: Image.asset(Images.deleteIcon, height: 20, width: 20),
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
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected ? const Color(0xFF1B263B) : Colors.black87,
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
    bool enabled = true,
    required Function(String?) onChanged,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: GestureDetector(
            onTap: enabled
                ? () {
                    _showOverlayDropdownBottomSheet(
                      context: context,
                      title: 'Select $label',
                      items: items,
                      currentValue: value,
                      onSelect: (selectedItem) {
                        onChanged(selectedItem);
                      },
                    );
                  }
                : null,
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
                        fontWeight: value != null ? FontWeight.w500 : FontWeight.normal,
                        color: value != null ? Colors.black : Colors.grey.shade400,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down, color: Colors.black54, size: 18),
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
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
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
    bool enabled = true,
    required VoidCallback onStartTimeTap,
    required VoidCallback onEndTimeTap,
  }) {
    String formatTime(TimeOfDay? t) {
      if (t == null) return '00 : 00';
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
            padding: const EdgeInsets.only(top: 10, bottom: 4, left: 6, right: 6),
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
                        formatTime(startTime),
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: startTime != null ? Colors.black : Colors.grey.shade400,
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
                        formatTime(endTime),
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: endTime != null ? Colors.black : Colors.grey.shade400,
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
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickBranchImage(Map<String, dynamic> branch) async {
    if (!widget.isEditMode) return;
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked != null && mounted) {
        final file = File(picked.path);
        setState(() {
          branch['imageFile'] = file;
          (branch['imageController'] as TextEditingController).text = picked.name;
        });

        final branchId = (branch['id'] is num)
            ? (branch['id'] as num).toInt()
            : int.tryParse('${branch['id']}') ?? 0;

        if (branchId > 0) {
          try {
            await _authRepository.uploadClubBranchImage(
              branchId: branchId,
              imageFile: file,
            );
          } catch (e) {
            debugPrint('Error uploading branch image: $e');
          }
        }

        _scheduleAutoSave();
      }
    } catch (e) {
      debugPrint('Error picking branch image: $e');
    }
  }

  Widget _buildBranchImageSection(Map<String, dynamic> branch) {
    final imgCtrl = branch['imageController'] as TextEditingController;
    final imgFile = branch['imageFile'] as File?;
    final imgUrl = branch['imageUrl'] as String?;
    final hasImage = imgFile != null || (imgUrl != null && imgUrl.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: widget.isEditMode ? () => _pickBranchImage(branch) : null,
          child: AbsorbPointer(
            child: RoundedTextField(
              controller: imgCtrl,
              label: 'Add Club Image',
              hint: 'Select image...',
              enabled: widget.isEditMode,
              hasShadow: true,
              suffix: const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(Icons.attach_file, color: Colors.black87, size: 20),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Stack(
          clipBehavior: Clip.none,
          children: [
            GestureDetector(
              onTap: widget.isEditMode ? () => _pickBranchImage(branch) : null,
              child: CustomPaint(
                painter: _DashedBorderPainter(
                  color: const Color(0xFF90CAF9),
                  strokeWidth: 1.5,
                  borderRadius: 12,
                ),
                child: Container(
                  width: double.infinity,
                  height: 130,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F8FC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: hasImage
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: imgFile != null
                              ? Image.file(
                                  imgFile,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                )
                              : Image.network(
                                  imgUrl!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.image_outlined,
                                            size: 48,
                                            color: Color(0xFF90CAF9),
                                          ),
                                        ],
                                      ),
                                ),
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.image_outlined,
                              size: 48,
                              color: Color(0xFF90CAF9),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            if (hasImage && widget.isEditMode)
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      branch['imageFile'] = null;
                      branch['imageUrl'] = null;
                      imgCtrl.clear();
                    });
                    _scheduleAutoSave();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Color(0xFF007AFF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, size: 14, color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double borderRadius;

  static const double dashWidth = 6.0;
  static const double dashGap = 4.0;

  _DashedBorderPainter({
    this.color = const Color(0xFF90CAF9),
    this.strokeWidth = 1.5,
    this.borderRadius = 12,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(borderRadius),
    );

    final path = Path()..addRRect(rrect);
    final pathMetrics = path.computeMetrics();

    for (final metric in pathMetrics) {
      double distance = 0;
      while (distance < metric.length) {
        final extractPath = metric.extractPath(
          distance,
          (distance + dashWidth).clamp(0, metric.length),
        );
        canvas.drawPath(extractPath, paint);
        distance += dashWidth + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.borderRadius != borderRadius;
  }
}

class _BranchFormFieldCard extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final bool isRequired;
  final String? hintText;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  const _BranchFormFieldCard({
    required this.label,
    required this.controller,
    this.validator,
    this.isRequired = false,
    this.hintText,
    this.onChanged,
    this.enabled = true,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
  });

  @override
  State<_BranchFormFieldCard> createState() => _BranchFormFieldCardState();
}

class _BranchFormFieldCardState extends State<_BranchFormFieldCard> {
  final FocusNode _focusNode = FocusNode();
  final GlobalKey<FormFieldState<String>> _fieldKey =
      GlobalKey<FormFieldState<String>>();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
    widget.controller.addListener(_onControllerChange);
  }

  void _onFocusChange() {
    if (_focusNode.hasFocus != _isFocused) {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    }
  }

  void _onControllerChange() {
    if (mounted) {
      _fieldKey.currentState?.didChange(widget.controller.text);
      setState(() {});
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    widget.controller.removeListener(_onControllerChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showAsterisk = widget.isRequired || widget.validator != null;

    final effectiveValidator = widget.validator ??
        (widget.isRequired
            ? (String? v) {
                final val = widget.controller.text;
                if (val.trim().isEmpty) {
                  return '${widget.label} is required';
                }
                return null;
              }
            : null);

    return FormField<String>(
      key: _fieldKey,
      initialValue: widget.controller.text,
      validator: (v) {
        final val = widget.controller.text;
        if (effectiveValidator != null) {
          return effectiveValidator(val);
        }
        return null;
      },
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (FormFieldState<String> state) {
        final hasError = state.hasError;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.profileCardBackground,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: hasError
                      ? Colors.red
                      : (_isFocused ? const Color(0xFF1D9BF0) : Colors.white),
                  width: hasError || _isFocused ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichText(
                    text: TextSpan(
                      text: widget.label,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF22284F),
                      ),
                      children: [
                        if (showAsterisk)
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
                  const SizedBox(height: 2),
                  TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    readOnly: !widget.enabled,
                    keyboardType: widget.keyboardType,
                    inputFormatters: widget.inputFormatters,
                    onChanged: (val) {
                      state.didChange(val);
                      widget.onChanged?.call(val);
                    },
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF2D3748),
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: widget.hintText,
                      hintStyle: GoogleFonts.poppins(
                        fontSize: 13,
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
                ],
              ),
            ),
            if (hasError && state.errorText != null)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 6),
                child: Text(
                  state.errorText!,
                  style: GoogleFonts.poppins(
                    color: Colors.red,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
