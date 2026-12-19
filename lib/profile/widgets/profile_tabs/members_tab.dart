import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/sub_widgets/member_card.dart';
import 'package:smart_sports/shared/widgets/snack_bar_utils.dart';

import '../../../auth/repository/auth_repository.dart';
import '../../../common/models/club_item.dart';
import '../../../role_specific/common/role_router.dart';

class MembersTab extends StatefulWidget {
  final Color roleColor;
  final bool isMobile;
  final bool isEditMode;
  final int? initialNoOfMembers;
  final List<Map<String, dynamic>>? initialMembersApi;
  final Map<String, dynamic>? mainMemberPreferredClubs;
  final Map<String, dynamic>? mainMemberAddress;
  final List<Map<String, dynamic>>? mainMemberPracticePlans;
  final Future<bool> Function(List<Map<String, dynamic>> members)? onSaveMembersApi;
  final bool useBookingStepBar;
  final UserRole? role;

  const MembersTab({
    super.key,
    required this.roleColor,
    required this.isMobile,
    this.isEditMode = true,
    this.initialNoOfMembers,
    this.initialMembersApi,
    this.mainMemberPreferredClubs,
    this.mainMemberAddress,
    this.mainMemberPracticePlans,
    this.onSaveMembersApi,
    this.useBookingStepBar = false,
    this.role,
  });

  @override
  State<MembersTab> createState() => MembersTabState();
}

class MembersTabState extends State<MembersTab> {
  bool _isUserEdited = false;
  int _numberOfFamilyMembers = 0;
  final List<Map<String, dynamic>> _members = [];
  final _numberOfMembersController = TextEditingController(text: '1');
  final AuthRepository _authRepository = AuthRepository();
  final FocusScopeNode _membersFocusScope = FocusScopeNode();

  // Autosave
  Timer? _autoSaveDebounce;
  bool _isAutoSaving = false;
  bool _hasPendingAutoSave = false;
  String? _lastSavedPayloadJson;

  /// True while the tab is loading/re-loading API data so that callbacks from
  /// MemberCard.initState (e.g. timezone resolution) don't trigger an autosave.
  bool _isInitializing = true;

  bool _isLoadingSports = false;
  List<ClubItem> _availableClubItems = [];

  List<String> _sportsOptions = const [
    // fallback defaults (used until API loads)
    'Tennis',
    'Baseball',
    'Cricket',
    'Basketball',
    'Soccer',
    'Swimming',
    'Golf',
    'Volleyball',
  ];

  @override
  void initState() {
    super.initState();
    _numberOfMembersController.addListener(_onNumberOfMembersChanged);
    _membersFocusScope.addListener(_onMemberFocusChanged);
    _initializeFromApiOrDefaults();
    _loadSports();
    _loadClubs();
    // Allow MemberCard initState callbacks to settle before autosave is armed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _isInitializing = false;
    });
  }

  @override
  void didUpdateWidget(MembersTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isUserEdited &&
        (oldWidget.initialMembersApi != widget.initialMembersApi ||
            oldWidget.initialNoOfMembers != widget.initialNoOfMembers)) {
      _isInitializing = true;
      setState(() => _initializeFromApiOrDefaults());
      // Re-arm autosave after new cards settle.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _isInitializing = false;
      });
    }
  }

  @override
  void dispose() {
    _autoSaveDebounce?.cancel();
    _membersFocusScope.removeListener(_onMemberFocusChanged);
    _membersFocusScope.dispose();
    _numberOfMembersController.dispose();
    super.dispose();
  }

  bool get _isEditingTextField {
    final focusedContext = _membersFocusScope.focusedChild?.context;

    if (focusedContext == null) return false;

    return focusedContext.widget is EditableText ||
        focusedContext.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  void _onMemberFocusChanged() {
    if (!mounted) return;

    if (_isEditingTextField) {
      // Pause autosave while entering information.
      _autoSaveDebounce?.cancel();
    } else if (_isUserEdited) {
      // Resume autosave when editing is completed.
      _scheduleSave();
    }
  }

  void _initializeFromApiOrDefaults() {
    if (_isUserEdited) return;
    final apiMembers = widget.initialMembersApi;
    if (apiMembers != null) {
      final requestedCount = widget.initialNoOfMembers;
      final countFromApi = requestedCount != null && requestedCount > 0
          ? requestedCount
          : apiMembers.length;
      _numberOfFamilyMembers = countFromApi < 0 ? 0 : countFromApi;
      _numberOfMembersController.text = _numberOfFamilyMembers.toString();

      _members
        ..clear()
        ..addAll(
          List.generate(
            _numberOfFamilyMembers,
            (index) => index < apiMembers.length
                ? _fromApiMember(apiMembers[index], index: index)
                : _defaultMember(index),
          ),
        );
      return;
    }

    _initializeMembers();
  }

  String _preferredDefaultCountryCode() {
    // If we already have at least one member with a selected code, reuse it
    // for newly added blank cards (small but helpful, not a "nice-to-have").
    for (final m in _members) {
      final code = (m['countryCode'] ?? '').toString().trim();
      if (code.isNotEmpty) return code.replaceAll('+', '');
    }
    return '';
  }

  Map<String, dynamic> _defaultMember(int index) => {
    'id': null,
    'isHead': index == 0,
    // New cards should be blank by default (better UX, avoids accidental saves).
    'firstName': '',
    'lastName': '',
    'email': '',
    'dateOfBirth': null,
    'gender': 'Select',
    // Store digits only; ext stored separately in `countryCode`.
    'contactNumber': '',
    'countryCode': _preferredDefaultCountryCode(),
    'membershipType': 'Select',
    'sportsInterested': <String>[],
    'skillLevel': null,
    'languageSpoken': null,
    'medicalNotes': '',
    'addressSameAsSignUp': true,
    'practicePlanSameAsMain': true,
    'preferredClubsSameAsMain': true,
    'address': {
      'line1': '',
      'line2': '',
      'city': '',
      'state': '',
      'zipCode': '',
      'country': '',
    },
    'practicePlans': <Map<String, dynamic>>[],
    'preferredClubs': <String>[],
    'distance': 5.0,
  };

  String _digitsOnly(dynamic v) => (v ?? '').toString().replaceAll(RegExp(r'[^0-9]'), '');

  DateTime? _parseDob(dynamic v) {
    final s = (v ?? '').toString().trim();
    if (s.isEmpty) return null;
    // expect yyyy-MM-dd
    try {
      return DateTime.parse(s);
    } catch (_) {
      return null;
    }
  }

  TimeOfDay _parseTime(dynamic v) {
    final s = (v ?? '').toString().trim();
    if (s.isEmpty) return const TimeOfDay(hour: 0, minute: 0);
    final parts = s.split(':');
    if (parts.length < 2) return const TimeOfDay(hour: 0, minute: 0);
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// API may return sports_interested_in as List or as JSON string (e.g. "[\"Volleyball\"]").
  List<String> _parseSportsInterested(dynamic value) {
    if (value == null) return <String>[];
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    if (value is String) {
      try {
        final decoded = json.decode(value);
        if (decoded is List) {
          return decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
    }
    return <String>[];
  }

  Map<String, dynamic> _fromApiMember(Map<String, dynamic> api, {required int index}) {
    final ext = _digitsOnly(api['mobile_phone_ext']);
    final phone = _digitsOnly(api['mobile_phone']);
    final practicePlan = (api['practice_plan'] is List)
        ? (api['practice_plan'] as List).whereType<Map>().map((p) {
            final m = Map<String, dynamic>.from(p);
            return <String, dynamic>{
              'practiceDays': (m['practice_day'] ?? '').toString(),
              'startTime': _parseTime(m['practice_start_time']),
              'endTime': _parseTime(m['practice_end_time']),
              // keep ids for roundtrip if present
              'practice_plan_id': m['practice_plan_id'],
            };
          }).toList()
        : <Map<String, dynamic>>[];

    final preferClubs = (api['prefer_clubs'] is List)
        ? (api['prefer_clubs'] as List)
              .whereType<Map>()
              .map((c) => Map<String, dynamic>.from(c))
              .toList()
        : <Map<String, dynamic>>[];

    final preferClubStrings = preferClubs
        .map((c) {
          final name = (c['club_name'] ?? '').toString().trim();
          return name.isNotEmpty ? name : 'Club #${c['club_id']}';
        })
        .where((s) => s.isNotEmpty)
        .toList();

    final preferClubIds = preferClubs
        .map((c) => int.tryParse('${c['club_id'] ?? ''}'))
        .whereType<int>()
        .toList();

    String? skillLevel;
    final rawSkill = api['skill_level'] ?? api['skill_level_id'];
    if (rawSkill != null) {
      final s = rawSkill.toString().trim();
      if (s == '1') {
        skillLevel = 'Beginner';
      } else if (s == '2') {
        skillLevel = 'Intermediate';
      } else if (s == '3') {
        skillLevel = 'Advanced';
      } else if (s == '4') {
        skillLevel = 'Professional';
      } else if (s.isNotEmpty && s.toLowerCase() != 'null') {
        skillLevel = s;
      }
    }

    final languageSpokenRaw = (api['language_spoken'] ?? '').toString().trim();
    final languageSpoken =
        (languageSpokenRaw.isNotEmpty && languageSpokenRaw.toLowerCase() != 'null')
        ? languageSpokenRaw
        : null;

    final medicalNotesRaw = (api['medical_notes'] ?? '').toString().trim();
    final medicalNotes = medicalNotesRaw.toLowerCase() == 'null' ? '' : medicalNotesRaw;

    return {
      'id': api['id'] ?? index,
      'isHead': index == 0,
      'firstName': (api['firstname'] ?? '').toString(),
      'lastName': (api['lastname'] ?? '').toString(),
      'email': (api['email'] ?? '').toString(),
      'dateOfBirth': _parseDob(api['dob']),
      'gender': (api['gender'] ?? 'Select').toString().trim().isEmpty
          ? 'Select'
          : (api['gender'] ?? 'Select').toString(),
      'countryCode': ext,
      // Store digits only; ext stored separately in `countryCode`.
      'contactNumber': phone,
      'membershipType': (api['membership_type'] ?? 'Select').toString().trim().isEmpty
          ? 'Select'
          : (api['membership_type'] ?? 'Select').toString(),
      'sportsInterested': _parseSportsInterested(api['sports_interested_in']),
      'skillLevel': skillLevel,
      'languageSpoken': languageSpoken,
      'medicalNotes': medicalNotes,
      'addressSameAsSignUp': (api['is_address_is_same_as_user'] == 1),
      'practicePlanSameAsMain': (api['is_practice_plan_same_main_member'] == 1),
      'preferredClubsSameAsMain': (api['is_preferred_clubs_same_main_member'] == 1),
      'address': {
        'line1': (api['address_line_1'] ?? '').toString(),
        'line2': (api['address_line_2'] ?? '').toString(),
        'city': (api['city'] ?? '').toString(),
        'state': (api['state'] ?? '').toString(),
        'zipCode': (api['zip_code'] ?? '').toString(),
        'country': (api['country'] ?? '').toString(),
      },
      'practicePlans': practicePlan,
      'preferredClubs': preferClubStrings,
      'selectedClubIds': preferClubIds,
      'distance': (api['distance_range'] ?? api['distance'] ?? '').toString(),
      'distanceUnit': api['distance_unit']?.toString(),
      // keep raw for roundtrip where possible
      '_api_prefer_clubs': preferClubs,
      '_api_address_id': api['address_id'],
      '_api_time_zone': api['time_zone'],
      '_api_user_id': api['user_id'],
      '_api_member_id': api['member_id'],
    };
  }

  Future<void> _loadSports() async {
    if (_isLoadingSports) return;
    setState(() => _isLoadingSports = true);
    try {
      final response = await _authRepository.getSportsList(isActive: 1);
      final names =
          response.data
              .map((s) => s.sportsName)
              .where((s) => s.trim().isNotEmpty)
              .toSet()
              .toList()
            ..sort();
      if (mounted && names.isNotEmpty) {
        setState(() => _sportsOptions = names);
      }
    } catch (_) {
      // Keep fallback list on error
    } finally {
      if (mounted) setState(() => _isLoadingSports = false);
    }
  }

  Future<void> _loadClubs() async {
    try {
      final clubs = await _authRepository.getClubsList();
      if (mounted && clubs.isNotEmpty) {
        setState(() => _availableClubItems = clubs);
      }
    } catch (_) {}
  }

  void _onNumberOfMembersChanged() {
    final text = _numberOfMembersController.text;
    if (text.isEmpty) return;

    final count = int.tryParse(text);
    if (count != null && count >= 0 && count <= 20 && count != _numberOfFamilyMembers) {
      _updateNumberOfMembers(count);
    }
  }

  void _initializeMembers() {
    _members.clear();
    for (int i = 0; i < _numberOfFamilyMembers; i++) {
      _members.add(_defaultMember(i));
    }
  }

  void _updateNumberOfMembers(int count) {
    _isUserEdited = true;
    setState(() {
      final previous = List<Map<String, dynamic>>.from(_members);
      _numberOfFamilyMembers = count;
      if (_numberOfMembersController.text != count.toString()) {
        _numberOfMembersController.text = count.toString();
      }
      // Preserve existing entries; only add/remove at the end.
      if (count <= 0) {
        _members.clear();
        return;
      }
      if (previous.isEmpty) {
        _initializeMembers();
        return;
      }

      final next = <Map<String, dynamic>>[];
      final keep = count < previous.length ? count : previous.length;
      for (int i = 0; i < keep; i++) {
        final m = Map<String, dynamic>.from(previous[i]);
        m['isHead'] = (i == 0);
        next.add(m);
      }
      for (int i = keep; i < count; i++) {
        next.add(_defaultMember(i));
      }
      _members
        ..clear()
        ..addAll(next);
    });
    _scheduleSave();
  }

  List<Map<String, dynamic>> _buildApiMembersPayload() {
    return _members.map((m) {
      final address = (m['address'] is Map)
          ? Map<String, dynamic>.from(m['address'] as Map)
          : <String, dynamic>{};
      final ext = _digitsOnly(m['countryCode']);
      final phone = _digitsOnly(m['contactNumber']);

      final sports = (m['sportsInterested'] is List)
          ? (m['sportsInterested'] as List).map((e) => e.toString()).toList()
          : <String>[];

      final practicePlans = (m['practicePlans'] is List)
          ? (m['practicePlans'] as List).whereType<Map>().map((p) {
              final mp = Map<String, dynamic>.from(p);
              final start = mp['startTime'] is TimeOfDay
                  ? mp['startTime'] as TimeOfDay
                  : _parseTime(mp['practice_start_time']);
              final end = mp['endTime'] is TimeOfDay
                  ? mp['endTime'] as TimeOfDay
                  : _parseTime(mp['practice_end_time']);
              return <String, dynamic>{
                'practice_plan_id': mp['practice_plan_id'] ?? 0,
                'practice_day': (mp['practiceDays'] ?? mp['practice_day'] ?? '')
                    .toString(),
                'practice_start_time': _formatTime(start),
                'practice_end_time': _formatTime(end),
              };
            }).toList()
          : <Map<String, dynamic>>[];

      final preferClubsRaw = (m['_api_prefer_clubs'] is List)
          ? (m['_api_prefer_clubs'] as List)
                .whereType<Map>()
                .where((e) => e['club_id'] != null)
                .map((e) => <String, dynamic>{'club_id': e['club_id']})
                .toList()
          : <Map<String, dynamic>>[];

      final skillLevelId = (() {
        switch ((m['skillLevel'] ?? '').toString().trim().toLowerCase()) {
          case 'beginner':
            return 1;
          case 'intermediate':
            return 2;
          case 'advanced':
            return 3;
          case 'professional':
            return 4;
          default:
            return null;
        }
      })();

      return <String, dynamic>{
        'id': m['id'],
        'user_id': m['_api_user_id'],
        'member_id': m['_api_member_id'],
        'firstname': (m['firstName'] ?? '').toString(),
        'lastname': (m['lastName'] ?? '').toString(),
        'email': (m['email'] ?? '').toString(),
        'dob': (m['dateOfBirth'] is DateTime)
            ? (m['dateOfBirth'] as DateTime).toIso8601String().split('T').first
            : '',
        'gender': (() {
          final g = (m['gender'] ?? '').toString().trim();
          return (g.isEmpty || g == 'Select') ? '' : g;
        })(),
        'mobile_phone_ext': ext,
        'mobile_phone': phone,
        'membership_type': (() {
          final mt = (m['membershipType'] ?? '').toString().trim();
          return (mt.isEmpty || mt == 'Select') ? '' : mt;
        })(),
        'sports_interested_in': sports,
        'skill_level_id': skillLevelId,
        'skill_level': m['skillLevel'],
        'language_spoken': m['languageSpoken'],
        'medical_notes': (m['medicalNotes'] ?? '').toString().trim().isNotEmpty
            ? (m['medicalNotes'] ?? '').toString().trim()
            : null,
        'is_address_is_same_as_user': (m['addressSameAsSignUp'] == true) ? 1 : 0,
        'address_id': m['_api_address_id'],
        'is_practice_plan_same_main_member': (m['practicePlanSameAsMain'] == true)
            ? 1
            : 0,
        'is_preferred_clubs_same_main_member': (m['preferredClubsSameAsMain'] == true)
            ? 1
            : 0,
        'zip_code': (address['zipCode'] ?? '').toString(),
        'city': (address['city'] ?? '').toString(),
        'state': (address['state'] ?? '').toString(),
        'country': (address['country'] ?? '').toString(),
        'address_line_1': (address['line1'] ?? '').toString(),
        'address_line_2': (address['line2'] ?? '').toString(),
        'address_line_3': null,
        'time_zone': m['_api_time_zone'],
        'prefer_clubs': preferClubsRaw,
        if (preferClubsRaw.isNotEmpty)
          'preferred_club': jsonEncode(preferClubsRaw.map((e) => e['club_id']).toList()),
        'distance_range': (m['preferredClubsSameAsMain'] != true)
            ? num.tryParse((m['distance'] ?? '').toString().trim())
            : null,
        'distance_unit':
            (m['preferredClubsSameAsMain'] != true &&
                (m['distance'] ?? '').toString().trim().isNotEmpty)
            ? ((m['distanceUnit'] ?? '').toString().trim().isNotEmpty
                  ? m['distanceUnit'].toString().trim().toLowerCase()
                  : 'km')
            : null,
        'practice_plan': practicePlans,
      }..removeWhere(
        (k, v) =>
            k == 'time_zone' ? false : (v == null || (v is String && v.trim().isEmpty)),
      );
    }).toList();
  }

  // ── Autosave ──────────────────────────────────────────────────────────────

  /// Debounce: waits 1 500 ms after the last change before calling [_autoSave].
  // void _scheduleSave() {
  //   if (_isInitializing)
  //     return; // ignore init-time callbacks (e.g. from MemberCard timezone resolution)
  //   if (widget.onSaveMembersApi == null) return; // nothing to save
  //   _autoSaveDebounce?.cancel();
  //   _autoSaveDebounce = Timer(const Duration(milliseconds: 1500), _autoSave);
  // }

  /// Silently saves member data when all required fields are filled.
  /// Unlike [saveToApi] this never shows error SnackBars — it just skips
  /// the save quietly if the data is incomplete, and only shows a success
  /// message when the save actually succeeds.
  ///
  void _scheduleSave() {
    _autoSaveDebounce?.cancel();

    if (!mounted ||
        _isInitializing ||
        !widget.isEditMode ||
        !_isUserEdited ||
        widget.onSaveMembersApi == null) {
      return;
    }

    // Do not schedule autosave while editing a text field.
    if (_isEditingTextField) return;

    _autoSaveDebounce = Timer(const Duration(milliseconds: 1500), _autoSave);
  }

  Future<void> _autoSave() async {
    if (!mounted || _isInitializing || !widget.isEditMode || !_isUserEdited) {
      return;
    }
    if (_isEditingTextField) {
      return;
    }
    final cb = widget.onSaveMembersApi;
    if (cb == null) return;
    if (_isAutoSaving) {
      _hasPendingAutoSave = true;
      return;
    }

    // Quiet validation: skip autosave if any required field or unchecked
    // "same as" section has empty fields.
    for (final m in _members) {
      final firstName = (m['firstName'] ?? '').toString().trim();
      final lastName = (m['lastName'] ?? '').toString().trim();
      final email = (m['email'] ?? '').toString().trim();
      final phone = _digitsOnly(m['contactNumber']);
      if (firstName.isEmpty ||
          lastName.isEmpty ||
          email.isEmpty ||
          !email.contains('@') ||
          !email.contains('.') ||
          phone.isEmpty) {
        return; // not ready to autosave yet
      }

      final addressSame = (m['addressSameAsSignUp'] as bool?) ?? true;
      if (!addressSame) {
        final address = (m['address'] as Map?) ?? {};
        final line1 = (address['line1'] ?? '').toString().trim();
        final city = (address['city'] ?? '').toString().trim();
        final state = (address['state'] ?? '').toString().trim();
        final zipCode = (address['zipCode'] ?? '').toString().trim();
        final country = (address['country'] ?? '').toString().trim();
        if (line1.isEmpty ||
            city.isEmpty ||
            state.isEmpty ||
            zipCode.isEmpty ||
            country.isEmpty) {
          return;
        }
      }

      final practicePlanSame = (m['practicePlanSameAsMain'] as bool?) ?? true;
      if (!practicePlanSame) {
        final plans = (m['practicePlans'] as List?) ?? const [];
        if (plans.isEmpty) return;
        for (final p in plans) {
          if (p is! Map) return;
          final day = (p['practiceDays'] ?? p['practice_day'] ?? '').toString().trim();
          final startTime = p['startTime'];
          final endTime = p['endTime'];
          final hasStart =
              startTime is TimeOfDay ||
              (startTime?.toString().trim().isNotEmpty ?? false);
          final hasEnd =
              endTime is TimeOfDay || (endTime?.toString().trim().isNotEmpty ?? false);
          if (day.isEmpty || !hasStart || !hasEnd) {
            return;
          }
        }
      }
    }

    final payload = _buildApiMembersPayload();
    final payloadJson = jsonEncode(payload);
    if (_lastSavedPayloadJson == payloadJson) {
      return;
    }

    _isAutoSaving = true;
    try {
      final success = await cb(payload);
      if (success) {
        _lastSavedPayloadJson = payloadJson;
        final currentPayloadJson = jsonEncode(_buildApiMembersPayload());

        _isUserEdited = currentPayloadJson != payloadJson;

        if (_isUserEdited) {
          _hasPendingAutoSave = true;
        }
        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Member details saved successfully!'),
              backgroundColor: widget.roleColor,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      }
    } catch (_) {
      // Autosave errors are intentionally silent — the user did not tap Save.
    } finally {
      _isAutoSaving = false;
      if (_hasPendingAutoSave && mounted) {
        _hasPendingAutoSave = false;
        _scheduleSave();
      }
    }
  }

  // ── Manual save (called by parent via GlobalKey) ───────────────────────────

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<bool> saveToApi() async {
    // Validate each member card before sending payload
    for (int i = 0; i < _members.length; i++) {
      final m = _members[i];
      final memberTitle = i == 0 ? 'Member 1 (Head)' : 'Member ${i + 1}';

      final firstName = (m['firstName'] ?? '').toString().trim();
      final lastName = (m['lastName'] ?? '').toString().trim();
      final email = (m['email'] ?? '').toString().trim();
      final phone = _digitsOnly(m['contactNumber']);

      if (firstName.isEmpty) {
        _showErrorSnackBar('Please enter First Name for $memberTitle.');
        return false;
      }
      if (lastName.isEmpty) {
        _showErrorSnackBar('Please enter Last Name for $memberTitle.');
        return false;
      }
      if (email.isEmpty) {
        _showErrorSnackBar('Please enter Email Address for $memberTitle.');
        return false;
      }
      if (!email.contains('@') || !email.contains('.')) {
        _showErrorSnackBar('Please enter a valid Email Address for $memberTitle.');
        return false;
      }
      if (phone.isEmpty) {
        _showErrorSnackBar('Please enter Contact Number for $memberTitle.');
        return false;
      }
      final addressSame = (m['addressSameAsSignUp'] as bool?) ?? true;
      if (!addressSame) {
        final address = (m['address'] as Map?) ?? {};
        final line1 = (address['line1'] ?? '').toString().trim();
        final city = (address['city'] ?? '').toString().trim();
        final zipCode = (address['zipCode'] ?? '').toString().trim();
        if (line1.isEmpty || city.isEmpty || zipCode.isEmpty) {
          SnackBarUtils.showWarning(
            context,
            message: 'Please fill all the required details',
          );
          return false;
        }
      }
    }

    final cb = widget.onSaveMembersApi;
    if (cb == null) return true;

    final payload = _buildApiMembersPayload();
    final payloadJson = jsonEncode(payload);
    final success = await cb(payload);
    if (success) {
      _lastSavedPayloadJson = payloadJson;
      final currentPayloadJson = jsonEncode(_buildApiMembersPayload());
      _isUserEdited = currentPayloadJson != payloadJson;

      if (_isUserEdited && mounted) {
        _scheduleSave();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Member details saved successfully!'),
            backgroundColor: widget.roleColor,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
    return success;
  }

  void _updateMember(int index, Map<String, dynamic> updatedMember) {
    _isUserEdited = true;
    setState(() {
      _members[index] = updatedMember;
    });
    _scheduleSave();
  }

  @override
  Widget build(BuildContext context) {
    return FocusScope(
      node: _membersFocusScope,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Number of Family Members Section
              _buildNumberOfMembersSection(),
              const SizedBox(height: 24),
              if (_members.isEmpty) ...[
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.people_outline, size: 44, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          widget.isEditMode
                              ? 'No members yet. Increase the count to add members.'
                              : 'No members found.',
                          style: TextStyle(color: Colors.grey.shade700),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              // Members List
              ...List.generate(_members.length, (index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: MemberCard(
                    roleColor: widget.roleColor,
                    isMobile: widget.isMobile,
                    member: _members[index],
                    memberIndex: index,
                    isHead: index == 0,
                    useMembersGradient: true,
                    useBookingStepBar: widget.useBookingStepBar,
                    role: widget.role,
                    isEditMode: widget.isEditMode,
                    availableSports: _sportsOptions,
                    availableClubs: _availableClubItems,
                    mainMemberPreferredClubs: widget.mainMemberPreferredClubs,
                    mainMemberAddress: widget.mainMemberAddress,
                    mainMemberPracticePlans: widget.mainMemberPracticePlans,
                    onUpdate: (updatedMember) {
                      _updateMember(index, updatedMember);
                    },
                  ),
                );
              }),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumberOfMembersSection() {
    final title = widget.role == UserRole.corporate
        ? 'Number Of Members'
        : 'Number Of Family Members';

    return Container(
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
            title,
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
                    controller: _numberOfMembersController,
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
                      hintText: 'Enter number (1-20)',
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
                    _numberOfMembersController.text.isEmpty
                        ? '0'
                        : _numberOfMembersController.text,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
