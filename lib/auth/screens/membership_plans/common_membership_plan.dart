import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/core/models/free_membership_plan_model.dart';
import 'package:smart_sports/core/providers/subscription_provider.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/auth/repository/auth_repository.dart';
import 'package:smart_sports/auth/screens/auth_shell/auth_shell.dart';
import 'package:smart_sports/auth/screens/payment/payment_method_page.dart';
import 'package:smart_sports/onboarding/screens/onboarding_screen.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/constants/registration_constants.dart';
import 'package:smart_sports/core/images/images.dart';
import 'package:smart_sports/core/services/payment_settings_service.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/form/club_selection_sheet_with_search.dart';
import 'package:smart_sports/shared/widgets/payment_calculation_card.dart';
import 'package:smart_sports/shared/widgets/service_icon_widget.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/storage_service.dart';

class CommonMembershipPlan extends ConsumerStatefulWidget {
  final String
  role; // 'club', 'member', 'coach', 'corporate', 'freelancer', 'merchandiser'
  const CommonMembershipPlan({super.key, required this.role});

  @override
  ConsumerState<CommonMembershipPlan> createState() =>
      _CommonMembershipPlanState();
}

class _CommonMembershipPlanState extends ConsumerState<CommonMembershipPlan> {
  bool _isFreeMembership = false;
  final AuthRepository _authRepository = AuthRepository();
  final StorageService _storageService = StorageService();
  bool _isLoadingServices = false;
  List<PaidService> _paidServices = [];
  final Map<int, bool> _selectedServices = {};
  final Map<int, int> _serviceUserCounts = {};
  String? _servicesError;

  // Club / Branch selection sets and controllers
  final Set<int> _accessClubIds = {};
  final Set<int> _priorityBookingClubIds = {};
  final Set<int> _selectedBranchIds = {};
  List<ProfileBranchItem> _profileBranches = [];
  bool _isLoadingBranches = false;
  String? _branchesError;
  final Map<int, TextEditingController> _serviceCountControllers = {};

  List<Club> _allClubs = [];
  bool _isLoadingClubs = false;
  bool _memberPreferredClubsLoaded = false;

  /// Updates membership type (Free vs Paid) via API whenever user reaches
  /// the screen or switches between Free and Privilege tabs.
  Future<void> _updateMembershipType({required bool isFree}) async {
    final membershipTypeString = isFree ? 'Free' : 'Paid';
    try {
      debugPrint(
        '[CommonMembershipPlan] Calling chooseMembershipType API ($membershipTypeString) for role: ${widget.role}',
      );
      final membershipTypeRequest = ChooseMembershipTypeRequest(
        membershipType: membershipTypeString,
      );
      await _authRepository.chooseMembershipType(membershipTypeRequest);
      await _storageService.saveString(
        'user_subscription_type',
        membershipTypeString,
      );
      final stepToSave = (widget.role == 'coach' ||
              widget.role == 'corporate' ||
              widget.role == 'freelancer')
          ? '3'
          : '4';
      await AuthService().updateStoredRegistrationStep(stepToSave);
      debugPrint(
        '[CommonMembershipPlan] Successfully updated membership type to: $membershipTypeString (step: $stepToSave)',
      );
    } catch (e) {
      debugPrint(
        '[CommonMembershipPlan] Error updating membership type to $membershipTypeString: $e',
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _isFreeMembership =
        false; // Open privilege membership tab by default for all roles
    _fetchPaidServices();
    _fetchClubs();

    // Ensure site settings are available or refreshed and update default membership type on server
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(paymentSettingsServiceProvider) is AsyncError) {
        ref.invalidate(paymentSettingsServiceProvider);
      }
      // Call chooseMembershipType API on initial page load with the default open tab (Privilege / Paid)
      _updateMembershipType(isFree: _isFreeMembership);
    });

    // Auto-save role on start
    _storageService.saveString('user_role', widget.role);
    if (widget.role == 'member') {
      _storageService.saveString('family_details_submitted', 'true');
    } else if (widget.role == 'club') {
      _storageService.saveString('club_branch_details_submitted', 'true');
    } else if (widget.role == 'merchandiser') {
      _storageService.saveString(
        'merchandiser_branch_details_submitted',
        'true',
      );
    }

    _storageService
        .getString(RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP)
        .then((currentStep) {
          if (currentStep != '3' &&
              currentStep != '4' &&
              currentStep != '5' &&
              currentStep != 'End') {
            final defaultStep =
                (widget.role == 'coach' ||
                    widget.role == 'corporate' ||
                    widget.role == 'freelancer')
                ? '2'
                : '3';
            AuthService().updateStoredRegistrationStep(defaultStep);
          }
        });

    // Load pre-selected clubs for Member Priority Booking
    if (widget.role == 'member') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final signInResponse = ref.read(signInResponseProvider);
        final preferredClubIds = signInResponse
            ?.detailsData
            ?.member
            ?.preferredClub
            ?.map((e) => e.clubId)
            .whereType<int>()
            .toList();
        if (preferredClubIds != null && preferredClubIds.isNotEmpty) {
          setState(() {
            _priorityBookingClubIds.addAll(preferredClubIds);
          });
        }
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _serviceCountControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  // Dynamic getters for layouts
  String get _apiRoleString =>
      widget.role == 'merchandiser' ? 'merchandizer' : widget.role;

  /// Fetch paid services dynamically for current role
  Future<void> _fetchPaidServices() async {
    if (_isLoadingServices) return;
    setState(() {
      _isLoadingServices = true;
      _servicesError = null;
    });

    try {
      final response = await _authRepository.getPaidServicesList(
        _apiRoleString,
      );
      if (mounted) {
        setState(() {
          _paidServices = response.data.where((s) => s.isDeleted == 0).toList();
          for (final service in _paidServices) {
            _serviceUserCounts[service.id] = 1;
            if (_isUserCountService(service)) {
              _serviceCountControllers[service.id] = TextEditingController(
                text: '1',
              );
            }
          }
          _isLoadingServices = false;
        });
      }
    } catch (e) {
      if (mounted) {
        String errorMessage =
            'Failed to load paid services. Please check your connection and try again.';
        if (e is ApiException) {
          errorMessage = e.message;
        } else if (e.toString().isNotEmpty) {
          errorMessage = e.toString();
        }
        setState(() {
          _isLoadingServices = false;
          _servicesError = errorMessage;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
        );
      }
    }
  }

  /// Fetch clubs list for roles requiring club association
  Future<void> _fetchClubs() async {
    if (_isLoadingClubs) return;
    setState(() => _isLoadingClubs = true);

    try {
      final response = await _authRepository.getAllClubList();
      List<int> preferredClubIds = const [];
      if (widget.role == 'member' && !_memberPreferredClubsLoaded) {
        final storedUserIdStr = await _storageService.getString('user_id');
        final userId =
            ref.read(authStateProvider).user?.id ??
            int.tryParse(storedUserIdStr ?? '');
        if (userId != null) {
          preferredClubIds =
              await _authRepository.getSignupMembersClubList(userId);
        }
      }
      if (mounted) {
        setState(() {
          _allClubs = response.data;
          if (widget.role == 'member' && !_memberPreferredClubsLoaded) {
            _memberPreferredClubsLoaded = true;
            if (preferredClubIds.isNotEmpty && _priorityBookingClubIds.isEmpty) {
              _priorityBookingClubIds.addAll(preferredClubIds);
            }
          }
          _isLoadingClubs = false;
        });
      }
    } catch (e, stack) {
      debugPrint('Error fetching clubs: $e\n$stack');
      if (mounted) setState(() => _isLoadingClubs = false);
    }
  }

  // /// Check if the service card represents an additional users/coach/merchandiser add service
  // bool _isSeatBasedService(PaidService service) {
  //   final slug = service.slug?.toLowerCase() ?? '';
  //   return slug.contains('add_coach') ||
  //       slug.contains('add_merchandiser') ||
  //       slug.contains('add_user') ||
  //       slug.contains('user_count') ||
  //       slug.contains('coach_count');
  // }

  /// Open Searchable Bottom Sheet to select clubs
  Future<void> _openClubSelectionSheetFor(Set<int> targetSet) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ClubSelectionSheetWithSearch(
        clubs: _allClubs,
        initialSelectedIds: targetSet,
        onDone: (result) {
          setState(() {
            targetSet.clear();
            targetSet.addAll(result);
          });
        },
      ),
    );
  }

  /// Submit services payload to backend
  Future<void> _saveOptionalPaidServices() async {
    final selectedServiceIds = _selectedServices.entries
        .where((e) => e.value == true)
        .map((e) => e.key)
        .toList();

    // Verification for paid path
    if (!_isFreeMembership && selectedServiceIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one optional service'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Validate that club/branch dropdowns are filled for services that require them
    if (!_isFreeMembership) {
      for (final id in selectedServiceIds) {
        final service = _paidServices.firstWhere((s) => s.id == id);

        if (_isPriorityBookingService(service) &&
            _priorityBookingClubIds.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Please select at least one club for "${service.name}" before submitting.',
              ),
              backgroundColor: Colors.orange,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }

        if (_isAccessClubsService(service) && _accessClubIds.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Please select at least one club for "${service.name}" before submitting.',
              ),
              backgroundColor: Colors.orange,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }

        if (_isBranchService(service) && _selectedBranchIds.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Please select at least one branch for "${service.name}" before submitting.',
              ),
              backgroundColor: Colors.orange,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
      }
    }

    setState(() => _isLoadingServices = true);
    AppLoader.show(context);
    bool isLoaderShowing = true;
    void hideLoader() {
      if (isLoaderShowing && mounted) {
        isLoaderShowing = false;
        AppLoader.hide(context);
      }
    }

    try {
      // 1. Choose membership type (Free vs Paid) for all roles
      final membershipTypeRequest = ChooseMembershipTypeRequest(
        membershipType: _isFreeMembership ? 'Free' : 'Paid',
      );
      await _authRepository.chooseMembershipType(membershipTypeRequest);

      if (widget.role == 'member' ||
          widget.role == 'club' ||
          widget.role == 'merchandiser') {
        if (_isFreeMembership) {
          // Free membership flow:
          // Backend updates step from 3 to 4. Process ends here for free membership.
          await AuthService().updateStoredRegistrationStep('4');
          await _storageService.saveString('user_subscription_type', 'Free');
          await _storageService.saveString('user_role', widget.role);
          await _storageService.saveString(
            RegistrationConstants.KEY_REGISTRATION_COMPLETE,
            'true',
          );
          if (mounted) {
            setState(() => _isLoadingServices = false);
            hideLoader();
            _showRegistrationComplete();
          }
          return;
        } else {
          // Paid membership flow:
          // Backend updates step from 3 to 4.
          await AuthService().updateStoredRegistrationStep('4');
          await _storageService.saveString('user_subscription_type', 'Paid');
          await _storageService.saveString('user_role', widget.role);
          await _storageService.remove(
            RegistrationConstants.KEY_REGISTRATION_COMPLETE,
          );
        }
      } else if (widget.role == 'coach' ||
          widget.role == 'corporate' ||
          widget.role == 'freelancer') {
        if (_isFreeMembership) {
          // Free membership flow for coach, corporate, and freelancer:
          // Process ends here for free membership.
          await AuthService().updateStoredRegistrationStep('3');
          await _storageService.saveString('user_subscription_type', 'Free');
          await _storageService.saveString('user_role', widget.role);
          await _storageService.saveString(
            RegistrationConstants.KEY_REGISTRATION_COMPLETE,
            'true',
          );
          if (mounted) {
            setState(() => _isLoadingServices = false);
            hideLoader();
            _showRegistrationComplete();
          }
          return;
        } else {
          // Paid membership flow for coach, corporate, and freelancer:
          // Step is updated from 2 to 3.
          await AuthService().updateStoredRegistrationStep('3');
          await _storageService.saveString('user_subscription_type', 'Paid');
          await _storageService.saveString('user_role', widget.role);
          await _storageService.remove(
            RegistrationConstants.KEY_REGISTRATION_COMPLETE,
          );
        }
      } else {
        // Non-member roles: preserve existing behavior
        await _storageService.saveString(
          RegistrationConstants.KEY_REGISTRATION_COMPLETE,
          'true',
        );
        await _storageService.saveString('user_role', widget.role);

        if (_isFreeMembership) {
          if (mounted) {
            setState(() => _isLoadingServices = false);
            hideLoader();
            _showRegistrationComplete();
          }
          return;
        }
      }

      int? getServiceUserCount(bool Function(PaidService) predicate) {
        for (final service in _paidServices) {
          if (_selectedServices[service.id] == true && predicate(service)) {
            final controller = _serviceCountControllers[service.id];
            if (controller != null) {
              return int.tryParse(controller.text.trim()) ?? 1;
            }
          }
        }
        return null;
      }

      final isAccessClubsSelected = selectedServiceIds.any(
        (id) =>
            _isAccessClubsService(_paidServices.firstWhere((s) => s.id == id)),
      );
      final isPriorityBookingSelected = selectedServiceIds.any(
        (id) => _isPriorityBookingService(
          _paidServices.firstWhere((s) => s.id == id),
        ),
      );
      final isBranchesSelected = selectedServiceIds.any(
        (id) => _isBranchService(_paidServices.firstWhere((s) => s.id == id)),
      );

      SaveOptionalPaidServicesRequest request;

      if (widget.role == 'member') {
        request = SaveOptionalPaidServicesRequest(
          userRole: _apiRoleString,
          optionalServicesIds: selectedServiceIds,
          memberPriorityBookingCount: isPriorityBookingSelected
              ? _priorityBookingClubIds.length
              : null,
          memberPriorityBookingClubIds: isPriorityBookingSelected
              ? _priorityBookingClubIds.toList()
              : null,
        );
      } else if (widget.role == 'club') {
        request = SaveOptionalPaidServicesRequest(
          userRole: _apiRoleString,
          optionalServicesIds: selectedServiceIds,
          clubUsersCount: getServiceUserCount(
            (s) =>
                _isUserCountService(s) &&
                !_isBranchService(s) &&
                !_isAccessClubsService(s),
          ),
          branchesCountForClubBranches: isBranchesSelected
              ? _selectedBranchIds.length
              : null,
          clubPriorityBookingClubIds: isPriorityBookingSelected
              ? _priorityBookingClubIds.toList()
              : null,
        );
      } else if (widget.role == 'corporate') {
        request = SaveOptionalPaidServicesRequest(
          userRole: _apiRoleString,
          optionalServicesIds: selectedServiceIds,
          corporatePriorityBookingClubIds: isPriorityBookingSelected
              ? _priorityBookingClubIds.toList()
              : null,
        );
      } else if (widget.role == 'merchandiser') {
        request = SaveOptionalPaidServicesRequest(
          userRole: _apiRoleString,
          optionalServicesIds: selectedServiceIds,
          merchandizerClubIds: isAccessClubsSelected
              ? _accessClubIds.toList()
              : null,
          merchandizerUserCount: getServiceUserCount(
            (s) =>
                _isUserCountService(s) &&
                !_isBranchService(s) &&
                !_isAccessClubsService(s),
          ),
          merchandizerAccessClubsCount: isAccessClubsSelected
              ? _accessClubIds.length
              : null,
          merchandizerPriorityBookingClubIds: isPriorityBookingSelected
              ? _priorityBookingClubIds.toList()
              : null,
          branchesCountForMerchandizerBranches: isBranchesSelected
              ? _selectedBranchIds.length
              : null,
        );
      } else if (widget.role == 'coach') {
        request = SaveOptionalPaidServicesRequest(
          userRole: _apiRoleString,
          optionalServicesIds: selectedServiceIds,
          coachUsersCount: getServiceUserCount(
            (s) =>
                _isUserCountService(s) &&
                !_isBranchService(s) &&
                !_isAccessClubsService(s),
          ),
          coachAccessClubsCount: isAccessClubsSelected
              ? _accessClubIds.length
              : null,
          coachPriorityBookingClubIds: isPriorityBookingSelected
              ? _priorityBookingClubIds.toList()
              : null,
        );
      } else if (widget.role == 'freelancer') {
        request = SaveOptionalPaidServicesRequest(
          userRole: _apiRoleString,
          optionalServicesIds: selectedServiceIds,
          freelancerUsersCount: getServiceUserCount(
            (s) =>
                _isUserCountService(s) &&
                !_isBranchService(s) &&
                !_isAccessClubsService(s),
          ),
          freelancerClubIds: isAccessClubsSelected
              ? _accessClubIds.toList()
              : null,
          freelancerAccessClubsCount: isAccessClubsSelected
              ? _accessClubIds.length
              : null,
          freelancerPriorityBookingClubIds: isPriorityBookingSelected
              ? _priorityBookingClubIds.toList()
              : null,
        );
      } else {
        request = SaveOptionalPaidServicesRequest(
          userRole: _apiRoleString,
          optionalServicesIds: selectedServiceIds,
        );
      }

      final response = await _authRepository.saveOptionalPaidServices(request);

      if (mounted) {
        setState(() => _isLoadingServices = false);

        // Retrieve subscription ID to authorize payment
        final subscriptionId = response.data?['subscription_id']?.toString();

        if (widget.role == 'member' ||
            widget.role == 'club' ||
            widget.role == 'merchandiser') {
          // Backend step is updated from 4 to 5.
          // Save step 5 and pending payment details to local storage
          await AuthService().updateStoredRegistrationStep('5');
          await _storageService.saveString('user_subscription_type', 'Paid');
          await _storageService.saveString('user_role', widget.role);
          await _storageService.saveString(
            'pending_payment_amount',
            _finalAmount.toString(),
          );
          if (subscriptionId != null && subscriptionId.isNotEmpty) {
            await _storageService.saveString(
              'pending_subscription_id',
              subscriptionId,
            );
          }
        } else if (widget.role == 'coach' ||
            widget.role == 'corporate' ||
            widget.role == 'freelancer') {
          // Backend step is updated from 3 to 4 for coach, corporate, and freelancer.
          // Save step 4 and pending payment details to local storage
          await AuthService().updateStoredRegistrationStep('4');
          await _storageService.saveString('user_subscription_type', 'Paid');
          await _storageService.saveString('user_role', widget.role);
          await _storageService.saveString(
            'pending_payment_amount',
            _finalAmount.toString(),
          );
          if (subscriptionId != null && subscriptionId.isNotEmpty) {
            await _storageService.saveString(
              'pending_subscription_id',
              subscriptionId,
            );
          }
        }

        final container = ProviderScope.containerOf(context);
        final paymentPage = PaymentMethodPage(
          amount: _isFreeMembership ? 0.0 : _finalAmount,
          subscriptionId: subscriptionId,
        );

        hideLoader();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => UncontrolledProviderScope(
              container: container,
              child: paymentPage,
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      hideLoader();
      if (mounted) {
        setState(() => _isLoadingServices = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save services: ${e.message}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      hideLoader();
      if (mounted) {
        setState(() => _isLoadingServices = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save services: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      hideLoader();
      if (mounted && _isLoadingServices) {
        setState(() => _isLoadingServices = false);
      }
    }
  }

  // Cost calculation getters
  double get _totalAmount {
    debugPrint('=== [DIAGNOSTIC] Calculating _totalAmount ===');
    debugPrint('  Role: ${widget.role}');
    debugPrint('  Paid services list length: ${_paidServices.length}');
    debugPrint('  Selected services keys: ${_selectedServices.keys.toList()}');
    debugPrint('  Selected services map: $_selectedServices');
    debugPrint('  Selected branch IDs: ${_selectedBranchIds.toList()}');
    debugPrint('  Access club IDs: ${_accessClubIds.toList()}');
    debugPrint(
      '  Priority booking club IDs: ${_priorityBookingClubIds.toList()}',
    );
    debugPrint('  Service user counts map: $_serviceUserCounts');

    double total = 0;
    for (final service in _paidServices) {
      final isSelected = _selectedServices[service.id] == true;
      debugPrint(
        '  Service: ${service.name} (ID: ${service.id}), Amount: ${service.amount}, Value: ${service.amountValue}, Selected: $isSelected',
      );
      if (isSelected) {
        double serviceCost = service.amountValue;
        if (_isBranchService(service)) {
          final count = _selectedBranchIds.isNotEmpty
              ? _selectedBranchIds.length
              : 1;
          debugPrint(
            '    Is branch service. Branches count: $count. Cost before mult: $serviceCost',
          );
          serviceCost *= count;
        } else if (_isUserCountService(service) &&
            !_isAccessClubsService(service) &&
            !_isBranchService(service)) {
          final count = _serviceUserCounts[service.id] ?? 1;
          debugPrint(
            '    Is user count service. Users count: $count. Cost before mult: $serviceCost',
          );
          serviceCost *= count;
        } else if (_isAccessClubsService(service)) {
          final count = _accessClubIds.isNotEmpty ? _accessClubIds.length : 1;
          debugPrint(
            '    Is access clubs service. Clubs count: $count. Cost before mult: $serviceCost',
          );
          serviceCost *= count;
        } else if (_isPriorityBookingService(service)) {
          // Priority Booking subscription stays standalone - do not multiply by number of selected clubs
          debugPrint(
            '    Is priority booking service. Clubs selected: ${_priorityBookingClubIds.length}. Keeping standalone cost: $serviceCost',
          );
        }
        debugPrint('    Final computed cost for this service: $serviceCost');
        total += serviceCost;
      }
    }
    debugPrint('  Calculated _totalAmount: $total');
    return total;
  }

  SiteSettingData? get _siteSettings {
    final live = ref.watch(paymentSettingsServiceProvider).value;
    if (live != null) return live;
    return ref.read(paymentSettingsServiceProvider.notifier).settings;
  }

  /// Discount percent from site setting API: subscription_discount
  double get _discountPercent {
    final settings = _siteSettings;
    if (settings?.subscriptionDiscount != null &&
        settings!.subscriptionDiscount!.trim().isNotEmpty) {
      final parsed = double.tryParse(settings.subscriptionDiscount!.trim());
      if (parsed != null) return parsed;
    }
    return 0.0;
  }

  /// Discount amount calculated as a percentage of _totalAmount
  /// (subscription_discount coming from the site setting API is percent, not amount)
  double get _discountAmount => _totalAmount * (_discountPercent / 100.0);

  /// Discount for referral percent from site setting API: referrals_rewards
  double get _referralDiscountPercent {
    final settings = _siteSettings;
    if (settings?.referralsRewards != null &&
        settings!.referralsRewards!.trim().isNotEmpty) {
      final parsed = double.tryParse(settings.referralsRewards!.trim());
      if (parsed != null) return parsed;
    }
    return 0.0;
  }

  /// Discount for referral amount calculated as a percentage of _totalAmount
  /// (referrals_rewards coming from the site setting API is percent, not amount)
  double get _referralDiscount =>
      _totalAmount * (_referralDiscountPercent / 100.0);

  /// Consumption tax percent from site setting API: japan_consumption_tax
  /// Used in Consumption tax amount pill under PaymentCalculationCard
  double get _taxPercent {
    final settings = _siteSettings;
    if (settings?.japanConsumptionTax != null &&
        settings!.japanConsumptionTax!.trim().isNotEmpty) {
      final parsed = double.tryParse(settings.japanConsumptionTax!.trim());
      if (parsed != null) return parsed;
    }
    return 0.0;
  }

  double get _grandTotal {
    final total = _totalAmount;
    final discount = _discountAmount;
    final referral = _referralDiscount;
    final grandTotal = (total - discount - referral).clamp(
      0.0,
      double.infinity,
    );
    debugPrint('=== [DIAGNOSTIC] Calculating _grandTotal ===');
    debugPrint('  Total Amount: $total');
    debugPrint('  Discount Amount ($_discountPercent%): $discount');
    debugPrint('  Referral Discount ($_referralDiscountPercent%): $referral');
    debugPrint('  Calculated Grand Total: $grandTotal');
    return grandTotal;
  }

  double get _taxAmount => _grandTotal * (_taxPercent / 100.0);

  double get _finalAmount {
    final grandTotal = _grandTotal;
    final tax = _taxAmount;
    final finalAmount = grandTotal + tax;
    debugPrint('=== [DIAGNOSTIC] Calculating _finalAmount ===');
    debugPrint('  Grand Total: $grandTotal');
    debugPrint('  Tax ($_taxPercent%): $tax');
    debugPrint('  Final Amount: $finalAmount');
    return finalAmount;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        constraints: const BoxConstraints.expand(),
        decoration: const BoxDecoration(gradient: AppTheme.selectionGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 16),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(
                        top: 14,
                        left: 16,
                        right: 16,
                      ),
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
                      padding: const EdgeInsets.fromLTRB(12, 28, 12, 20),
                      child: Column(
                        children: [
                          _buildMembershipTypeSelection(),
                          const SizedBox(height: 20),
                          if (_isFreeMembership) _buildFreeBenefitsWidget(),
                          if (!_isFreeMembership) ...[
                            _buildPremiumServices(),
                            const SizedBox(height: 20),
                            _buildPricingSummary(),
                          ],
                        ],
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      top: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 8,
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
                            'Membership Details',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13,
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
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildBottomNavigation(),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMembershipTypeSelection() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () {
              if (!_isFreeMembership) {
                setState(() => _isFreeMembership = true);
                _updateMembershipType(isFree: true);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: _isFreeMembership ? const Color(0xFF22284F) : null,
                gradient: !_isFreeMembership
                    ? const LinearGradient(
                        colors: [Color(0xFFB9D0E6), Color(0xFFE2ECF5)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      )
                    : null,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _isFreeMembership ? Colors.transparent : Colors.white,
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                'FREE MEMBERSHIP',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _isFreeMembership
                      ? Colors.white
                      : const Color(0xFF22284F),
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: () {
              if (_isFreeMembership) {
                setState(() => _isFreeMembership = false);
                _updateMembershipType(isFree: false);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: !_isFreeMembership ? const Color(0xFF22284F) : null,
                gradient: _isFreeMembership
                    ? const LinearGradient(
                        colors: [Color(0xFFB9D0E6), Color(0xFFE2ECF5)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      )
                    : null,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: !_isFreeMembership ? Colors.transparent : Colors.white,
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                'PRIVILEGE MEMBERSHIP',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: !_isFreeMembership
                      ? Colors.white
                      : const Color(0xFF22284F),
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFreeBenefitsWidget() {
    return DynamicFreeMembershipBenefitsWidget(
      role: widget.role,
      paidServices: _paidServices.isNotEmpty ? _paidServices : null,
    );
  }

  Widget _buildPremiumServices() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF8BB6D9), Color(0xFFB9D0E6)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: const Text(
            'Optional Paid Services',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              color: Color(0xFF22284F),
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (_isLoadingServices && _paidServices.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: ThemeRotatingLoader(size: 44, strokeWidth: 4),
            ),
          )
        else if (_servicesError != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red[300]!),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red[700]),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _servicesError!,
                    style: TextStyle(color: Colors.red[700]),
                  ),
                ),
                TextButton(
                  onPressed: _fetchPaidServices,
                  child: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (_paidServices.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(
                'No paid services available for this role.',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: Color(0xFF475569),
                ),
              ),
            ),
          )
        else
          ..._paidServices.map((service) => _buildServiceCard(service)),
      ],
    );
  }

  bool _isAccessClubsService(PaidService service) {
    final name = service.name.toLowerCase();
    final slug = service.slug?.toLowerCase() ?? '';
    return name.contains('access clubs') ||
        name.contains('access to clubs') ||
        name.contains('access to any clubs') ||
        slug.contains('access_club') ||
        slug.contains('access_to_clubs');
  }

  bool _isPriorityBookingService(PaidService service) {
    final name = service.name.toLowerCase();
    final slug = service.slug?.toLowerCase() ?? '';
    return name.contains('priority booking') ||
        slug.contains('priority_booking');
  }

  bool _isBranchService(PaidService service) {
    final name = service.name.toLowerCase();
    final slug = service.slug?.toLowerCase() ?? '';
    return name.contains('multiple branches') ||
        slug.contains('branches') ||
        slug.contains('branch');
  }

  bool _isUserCountService(PaidService service) {
    final name = service.name.toLowerCase();
    final slug = service.slug?.toLowerCase() ?? '';
    return name.contains('multiple users') ||
        slug.contains('multiple_users') ||
        slug.contains('user_count') ||
        slug.contains('add_user') ||
        slug.contains('add_coach') ||
        slug.contains('add_merchandiser') ||
        slug.contains('coach_count');
  }

  String _toPascalCase(String text) {
    if (text.isEmpty) return text;
    final cleaned = text.replaceAll('_', ' ').replaceAll('-', ' ');
    final words = cleaned.split(RegExp(r'\s+'));
    final formatted = words
        .map((word) {
          if (word.isEmpty) return '';
          return word.replaceFirstMapped(
            RegExp(r'([a-zA-Z])(.*)'),
            (m) => m.group(1)!.toUpperCase() + m.group(2)!.toLowerCase(),
          );
        })
        .join(' ');
    final withCapitalizedRoles = formatted.replaceAll(
      RegExp(r'\ball\s+roles\b', caseSensitive: false),
      'All Roles',
    );
    return withCapitalizedRoles.replaceAll(
      RegExp(r'(?<!\()\bAll Roles\b(?!\))'),
      '(All Roles)',
    );
  }

  String _getServiceDescription(PaidService service) {
    if (_isBranchService(service)) {
      final count = _selectedBranchIds.isNotEmpty
          ? _selectedBranchIds.length
          : 1;
      return 'Register and configure $count branches to manage different locations efficiently @USD 50 / branch.';
    }
    if (_isUserCountService(service) &&
        !_isAccessClubsService(service) &&
        !_isBranchService(service)) {
      final count = _serviceUserCounts[service.id] ?? 1;
      return 'You will be allowed to add and provide access to $count users @ USD 50 / user';
    }
    return service.description2 ?? service.description1 ?? '';
  }

  Widget _buildCardCountSelector(PaidService service) {
    final controller = _serviceCountControllers[service.id];
    if (controller == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
                'Number of Users:',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 48,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: const Color(0xFFCBD5E1),
                    width: 1.0,
                  ),
                ),
                child: TextField(
                  controller: controller,
                  enabled: false,
                  readOnly: true,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  textAlignVertical: TextAlignVertical.center,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    isDense: true,
                  ),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF64748B),
                  ),
                  onChanged: (val) {
                    final intVal = int.tryParse(val) ?? 1;
                    setState(() {
                      _serviceUserCounts[service.id] = intVal;
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Limited for One user only',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceClubSelector(
    PaidService service,
    bool isPriorityBooking,
  ) {
    final targetSet = isPriorityBooking
        ? _priorityBookingClubIds
        : _accessClubIds;
    final matchingClubs = _allClubs
        .where((c) => c.matchesAny(targetSet))
        .fold<List<Club>>([], (list, club) {
          if (!list.any((item) => item.id == club.id)) {
            list.add(club);
          }
          return list;
        });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        Text(
          isPriorityBooking
              ? 'Priority Booking Clubs'
              : 'Select Associated Clubs',
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF22284F),
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _openClubSelectionSheetFor(targetSet),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 48, maxHeight: 155),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.white.withOpacity(0.8),
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: matchingClubs.isEmpty
                      ? Text(
                          _isLoadingClubs ? 'Loading clubs...' : 'Select Clubs',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            color: Colors.grey[400],
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            fontStyle: FontStyle.italic,
                          ),
                        )
                      : SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 135),
                            child: Wrap(
                              direction: Axis.vertical,
                              spacing: 6,
                              runSpacing: 8,
                              clipBehavior: Clip.none,
                              children: matchingClubs
                                  .map(
                                    (club) => _buildClubChip(club, targetSet),
                                  )
                                  .toList(),
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 8),
                if (_isLoadingClubs)
                  const ThemeRotatingLoader(size: 16, strokeWidth: 2)
                else
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Color(0xFF22284F),
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClubChip(Club club, Set<int> targetSet) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 6, right: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFCBD5E1), width: 1.0),
          ),
          child: Text(
            club.clubName,
            style: const TextStyle(
              fontFamily: 'Poppins',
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
                targetSet.remove(club.id);
                for (final bId in club.branchIds) {
                  targetSet.remove(bId);
                }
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
                child: Icon(Icons.close, size: 10, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildServiceBranchSelector(PaidService service) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        const Text(
          'Select Branches',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF22284F),
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _openBranchSelectionSheet(),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.white.withOpacity(0.8),
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _selectedBranchIds.isEmpty
                      ? const Text(
                          'Select Branches',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            color: Colors.grey,
                            fontSize: 11,
                          ),
                        )
                      : Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final id in _selectedBranchIds)
                              ..._profileBranches
                                  .where((b) => b.id == id)
                                  .map((branch) => _buildBranchChip(branch)),
                          ],
                        ),
                ),
                const SizedBox(width: 8),
                if (_isLoadingBranches)
                  const ThemeRotatingLoader(size: 16, strokeWidth: 2)
                else
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Color(0xFF22284F),
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBranchChip(ProfileBranchItem branch) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            branch.name,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() {
                _selectedBranchIds.remove(branch.id);
              });
            },
            child: const Icon(Icons.close, size: 12, color: Color(0xFFEF4444)),
          ),
        ],
      ),
    );
  }

  void _openBranchSelectionSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.85,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Select Branches',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF22284F),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            'Done',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    if (_isLoadingBranches)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: ThemeRotatingLoader(size: 36, strokeWidth: 3.5),
                        ),
                      )
                    else if (_branchesError != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          _branchesError!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      )
                    else if (_profileBranches.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          'No branches found in your profile.',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            color: Colors.grey,
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: _profileBranches.length,
                          itemBuilder: (context, index) {
                            final branch = _profileBranches[index];
                            final isSelected = _selectedBranchIds.contains(
                              branch.id,
                            );
                            return CheckboxListTile(
                              title: Text(
                                branch.name,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              value: isSelected,
                              activeColor: const Color(0xFF22284F),
                              onChanged: (val) {
                                setState(() {
                                  if (val == true) {
                                    _selectedBranchIds.add(branch.id);
                                  } else {
                                    _selectedBranchIds.remove(branch.id);
                                  }
                                });
                                setSheetState(() {});
                              },
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF22284F),
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Done${_selectedBranchIds.isEmpty ? '' : ' (${_selectedBranchIds.length} selected)'}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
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

  Future<void> _fetchBranches() async {
    if (_isLoadingBranches) return;
    setState(() {
      _isLoadingBranches = true;
      _branchesError = null;
    });

    try {
      final payload = await _authRepository.getProfileBranches();
      final rawBranches = payload['branches'];
      final parsed = <ProfileBranchItem>[];
      if (rawBranches is List) {
        for (final b in rawBranches) {
          if (b is Map) {
            parsed.add(
              ProfileBranchItem.fromJson(Map<String, dynamic>.from(b)),
            );
          }
        }
      }
      if (mounted) {
        setState(() {
          _profileBranches = parsed;
          _isLoadingBranches = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _branchesError = 'Failed to load branches: ${e.toString()}';
          _isLoadingBranches = false;
        });
      }
    }
  }

  Widget _buildServiceCard(PaidService service) {
    final isSelected = _selectedServices[service.id] ?? false;
    final description = _getServiceDescription(service);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Theme(
            data: ThemeData(unselectedWidgetColor: const Color(0xFF475569)),
            child: Checkbox(
              value: isSelected,
              activeColor: const Color(0xFF22284F),
              checkColor: Colors.white,
              side: const BorderSide(color: Color(0xFF475569), width: 1.5),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              onChanged: (val) {
                setState(() {
                  _selectedServices[service.id] = val ?? false;
                });
                if (val == true) {
                  if (_isAccessClubsService(service) ||
                      _isPriorityBookingService(service)) {
                    if (_allClubs.isEmpty && !_isLoadingClubs) {
                      _fetchClubs();
                    }
                  }
                  if (_isBranchService(service)) {
                    if (_profileBranches.isEmpty && !_isLoadingBranches) {
                      _fetchBranches();
                    }
                  }
                }
              },
            ),
          ),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withOpacity(0.6),
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Column(
                children: [
                  InkWell(
                    onTap: () {
                      setState(() {
                        _selectedServices[service.id] = !isSelected;
                      });

                      if (!isSelected) {
                        if (_isAccessClubsService(service) ||
                            _isPriorityBookingService(service)) {
                          if (_allClubs.isEmpty && !_isLoadingClubs) {
                            _fetchClubs();
                          }
                        }
                        if (_isBranchService(service)) {
                          if (_profileBranches.isEmpty && !_isLoadingBranches) {
                            _fetchBranches();
                          }
                        }
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildServiceIcon(service.name, service.imageUrl),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _toPascalCase(service.name),
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                                if (description.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (_isBranchService(service) ||
                                          (_isUserCountService(service) &&
                                              !_isAccessClubsService(service) &&
                                              !_isBranchService(service))) ...[
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          margin: const EdgeInsets.only(
                                            right: 6,
                                            top: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                            border: Border.all(
                                              color: const Color(0xFFCBD5E1),
                                              width: 1,
                                            ),
                                          ),
                                          child: Text(
                                            _isBranchService(service)
                                                ? '${_selectedBranchIds.isNotEmpty ? _selectedBranchIds.length : 1}'
                                                : '${_serviceUserCounts[service.id] ?? 1}',
                                            style: const TextStyle(
                                              fontFamily: 'Poppins',
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF22284F),
                                            ),
                                          ),
                                        ),
                                      ],
                                      Expanded(
                                        child: Text(
                                          description,
                                          style: const TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: 10,
                                            color: Colors.red,
                                            fontWeight: FontWeight.w500,
                                            height: 1.3,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'Monthly Fee',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 10,
                                  color: Color(0xFF475569),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'USD ${service.amountValue.toInt()}',
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (isSelected) ...[
                    if (_isAccessClubsService(service)) ...[
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: _buildServiceClubSelector(service, false),
                      ),
                    ],
                    if (_isPriorityBookingService(service)) ...[
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: _buildServiceClubSelector(service, true),
                      ),
                    ],
                    if (_isBranchService(service)) ...[
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: _buildServiceBranchSelector(service),
                      ),
                    ],
                    if (_isUserCountService(service) &&
                        !_isAccessClubsService(service) &&
                        !_isBranchService(service)) ...[
                      const Divider(height: 1),
                      _buildCardCountSelector(service),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceIcon(String name, String? imageUrl) {
    return ServiceIconWidget(serviceName: name, imageUrl: imageUrl, size: 36);
  }

  Widget _buildPricingSummary() {
    return PaymentCalculationCard(
      netTotalAmount: _totalAmount,
      discountPercent: _discountPercent,
      discountAmount: _discountAmount,
      discountReferralPercent: _referralDiscountPercent,
      discountReferralAmount: _referralDiscount,
      grandTotalAmount: _grandTotal,
      taxPercent: _taxPercent,
      taxAmount: _taxAmount,
      totalIncludingTaxAmount: _finalAmount,
    );
  }

  Widget _buildBottomButton({
    required String text,
    required VoidCallback onTap,
    required bool isPrimary,
    bool isLoading = false,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: isLoading ? null : onTap,
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: isPrimary ? const Color(0xFF22284F) : null,
            gradient: !isPrimary
                ? const LinearGradient(
                    colors: [Color(0xFFB9D0E6), Color(0xFFE2ECF5)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  )
                : null,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isPrimary ? Colors.transparent : Colors.white,
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: ThemeRotatingLoader(size: 20, strokeWidth: 2.5),
                )
              : Text(
                  text,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isPrimary ? Colors.white : const Color(0xFF22284F),
                    letterSpacing: 0.3,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return Row(
      children: [
        _buildBottomButton(
          text: 'Cancel',
          onTap: () => ProviderScope.containerOf(
            context,
          ).read(authStateProvider.notifier).signOut(),
          isPrimary: false,
        ),
        const SizedBox(width: 12),
        _buildBottomButton(
          text: 'Submit',
          onTap: _saveOptionalPaidServices,
          isPrimary: true,
          isLoading: _isLoadingServices,
        ),
      ],
    );
  }

  void _showRegistrationComplete() async {
    // Persist role — always write it unconditionally.
    await _storageService.saveString('user_role', widget.role);

    // Mark registration as complete. This flag is the primary local signal
    // used by SignInPage when the API does not return subscription_type.
    await _storageService.saveString(
      RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      'true',
    );
    await _storageService.saveString('user_subscription_type', 'Free');
    await _storageService.remove('pending_payment_amount');
    await _storageService.remove('pending_subscription_id');
    await _storageService.remove(RegistrationConstants.KEY_REGISTRATION_STEP);
    await _storageService.remove(RegistrationConstants.KEY_TEMP_ROLE);

    if (widget.role == 'member' ||
        widget.role == 'club' ||
        widget.role == 'merchandiser') {
      await _storageService.saveString(
        RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
        '4',
      );
      await AuthService().updateStoredRegistrationStep('4');
    } else if (widget.role == 'coach' ||
        widget.role == 'corporate' ||
        widget.role == 'freelancer') {
      await _storageService.saveString(
        RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
        '3',
      );
      await AuthService().updateStoredRegistrationStep('3');
    } else {
      // Clear stale mid-registration keys so sign-in routing is not confused.
      await _storageService.remove(
        RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
      );
    }

    if (mounted) {
      final pageContext = context;
      final container = ProviderScope.containerOf(pageContext);
      final navigator = Navigator.of(pageContext);

      showDialog(
        context: pageContext,
        barrierDismissible: false,
        builder: (dialogContext) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          elevation: 0,
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFFFFFF),
                  Color(0xFFF0F6FB),
                  Color(0xFFD8E6F2),
                ],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                // Glowing Animated Success Icon Badge
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF34C759).withOpacity(0.15),
                  ),
                  child: Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF34C759), Color(0xFF28A745)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x6634C759),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Title
                Text(
                  'Registration Complete!',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1B263B),
                  ),
                ),
                const SizedBox(height: 10),

                // Subtitle
                Text(
                  'Your free membership plan has been activated successfully. Welcome to Universal Sport Connect!',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 12.sp,
                    color: const Color(0xFF5E6D82),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),

                // Feature Highlights Badge Card
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFBED4E3),
                      width: 1,
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.workspace_premium_rounded,
                          color: Color(0xFF1B263B),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Free Membership Active',
                          style: GoogleFonts.poppins(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1B263B),
                          ),
                        ),
                        // Balances the 18px icon + 8px spacing so the text is exactly centered between borders
                        const SizedBox(width: 26),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Action Button "Go to Sign In"
                SizedBox(
                  width: double.infinity,
                  height: 48.h,
                  child: Container(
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
                      onPressed: () {
                        Navigator.of(dialogContext).pop(); // Close dialog
                        try {
                          container
                              .read(authStateProvider.notifier)
                              .refreshProfile();
                        } catch (_) {}
                        container.invalidate(subscriptionsProvider);
                        navigator.pushAndRemoveUntil(
                          MaterialPageRoute(
                            builder: (_) => const OnboardingScreen(),
                          ),
                          (route) => false,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: Text(
                        'Continue',
                        style: GoogleFonts.poppins(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }
}

class _BenefitRow extends StatelessWidget {
  final String text;

  const _BenefitRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle_outline,
            color: Color(0xFF22C55E),
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B),
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== Role Benefits Widget Implementations ====================

class _MissingServiceItem {
  final String name;
  final String description;
  final String? assetPath;
  final String? imageUrl;
  final IconData? icon;
  final String? emoji;
  final Color iconColor;
  final bool hasTrial;

  const _MissingServiceItem({
    required this.name,
    required this.description,
    this.assetPath,
    this.imageUrl,
    this.icon,
    this.emoji,
    this.iconColor = const Color(0xFF22C55E),
    this.hasTrial = false,
  });

  factory _MissingServiceItem.fromPaidService(PaidService service) {
    final rawName = service.name;
    final cleanName = _cleanServiceName(rawName);
    final hasTrial =
        (service.serviceType?.toLowerCase() == 'free') || rawName.contains('*');
    String desc = service.description2?.trim() ?? '';
    if (desc.isEmpty) {
      desc = service.description1?.trim() ?? '';
    }

    return _MissingServiceItem(
      name: cleanName,
      description: desc,
      assetPath: _resolveAssetPath(service),
      imageUrl: service.imageUrl,
      hasTrial: hasTrial,
    );
  }

  static String _cleanServiceName(String raw) {
    final cleaned = raw.replaceAll('*', '').trim();
    if (cleaned.isEmpty) return cleaned;
    final words = cleaned.split(RegExp(r'\s+'));
    return words.map((w) {
      if (w.isEmpty) return '';
      if (w.startsWith('(') && w.endsWith(')')) {
        final inner = w.substring(1, w.length - 1);
        return '(${_toTitleCase(inner)})';
      }
      return _toTitleCase(w);
    }).join(' ');
  }

  static String _toTitleCase(String word) {
    if (word.isEmpty) return word;
    if (word.length == 1) return word.toUpperCase();
    return word[0].toUpperCase() + word.substring(1).toLowerCase();
  }

  static String? _resolveAssetPath(PaidService service) {
    final icon = service.iconName.toLowerCase();
    final slug = service.nameSlug?.toLowerCase() ?? '';
    final name = service.name.toLowerCase();

    if (icon.contains('calendar') ||
        slug.contains('priority') ||
        name.contains('priority') ||
        name.contains('booking')) {
      return Images.priorityBookingIcon;
    }
    if (icon.contains('tag') ||
        slug.contains('discount') ||
        name.contains('discount') ||
        name.contains('sponsorship') ||
        name.contains('sponsership')) {
      return Images.discountSponsershipIcon;
    }
    if (icon.contains('user_1') ||
        slug.contains('access_to_members') ||
        name.contains('access to members') ||
        name.contains('access_members')) {
      return Images.accessMembersIcon;
    }
    if (icon.contains('check') ||
        slug.contains('coach_ratings') ||
        name.contains('ratings') ||
        name.contains('rating')) {
      return Images.coachRatingsIcon;
    }
    if (icon.contains('trophy') ||
        slug.contains('events') ||
        slug.contains('tournament') ||
        name.contains('events') ||
        name.contains('tournament')) {
      return Images.eventTournamentIcon;
    }
    if (slug.contains('access_club') ||
        name.contains('access clubs') ||
        name.contains('access to any clubs') ||
        name.contains('access to clubs')) {
      return Images.accessClubsIcon;
    }
    if (slug.contains('branch') || name.contains('branch')) {
      return Images.multipleBranchesIcon;
    }
    if (icon.contains('user_2') ||
        slug.contains('users') ||
        name.contains('users') ||
        name.contains('user count')) {
      return Images.multipleUsersIcon;
    }
    if (icon.contains('image_6') ||
        slug.contains('forum') ||
        name.contains('forum')) {
      return Images.forumDiscussionIcon;
    }
    if (icon.contains('mobile_phone') ||
        icon.contains('notification') ||
        slug.contains('notification') ||
        slug.contains('slack') ||
        name.contains('notification')) {
      return Images.slackNotificationIcon;
    }
    return null;
  }
}

class DynamicFreeMembershipBenefitsWidget extends ConsumerWidget {
  final String role;
  final bool showMissingServices;
  final List<PaidService>? paidServices;

  const DynamicFreeMembershipBenefitsWidget({
    super.key,
    required this.role,
    this.showMissingServices = true,
    this.paidServices,
  });

  static String _formatTrialDuration(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '30 Days';
    final trimmed = raw.trim();
    final dayMatch =
        RegExp(r'^(\d+)\s*days?', caseSensitive: false).firstMatch(trimmed);
    if (dayMatch != null) {
      return '${dayMatch.group(1)} Days';
    }
    final numMatch = RegExp(r'^\d+$').firstMatch(trimmed);
    if (numMatch != null) {
      return '${numMatch.group(0)} Days';
    }
    return trimmed;
  }

  static String _getMissingServicesNotice(String role, String trialDuration) {
    final r = role.toLowerCase().trim();
    if (r == 'corporate') {
      return 'With Free Corporate Membership, You Will Be Missing Our Following Services, However You Will Avail First $trialDuration Of Free Trial For All * Indicated Services.';
    } else if (r == 'merchandiser' || r == 'merchandizer') {
      return 'With Free Merchandiser Membership, You Will Be Missing Our Following Services, However You Will Avail First $trialDuration Of Free Trial For All * Indicated Services.';
    } else {
      return 'With Free Membership, You Will Be Missing Our Following Services, However You Will Avail First $trialDuration Of Free Trial For All * Indicated Services.';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final normalizedRole = FreeMembershipPlanItem.normalizeRoleForApi(role);
    final planAsync = ref.watch(freeMembershipPlanProvider(normalizedRole));
    final siteSettings = ref.watch(siteSettingsProvider).value;
    final trialDuration =
        _formatTrialDuration(siteSettings?.freeTrialForPaidServices);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        planAsync.when(
          loading: () => _buildShimmerBenefits(),
          error: (error, stack) =>
              _buildErrorWidget(context, ref, normalizedRole),
          data: (items) {
            if (items.isEmpty) {
              return _buildEmptyWidget(context, ref, normalizedRole);
            }

            final plan = items.first;
            final benefits = plan.benefitsList;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (plan.title.trim().isNotEmpty) ...[
                  Center(
                    child: Text(
                      plan.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF22C55E),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                ...benefits.map(
                  (item) => _BenefitRow(
                    text: FreeMembershipPlanItem.cleanBenefitLine(item),
                  ),
                ),
              ],
            );
          },
        ),
        if (showMissingServices) ...[
          const SizedBox(height: 20),
          Text(
            _getMissingServicesNotice(role, trialDuration),
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13.0,
              color: Color(0xFFEF4444),
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          _buildMissingServicesList(context, ref, role),
        ],
      ],
    );
  }

  Widget _buildMissingServicesList(
    BuildContext context,
    WidgetRef ref,
    String role,
  ) {
    if (paidServices != null && paidServices!.isNotEmpty) {
      final items = paidServices!
          .where((s) => s.isDeleted == 0)
          .map((s) => _MissingServiceItem.fromPaidService(s))
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items.map((item) => _buildMissingServiceCard(item)).toList(),
      );
    }

    final normalizedRole = FreeMembershipPlanItem.normalizeRoleForApi(role);
    final paidServicesAsync = ref.watch(paidServicesListProvider(normalizedRole));

    return paidServicesAsync.when(
      loading: () => _buildShimmerMissingServices(),
      error: (e, st) => const SizedBox.shrink(),
      data: (services) {
        final items = services
            .where((s) => s.isDeleted == 0)
            .map((s) => _MissingServiceItem.fromPaidService(s))
            .toList();
        if (items.isEmpty) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: items.map((item) => _buildMissingServiceCard(item)).toList(),
        );
      },
    );
  }

  Widget _buildShimmerMissingServices() {
    return Shimmer.fromColors(
      baseColor: Colors.white.withOpacity(0.4),
      highlightColor: Colors.white.withOpacity(0.7),
      child: Column(
        children: List.generate(
          6,
          (index) => Container(
            height: 64,
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMissingServiceCard(_MissingServiceItem item) {
    Widget iconWidget;
    if (item.assetPath != null && item.assetPath!.isNotEmpty) {
      iconWidget = Image.asset(
        item.assetPath!,
        width: 28,
        height: 28,
        fit: BoxFit.contain,
      );
    } else if (item.imageUrl != null && item.imageUrl!.isNotEmpty) {
      iconWidget = Image.network(
        item.imageUrl!,
        width: 28,
        height: 28,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stack) => Image.asset(
          Images.starIcon,
          width: 28,
          height: 28,
          fit: BoxFit.contain,
        ),
      );
    } else {
      iconWidget = ServiceIconWidget(
        serviceName: item.name,
        imageUrl: item.imageUrl,
        size: 28,
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: iconWidget,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    text: item.name,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: Color(0xFF1E293B),
                    ),
                    children: [
                      if (item.hasTrial)
                        const TextSpan(
                          text: ' *',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            color: Color(0xFFEF4444),
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.description,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11.5,
                    color: Color(0xFF475569),
                    height: 1.35,
                    fontWeight: FontWeight.w400,
                  ),
                  textAlign: TextAlign.start,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildErrorWidget(BuildContext context, WidgetRef ref, String role) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Failed to load membership plan.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: Color(0xFFEF4444),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF22C55E),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              onPressed: () => ref.refresh(freeMembershipPlanProvider(role)),
              child: const Text(
                'Retry',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyWidget(BuildContext context, WidgetRef ref, String role) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'No free membership benefits available.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => ref.refresh(freeMembershipPlanProvider(role)),
              child: const Text(
                'Refresh',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: Color(0xFF22C55E),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerBenefits() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 260,
              height: 16,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 18),
          for (int i = 0; i < 6; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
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
}

class ClubFreeMembershipBenefits extends StatelessWidget {
  final bool showMissingServices;
  const ClubFreeMembershipBenefits({
    super.key,
    this.showMissingServices = true,
  });

  @override
  Widget build(BuildContext context) {
    return DynamicFreeMembershipBenefitsWidget(
      role: 'club',
      showMissingServices: showMissingServices,
    );
  }
}

class CoachFreeMembershipBenefits extends StatelessWidget {
  final bool showMissingServices;
  const CoachFreeMembershipBenefits({
    super.key,
    this.showMissingServices = true,
  });

  @override
  Widget build(BuildContext context) {
    return DynamicFreeMembershipBenefitsWidget(
      role: 'coach',
      showMissingServices: showMissingServices,
    );
  }
}

class CorporateFreeMembershipBenefits extends StatelessWidget {
  final bool showMissingServices;
  const CorporateFreeMembershipBenefits({
    super.key,
    this.showMissingServices = true,
  });

  @override
  Widget build(BuildContext context) {
    return DynamicFreeMembershipBenefitsWidget(
      role: 'corporate',
      showMissingServices: showMissingServices,
    );
  }
}

class FreelancerFreeMembershipBenefits extends StatelessWidget {
  final bool showMissingServices;
  const FreelancerFreeMembershipBenefits({
    super.key,
    this.showMissingServices = true,
  });

  @override
  Widget build(BuildContext context) {
    return DynamicFreeMembershipBenefitsWidget(
      role: 'freelancer',
      showMissingServices: showMissingServices,
    );
  }
}

class MerchandiserFreeMembershipBenefits extends StatelessWidget {
  final bool showMissingServices;
  const MerchandiserFreeMembershipBenefits({
    super.key,
    this.showMissingServices = true,
  });

  @override
  Widget build(BuildContext context) {
    return DynamicFreeMembershipBenefitsWidget(
      role: 'merchandiser',
      showMissingServices: showMissingServices,
    );
  }
}

class MemberFreeMembershipBenefits extends StatelessWidget {
  final bool showMissingServices;
  const MemberFreeMembershipBenefits({
    super.key,
    this.showMissingServices = true,
  });

  @override
  Widget build(BuildContext context) {
    return DynamicFreeMembershipBenefitsWidget(
      role: 'member',
      showMissingServices: showMissingServices,
    );
  }
}

class ProfileBranchItem {
  final int id;
  final String name;

  ProfileBranchItem({required this.id, required this.name});

  factory ProfileBranchItem.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] is num)
        ? (json['id'] as num).toInt()
        : int.tryParse('${json['id']}') ?? 0;

    final name =
        (json['club_name'] ??
                json['merchandizer_branch_name'] ??
                json['branch_name'] ??
                json['name'] ??
                'Branch #$id')
            .toString();

    return ProfileBranchItem(id: id, name: name);
  }
}
