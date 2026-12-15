import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/auth/screens/membership_plans/common_membership_plan.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/services/map_service.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/practice_plan_validation.dart';
import 'package:smart_sports/shared/widgets/form/city_search_field.dart';
import 'package:smart_sports/shared/widgets/form/club_selection_sheet.dart';
import 'package:smart_sports/shared/widgets/form/phone_code_dropdown.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/same_as_signup_checkbox.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';
import 'package:smart_sports/shared/widgets/form/sports_multi_select.dart';
import 'package:smart_sports/shared/widgets/form/time_picker_helper.dart';
import 'package:smart_sports/shared/widgets/nearest_clubs_map_widget.dart';

import '../../../common/models/club_item.dart';
import '../../../core/constants/registration_constants.dart';
import '../../../core/exceptions/api_exception.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/auth_utils.dart';
import '../../../core/utils/validators.dart';
import '../../../onboarding/models/landing_data_model.dart';
import '../../repository/auth_repository.dart';
import '../../utils/signup_details_helper.dart';
import 'widgets/standard_income_payment_gateway_dialog.dart';

class FamilyDetailsPage extends ConsumerStatefulWidget {
  const FamilyDetailsPage({super.key});

  @override
  ConsumerState<FamilyDetailsPage> createState() => _FamilyDetailsPageState();
}

class _FamilyDetailsPageState extends ConsumerState<FamilyDetailsPage> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final TextEditingController _numberOfMembersController =
      TextEditingController(text: '0');
  Timer? _debounceTimer;
  static const int _maxFamilyMembers = 10;

  // Member data list
  final List<Map<String, dynamic>> _members = [];

  List<ClubItem> _availableClubItems = [];

  List<String> _allSports = [];
  bool _isLoadingSports = false;
  final AuthRepository _authRepository = AuthRepository();

  // Club days from API
  List<MstClubDay> _clubDays = [];
  bool _isLoadingClubDays = false;

  // Membership Age Groups
  List<MstMembershipAgeGroup> _membershipAgeGroups = [];
  bool _isLoadingMembershipAgeGroups = false;

  // Time zones
  List<TimeZoneItem> _timeZones = [];
  bool _timeZonesLoading = false;

  // Distance units
  List<DistanceUnit> _distanceUnits = [];

  // Main user's location cache
  double? _mainUserLatitude;
  double? _mainUserLongitude;
  bool _isLoadingMainUserLocation = false;

  Future<void> _loadMainUserLocation() async {
    if (_mainUserLatitude != null && _mainUserLongitude != null) return;
    if (_isLoadingMainUserLocation) return;
    _isLoadingMainUserLocation = true;
    try {
      final userIdStr = await StorageService().getString('user_id');
      if (userIdStr != null) {
        final userId = int.tryParse(userIdStr);
        if (userId != null) {
          final profile = await _authRepository.getProfile(userId);
          final addressParts = <String>[];
          if (profile.addressLine1 != null &&
              profile.addressLine1!.trim().isNotEmpty) {
            addressParts.add(profile.addressLine1!.trim());
          }
          if (profile.addressLine2 != null &&
              profile.addressLine2!.trim().isNotEmpty) {
            addressParts.add(profile.addressLine2!.trim());
          }
          if (profile.city != null && profile.city!.trim().isNotEmpty) {
            addressParts.add(profile.city!.trim());
          }
          if (profile.state != null && profile.state!.trim().isNotEmpty) {
            addressParts.add(profile.state!.trim());
          }
          if (profile.country != null && profile.country!.trim().isNotEmpty) {
            addressParts.add(profile.country!.trim());
          }
          if (profile.zipCode != null && profile.zipCode!.trim().isNotEmpty) {
            addressParts.add(profile.zipCode!.trim());
          }

          if (addressParts.isNotEmpty) {
            final fullAddress = addressParts.join(', ');
            final mapService = MapService();
            final position = await mapService.addressToCoordinates(fullAddress);
            if (position != null) {
              _mainUserLatitude = position.latitude;
              _mainUserLongitude = position.longitude;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error getting main user address coordinates: $e');
    }

    // Fallback to current GPS location if profile address coordinates are not retrieved
    if (_mainUserLatitude == null || _mainUserLongitude == null) {
      try {
        final mapService = MapService();
        final position = await mapService.getCurrentPosition();
        if (position != null) {
          _mainUserLatitude = position.latitude;
          _mainUserLongitude = position.longitude;
        }
      } catch (e) {
        debugPrint('Error getting current position fallback: $e');
      }
    }
    _isLoadingMainUserLocation = false;
  }

  @override
  void initState() {
    super.initState();
    StorageService()
        .getString(RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP)
        .then((currentStep) {
          if (currentStep != '3' &&
              currentStep != '4' &&
              currentStep != '5' &&
              currentStep != 'End') {
            AuthService().updateStoredRegistrationStep('2');
          }
        });
    StorageService().saveString('user_role', 'member');
    _numberOfMembersController.addListener(_onNumberOfMembersChanged);
    _initializeMembers();
    _loadSports();
    _loadMembershipAgeGroups();
    _loadTimeZones();
    _loadClubs();
    _loadDistanceUnits();
    _loadMainUserLocation().then((_) {
      if (mounted) {
        setState(() {
          for (var member in _members) {
            if (member['addressSameAsSignup'] as bool) {
              member['userLatitude'] = _mainUserLatitude;
              member['userLongitude'] = _mainUserLongitude;
            }
          }
        });
        for (var member in _members) {
          _loadNearbyBranchesForMember(member);
        }
      }
    });
    _loadClubDays().then((_) {
      // Initialize practice plans after club days are loaded
      if (mounted) {
        _initializePracticePlansForAllMembers();
      }
    });
  }

  Future<void> _loadClubs() async {
    if (!mounted) return;
    try {
      final clubs = await _authRepository.getClubsList();
      if (mounted) setState(() => _availableClubItems = clubs);
    } catch (_) {}
  }

  Future<void> _loadDistanceUnits() async {
    try {
      final units = await _authRepository.getDistanceUnits();
      if (mounted) {
        setState(() {
          _distanceUnits = units;
        });
      }
    } catch (_) {}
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
        for (final member in _members) {
          _updateMemberTimeZone(member);
        }
      }
    } catch (_) {
      if (mounted) setState(() => _timeZonesLoading = false);
    }
  }

  Widget _buildMemberTimeZoneOffsetBox(Map<String, dynamic> member) {
    Widget childWidget;
    if (_timeZonesLoading) {
      childWidget = const Center(
        child: SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            color: Color(0xFF97BAD6),
          ),
        ),
      );
    } else {
      final tz = member['selectedTimeZone'] as TimeZoneItem?;
      childWidget = Text(
        tz != null ? tz.currentUtcOffset : '—',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: tz != null ? Colors.black : Colors.grey.shade500,
        ),
      );
    }

    final box = Container(
      height: 48,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1),
      ),
      alignment: Alignment.centerLeft,
      child: childWidget,
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        box,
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
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Text(
              'Offset',
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.onboardingActiveNavy,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _updateMemberTimeZone(Map<String, dynamic> member) {
    if (_timeZones.isEmpty) return;
    final countryCtrl =
        (member['addressControllers'] as Map<String, dynamic>)['country']
            as TextEditingController;
    final country = countryCtrl.text.trim();
    if (country.isEmpty) {
      if (mounted) setState(() => member['selectedTimeZone'] = null);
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
    if (mounted) setState(() => member['selectedTimeZone'] = match);
  }

  Future<void> _prefillFamilyMemberAddress(Map<String, dynamic> member) async {
    final addrMap = member['addressControllers'] as Map<String, dynamic>?;
    if (addrMap == null) return;
    final addr = await SignupDetailsHelper.getSignupAddress(ref);
    if (!mounted) return;
    final a1Ctrl = addrMap['address1'] as TextEditingController?;
    final a2Ctrl = addrMap['address2'] as TextEditingController?;
    final cityCtrl = addrMap['city'] as TextEditingController?;
    final stateCtrl = addrMap['state'] as TextEditingController?;
    final zipCtrl = addrMap['zip'] as TextEditingController?;
    final countryCtrl = addrMap['country'] as TextEditingController?;

    if (a1Ctrl != null &&
        a1Ctrl.text.trim().isEmpty &&
        (addr['addressLine1']?.isNotEmpty ?? false)) {
      a1Ctrl.text = addr['addressLine1']!;
    }
    if (a2Ctrl != null &&
        a2Ctrl.text.trim().isEmpty &&
        (addr['addressLine2']?.isNotEmpty ?? false)) {
      a2Ctrl.text = addr['addressLine2']!;
    }
    if (cityCtrl != null &&
        cityCtrl.text.trim().isEmpty &&
        (addr['city']?.isNotEmpty ?? false)) {
      cityCtrl.text = addr['city']!;
    }
    if (stateCtrl != null &&
        stateCtrl.text.trim().isEmpty &&
        (addr['state']?.isNotEmpty ?? false)) {
      stateCtrl.text = addr['state']!;
    }
    if (zipCtrl != null &&
        zipCtrl.text.trim().isEmpty &&
        (addr['zipCode']?.isNotEmpty ?? false)) {
      zipCtrl.text = addr['zipCode']!;
    }
    if (countryCtrl != null &&
        countryCtrl.text.trim().isEmpty &&
        (addr['country']?.isNotEmpty ?? false)) {
      countryCtrl.text = addr['country']!;
      _updateMemberTimeZone(member);
    }
    if (member['selectedTimeZone'] == null &&
        (addr['timeZone']?.isNotEmpty ?? false)) {
      final tz = addr['timeZone']!;
      if (_timeZones.isNotEmpty) {
        final match = _timeZones.cast<TimeZoneItem?>().firstWhere(
          (t) => t?.timeZone.toLowerCase() == tz.toLowerCase(),
          orElse: () => null,
        );
        if (match != null) {
          setState(() => member['selectedTimeZone'] = match);
        }
      }
    }
  }

  Future<void> _loadClubDays() async {
    if (!mounted) return;

    setState(() {
      _isLoadingClubDays = true;
    });

    try {
      final response = await _authRepository.getClubDays(
        perPage: 1000,
        orderBy: 'id|ASC',
        isActive: 1,
        page: 1,
      );

      if (mounted) {
        setState(() {
          _clubDays = AppDateUtils.sortClubDays(response.data.data);
          _isLoadingClubDays = false;
          // Update default days in existing per-member practice plans
          for (var member in _members) {
            final plans = member['practicePlans'] as List<Map<String, dynamic>>;
            for (var plan in plans) {
              final practiceDays = plan['practiceDays'] as String?;
              if (practiceDays == 'Weekdays' || practiceDays == 'Weekend') {
                plan['practiceDays'] = null;
              }
            }
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingClubDays = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load club days: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadSports() async {
    if (!mounted) return;

    setState(() {
      _isLoadingSports = true;
    });

    try {
      final response = await _authRepository.getSportsList(
        orderBy: 'id|ASC',
        isActive: 1,
      );

      if (mounted) {
        setState(() {
          _allSports = response.data.map((sport) => sport.sportsName).toList();
          _isLoadingSports = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingSports = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load sports: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadMembershipAgeGroups() async {
    if (!mounted) return;
    setState(() => _isLoadingMembershipAgeGroups = true);
    try {
      final response = await _authRepository.getMembershipAgeGroups(
        isActive: 1,
        orderBy: 'id|ASC',
      );
      if (mounted) {
        setState(() {
          _membershipAgeGroups = response.data;
          _isLoadingMembershipAgeGroups = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingMembershipAgeGroups = false);
        debugPrint('Error loading membership age groups: $e');
      }
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _numberOfMembersController.dispose();
    _scrollController.dispose();
    for (var member in _members) {
      for (var controller in (member['controllers'] as Map).values) {
        if (controller is TextEditingController) controller.dispose();
      }
      for (var controller in (member['addressControllers'] as Map).values) {
        if (controller is TextEditingController) controller.dispose();
      }
      (member['distanceController'] as TextEditingController).dispose();
    }
    super.dispose();
  }

  void _initializeMembers() {
    final numberOfMembers =
        int.tryParse(_numberOfMembersController.text.trim()) ?? 0;
    _members.clear();

    for (int i = 0; i < numberOfMembers; i++) {
      _members.add(_createMemberData(i + 1));
    }
  }

  Future<void> _loadNearbyBranchesForMember(Map<String, dynamic> member) async {
    if (!mounted) return;

    final addressSameAsSignup = member['addressSameAsSignup'] as bool;
    final addressControllers =
        member['addressControllers'] as Map<String, dynamic>;

    double? lat = member['userLatitude'] as double?;
    double? lng = member['userLongitude'] as double?;

    if (lat == null || lng == null) {
      Position? position;
      if (addressSameAsSignup) {
        if (_mainUserLatitude != null && _mainUserLongitude != null) {
          lat = _mainUserLatitude;
          lng = _mainUserLongitude;
        } else {
          await _loadMainUserLocation();
          lat = _mainUserLatitude;
          lng = _mainUserLongitude;
        }
      } else {
        // Load from member's custom address controllers
        final address1 =
            (addressControllers['address1'] as TextEditingController).text
                .trim();
        final address2 =
            (addressControllers['address2'] as TextEditingController).text
                .trim();
        final city = (addressControllers['city'] as TextEditingController).text
            .trim();
        final state = (addressControllers['state'] as TextEditingController)
            .text
            .trim();
        final country = (addressControllers['country'] as TextEditingController)
            .text
            .trim();
        final zip = (addressControllers['zip'] as TextEditingController).text
            .trim();

        final addressParts = <String>[];
        if (address1.isNotEmpty) addressParts.add(address1);
        if (address2.isNotEmpty) addressParts.add(address2);
        if (city.isNotEmpty) addressParts.add(city);
        if (state.isNotEmpty) addressParts.add(state);
        if (country.isNotEmpty) addressParts.add(country);
        if (zip.isNotEmpty) addressParts.add(zip);

        if (addressParts.isNotEmpty) {
          try {
            final mapService = MapService();
            position = await mapService.addressToCoordinates(
              addressParts.join(', '),
            );
          } catch (e) {
            debugPrint('Error getting member address coordinates: $e');
          }
        }
      }

      // Fallback to current GPS location only if location is still null
      if (position == null && (lat == null || lng == null)) {
        try {
          final mapService = MapService();
          position = await mapService.getCurrentPosition();
        } catch (e) {
          debugPrint('Error getting current position: $e');
        }
      }

      if (position != null) {
        lat = position.latitude;
        lng = position.longitude;
      }

      if (lat != null && lng != null) {
        if (mounted) {
          setState(() {
            member['userLatitude'] = lat;
            member['userLongitude'] = lng;
          });
        }
      }
    }

    final distanceController =
        member['distanceController'] as TextEditingController;
    final distanceVal = double.tryParse(distanceController.text.trim());
    final distanceUnit = member['distanceUnit'] as DistanceUnit?;

    if (distanceVal == null || distanceUnit == null) {
      if (mounted) {
        setState(() {
          member['nearbyBranches'] = <NearbyBranchItem>[];
        });
      }
      return;
    }

    final isKm = distanceUnit.name.toLowerCase() == 'km';
    final queryDistance = isKm ? distanceVal * 0.621371 : distanceVal;

    setState(() => member['isLoadingNearbyBranches'] = true);
    try {
      final result = await _authRepository.getNearbyBranches(
        distanceFrom: 0,
        distanceTo: queryDistance,
        type: 'all_clubs',
        userLatitude: lat,
        userLongitude: lng,
      );
      if (mounted) {
        setState(() {
          member['nearbyBranches'] = result.branches;
          member['isLoadingNearbyBranches'] = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => member['isLoadingNearbyBranches'] = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not load nearby clubs: ${e.toString()}'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  Map<String, dynamic> _createMemberData(int memberNumber) {
    final addressControllers = <String, dynamic>{
      'address1': TextEditingController(),
      'address2': TextEditingController(),
      'city': TextEditingController(),
      'state': TextEditingController(),
      'zip': TextEditingController(),
      'country': TextEditingController(),
    };

    final distanceController = TextEditingController();

    final member = <String, dynamic>{
      'memberNumber': memberNumber,
      'isHead': memberNumber == 1,
      'controllers': {
        'firstName': TextEditingController(),
        'lastName': TextEditingController(),
        'email': TextEditingController(),
        'dateOfBirth': TextEditingController(),
        'gender': null,
        'contactNumber': TextEditingController(),
        'countryCode': '+91',
        'membershipType': null,
        'sports': <String>[],
        'skillLevel': null,
        'languageSpoken': null,
        'medicalNotes': TextEditingController(),
      },
      'addressSameAsSignup': true,
      'addressControllers': addressControllers,
      'selectedTimeZone': null,
      'practicePlanSameAsMain': true,
      'practicePlans': <Map<String, dynamic>>[],
      'preferredClubsSameAsMain': true,
      'selectedClubIds': <int>[],
      'distanceController': distanceController,
      'distanceUnit': null,
      'nearbyBranches': <NearbyBranchItem>[],
      'isLoadingNearbyBranches': false,
      'userLatitude': _mainUserLatitude,
      'userLongitude': _mainUserLongitude,
    };

    (addressControllers['country'] as TextEditingController).addListener(() {
      _updateMemberTimeZone(member);
    });

    distanceController.addListener(() {
      _loadNearbyBranchesForMember(member);
    });

    String lastCity = '';
    (addressControllers['city'] as TextEditingController).addListener(() {
      final newCity = (addressControllers['city'] as TextEditingController).text
          .trim();
      if (!(member['addressSameAsSignup'] as bool) && newCity != lastCity) {
        lastCity = newCity;
        member['userLatitude'] = null;
        member['userLongitude'] = null;
        if (newCity.isNotEmpty) {
          _loadNearbyBranchesForMember(member);
        } else {
          if (mounted && _members.contains(member)) {
            setState(() {
              member['nearbyBranches'] = <NearbyBranchItem>[];
            });
          }
        }
      }
    });

    return member;
  }

  void _onNumberOfMembersChanged() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _applyNumberOfMembers();
    });
  }

  void _applyNumberOfMembers() {
    final text = _numberOfMembersController.text.trim();
    int? count = text.isEmpty ? 0 : int.tryParse(text);
    if (count == null || count < 0) {
      return;
    }

    if (count > _maxFamilyMembers) {
      count = _maxFamilyMembers;
      _numberOfMembersController.value = TextEditingValue(
        text: '$_maxFamilyMembers',
        selection: TextSelection.collapsed(offset: '$_maxFamilyMembers'.length),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum $_maxFamilyMembers family members allowed.'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
    }

    if (count == _members.length) return;

    final controllersToDispose = <TextEditingController>[];

    setState(() {
      if (count! > _members.length) {
        // Add new members
        for (int i = _members.length; i < count; i++) {
          final newMember = _createMemberData(i + 1);
          _members.add(newMember);
          // Initialize practice plans if club days are already loaded
          if (_clubDays.isNotEmpty) {
            (newMember['practicePlans'] as List<Map<String, dynamic>>).add(
              <String, dynamic>{
                'id': 1,
                'practiceDays': null,
                'startTime': '00:00',
                'endTime': '00:00',
              },
            );
          }
        }
      } else if (count < _members.length) {
        // Remove excess members
        for (int i = _members.length - 1; i >= count; i--) {
          var member = _members[i];
          for (var controller in (member['controllers'] as Map).values) {
            if (controller is TextEditingController) {
              controllersToDispose.add(controller);
            }
          }
          for (var controller in (member['addressControllers'] as Map).values) {
            if (controller is TextEditingController) {
              controllersToDispose.add(controller);
            }
          }
          final distCtrl = member['distanceController'];
          if (distCtrl is TextEditingController) {
            controllersToDispose.add(distCtrl);
          }
          _members.removeAt(i);
        }
        // Update member numbers
        for (int i = 0; i < _members.length; i++) {
          _members[i]['memberNumber'] = i + 1;
          _members[i]['isHead'] = i == 0;
        }
      }
    });

    // Safely dispose removed controllers AFTER the widgets have unmounted
    if (controllersToDispose.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final controller in controllersToDispose) {
          try {
            controller.dispose();
          } catch (_) {}
        }
      });
    }
  }

  void _initializePracticePlansForAllMembers() {
    for (var member in _members) {
      if ((member['practicePlans'] as List).isEmpty) {
        member['practicePlans'] = <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 1,
            'practiceDays': null,
            'startTime': '00:00',
            'endTime': '00:00',
          },
        ];
      }
    }
  }

  void _addPracticePlan(Map<String, dynamic> member) {
    setState(() {
      final plans = member['practicePlans'] as List<Map<String, dynamic>>;
      final maxId = plans.fold<int>(
        0,
        (maxVal, p) => (p['id'] is int && (p['id'] as int) > maxVal)
            ? p['id'] as int
            : maxVal,
      );
      plans.add(<String, dynamic>{
        'id': maxId + 1,
        'practiceDays': null,
        'startTime': '00:00',
        'endTime': '00:00',
      });
    });
  }

  void _removePracticePlan(Map<String, dynamic> member, int index) {
    setState(() {
      final plans = member['practicePlans'] as List;
      if (index >= 0 && index < plans.length) {
        plans.removeAt(index);
      }
    });
  }

  Future<void> _selectDate(
    BuildContext context,
    TextEditingController controller,
  ) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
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

    if (picked != null) {
      setState(() {
        controller.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  String _formatDobForApi(String rawDob) {
    final trimmed = rawDob.trim();
    if (trimmed.isEmpty) return trimmed;

    // If already in yyyy-MM-dd format, return as is
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(trimmed)) {
      return trimmed;
    }

    final formats = [
      'MM/dd/yyyy',
      'MM-dd-yyyy',
      'dd/MM/yyyy',
      'dd-MM-yyyy',
      'yyyy/MM/dd',
      'yyyy.MM.dd',
      'dd.MM.yyyy',
      'MM.dd.yyyy',
    ];

    for (final fmt in formats) {
      try {
        final parsed = DateFormat(fmt).parseStrict(trimmed);
        return DateFormat('yyyy-MM-dd').format(parsed);
      } catch (_) {}
    }

    try {
      final parsed = DateTime.parse(trimmed);
      return DateFormat('yyyy-MM-dd').format(parsed);
    } catch (_) {}

    return trimmed;
  }

  Future<void> _selectTime(
    BuildContext context,
    Map<String, dynamic> plan,
    bool isStartTime,
  ) async {
    final preError = PracticePlanValidation.validateBeforePickingTime(
      day: plan['practiceDays'] as String?,
      startTime: plan['startTime'],
      endTime: plan['endTime'],
      isStartTime: isStartTime,
    );
    if (preError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(preError), backgroundColor: Colors.orange),
      );
      return;
    }

    final TimeOfDay? picked = await showAppTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null && mounted) {
      final timeString =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      final parentPlans = _findMemberPlansForPlan(plan);
      if (parentPlans != null) {
        final planIndex = parentPlans.indexOf(plan);
        final error = PracticePlanValidation.validateCandidate(
          allPlans: parentPlans,
          planIndex: planIndex,
          day: plan['practiceDays'] as String?,
          startTime: isStartTime ? timeString : plan['startTime'],
          endTime: isStartTime ? plan['endTime'] : timeString,
        );
        if (error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error), backgroundColor: Colors.orange),
          );
          return;
        }
      }
      setState(() {
        if (isStartTime) {
          plan['startTime'] = timeString;
        } else {
          plan['endTime'] = timeString;
        }
      });
    }
  }

  List<Map<String, dynamic>>? _findMemberPlansForPlan(
    Map<String, dynamic> plan,
  ) {
    for (final m in _members) {
      final plans = (m['practicePlans'] as List?)
          ?.whereType<Map<String, dynamic>>()
          .toList();
      if (plans != null && plans.contains(plan)) {
        return plans;
      }
    }
    return null;
  }

  void _showClubSelection(Map<String, dynamic> member) {
    final distanceController =
        member['distanceController'] as TextEditingController;
    final distanceText = distanceController.text.trim();
    final distanceUnit = member['distanceUnit'] as DistanceUnit?;

    // Commented out distance range value logic for now so all clubs show in dropdown
    /*
    List<ClubItem> memberAvailableClubs;
    if (distanceText.isEmpty || distanceUnit == null) {
      memberAvailableClubs = _availableClubItems;
    } else {
      final nearbyBranches = (member['nearbyBranches'] as List<NearbyBranchItem>?) ?? [];
      if (nearbyBranches.isNotEmpty) {
        final nearbyClubParentIds = nearbyBranches.map((b) => b.clubId).toSet();
        final nearbyBranchIds = nearbyBranches.map((b) => b.id).toSet();
        memberAvailableClubs = _availableClubItems
            .where(
              (c) =>
                  nearbyClubParentIds.contains(c.id) ||
                  c.branchIds.any((bId) => nearbyBranchIds.contains(bId)),
            )
            .toList();
      } else {
        memberAvailableClubs = [];
      }
    }
    */
    final memberAvailableClubs = List<ClubItem>.from(_availableClubItems);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => ClubSelectionSheet(
        availableClubs: memberAvailableClubs,
        initialSelectedIds: member['selectedClubIds'] as List<int>,
        onChanged: (updatedIds) {
          setState(() {
            member['selectedClubIds'] = updatedIds;
          });
        },
      ),
    );
  }

  Future<void> _showSportsSelection(Map<String, dynamic> member) async {
    final currentSports = List<String>.from(
      member['controllers']['sports'] as List,
    );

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
        allSports: _allSports
            .map(
              (s) => Sport(
                id: 0,
                sportsName: s,
                isApprove: 1,
                isActive: 1,
                isDeleted: 0,
              ),
            )
            .toList(),
        initialSelected: currentSports,
      ),
    );

    if (result != null) {
      setState(() {
        member['controllers']['sports'] = result;
      });
    }
  }

  bool _isLoading = false;

  String? _resolveDistanceUnitCode(DistanceUnit? unit) {
    if (unit == null) return null;
    final code = unit.code.trim().toLowerCase();
    if (code.isNotEmpty) return code;
    final name = unit.name.trim().toLowerCase();
    if (name == 'km' || name.contains('kilometer')) return 'km';
    if (name == 'mi' || name.contains('mile')) return 'mi';
    if (name == 'm' || name.contains('meter')) return 'm';
    if (name == 'yd' || name.contains('yard')) return 'yd';
    return name.isNotEmpty ? name : null;
  }

  Future<void> _submitFamilyDetails() async {
    _debounceTimer?.cancel();
    _applyNumberOfMembers();
    if (!_formKey.currentState!.validate()) return;

    if (_members.isEmpty) {
      await AuthService().updateStoredRegistrationStep('3');
      await StorageService().saveString('family_details_submitted', 'true');
      await StorageService().saveString('user_role', 'member');
      if (mounted) {
        await StandardIncomePaymentGatewayDialog.show(
          context,
          role: 'member',
          onNext: () {
            Navigator.of(context).pop(true);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    const CommonMembershipPlan(role: 'member'),
              ),
            );
          },
        );
      }
      return;
    }

    // Date of birth is not a Form field; validate manually per member
    for (var i = 0; i < _members.length; i++) {
      final controllers = _members[i]['controllers'] as Map<String, dynamic>;
      final dob = (controllers['dateOfBirth'] as TextEditingController).text
          .trim();
      if (dob.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please enter date of birth for Member ${i + 1}'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    // Gender must be selected
    for (var i = 0; i < _members.length; i++) {
      final controllers = _members[i]['controllers'] as Map<String, dynamic>;
      if ((controllers['gender'] as String?) == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please select a gender for Member ${i + 1}'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    // Membership type must be selected
    for (var i = 0; i < _members.length; i++) {
      final controllers = _members[i]['controllers'] as Map<String, dynamic>;
      if ((controllers['membershipType'] as String?) == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please select a membership type for Member ${i + 1}',
            ),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    // If contact number is filled, country code must be selected
    for (var i = 0; i < _members.length; i++) {
      final controllers = _members[i]['controllers'] as Map<String, dynamic>;
      final contact = (controllers['contactNumber'] as TextEditingController)
          .text
          .trim();
      final code = ((controllers['countryCode'] as String?) ?? '').trim();
      if (contact.isNotEmpty && code.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select country code for contact number'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      final familyMembers = _members.map((memberData) {
        final controllers = memberData['controllers'] as Map<String, dynamic>;
        final addressControllers =
            memberData['addressControllers'] as Map<String, dynamic>;
        final addressSameAsSignup = memberData['addressSameAsSignup'] as bool;
        final practicePlanSameAsMain =
            memberData['practicePlanSameAsMain'] as bool;
        final preferredClubsSameAsMain =
            memberData['preferredClubsSameAsMain'] as bool;

        // Map practice plans if not same as main
        List<PracticePlanRequest>? practicePlans;
        if (!practicePlanSameAsMain) {
          practicePlans =
              (memberData['practicePlans'] as List<Map<String, dynamic>>)
                  .map(
                    (plan) => PracticePlanRequest(
                      practiceDay: plan['practiceDays'],
                      practiceStartTime: plan['startTime'],
                      practiceEndTime: plan['endTime'],
                    ),
                  )
                  .toList();
        }

        // Map preferred clubs & distance if not same as main
        List<int>? preferredClubIds;
        num? distanceRangeVal;
        String? distanceUnitCode;
        if (!preferredClubsSameAsMain) {
          preferredClubIds = List<int>.from(
            memberData['selectedClubIds'] as List,
          );
          final distText =
              (memberData['distanceController'] as TextEditingController).text
                  .trim();
          if (distText.isNotEmpty) {
            distanceRangeVal =
                int.tryParse(distText) ?? double.tryParse(distText);
          }
          distanceUnitCode = _resolveDistanceUnitCode(
            memberData['distanceUnit'] as DistanceUnit?,
          );
        }

        return FamilyMemberRequest(
          firstname: (controllers['firstName'] as TextEditingController).text
              .trim(),
          lastname: (controllers['lastName'] as TextEditingController).text
              .trim(),
          email: (controllers['email'] as TextEditingController).text.trim(),
          dob: _formatDobForApi(
            (controllers['dateOfBirth'] as TextEditingController).text.trim(),
          ),
          gender: controllers['gender'] as String? ?? '',
          // Note: API expects mobile_phone/office_phone split but UI has one "contact number".
          // We'll map it to mobile_phone.
          mobilePhone: (controllers['contactNumber'] as TextEditingController)
              .text
              .trim(),
          mobilePhoneExt: () {
            final raw = (controllers['countryCode'] as String? ?? '');
            if (raw.isEmpty) return null;
            // PhoneCodeDropdown returns "id_phonecode" format — extract the phonecode part
            final parts = raw.split('_');
            return parts.length >= 2 ? parts[1] : raw.replaceAll('+', '');
          }(),

          membershipType: controllers['membershipType'] as String? ?? '',
          sportsInterestedIn: controllers['sports'] as List<String>,

          isAddressSameAsUser: addressSameAsSignup ? 1 : 0,
          addressLine1: !addressSameAsSignup
              ? (addressControllers['address1'] as TextEditingController).text
                    .trim()
              : null,
          addressLine2: !addressSameAsSignup
              ? (addressControllers['address2'] as TextEditingController).text
                    .trim()
              : null,
          city: !addressSameAsSignup
              ? (addressControllers['city'] as TextEditingController).text
                    .trim()
              : null,
          state: !addressSameAsSignup
              ? (addressControllers['state'] as TextEditingController).text
                    .trim()
              : null,
          zipCode: !addressSameAsSignup
              ? (addressControllers['zip'] as TextEditingController).text.trim()
              : null,
          country: !addressSameAsSignup
              ? (addressControllers['country'] as TextEditingController).text
                    .trim()
              : null,
          timeZone: !addressSameAsSignup
              ? (memberData['selectedTimeZone'] as TimeZoneItem?)?.timeZone
              : null,

          isPracticePlanSameAsMainMember: practicePlanSameAsMain ? 1 : 0,
          practicePlans: practicePlans,

          isPreferredClubsSameAsMainMember: preferredClubsSameAsMain ? 1 : 0,
          distanceRange: distanceRangeVal,
          distanceUnit: distanceUnitCode,
          preferredClub: preferredClubIds,
          skillLevel: controllers['skillLevel'] as String?,
          languageSpoken: controllers['languageSpoken'] as String?,
          medicalNotes:
              (controllers['medicalNotes'] as TextEditingController).text
                  .trim()
                  .isNotEmpty
              ? (controllers['medicalNotes'] as TextEditingController).text
                    .trim()
              : null,
        );
      }).toList();

      final request = FamilyMemberSignupRequest(familyMembers: familyMembers);

      await _authRepository.signupFamilyMember(request);
      await AuthService().updateStoredRegistrationStep('3');
      await StorageService().saveString('family_details_submitted', 'true');
      await StorageService().saveString('user_role', 'member');

      if (mounted) {
        setState(() => _isLoading = false);
        await StandardIncomePaymentGatewayDialog.show(
          context,
          role: 'member',
          onNext: () {
            Navigator.of(context).pop(true);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    const CommonMembershipPlan(role: 'member'),
              ),
            );
          },
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('An error occurred: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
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
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Container(
          constraints: const BoxConstraints.expand(),
          decoration: const BoxDecoration(gradient: AppTheme.selectionGradient),
          child: SafeArea(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                controller: _scrollController,
                child: Column(
                  children: [
                    SizedBox(height: 12.h),
                    // Number of Family Members & Member Details Unified Container
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          margin: EdgeInsets.only(
                            top: 12.h,
                            left: 12.w,
                            right: 12.w,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(
                              color: Colors.white,
                              width: 1.5.w,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10.r,
                                offset: Offset(0, 2.h),
                              ),
                            ],
                          ),
                          padding: EdgeInsets.fromLTRB(10.w, 26.h, 10.w, 20.h),
                          child: Column(
                            children: [
                              _buildTextField(
                                controller: _numberOfMembersController,
                                label: 'Number Of Family Members',
                                hint: 'Enter number of members',
                                isRequired: false,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(2),
                                ],
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return null;
                                  }
                                  final num = int.tryParse(val.trim());
                                  if (num == null || num < 0) {
                                    return 'Please enter a valid number';
                                  }
                                  if (num > _maxFamilyMembers) {
                                    return 'Maximum $_maxFamilyMembers family members allowed';
                                  }
                                  return null;
                                },
                              ),
                              if (_members.isNotEmpty) ...[
                                SizedBox(height: 20.h),
                                ..._members.asMap().entries.map((entry) {
                                  final member = entry.value;
                                  return KeyedSubtree(
                                    key: ValueKey(member),
                                    child: Column(
                                      children: [
                                        _buildMemberSection(member),
                                        if (entry.key < _members.length - 1)
                                          SizedBox(height: 24.h),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ],
                          ),
                        ),
                        Positioned(
                          left: 16.w,
                          right: 16.w,
                          top: -2.h,
                          child: Center(
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16.w,
                                vertical: 4.h,
                              ),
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
                                borderRadius: BorderRadius.circular(8.r),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.0.w,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.08),
                                    blurRadius: 4.r,
                                    offset: Offset(0, 2.h),
                                  ),
                                ],
                              ),
                              child: Text(
                                'Family Details (If Utilize This Platform)',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF22284F),
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    _buildBottomNavigation(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMemberSection(Map<String, dynamic> member) {
    final controllers = member['controllers'] as Map<String, dynamic>;
    final memberNumber = member['memberNumber'] as int;
    final isHead = member['isHead'] as bool;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 14),
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(10, 28, 10, 16),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller:
                          controllers['firstName'] as TextEditingController,
                      label: 'First Name',
                      hint: 'First Name',
                      isRequired: true,
                      validator: (v) =>
                          Validators.required(v, field: 'first name'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTextField(
                      controller:
                          controllers['lastName'] as TextEditingController,
                      label: 'Last Name',
                      hint: 'Last Name',
                      isRequired: true,
                      validator: (v) =>
                          Validators.required(v, field: 'last name'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: controllers['email'] as TextEditingController,
                label: 'Email Address',
                hint: 'Email address',
                keyboardType: TextInputType.emailAddress,
                isRequired: true,
                validator: (v) {
                  final r = Validators.required(v, field: 'email');
                  if (r != null) return r;
                  return Validators.email(v);
                },
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildDateField(
                      controller:
                          controllers['dateOfBirth'] as TextEditingController,
                      label: 'Date Of Birth',
                      hint: 'YYYY-MM-DD',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDropdownField(
                      label: 'Gender',
                      value: controllers['gender'] as String?,
                      hint: 'Select Gender',
                      items: ['Male', 'Female', 'Other'],
                      onChanged: (value) {
                        setState(() {
                          controllers['gender'] = value;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildPhoneField(
                      controller:
                          controllers['contactNumber'] as TextEditingController,
                      label: 'Contact Number',
                      hint: 'Contact No.',
                      isRequired: true,
                      countryCode: controllers['countryCode'] as String? ?? '',
                      onCountryCodeChanged: (value) {
                        setState(() {
                          controllers['countryCode'] = value ?? '';
                        });
                      },
                      validator: (v) => Validators.requiredPhone(
                        v,
                        field: 'contact number',
                        countryCode: controllers['countryCode'] as String?,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(12),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _isLoadingMembershipAgeGroups
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.only(top: 24),
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          )
                        : _buildDropdownField(
                            label: 'Membership Type',
                            value: controllers['membershipType'] as String?,
                            hint: 'Membership Type',
                            items: _membershipAgeGroups.isNotEmpty
                                ? _membershipAgeGroups
                                      .map((g) => g.name)
                                      .toList()
                                : [
                                    'Adult (18 And Above)',
                                    'Youth (13-17)',
                                    'Child (Below 13)',
                                  ],
                            onChanged: (value) {
                              setState(() {
                                controllers['membershipType'] = value;
                              });
                            },
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildSportsSection(member),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildDropdownField(
                      label: 'Skill Level',
                      value: controllers['skillLevel'] as String?,
                      hint: 'Select Skill Level',
                      items: const [
                        'Beginner',
                        'Intermediate',
                        'Advanced',
                        'Professional',
                      ],
                      onChanged: (value) {
                        setState(() {
                          controllers['skillLevel'] = value;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDropdownField(
                      label: 'Language Spoken',
                      value: controllers['languageSpoken'] as String?,
                      hint: 'Select Language',
                      items: const [
                        'English',
                        'Spanish',
                        'French',
                        'German',
                        'Hindi',
                        'Arabic',
                        'Mandarin',
                        'Other',
                      ],
                      onChanged: (value) {
                        setState(() {
                          controllers['languageSpoken'] = value;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller:
                    controllers['medicalNotes'] as TextEditingController,
                label: 'Medical Notes',
                hint: 'Medical notes (allergies, conditions, etc.)',
              ),
              const SizedBox(height: 16),
              _buildMemberAddressSection(member),
              const SizedBox(height: 16),
              _buildMemberPracticePlanSection(member),
              const SizedBox(height: 16),
              _buildMemberPreferredClubSection(member),
            ],
          ),
        ),
        Positioned(
          left: 16,
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF1B263B),
              borderRadius: BorderRadius.circular(6),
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
              'Member $memberNumber Details${isHead ? ' (Head)' : ''}',
              style: const TextStyle(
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

  Widget _buildSportsSection(Map<String, dynamic> member) {
    final sports = member['controllers']['sports'] as List<String>;

    final displayWidget = Container(
      margin: const EdgeInsets.only(top: 16),
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1.0),
      ),
      child: Row(
        children: [
          Expanded(
            child: sports.isEmpty
                ? Text(
                    'Select Sports',
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      //fontStyle: FontStyle.italic,
                    ),
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    clipBehavior: Clip.none,
                    children: sports.map((sport) {
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 6, right: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFCBD5E1),
                                width: 1.0,
                              ),
                            ),
                            child: Text(
                              sport,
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
                                  sports.remove(sport);
                                });
                              },
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFDC2626),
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
          Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.grey.shade400,
            size: 20,
          ),
        ],
      ),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: () => _showSportsSelection(member),
          child: displayWidget,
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
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Text(
              'Sports Interested In',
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

  Widget _buildMemberAddressSection(Map<String, dynamic> member) {
    final addressSameAsSignup = member['addressSameAsSignup'] as bool;
    final addressControllers =
        member['addressControllers'] as Map<String, dynamic>;

    return Column(
      children: [
        // Checkbox for Address
        SameAsSignupCheckbox(
          label: 'Address Is Same As Sign Up Address',
          value: addressSameAsSignup,
          onChanged: (value) async {
            setState(() {
              member['addressSameAsSignup'] = value;
              member['userLatitude'] = null;
              member['userLongitude'] = null;
            });
            if (!value) {
              await _prefillFamilyMemberAddress(member);
            }
            _loadNearbyBranchesForMember(member);
          },
        ),
        if (!addressSameAsSignup) ...[
          const SizedBox(height: 16),
          Stack(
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
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(12, 28, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTextField(
                      controller:
                          addressControllers['address1']
                              as TextEditingController,
                      label: 'Address Line 1',
                      hint: 'Enter address line 1',
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller:
                          addressControllers['address2']
                              as TextEditingController,
                      label: 'Address Line 2',
                      hint: 'Enter address line 2',
                    ),
                    const SizedBox(height: 16),
                    CitySearchField(
                      cityController:
                          addressControllers['city'] as TextEditingController,
                      stateController:
                          addressControllers['state'] as TextEditingController,
                      countryController:
                          addressControllers['country']
                              as TextEditingController,
                      label: 'City',
                      isRequired: true,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller:
                          addressControllers['zip'] as TextEditingController,
                      label: 'Zip Code',
                      hint: 'Enter zip code',
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller:
                          addressControllers['state'] as TextEditingController,
                      label: 'State',
                      hint: 'State',
                      readOnly: true,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 100,
                          child: _buildMemberTimeZoneOffsetBox(member),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(
                            controller:
                                addressControllers['country']
                                    as TextEditingController,
                            label: 'Country',
                            hint: 'Country',
                            readOnly: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildMemberTimeZoneDisplayField(member),
                  ],
                ),
              ),
              Positioned(
                left: 16,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B263B),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white, width: 1.0),
                  ),
                  child: const Text(
                    'Address',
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

  Widget _buildMemberTimeZoneDisplayField(Map<String, dynamic> member) {
    final tz = member['selectedTimeZone'] as TimeZoneItem?;
    final box = Container(
      height: 48,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1.0),
      ),
      alignment: Alignment.centerLeft,
      child: Text(
        tz?.displayName ?? '—',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: tz != null ? Colors.black : Colors.grey.shade500,
        ),
      ),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        box,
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
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Text(
              'Time Zone',
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.onboardingActiveNavy,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMemberPracticePlanSection(Map<String, dynamic> member) {
    final practicePlanSameAsMain = member['practicePlanSameAsMain'] as bool;
    final practicePlans = member['practicePlans'] as List<Map<String, dynamic>>;

    return Column(
      children: [
        // Checkbox for Practice Plan
        SameAsSignupCheckbox(
          label: 'Practice Plan Same As Main Member',
          value: practicePlanSameAsMain,
          onChanged: (value) {
            setState(() {
              member['practicePlanSameAsMain'] = value;
            });
          },
        ),
        if (!practicePlanSameAsMain) ...[
          const SizedBox(height: 16),
          Stack(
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
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(12, 28, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => _addPracticePlan(member),
                          icon: const Icon(
                            Icons.add,
                            size: 14,
                            color: Color(0xFF1B263B),
                          ),
                          label: const Text(
                            'Add Plan',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1B263B),
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF1B263B),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...practicePlans.asMap().entries.map((entry) {
                      final index = entry.key;
                      final plan = entry.value;
                      return Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.4),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white, width: 1),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF1B263B),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'Plan ${index + 1}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (practicePlans.length > 1 && index > 0)
                                      IconButton(
                                        icon: Image.asset(
                                          'assets/images/deleteIcon.png',
                                          height: 24.h,
                                          width: 24.w,
                                        ),
                                        onPressed: () => _removePracticePlan(
                                          member,
                                          index,
                                        ),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _isLoadingClubDays
                                    ? const Center(
                                        child: SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      )
                                    : _clubDays.isEmpty
                                    ? const Text(
                                        'No days available',
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 12,
                                        ),
                                      )
                                    : _buildDropdownField(
                                        label: 'Practice Days',
                                        value: plan['practiceDays'] as String?,
                                        hint: 'Select Day',
                                        items: _clubDays
                                            .map((day) => day.name)
                                            .toList(),
                                        onChanged: (value) {
                                          final plans = practicePlans
                                              .whereType<Map<String, dynamic>>()
                                              .toList();
                                          final error =
                                              PracticePlanValidation.validateCandidate(
                                                allPlans: plans,
                                                planIndex: index,
                                                day: value,
                                                startTime: plan['startTime'],
                                                endTime: plan['endTime'],
                                              );
                                          if (error != null) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(error),
                                                backgroundColor: Colors.orange,
                                              ),
                                            );
                                            return;
                                          }
                                          setState(() {
                                            plan['practiceDays'] = value;
                                          });
                                        },
                                      ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildTimeField(
                                        label: 'Start Time',
                                        value: plan['startTime'] as String,
                                        onTap: () =>
                                            _selectTime(context, plan, true),
                                      ),
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      child: Icon(
                                        Icons.arrow_forward_rounded,
                                        color: Color(0xFF1B263B),
                                        size: 14,
                                      ),
                                    ),
                                    Expanded(
                                      child: _buildTimeField(
                                        label: 'End Time',
                                        value: plan['endTime'] as String,
                                        onTap: () =>
                                            _selectTime(context, plan, false),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (index < practicePlans.length - 1)
                            const SizedBox(height: 12),
                        ],
                      );
                    }),
                  ],
                ),
              ),
              Positioned(
                left: 16,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B263B),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white, width: 1.0),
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
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildMemberPreferredClubSection(Map<String, dynamic> member) {
    final preferredClubsSameAsMain = member['preferredClubsSameAsMain'] as bool;
    final selectedClubIds = member['selectedClubIds'] as List<int>;
    final distanceController =
        member['distanceController'] as TextEditingController;
    final distanceUnit = member['distanceUnit'] as DistanceUnit?;

    return Column(
      children: [
        // Checkbox for Preferred Clubs
        SameAsSignupCheckbox(
          label: 'Preferred Clubs Are Same As Main Member',
          value: preferredClubsSameAsMain,
          onChanged: (value) {
            setState(() {
              member['preferredClubsSameAsMain'] = value;
              if (!value) {
                _loadNearbyBranchesForMember(member);
              }
            });
          },
        ),
        if (!preferredClubsSameAsMain) ...[
          const SizedBox(height: 16),
          // Stack to position tag/label nicely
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
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(12, 28, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomPaint(
                      painter: DashedBorderPainter(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: 8.0,
                        dashLength: 4.0,
                        gap: 3.0,
                      ),
                      child: GestureDetector(
                        onTap: () => _showClubSelection(member),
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
                          decoration: const BoxDecoration(
                            color: Colors.transparent,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: () {
                                  final selectedClubs = _availableClubItems
                                      .where(
                                        (c) =>
                                            selectedClubIds.contains(c.id) ||
                                            c.branchIds.any(
                                              (bId) =>
                                                  selectedClubIds.contains(bId),
                                            ),
                                      )
                                      .fold<List<ClubItem>>([], (list, club) {
                                        if (!list.any(
                                          (item) => item.id == club.id,
                                        )) {
                                          list.add(club);
                                        }
                                        return list;
                                      });
                                  if (selectedClubs.isEmpty) {
                                    return Text(
                                      'Select Clubs',
                                      style: TextStyle(
                                        color: Colors.grey[400],
                                        fontSize: 14,
                                        fontWeight: FontWeight.w400,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    );
                                  }
                                  return SingleChildScrollView(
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
                                        children: selectedClubs.map((club) {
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
                                                  club.clubName,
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
                                                      selectedClubIds
                                                          .removeWhere(
                                                            (id) =>
                                                                id == club.id ||
                                                                club.branchIds
                                                                    .contains(
                                                                      id,
                                                                    ),
                                                          );
                                                    });
                                                  },
                                                  child: Container(
                                                    width: 16,
                                                    height: 16,
                                                    decoration:
                                                        const BoxDecoration(
                                                          color: Color(
                                                            0xFFDC2626,
                                                          ),
                                                          shape:
                                                              BoxShape.circle,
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
                                  );
                                }(),
                              ),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: Colors.grey.shade400,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Distance row: custom unified gradient bar
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxWidth < 460;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFFF1F7FC,
                                ), // soft blue background tint
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFCBE0F3),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  // Left Distance Label Block
                                  Container(
                                    width: 70,
                                    alignment: Alignment.center,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0xFFD4E5F4),
                                          Color(0xFFB5CFE6),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.only(
                                        topLeft: Radius.circular(7),
                                        bottomLeft: Radius.circular(7),
                                      ),
                                      border: Border(
                                        right: BorderSide(
                                          color: Color(0xFFCBE0F3),
                                          width: 1,
                                        ),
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
                                  // Input Card + Text
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      child: Row(
                                        mainAxisAlignment: isCompact
                                            ? MainAxisAlignment.center
                                            : MainAxisAlignment.start,
                                        children: [
                                          // White Card for Input
                                          Container(
                                            width: isCompact ? 75 : 90,
                                            height: 30,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              border: Border.all(
                                                color: const Color(0xFFB4CDE4),
                                                width: 1,
                                              ),
                                            ),
                                            child: TextFormField(
                                              controller: distanceController,
                                              keyboardType:
                                                  TextInputType.number,
                                              inputFormatters: [
                                                FilteringTextInputFormatter
                                                    .digitsOnly,
                                              ],
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF1E293B),
                                              ),
                                              decoration: const InputDecoration(
                                                isDense: true,
                                                contentPadding:
                                                    EdgeInsets.symmetric(
                                                      horizontal: 4,
                                                    ),
                                                hintText: 'Select Distance',
                                                hintStyle: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.grey,
                                                ),
                                                border: InputBorder.none,
                                                enabledBorder: InputBorder.none,
                                                focusedBorder: InputBorder.none,
                                              ),
                                            ),
                                          ),
                                          if (!isCompact) ...[
                                            const SizedBox(width: 4),
                                            // Red info text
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
                                  // Right Unit Dropdown Block
                                  Container(
                                    width: 85,
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0xFFD4E5F4),
                                          Color(0xFFB5CFE6),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.only(
                                        topRight: Radius.circular(7),
                                        bottomRight: Radius.circular(7),
                                      ),
                                      border: Border(
                                        left: BorderSide(
                                          color: Color(0xFFCBE0F3),
                                          width: 1,
                                        ),
                                      ),
                                    ),
                                    child: Center(
                                      child: DropdownButtonHideUnderline(
                                        child: DropdownButton<DistanceUnit>(
                                          value: distanceUnit,
                                          dropdownColor: const Color(
                                            0xFFD4E5F4,
                                          ),
                                          hint: const Text(
                                            'Select Unit',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF1E293B),
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.arrow_drop_down,
                                            color: Color(0xFF1E293B),
                                            size: 16,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF1E293B),
                                          ),
                                          items: _distanceUnits.map((u) {
                                            return DropdownMenuItem<
                                              DistanceUnit
                                            >(value: u, child: Text(u.name));
                                          }).toList(),
                                          onChanged: (newUnit) {
                                            if (newUnit != null) {
                                              setState(() {
                                                member['distanceUnit'] =
                                                    newUnit;
                                              });
                                              _loadNearbyBranchesForMember(
                                                member,
                                              );
                                            }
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
                    _buildMemberMapView(member),
                  ],
                ),
              ),
              // Floating Header Label Tag
              Positioned(
                left: 16,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.roleChipActiveStart,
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
          ),
        ],
      ],
    );
  }

  Widget _buildMemberMapView(Map<String, dynamic> member) {
    final nearbyBranches =
        (member['nearbyBranches'] as List<NearbyBranchItem>?) ?? [];
    final selectedClubIds = member['selectedClubIds'] as List<int>;
    final distanceController =
        member['distanceController'] as TextEditingController;
    final distanceUnit = member['distanceUnit'] as DistanceUnit?;
    final userLatitude = member['userLatitude'] as double?;
    final userLongitude = member['userLongitude'] as double?;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 300,
        child: NearestClubsMapWidget(
          mapData: nearbyBranches.map((branch) {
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
          }).toList(),
          userLatitude: userLatitude,
          userLongitude: userLongitude,
          pushToDetails: false,
          showLegend: false,
          showOuterContainer: false,
          showGeofence: true,
          geofenceRadius:
              double.tryParse(distanceController.text.trim()) ?? 5.0,
          geofenceUnit: distanceUnit?.name ?? 'Km',
          selectedClubIds: [
            ...selectedClubIds,
            ...nearbyBranches
                .where((branch) {
                  if (selectedClubIds.contains(branch.clubId)) return true;
                  final matchingClubs = _availableClubItems.where(
                    (c) => selectedClubIds.contains(c.id),
                  );
                  for (final club in matchingClubs) {
                    if (club.branchIds.contains(branch.id)) return true;
                  }
                  return false;
                })
                .map((b) => b.id),
          ].toSet().toList(),
          onSelectClub: (mapData) {
            int? clubId = mapData.clubId;
            if (clubId == null || clubId <= 0) {
              clubId = mapData.branchId;
            }
            if (clubId != null && clubId > 0) {
              final matchingParentClub = _availableClubItems
                  .where((c) => c.id == clubId || c.branchIds.contains(clubId))
                  .firstOrNull;
              final actualClubId = matchingParentClub?.id ?? clubId;
              final selectedClubIds = member['selectedClubIds'] as List<int>;
              if (!selectedClubIds.contains(actualClubId)) {
                setState(() {
                  selectedClubIds.add(actualClubId);
                });
              }
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '${mapData.branchName ?? "Club"} added to selection',
                  ),
                  backgroundColor: const Color(0xFF8BB6D9),
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          },
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    bool readOnly = false,
    bool isRequired = false,
    List<TextInputFormatter>? inputFormatters,
    Widget? prefixIcon,
  }) {
    return RoundedTextField(
      controller: controller,
      hint: hint,
      label: label.isEmpty ? null : label,
      isRequired: isRequired,
      keyboardType: keyboardType,
      validator: validator,
      readOnly: readOnly,
      inputFormatters: inputFormatters,
      prefixIcon: prefixIcon != null
          ? Align(
              alignment: Alignment.center,
              widthFactor: 1.0,
              heightFactor: 1.0,
              child: Padding(
                padding: const EdgeInsets.only(left: 12, right: 4),
                child: prefixIcon,
              ),
            )
          : null,
      prefixIconConstraints: prefixIcon != null
          ? const BoxConstraints(minWidth: 0, minHeight: 36)
          : null,
    );
  }

  Widget _buildPhoneField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required String countryCode,
    required ValueChanged<String?> onCountryCodeChanged,
    required String? Function(String?) validator,
    List<TextInputFormatter>? inputFormatters,
    bool isRequired = false,
  }) {
    return FormField<String>(
      initialValue: controller.text,
      validator: (v) => validator(controller.text),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (fieldState) {
        final hasError = fieldState.hasError;
        final errorText = fieldState.errorText;

        final fieldBox = Container(
          height: 48,
          margin: const EdgeInsets.only(top: 16),
          padding: const EdgeInsets.only(left: 4, right: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: hasError ? Colors.red : Colors.white,
              width: hasError ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              PhoneCodeDropdown(
                value: countryCode.isNotEmpty ? countryCode : null,
                isPrefix: true,
                padding: const EdgeInsets.only(left: 8, right: 4),
                onChanged: (code) {
                  onCountryCodeChanged(code);
                  fieldState.didChange(controller.text);
                },
              ),
              const SizedBox(width: 4),
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.phone,
                  inputFormatters: inputFormatters,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                  textAlignVertical: TextAlignVertical.center,
                  onChanged: (val) {
                    fieldState.didChange(val);
                  },
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: hint,
                    hintStyle: TextStyle(
                      color: Colors.grey.shade400,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
                    filled: false,
                    fillColor: Colors.transparent,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    errorStyle: const TextStyle(height: 0, fontSize: 0),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
        );

        final mainWidget = Stack(
          clipBehavior: Clip.none,
          children: [
            fieldBox,
            if (label.isNotEmpty)
              Positioned(
                top: 0,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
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
                    text: TextSpan(
                      text: label,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.onboardingActiveNavy,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.2,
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

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            mainWidget,
            if (hasError && errorText != null && errorText.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 2),
                child: Text(
                  errorText,
                  style: TextStyle(color: Colors.red.shade700, fontSize: 8),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildDateField({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    final box = Container(
      height: 48,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1.0),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            controller.text.isEmpty ? hint : controller.text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: controller.text.isEmpty
                  ? Colors.grey.shade400
                  : Colors.black,
            ),
          ),
          Icon(
            Icons.calendar_today_rounded,
            color: Colors.grey.shade400,
            size: 16,
          ),
        ],
      ),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: () => _selectDate(context, controller),
          child: box,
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
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.onboardingActiveNavy,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeField({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    final box = Container(
      height: 48,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1.0),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
          ),
          Icon(
            Icons.access_time_rounded,
            color: Colors.grey.shade400,
            size: 16,
          ),
        ],
      ),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(onTap: onTap, child: box),
        if (label.isNotEmpty)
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
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.onboardingActiveNavy,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
    String? hint,
  }) {
    final validValue =
        value != null && value.isNotEmpty && items.contains(value)
        ? value
        : null;

    final field = Container(
      height: 40.h,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1.0),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: validValue,
          isExpanded: true,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.grey.shade400,
            size: 20,
          ),
          hint: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              hint ?? 'Select',
              maxLines: 1,
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          selectedItemBuilder: (BuildContext context) {
            return items.map<Widget>((String item) {
              return Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    item,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                ),
              );
            }).toList();
          },
          items: items.map((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(
                item,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        field,
        if (label.isNotEmpty)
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
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.onboardingActiveNavy,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBottomNavigation() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 52,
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
                  onTap: () {
                    AuthUtils.handleLogoutFromContext(context);
                  },
                  child: const Center(
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1B263B),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1B263B), Color(0xFF2C3E50)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitFamilyDetails,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Next',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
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
