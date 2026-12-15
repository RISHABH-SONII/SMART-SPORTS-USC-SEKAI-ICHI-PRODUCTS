import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:geolocator/geolocator.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/shared/widgets/form/club_selection_sheet.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/contact_details_section.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';
import 'package:smart_sports/shared/widgets/form/time_picker_helper.dart';

import '../../../../common/models/club_item.dart';
import '../../../../core/constants/registration_constants.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/map_service.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../../core/utils/practice_plan_validation.dart';
import '../../../../core/utils/validators.dart';
import '../../../../onboarding/models/landing_data_model.dart';
import '../../../../shared/widgets/nearest_clubs_map_widget.dart';
import '../../../controllers/registration_controller.dart';
import '../../../repository/auth_repository.dart';
import '../family_details_page.dart';
import '../widgets/health_benefits_checkbox.dart';

class MemberRegistrationPage extends StatefulWidget {
  final bool isNested;
  final RegistrationController? controller;

  const MemberRegistrationPage({
    super.key,
    this.isNested = false,
    this.controller,
  });

  @override
  State<MemberRegistrationPage> createState() => _MemberRegistrationPageState();
}

class _MemberRegistrationPageState extends State<MemberRegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final StorageService _storageService = StorageService();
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

  // Practice Plan
  String? _practiceDays;
  String _practiceStartTime = '00:00';
  String _practiceEndTime = '00:00';
  final List<Map<String, dynamic>> _practicePlansList = [
    <String, dynamic>{
      'practice_day': null,
      'practice_start_time': '00:00',
      'practice_end_time': '00:00',
    },
  ];

  // Club days from API
  final AuthRepository _authRepository = AuthRepository();
  List<MstClubDay> _clubDays = [];
  bool _isLoadingClubDays = false;

  // Preferred Club
  List<ClubItem> _allClubItems = [];
  List<ClubItem> _availableClubItems = [];
  List<int> _selectedClubIds = [];
  final TextEditingController _selectClubsController = TextEditingController();
  final TextEditingController _distanceController = TextEditingController();

  // Distance units from API
  List<DistanceUnit> _distanceUnits = [];
  bool _isLoadingDistanceUnits = false;
  DistanceUnit? _selectedDistanceUnit;

  // Nearby branches (map)
  final MapService _mapService = MapService();
  List<NearbyBranchItem> _nearbyBranches = [];
  double? _userLatitude;
  double? _userLongitude;

  // Employer Health Benefits
  bool _employerSupportsHealthBenefits = true;

  // Employer Detail
  final TextEditingController _employerController = TextEditingController();
  bool _employerSelectedFromApi = false;
  int? _selectedEmployerId;

  // HR Manager Details
  final TextEditingController _hrFirstNameController = TextEditingController();
  final TextEditingController _hrLastNameController = TextEditingController();
  final TextEditingController _hrMailIdController = TextEditingController();
  final TextEditingController _hrDesignationController =
      TextEditingController();
  final TextEditingController _hrDepartmentController = TextEditingController();

  // Contact Details
  final TextEditingController _designationController = TextEditingController();
  final TextEditingController _departmentController = TextEditingController();
  final TextEditingController _officePhoneCodeController =
      TextEditingController();
  final TextEditingController _officeNumberController = TextEditingController();
  final TextEditingController _mobilePhoneCodeController =
      TextEditingController();
  final TextEditingController _mobileNumberController = TextEditingController();
  final TextEditingController _companyWebsiteController =
      TextEditingController();
  final TextEditingController _dateFormatController = TextEditingController(
    text: AppDateUtils.defaultFormatString,
  );
  String get _officeCountryCode => _officePhoneCodeController.text;
  String get _mobileCountryCode => _mobilePhoneCodeController.text;

  final FocusNode _officePhoneFocus = FocusNode();
  final FocusNode _mobilePhoneFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.isNested) {
      widget.controller?.onSubmit = _submitRegistration;
      widget.controller?.isLoading.value = _isLoading;
    }
    _initForm();
  }

  Future<void> _initForm() async {
    // Add Listeners for draft saving
    _addDraftListeners();

    // Load persisted draft data
    await _loadDraftData();

    // Load external data
    _loadClubDays();
    _loadClubs();
    _loadDistanceUnits();
    _loadNearbyBranches();
  }

  void _addDraftListeners() {
    _distanceController.addListener(() {
      _saveDraft(
        RegistrationConstants.KEY_MEMBER_DISTANCE,
        _distanceController.text,
      );
      if (mounted) {
        setState(() {});
      }
      final val = double.tryParse(_distanceController.text.trim());
      if (val != null) {
        _loadNearbyBranches();
      }
    });
    _employerController.addListener(
      () => _saveDraft(
        RegistrationConstants.KEY_MEMBER_EMPLOYER_NAME,
        _employerController.text,
      ),
    );
    _hrFirstNameController.addListener(
      () => _saveDraft(
        RegistrationConstants.KEY_MEMBER_HR_FIRST_NAME,
        _hrFirstNameController.text,
      ),
    );
    _hrLastNameController.addListener(
      () => _saveDraft(
        RegistrationConstants.KEY_MEMBER_HR_LAST_NAME,
        _hrLastNameController.text,
      ),
    );
    _hrMailIdController.addListener(
      () => _saveDraft(
        RegistrationConstants.KEY_MEMBER_HR_EMAIL,
        _hrMailIdController.text,
      ),
    );
    _designationController.addListener(
      () => _saveDraft(
        RegistrationConstants.KEY_MEMBER_DESIGNATION,
        _designationController.text,
      ),
    );
    _departmentController.addListener(
      () => _saveDraft(
        RegistrationConstants.KEY_MEMBER_DEPARTMENT,
        _departmentController.text,
      ),
    );
    _officeNumberController.addListener(
      () => _saveDraft(
        RegistrationConstants.KEY_MEMBER_OFFICE_NUMBER,
        _officeNumberController.text,
      ),
    );
    _mobileNumberController.addListener(
      () => _saveDraft(
        RegistrationConstants.KEY_MEMBER_MOBILE_NUMBER,
        _mobileNumberController.text,
      ),
    );
    _companyWebsiteController.addListener(
      () => _saveDraft(
        RegistrationConstants.KEY_MEMBER_COMPANY_WEBSITE,
        _companyWebsiteController.text,
      ),
    );
    _dateFormatController.addListener(
      () => _saveDraft(
        RegistrationConstants.KEY_MEMBER_DATE_FORMAT,
        _dateFormatController.text,
      ),
    );
  }

  Future<void> _saveDraft(String key, String value) async {
    await _storageService.saveString(key, value);
  }

  Future<void> _loadDraftData() async {
    // Text Fields
    final dist = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_DISTANCE,
    );
    _distanceController.text = dist ?? '5';
    // _employerController.text = await _storageService.getString(RegistrationConstants.KEY_MEMBER_EMPLOYER_NAME) ?? ''; // Keep internal logic for default? No, draft should override defaults if user typed something. But initial defaults should be set if draft is empty.
    // Actually, preserve defaults if draft is null.
    final employer = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_EMPLOYER_NAME,
    );
    if (employer != null) _employerController.text = employer;

    final hrFirst = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_HR_FIRST_NAME,
    );
    if (hrFirst != null) _hrFirstNameController.text = hrFirst;

    final hrLast = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_HR_LAST_NAME,
    );
    if (hrLast != null) _hrLastNameController.text = hrLast;

    final hrEmail = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_HR_EMAIL,
    );
    if (hrEmail != null) _hrMailIdController.text = hrEmail;

    final designation = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_DESIGNATION,
    );
    if (designation != null) _designationController.text = designation;

    final department = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_DEPARTMENT,
    );
    if (department != null) _departmentController.text = department;

    final officeNum = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_OFFICE_NUMBER,
    );
    if (officeNum != null) _officeNumberController.text = officeNum;

    final mobileNum = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_MOBILE_NUMBER,
    );
    if (mobileNum != null) _mobileNumberController.text = mobileNum;

    final web = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_COMPANY_WEBSITE,
    );
    if (web != null) _companyWebsiteController.text = web;

    final dFmt = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_DATE_FORMAT,
    );
    if (dFmt != null && dFmt.isNotEmpty) {
      _dateFormatController.text = dFmt;
    } else {
      try {
        final initialFmt = await AppDateUtils.getInitialDateFormat();
        if (mounted && initialFmt.isNotEmpty) {
          _dateFormatController.text = initialFmt;
        }
      } catch (_) {}
    }

    // Dropdowns & Others
    final pDays = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_PRACTICE_DAYS,
    );
    if (pDays != null) {
      setState(() {
        _practiceDays = pDays;
        if (_practicePlansList.isNotEmpty) {
          _practicePlansList[0]['practice_day'] = pDays;
        }
      });
    }

    final pStart = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_PRACTICE_START_TIME,
    );
    if (pStart != null) {
      setState(() {
        _practiceStartTime = pStart;
        if (_practicePlansList.isNotEmpty) {
          _practicePlansList[0]['practice_start_time'] = pStart;
        }
      });
    }

    final pEnd = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_PRACTICE_END_TIME,
    );
    if (pEnd != null) {
      setState(() {
        _practiceEndTime = pEnd;
        if (_practicePlansList.isNotEmpty) {
          _practicePlansList[0]['practice_end_time'] = pEnd;
        }
      });
    }

    // Distance unit restored after API load via _loadDistanceUnits

    final officeCode = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_OFFICE_COUNTRY_CODE,
    );
    if (officeCode != null) _officePhoneCodeController.text = officeCode;

    final mobileCode = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_MOBILE_COUNTRY_CODE,
    );
    if (mobileCode != null) _mobilePhoneCodeController.text = mobileCode;

    final benefits = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_EMPLOYER_HEALTH_BENEFITS,
    );
    if (benefits != null) {
      setState(() => _employerSupportsHealthBenefits = benefits == 'true');
    }

    final clubsStr = await _storageService.getString(
      RegistrationConstants.KEY_MEMBER_SELECTED_CLUBS,
    );
    if (clubsStr != null && clubsStr.isNotEmpty) {
      final ids = clubsStr
          .split(',')
          .map((s) => int.tryParse(s.trim()))
          .whereType<int>()
          .toList();
      if (ids.isNotEmpty) setState(() => _selectedClubIds = ids);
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

  Future<void> _loadClubs() async {
    if (!mounted) return;
    try {
      final clubs = await _authRepository.getClubsList();
      if (mounted) {
        setState(() {
          _allClubItems = clubs;
          _availableClubItems = List.from(_allClubItems);
        });
      }
    } catch (e) {
      debugPrint('Failed to load clubs: $e');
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
          _isLoadingDistanceUnits = false;
          // Restore draft selection if any
          if (_selectedDistanceUnit == null && units.isNotEmpty) {
            // Leave null so dropdown starts blank; draft restoration happens below
          }
        });
        // Restore drafted distance unit by name
        final savedName = await _storageService.getString(
          RegistrationConstants.KEY_MEMBER_DISTANCE_UNIT,
        );
        if (mounted) {
          final targetName = savedName ?? 'Km';
          final match =
              units
                  .where(
                    (u) => u.name.toLowerCase() == targetName.toLowerCase(),
                  )
                  .firstOrNull ??
              units.firstOrNull;
          if (match != null) {
            setState(() => _selectedDistanceUnit = match);
          }
        }
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingDistanceUnits = false);
    }
  }

  Future<void> _loadNearbyBranches() async {
    if (!mounted) return;

    // Get user location
    double? lat = _userLatitude;
    double? lng = _userLongitude;
    if (lat == null || lng == null) {
      Position? position;
      try {
        final userIdStr = await _storageService.getString('user_id');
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
              position = await _mapService.addressToCoordinates(fullAddress);
            }
          }
        }
      } catch (e) {
        debugPrint('Error getting profile address coordinates: $e');
      }

      // Fallback to current GPS location if profile address coordinates are not retrieved
      position ??= await _mapService.getCurrentPosition();

      if (position != null) {
        lat = position.latitude;
        lng = position.longitude;
        if (mounted) {
          setState(() {
            _userLatitude = lat;
            _userLongitude = lng;
          });
        }
      }
    }

    final distanceVal = double.tryParse(_distanceController.text.trim()) ?? 5.0;
    final isKm = (_selectedDistanceUnit?.name.toLowerCase() == 'km');
    final queryDistance = isKm ? distanceVal * 0.621371 : distanceVal;

    if (!mounted) return;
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
          _nearbyBranches = result.branches;
          _availableClubItems = List.from(_allClubItems);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not load nearby clubs: ${e.toString()}'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _selectClubsController.dispose();
    _distanceController.dispose();
    _employerController.dispose();
    _hrFirstNameController.dispose();
    _hrLastNameController.dispose();
    _hrMailIdController.dispose();
    _hrDesignationController.dispose();
    _hrDepartmentController.dispose();
    _designationController.dispose();
    _departmentController.dispose();
    _officePhoneCodeController.dispose();
    _officeNumberController.dispose();
    _mobilePhoneCodeController.dispose();
    _mobileNumberController.dispose();
    _companyWebsiteController.dispose();
    _dateFormatController.dispose();
    _officePhoneFocus.dispose();
    _mobilePhoneFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _showClubSelection() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => ClubSelectionSheet(
        availableClubs: _availableClubItems,
        initialSelectedIds: _selectedClubIds,
        onChanged: (updatedIds) {
          setState(() {
            _selectedClubIds = List<int>.from(updatedIds);
            _saveDraft(
              RegistrationConstants.KEY_MEMBER_SELECTED_CLUBS,
              _selectedClubIds.join(','),
            );
          });
        },
      ),
    );
  }

  void _addPracticePlanRow() {
    setState(() {
      _practicePlansList.add(<String, dynamic>{
        'practice_day': null,
        'practice_start_time': '00:00',
        'practice_end_time': '00:00',
      });
    });
  }

  void _removePracticePlanRow(int index) {
    if (_practicePlansList.length <= 1) return;
    setState(() {
      _practicePlansList.removeAt(index);
    });
  }

  void _showPracticeDaysSelection({int planIndex = 0}) {
    final currentDay = planIndex < _practicePlansList.length
        ? _practicePlansList[planIndex]['practice_day'] as String?
        : _practiceDays;
    final availableDays = _clubDays;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: Colors.white,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 20),
              const Text(
                'Select Practice Day',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.roleChipActiveStart,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(color: Color(0xFFE2E8F0)),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 16,
                  ),
                  itemCount: availableDays.length,
                  itemBuilder: (context, index) {
                    final day = availableDays[index];
                    final isSelected = currentDay == day.name;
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
                          day.name,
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
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle,
                                color: AppTheme.roleChipActiveStart,
                              )
                            : const Icon(
                                Icons.circle_outlined,
                                color: Colors.grey,
                              ),
                        onTap: () {
                          if (planIndex < _practicePlansList.length) {
                            final plan = _practicePlansList[planIndex];
                            final error =
                                PracticePlanValidation.validateCandidate(
                                  allPlans: _practicePlansList,
                                  planIndex: planIndex,
                                  day: day.name,
                                  startTime: plan['practice_start_time'],
                                  endTime: plan['practice_end_time'],
                                );
                            if (error != null) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(error),
                                  backgroundColor: Colors.orange,
                                ),
                              );
                              return;
                            }
                          }
                          setState(() {
                            if (planIndex < _practicePlansList.length) {
                              _practicePlansList[planIndex]['practice_day'] =
                                  day.name;
                            }
                            if (planIndex == 0) {
                              _practiceDays = day.name;
                              _saveDraft(
                                RegistrationConstants.KEY_MEMBER_PRACTICE_DAYS,
                                day.name,
                              );
                            }
                          });
                          Navigator.pop(context);
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Future<void> _selectTime(
    BuildContext context,
    bool isStartTime, {
    int planIndex = 0,
  }) async {
    if (planIndex < _practicePlansList.length) {
      final plan = _practicePlansList[planIndex];
      final preError = PracticePlanValidation.validateBeforePickingTime(
        day: plan['practice_day'] as String?,
        startTime: plan['practice_start_time'],
        endTime: plan['practice_end_time'],
        isStartTime: isStartTime,
      );
      if (preError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(preError), backgroundColor: Colors.orange),
        );
        return;
      }
    }

    final TimeOfDay? picked = await showAppTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null && mounted) {
      final timeString =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      if (planIndex < _practicePlansList.length) {
        final plan = _practicePlansList[planIndex];
        final error = PracticePlanValidation.validateCandidate(
          allPlans: _practicePlansList,
          planIndex: planIndex,
          day: plan['practice_day'] as String?,
          startTime: isStartTime ? timeString : plan['practice_start_time'],
          endTime: isStartTime ? plan['practice_end_time'] : timeString,
        );
        if (error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error), backgroundColor: Colors.orange),
          );
          return;
        }
      }
      setState(() {
        if (planIndex < _practicePlansList.length) {
          if (isStartTime) {
            _practicePlansList[planIndex]['practice_start_time'] = timeString;
          } else {
            _practicePlansList[planIndex]['practice_end_time'] = timeString;
          }
        }
        if (planIndex == 0) {
          if (isStartTime) {
            _practiceStartTime = timeString;
            _saveDraft(
              RegistrationConstants.KEY_MEMBER_PRACTICE_START_TIME,
              timeString,
            );
          } else {
            _practiceEndTime = timeString;
            _saveDraft(
              RegistrationConstants.KEY_MEMBER_PRACTICE_END_TIME,
              timeString,
            );
          }
        }
      });
    }
  }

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

  Future<void> _submitRegistration() async {
    setState(() => _validationAttempted = true);
    if (!_formKey.currentState!.validate()) return;

    if (_officeNumberController.text.trim().isNotEmpty &&
        _officeCountryCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select country code for Office number'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    if (_mobileNumberController.text.trim().isNotEmpty &&
        _mobileCountryCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select country code for Mobile number'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    _setLoading(true);

    try {
      final preferredClubIds = List<int>.from(_selectedClubIds);

      final distanceText = _distanceController.text.trim();
      final num? distanceRangeVal = distanceText.isNotEmpty
          ? (int.tryParse(distanceText) ?? double.tryParse(distanceText))
          : null;
      final String? distanceUnitCode = _resolveDistanceUnitCode(
        _selectedDistanceUnit,
      );
      final designationText = _designationController.text.trim();
      final departmentText = _departmentController.text.trim();

      final request = MemberRoleSignupRequest(
        preferredClub: preferredClubIds,
        distance: distanceText.isNotEmpty ? distanceText : null,
        distanceRange: distanceRangeVal,
        distanceUnit: distanceUnitCode,
        isEmployerSupportHealthBenefits: _employerSupportsHealthBenefits
            ? 1
            : 0,
        hrFirstname: _employerSupportsHealthBenefits
            ? _hrFirstNameController.text.trim()
            : null,
        hrLastname: _employerSupportsHealthBenefits
            ? _hrLastNameController.text.trim()
            : null,
        hrEmailid: _employerSupportsHealthBenefits
            ? _hrMailIdController.text.trim()
            : null,
        employerId: _employerSupportsHealthBenefits && _employerSelectedFromApi
            ? _selectedEmployerId
            : null,
        newEmployerName: _employerSupportsHealthBenefits
            ? _employerController.text.trim()
            : null,
        hrDesignation: _employerSupportsHealthBenefits
            ? designationText
            : null,
        hrDepartment: _employerSupportsHealthBenefits
            ? departmentText
            : null,
        designation: designationText,
        department: departmentText,
        officePhoneExt: _officeCountryCode.trim().replaceAll('+', ''),
        officePhone: _officeNumberController.text.trim(),
        mobilePhoneExt: _mobileCountryCode.trim().replaceAll('+', ''),
        mobilePhone: _mobileNumberController.text.trim(),
        companyWebsite: Validators.normalizeUrl(_companyWebsiteController.text),
        contactDate: _dateFormatController.text.trim().isNotEmpty
            ? _dateFormatController.text.trim()
            : null,
        practicePlans: _practicePlansList
            .map(
              (p) => PracticePlanRequest(
                practiceDay: (p['practice_day'] as String?) ?? 'Monday',
                practiceStartTime:
                    (p['practice_start_time'] as String?) ?? '00:00',
                practiceEndTime: (p['practice_end_time'] as String?) ?? '00:00',
              ),
            )
            .toList(),
      );

      await _authRepository.signupMemberRole(request);
      await AuthService().updateStoredRegistrationStep('2');
      await StorageService().saveString('user_role', 'member');

      if (mounted) {
        _setLoading(false);
        // Navigate to family details page
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const FamilyDetailsPage()),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        _setLoading(false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        _setLoading(false);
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
  void didUpdateWidget(MemberRegistrationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isNested && widget.controller != null) {
      widget.controller?.onSubmit = _submitRegistration;
      widget.controller?.isLoading.value = _isLoading;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isNested && widget.controller != null) {
      widget.controller?.onSubmit = _submitRegistration;
      widget.controller?.isLoading.value = _isLoading;
    }
    final formBody = Column(
      children: [
        const SizedBox(height: 16),
        // Group container wrapping Practice Plan, Preferred Club, Checkbox, and Employer Detail
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                padding: const EdgeInsets.fromLTRB(6, 22, 6, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Practice Plan Section
                    _buildCustomPracticePlan(),
                    const SizedBox(height: 16),

                    // Preferred Club Section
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
                                  onTap: _showClubSelection,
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
                                            final selectedClubs = _allClubItems
                                                .where(
                                                  (c) =>
                                                      _selectedClubIds.contains(
                                                        c.id,
                                                      ) ||
                                                      c.branchIds.any(
                                                        (bId) =>
                                                            _selectedClubIds
                                                                .contains(bId),
                                                      ),
                                                )
                                                .fold<List<ClubItem>>([], (
                                                  list,
                                                  club,
                                                ) {
                                                  if (!list.any(
                                                    (item) =>
                                                        item.id == club.id,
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
                                              physics:
                                                  const BouncingScrollPhysics(),
                                              child: ConstrainedBox(
                                                constraints:
                                                    const BoxConstraints(
                                                  maxHeight: 135,
                                                ),
                                                child: Wrap(
                                                  direction: Axis.vertical,
                                                  spacing: 6,
                                                  runSpacing: 8,
                                                  clipBehavior: Clip.none,
                                                  children: selectedClubs.map((
                                                    club,
                                                  ) {
                                                    return Stack(
                                                      clipBehavior: Clip.none,
                                                      children: [
                                                        Container(
                                                          margin:
                                                              const EdgeInsets.only(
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
                                                                BorderRadius.circular(
                                                                  20,
                                                                ),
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
                                                              fontWeight:
                                                                  FontWeight.w500,
                                                              color: Color(
                                                                0xFF1E293B,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                        Positioned(
                                                          right: 0,
                                                          top: 0,
                                                          child: GestureDetector(
                                                            onTap: () {
                                                              setState(() {
                                                                _selectedClubIds = _selectedClubIds
                                                                    .where(
                                                                      (id) =>
                                                                          id !=
                                                                              club.id &&
                                                                          !club
                                                                              .branchIds
                                                                              .contains(
                                                                                id,
                                                                              ),
                                                                    )
                                                                    .toList();
                                                                _saveDraft(
                                                                  RegistrationConstants
                                                                      .KEY_MEMBER_SELECTED_CLUBS,
                                                                  _selectedClubIds
                                                                      .join(','),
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
                                                                    shape: BoxShape
                                                                        .circle,
                                                                  ),
                                                              child: const Center(
                                                                child: Icon(
                                                                  Icons.close,
                                                                  size: 10,
                                                                  color:
                                                                      Colors.white,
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
                                                      width: isCompact ? 52 : 30,
                                                      height: 30,
                                                      alignment: Alignment.center,
                                                      decoration: BoxDecoration(
                                                        color: Colors.white,
                                                        borderRadius:
                                                            BorderRadius.circular(4),
                                                        border: Border.all(
                                                          color: const Color(
                                                            0xFFB4CDE4,
                                                          ),
                                                          width: 1,
                                                        ),
                                                      ),
                                                      child: TextFormField(
                                                        controller: _distanceController,
                                                        keyboardType:
                                                            TextInputType.number,
                                                        inputFormatters: [
                                                          FilteringTextInputFormatter
                                                              .digitsOnly,
                                                        ],
                                                        textAlign: TextAlign.center,
                                                        style: const TextStyle(
                                                          fontSize: 13,
                                                          fontWeight: FontWeight.w700,
                                                          color: Color(0xFF1E293B),
                                                        ),
                                                        decoration:
                                                            const InputDecoration(
                                                              isDense: true,
                                                              contentPadding:
                                                                  EdgeInsets.zero,
                                                              border: InputBorder.none,
                                                              enabledBorder:
                                                                  InputBorder.none,
                                                              focusedBorder:
                                                                  InputBorder.none,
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
                                              width: 65,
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
                                              child: _isLoadingDistanceUnits
                                                  ? const Center(
                                                      child: SizedBox(
                                                        width: 16,
                                                        height: 16,
                                                        child:
                                                            CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                              color: Color(0xFF1E293B),
                                                            ),
                                                      ),
                                                    )
                                                  : Center(
                                                      child: DropdownButtonHideUnderline(
                                                        child: DropdownButton<String>(
                                                          borderRadius:
                                                              BorderRadius.circular(12),
                                                          dropdownColor: Colors.white,
                                                          elevation: 4,
                                                          value: _selectedDistanceUnit
                                                              ?.name,
                                                          padding: EdgeInsets.zero,
                                                          hint: const Text(
                                                            'Km',
                                                            style: TextStyle(
                                                              fontSize: 12,
                                                              fontWeight:
                                                                  FontWeight.w700,
                                                              color: Color(0xFF1E293B),
                                                            ),
                                                          ),
                                                          icon: const Icon(
                                                            Icons.arrow_drop_down,
                                                            color: Color(0xFF1E293B),
                                                            size: 16,
                                                          ),
                                                          iconSize: 16,
                                                          isExpanded: false,
                                                          alignment: Alignment.center,
                                                          style: const TextStyle(
                                                            fontSize: 12,
                                                            fontWeight: FontWeight.w700,
                                                            color: Color(0xFF1E293B),
                                                          ),
                                                          items: _distanceUnits.map((
                                                            u,
                                                          ) {
                                                            return DropdownMenuItem<
                                                              String
                                                            >(
                                                              value: u.name,
                                                              child: Text(
                                                                u.name,
                                                                style: const TextStyle(
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight.w700,
                                                                  color: Color(
                                                                    0xFF1E293B,
                                                                  ),
                                                                ),
                                                              ),
                                                            );
                                                          }).toList(),
                                                          onChanged: (value) {
                                                            setState(() {
                                                              _selectedDistanceUnit =
                                                                  _distanceUnits
                                                                      .where(
                                                                        (u) =>
                                                                            u.name ==
                                                                            value,
                                                                      )
                                                                      .firstOrNull;
                                                              if (value != null) {
                                                                _saveDraft(
                                                                  RegistrationConstants
                                                                      .KEY_MEMBER_DISTANCE_UNIT,
                                                                  value,
                                                                );
                                                              }
                                                            });
                                                            _loadNearbyBranches();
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

                              // Map
                              _buildMapView(),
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
                    const SizedBox(height: 16),

                    // Checkbox: Employer Supports Health Benefits
                    HealthBenefitsCheckbox(
                      value: _employerSupportsHealthBenefits,
                      onChanged: (value) {
                        setState(() {
                          _employerSupportsHealthBenefits = value ?? false;
                          _saveDraft(
                            RegistrationConstants
                                .KEY_MEMBER_EMPLOYER_HEALTH_BENEFITS,
                            _employerSupportsHealthBenefits.toString(),
                          );
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    // Employer Detail Section
                    if (_employerSupportsHealthBenefits) ...[
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 14),
                            width: double.infinity,
                            decoration: BoxDecoration(
                              gradient: AppTheme.selectionGradient,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.fromLTRB(8, 28, 8, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildEmployerSearchField(),
                                const SizedBox(height: 24),
                                const Text(
                                  'HR Manager Details',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1B263B),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: _buildTextField(
                                        controller: _hrFirstNameController,
                                        label: 'First Name',
                                        hint: 'First Name',
                                        isRequired: true,
                                        readOnly: _employerSelectedFromApi,
                                        validator: (v) => Validators.required(
                                          v,
                                          field: 'HR first name',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _buildTextField(
                                        controller: _hrLastNameController,
                                        label: 'Last Name',
                                        hint: 'Last Name',
                                        isRequired: true,
                                        readOnly: _employerSelectedFromApi,
                                        validator: (v) => Validators.required(
                                          v,
                                          field: 'HR last name',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _buildTextField(
                                        controller: _hrMailIdController,
                                        label: 'Mail ID',
                                        hint: 'Mail ID',
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        isRequired: true,
                                        readOnly: _employerSelectedFromApi,
                                        validator: Validators.email,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),

                                // Contact Details Section
                                ContactDetailsSection(
                                  designationController: _designationController,
                                  departmentController: _departmentController,
                                  officePhoneCodeController:
                                      _officePhoneCodeController,
                                  officeNumberController:
                                      _officeNumberController,
                                  mobilePhoneCodeController:
                                      _mobilePhoneCodeController,
                                  mobileNumberController:
                                      _mobileNumberController,
                                  websiteController: _companyWebsiteController,
                                  dateFormatController: _dateFormatController,
                                  onChanged: () {
                                    _saveDraft(
                                      RegistrationConstants
                                          .KEY_MEMBER_OFFICE_COUNTRY_CODE,
                                      _officePhoneCodeController.text,
                                    );
                                    _saveDraft(
                                      RegistrationConstants
                                          .KEY_MEMBER_MOBILE_COUNTRY_CODE,
                                      _mobilePhoneCodeController.text,
                                    );
                                    _saveDraft(
                                      RegistrationConstants
                                          .KEY_MEMBER_DATE_FORMAT,
                                      _dateFormatController.text,
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            left: 16,
                            top: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1B263B),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.0,
                                ),
                              ),
                              child: const Text(
                                'Employer Detail',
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
                ),
              ),
              // Label centered on the top border of the group container
              Positioned(
                top: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 6,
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
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Text(
                    'Club Details',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF22284F),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        if (!widget.isNested) ...[
          const SizedBox(height: 12),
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
          backgroundColor: Colors.transparent,
          elevation: 0,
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
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF8BB6D9), Color(0xFF6BA3D1)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          title: const Text(
            'Club Details',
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

  Widget _buildEmployerSearchField() {
    final searchField = _employerSelectedFromApi
        ? Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white, width: 1.0),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _employerController.text,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _employerSelectedFromApi = false;
                      _selectedEmployerId = null;
                      _employerController.clear();
                      _hrFirstNameController.clear();
                      _hrLastNameController.clear();
                      _hrMailIdController.clear();
                      _hrDesignationController.clear();
                      _hrDepartmentController.clear();
                    });
                  },
                  child: Icon(Icons.close, size: 18, color: Colors.grey[600]),
                ),
              ],
            ),
          )
        : TypeAheadField<CorporateSearchResult>(
            controller: _employerController,
            builder: (context, controller, focusNode) {
              return TextFormField(
                controller: controller,
                focusNode: focusNode,
                validator: (v) => Validators.required(v, field: 'Employer'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
                decoration: InputDecoration(
                  hintText: 'Search company name',
                  hintStyle: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                  errorStyle: TextStyle(
                    color: Colors.red.shade700,
                    fontSize: 10,
                  ),
                  errorMaxLines: 2,
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: Colors.white,
                      width: 1.0,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: Colors.white,
                      width: 1.0,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: Colors.white,
                      width: 1.0,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Colors.red, width: 1.0),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Colors.red, width: 1.0),
                  ),
                  contentPadding: const EdgeInsets.only(
                    left: 12,
                    right: 10,
                    top: 8,
                    bottom: 8,
                  ),
                ),
              );
            },
            decorationBuilder: (context, child) {
              return Material(
                type: MaterialType.card,
                elevation: 4,
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
                child: child,
              );
            },
            suggestionsCallback: (query) async {
              if (query.isEmpty) return [];
              try {
                final response = await _authRepository.searchCorporates(query);
                return response.data;
              } catch (_) {
                return [];
              }
            },
            itemBuilder: (context, result) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result.employerName,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.roleChipActiveStart,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${result.hrFirstname} ${result.hrLastname}',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: Colors.grey.shade600,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              );
            },
            onSelected: (result) {
              setState(() {
                _employerController.text = result.employerName;
                _hrFirstNameController.text = result.hrFirstname;
                _hrLastNameController.text = result.hrLastname;
                _hrMailIdController.text = result.hrEmailid;
                _employerSelectedFromApi = true;
                _selectedEmployerId = result.userId;
              });
            },
            hideOnEmpty: false,
            hideOnLoading: false,
            loadingBuilder: (context) => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.0,
                    color: AppTheme.roleChipActiveStart,
                  ),
                ),
              ),
            ),
            emptyBuilder: (context) => const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No employers found — fill in details manually below',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ),
            errorBuilder: (context, error) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Error: ${error.toString()}'),
            ),
          );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(padding: const EdgeInsets.only(top: 16), child: searchField),
        Positioned(
          top: 0,
          left: 16,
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
            child: RichText(
              text: const TextSpan(
                text: 'Employer',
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

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    Widget? prefixIcon,
    Widget? suffixIcon,
    bool isRequired = false,
    bool readOnly = false,
    String? Function(String?)? validator,
    FocusNode? focusNode,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return RoundedTextField(
      controller: controller,
      hint: hint,
      label: label.isEmpty ? null : label,
      isRequired: isRequired,
      keyboardType: keyboardType,
      validator: validator,
      inputFormatters: inputFormatters,
      suffix: suffixIcon,
      enabled: !readOnly,
      readOnly: readOnly,
      focusNode: focusNode,
      fontSize: 12.0, // Match size from sign in page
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

  Widget _buildMapView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 300,
            child: NearestClubsMapWidget(
              mapData: _nearbyBranches.map((branch) {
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
              userLatitude: _userLatitude,
              userLongitude: _userLongitude,
              pushToDetails: false,
              showLegend: false,
              showOuterContainer: false,
              showGeofence: true,
              geofenceRadius:
                  double.tryParse(_distanceController.text.trim()) ?? 5.0,
              geofenceUnit: _selectedDistanceUnit?.name ?? 'Km',
              selectedClubIds: [
                ..._selectedClubIds,
                ..._nearbyBranches
                    .where((branch) {
                      if (_selectedClubIds.contains(branch.clubId)) return true;
                      final matchingClubs = _allClubItems.where(
                        (c) => _selectedClubIds.contains(c.id),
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
                  final matchingParentClub = _allClubItems
                      .where(
                        (c) => c.id == clubId || c.branchIds.contains(clubId),
                      )
                      .firstOrNull;
                  final actualClubId = matchingParentClub?.id ?? clubId;

                  if (!_selectedClubIds.contains(actualClubId)) {
                    setState(() {
                      _selectedClubIds = [
                        ..._selectedClubIds,
                        actualClubId,
                      ].toSet().toList();
                      _saveDraft(
                        RegistrationConstants.KEY_MEMBER_SELECTED_CLUBS,
                        _selectedClubIds.join(','),
                      );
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
        ),

        /*
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isLoadingNearbyBranches ? null : _loadNearbyBranches,
            icon: _isLoadingNearbyBranches
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.search, size: 18),
            label: Text(
              _isLoadingNearbyBranches ? 'Searching...' : 'Find Clubs Near Me',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF6BA3D1),
              side: const BorderSide(color: Color(0xFF6BA3D1)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        */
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
              height: 32,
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
                  onTap: () => Navigator.pop(context),
                  child: const Center(
                    child: Text(
                      'Cancel',
                      strutStyle: StrutStyle(
                        forceStrutHeight: true,
                        height: 1.0,
                      ),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 1.0,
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
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: AppTheme.selectionGradient,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                child: InkWell(
                  onTap: () => _isLoading ? null : _submitRegistration(),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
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
                            height: 1.0,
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

  Widget _buildCustomPracticePlan() {
    return Stack(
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
          padding: const EdgeInsets.fromLTRB(12, 28, 12, 16),
          child: Column(
            children: _practicePlansList.asMap().entries.map((entry) {
              final index = entry.key;
              final plan = entry.value;
              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == _practicePlansList.length - 1 ? 0 : 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_practicePlansList.length > 1) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Plan ${index + 1}',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF22284F),
                            ),
                          ),
                          if (index > 0)
                            GestureDetector(
                              onTap: () => _removePracticePlanRow(index),
                              child: Image.asset(
                                'assets/images/deleteIcon.png',
                                height: 20,
                                width: 20,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildCustomPracticeDaysSection(
                            planIndex: index,
                            selectedDay: plan['practice_day'] as String?,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildCustomPracticeTimeSection(
                            planIndex: index,
                            startTime:
                                (plan['practice_start_time'] as String?) ??
                                '00:00',
                            endTime:
                                (plan['practice_end_time'] as String?) ??
                                '00:00',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        Positioned(
          left: 16,
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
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
        Positioned(
          right: 16,
          top: 0,
          child: GestureDetector(
            onTap: _addPracticePlanRow,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
              child: const Icon(Icons.add, color: Colors.white, size: 18),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomPracticeDaysSection({
    int planIndex = 0,
    String? selectedDay,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: _isLoadingClubDays || _clubDays.isEmpty
              ? null
              : () => _showPracticeDaysSelection(planIndex: planIndex),
          child: Container(
            margin: const EdgeInsets.only(top: 16),
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            child: _isLoadingClubDays
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : _clubDays.isEmpty
                ? const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'No days available',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        selectedDay ?? 'Select a day',
                        style: TextStyle(
                          color: selectedDay != null
                              ? Colors.black87
                              : Colors.grey[400],
                          fontSize: 13,
                          fontWeight: selectedDay != null
                              ? FontWeight.w500
                              : FontWeight.w400,
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Colors.black54,
                      ),
                    ],
                  ),
          ),
        ),
        Positioned(
          left: 10,
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.white, width: 0.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: const Text(
              'Practice Days',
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

  Widget _buildCustomPracticeTimeSection({
    int planIndex = 0,
    String startTime = '00:00',
    String endTime = '00:00',
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 16),
          width: double.infinity,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _selectTime(context, true, planIndex: planIndex),
                  child: Container(
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      startTime.isNotEmpty
                          ? startTime.replaceAll(':', ' : ')
                          : '00 : 00',
                      style: const TextStyle(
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
                child: GestureDetector(
                  onTap: () =>
                      _selectTime(context, false, planIndex: planIndex),
                  child: Container(
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      endTime.isNotEmpty
                          ? endTime.replaceAll(':', ' : ')
                          : '00 : 00',
                      style: const TextStyle(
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
        Positioned(
          left: 10,
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.white, width: 0.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: const Text(
              'Practice Time',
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
