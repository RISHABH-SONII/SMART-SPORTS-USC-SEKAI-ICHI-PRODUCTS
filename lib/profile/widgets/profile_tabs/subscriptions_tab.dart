import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/sub_widgets/unpaid_services_payment_screen.dart';
import 'package:smart_sports/shared/widgets/form/club_selection_sheet_with_search.dart';
import 'package:smart_sports/shared/widgets/membership_type_selector.dart';
import 'package:smart_sports/shared/widgets/service_icon_widget.dart';
import 'package:smart_sports/shared/widgets/terms_of_service_card_section.dart';

import '../../../auth/providers/auth_provider.dart';
import '../../../auth/screens/membership_plans/common_membership_plan.dart';
import '../../../core/exceptions/api_exception.dart';
import '../../../core/providers/subscription_provider.dart';
import '../../../core/services/payment_settings_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/widgets/loading_widget.dart';

/// Visual state for paid subscription cards
enum _PaidCardState { active, expired, pending }

/// Shared type for branch chips (merchandiser or club).
class _BranchChipItem {
  final int id;
  final String name;

  const _BranchChipItem({required this.id, required this.name});
}

class SubscriptionsTab extends ConsumerStatefulWidget {
  final Color roleColor;
  final bool isMobile;
  final bool isEditMode;
  final Widget? freeMembershipContent;

  const SubscriptionsTab({
    super.key,
    required this.roleColor,
    required this.isMobile,
    this.isEditMode = false,
    this.freeMembershipContent,
  });

  @override
  ConsumerState<SubscriptionsTab> createState() => _SubscriptionsTabState();
}

class _SubscriptionsTabState extends ConsumerState<SubscriptionsTab> {
  String _membershipType = 'Privilege';
  bool _isLoading = true;
  String? _errorMessage;
  ProfileSubscriptionData? _subscriptionData;

  @override
  void initState() {
    super.initState();
    _fetchSubscriptions();
  }

  Future<void> _fetchSubscriptions() async {
    try {
      final data = await ref.read(subscriptionsProvider.future);
      if (mounted) {
        setState(() {
          _subscriptionData = data;
          _isLoading = false;
        });
        _maybeFetchMerchandiserBranches();
        _maybeFetchClubBranches();
        _maybeFetchAllClubs();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  /// If user has "Access to any Clubs" or "Priority Booking" paid service or unpaid service, fetch club list.
  void _maybeFetchAllClubs() {
    final paid = _subscriptionData?.paidSubscriptions ?? [];
    bool hasClubService = false;
    for (final sub in paid) {
      for (final d in sub.subscriptionDetail ?? []) {
        final name = d.membershipPlanDetails?.name ?? '';
        final slug = d.membershipPlanDetails?.nameSlug ?? '';
        if (_isClubAccessService(slug, name) ||
            _isPriorityBookingService(slug, name)) {
          hasClubService = true;
          break;
        }
      }
      if (hasClubService) break;
    }
    if (!hasClubService) {
      final unpaid = _subscriptionData?.unpaidSubscriptions ?? [];
      for (final sub in unpaid) {
        final name = sub.name ?? '';
        final slug = sub.nameSlug ?? '';
        if (_isClubAccessService(slug, name) ||
            _isPriorityBookingService(slug, name)) {
          hasClubService = true;
          break;
        }
      }
    }
    if (hasClubService) _fetchAllClubs();
  }

  Future<void> _fetchAllClubs() async {
    if (_allClubsLoading) return;
    setState(() {
      _allClubsLoading = true;
      _allClubsError = null;
    });
    try {
      final repo = ref.read(authRepositoryProvider);
      final response = await repo.getAllClubList();
      final clubs = response.data;
      List<int> preferredClubIds = const [];
      final user = ref.read(authStateProvider).user;
      final storedRole = (await _storageService.getString('user_role')) ?? '';
      final effectiveRole = (user?.role ?? storedRole).toLowerCase();
      final storedUserIdStr = await _storageService.getString('user_id');
      final effectiveUserId =
          user?.id ?? int.tryParse(storedUserIdStr ?? '');
      if (effectiveRole == 'member' &&
          effectiveUserId != null &&
          !_memberPreferredClubsLoaded) {
        preferredClubIds =
            await repo.getSignupMembersClubList(effectiveUserId);
      }
      if (mounted) {
        setState(() {
          _allClubs = clubs;
          if (effectiveRole == 'member' && !_memberPreferredClubsLoaded) {
            _memberPreferredClubsLoaded = true;
            if (preferredClubIds.isNotEmpty &&
                _selectedPriorityBookingClubIds.isEmpty) {
              _selectedPriorityBookingClubIds.addAll(preferredClubIds);
            }
          }
          _allClubsLoading = false;
          _allClubsError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _allClubsError = e.toString();
          _allClubsLoading = false;
        });
      }
    }
  }

  /// If user is merchandiser and has Branches paid service, fetch branch list.
  void _maybeFetchMerchandiserBranches() {
    final userRole = ref.read(authStateProvider).user?.role ?? '';
    if (userRole != 'merchandiser' && userRole != 'merchandizer') return;
    final paid = _subscriptionData?.paidSubscriptions ?? [];
    bool hasBranchesService = false;
    for (final sub in paid) {
      for (final d in sub.subscriptionDetail ?? []) {
        final name = d.membershipPlanDetails?.name ?? '';
        final slug = d.membershipPlanDetails?.nameSlug ?? '';
        if (_isBranchesService(slug, name)) {
          hasBranchesService = true;
          break;
        }
      }
      if (hasBranchesService) break;
    }
    if (hasBranchesService) _fetchMerchandiserBranches();
  }

  /// If user is club and has Branches paid service, fetch club branch list.
  void _maybeFetchClubBranches() {
    final userRole = ref.read(authStateProvider).user?.role ?? '';
    if (userRole != 'club') return;
    final paid = _subscriptionData?.paidSubscriptions ?? [];
    bool hasBranchesService = false;
    for (final sub in paid) {
      for (final d in sub.subscriptionDetail ?? []) {
        final name = d.membershipPlanDetails?.name ?? '';
        final slug = d.membershipPlanDetails?.nameSlug ?? '';
        if (_isBranchesService(slug, name)) {
          hasBranchesService = true;
          break;
        }
      }
      if (hasBranchesService) break;
    }
    if (hasBranchesService) _fetchClubBranches();
  }

  Future<void> _fetchClubBranches() async {
    if (_clubBranchesLoading) return;
    setState(() {
      _clubBranchesLoading = true;
      _clubBranchesError = null;
    });
    try {
      final repo = ref.read(authRepositoryProvider);
      final payload = await repo.getProfileBranches();
      final rawBranches = payload['branches'];
      final list = <_BranchChipItem>[];
      if (rawBranches is List) {
        for (final b in rawBranches) {
          if (b is! Map) continue;
          final m = Map<String, dynamic>.from(b);
          final id = (m['id'] is num)
              ? (m['id'] as num).toInt()
              : int.tryParse('${m['id']}') ?? 0;
          final name = (m['club_name'] ?? '').toString();
          list.add(_BranchChipItem(id: id, name: name));
        }
      }
      if (mounted) {
        setState(() {
          _clubBranches = list;
          _clubBranchesLoading = false;
          _clubBranchesError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _clubBranchesError = e.toString();
          _clubBranchesLoading = false;
        });
      }
    }
  }

  Future<void> _removeClubBranch(int subscriptionDetailId, int branchId) async {
    AppLoader.show(context);
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.removeClubBranchById(
        subscriptionDetailId: subscriptionDetailId,
        branchIds: [branchId],
      );
      if (!mounted) return;
      ref.invalidate(subscriptionsProvider);
      await _fetchSubscriptions();
      await _fetchClubBranches();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Branch removed from subscription'),
          backgroundColor: Color(0xFF22C55E),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove branch: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        AppLoader.hide(context);
      }
    }
  }

  Future<void> _fetchMerchandiserBranches() async {
    if (_merchandiserBranchesLoading) return;
    final merchandizerId = await _storageService.getInt('merchandizer_id');
    if (merchandizerId == null) return;
    setState(() {
      _merchandiserBranchesLoading = true;
      _merchandiserBranchesError = null;
    });
    try {
      final repo = ref.read(authRepositoryProvider);
      final response = await repo.getMerchandizerBranchList(merchandizerId);
      if (mounted) {
        setState(() {
          _merchandiserBranches = response.data;
          _merchandiserBranchesLoading = false;
          _merchandiserBranchesError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _merchandiserBranchesError = e.toString();
          _merchandiserBranchesLoading = false;
        });
      }
    }
  }

  Future<void> _removeMerchandiserBranch(
    int subscriptionDetailId,
    int branchId,
  ) async {
    AppLoader.show(context);
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.removeMerchandizerBranchById(
        subscriptionDetailId: subscriptionDetailId,
        branchIds: [branchId],
      );
      if (!mounted) return;
      ref.invalidate(subscriptionsProvider);
      await _fetchSubscriptions();
      await _fetchMerchandiserBranches();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Branch removed from subscription'),
          backgroundColor: Color(0xFF22C55E),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove branch: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        AppLoader.hide(context);
      }
    }
  }

  int _numberOfUsers = 1;
  final TextEditingController _numberOfUsersController = TextEditingController(
    text: '1',
  );

  @override
  void dispose() {
    _numberOfUsersController.dispose();
    super.dispose();
  }

  // Merchandiser branches (for Branches paid service on profile)
  List<MerchandizerBranchListItem> _merchandiserBranches = [];
  bool _merchandiserBranchesLoading = false;
  String? _merchandiserBranchesError;
  static final _storageService = StorageService();

  // Club branches (for Branches paid service on profile)
  List<_BranchChipItem> _clubBranches = [];
  bool _clubBranchesLoading = false;
  String? _clubBranchesError;

  // Club list (for "Access to any Clubs" and "Priority Booking" paid/unpaid services)
  List<Club> _allClubs = [];
  final Set<int> _selectedAccessClubIds = {};
  final Set<int> _selectedPriorityBookingClubIds = {};
  bool _allClubsLoading = false;
  bool _memberPreferredClubsLoaded = false;
  String? _allClubsError;

  // Dynamically computed from API data
  final Map<String, bool> _selectedUnpaidServices = {};

  List<UnpaidSubscription> get _deduplicatedUnpaidSubscriptions {
    final rawUnpaidList = _subscriptionData?.unpaidSubscriptions ?? [];

    final paidKeys = <String>{};
    for (final paidSub in _subscriptionData?.paidSubscriptions ?? []) {
      for (final detail in paidSub.subscriptionDetail ?? []) {
        final planDetails = detail.membershipPlanDetails;
        if (planDetails?.id != null && planDetails!.id != 0) {
          paidKeys.add('id_${planDetails.id}');
        }
        final slug = (planDetails?.nameSlug ?? planDetails?.name ?? '')
            .trim()
            .toLowerCase();
        if (slug.isNotEmpty) {
          paidKeys.add('slug_$slug');
        }
      }
    }

    final seenUnpaidKeys = <String>{};
    final unpaidList = <UnpaidSubscription>[];
    for (final sub in rawUnpaidList) {
      final idKey = sub.id != 0 ? 'id_${sub.id}' : '';
      final slugKey = (sub.nameSlug ?? sub.name ?? '').trim().toLowerCase();

      if ((idKey.isNotEmpty &&
              (seenUnpaidKeys.contains(idKey) || paidKeys.contains(idKey))) ||
          (slugKey.isNotEmpty &&
              (seenUnpaidKeys.contains('slug_$slugKey') ||
                  paidKeys.contains('slug_$slugKey')))) {
        continue;
      }

      if (idKey.isNotEmpty) seenUnpaidKeys.add(idKey);
      if (slugKey.isNotEmpty) seenUnpaidKeys.add('slug_$slugKey');
      unpaidList.add(sub);
    }
    return unpaidList;
  }

  Map<String, bool> get _unpaidServices {
    final unpaid = _deduplicatedUnpaidSubscriptions;
    // Initialize selection state for new services
    for (final sub in unpaid) {
      final name = sub.name ?? 'Unknown';
      _selectedUnpaidServices.putIfAbsent(name, () => false);
    }
    return _selectedUnpaidServices;
  }

  double _getBaseServicePrice(UnpaidSubscription sub) {
    final rawBasePrice = double.tryParse(sub.amount ?? '0') ?? 0.0;
    if (rawBasePrice > 0) return rawBasePrice;

    final name = sub.name ?? '';
    final slug = sub.nameSlug ?? '';

    if (_isPriorityBookingService(slug, name)) {
      return 100.0;
    } else if (_isClubAccessService(slug, name)) {
      return 200.0;
    } else if (_isUserCountService(slug, name)) {
      return 50.0;
    }

    return 100.0;
  }

  double _getEffectiveServicePrice(UnpaidSubscription sub) {
    final basePrice = _getBaseServicePrice(sub);
    final name = sub.name ?? '';
    final slug = sub.nameSlug ?? '';

    if (_isUserCountService(slug, name) &&
        !_isClubAccessService(slug, name) &&
        !_isBranchesService(slug, name)) {
      return basePrice * _numberOfUsers;
    }

    return basePrice;
  }

  Map<String, double> get _unpaidServicePrices {
    final unpaid = _deduplicatedUnpaidSubscriptions;
    return {
      for (final sub in unpaid)
        (sub.name ?? 'Unknown'): _getEffectiveServicePrice(sub),
    };
  }

  String _getEffectiveDescription(
    String? rawDescription2,
    String? rawDescription1,
    String? nameSlug,
    String? name,
  ) {
    final desc2 = (rawDescription2 ?? '').trim();
    if (desc2.isNotEmpty) return desc2.replaceAll('PRiority', 'Priority');

    final desc1 = (rawDescription1 ?? '').trim();
    if (desc1.isNotEmpty) return desc1.replaceAll('PRiority', 'Priority');

    final slug = (nameSlug ?? '').toLowerCase();
    final sName = (name ?? '').toLowerCase();

    if (_isPriorityBookingService(slug, sName) ||
        slug.contains('priority') ||
        sName.contains('priority')) {
      return 'You Will Be Allowed To Avail Priority Booking Slots For Your Preferred Clubs Selected @USD 50/Club .';
    }
    if (_isClubAccessService(slug, sName) ||
        slug.contains('access') ||
        sName.contains('club')) {
      return 'You will be able to promote your brand and sponsor player/Team for selected clubs in our platform.';
    }
    if (_isUserCountService(slug, sName) ||
        slug.contains('user') ||
        sName.contains('user')) {
      return 'You Will Be Allowed To Add And Provide Access To $_numberOfUsers Users @ USD 50 / User';
    }
    if (slug.contains('forum') ||
        sName.contains('forum') ||
        slug.contains('discussion') ||
        sName.contains('discussion')) {
      return 'You will have access to forum discussions within our platform & able to save your Stories with Photos.';
    }
    if (slug.contains('notification') || sName.contains('notification')) {
      return 'You Will Get Emails And Mobile Notification Of Our Various Services';
    }
    return '';
  }

  Map<String, String> get _unpaidServiceDescriptions {
    final unpaid = _deduplicatedUnpaidSubscriptions;
    return {
      for (final sub in unpaid)
        (sub.name ?? 'Unknown'): _getEffectiveDescription(
          sub.description2,
          sub.description1,
          sub.nameSlug,
          sub.name,
        ),
    };
  }

  Map<String, String?> get _unpaidServiceImageUrls {
    final unpaid = _deduplicatedUnpaidSubscriptions;
    return {for (final sub in unpaid) (sub.name ?? 'Unknown'): sub.imageUrl};
  }

  // Payment details derived from API data
  PaidSubscription? get _activePaidSubscription {
    final paid = _subscriptionData?.paidSubscriptions;
    if (paid == null || paid.isEmpty) return null;
    return paid.first;
  }

  String get _userDateFormat =>
      ref.watch(currentUserProvider)?.defaultDateFormat ??
      ref.watch(authStateProvider).user?.defaultDateFormat ??
      '';

  String get _paymentMethod => _activePaidSubscription?.paymentMethod ?? '-';

  String get _paymentStatus => _activePaidSubscription?.paymentStatus ?? '-';

  String get _formattedStartDate => _formatApiDate(
    _activePaidSubscription?.subscriptionStartDate,
    _userDateFormat,
  );

  String get _formattedEndDate => _formatApiDate(
    _activePaidSubscription?.subscriptionEndDate,
    _userDateFormat,
  );

  String get _formattedPaymentDate =>
      _formatApiDate(_activePaidSubscription?.paymentDate, _userDateFormat);

  String get _formattedPaymentTime =>
      _formatApiTime(_activePaidSubscription?.paymentDate);

  // Payment summary computed from API data
  double get _netTotal {
    final unpaid = _subscriptionData?.unpaidSubscriptions ?? [];
    double total = 0.0;
    for (final sub in unpaid) {
      final name = sub.name ?? 'Unknown';
      if (_selectedUnpaidServices[name] == true) {
        total += _getEffectiveServicePrice(sub);
      }
    }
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

  /// Tax percent from site setting API: japan_consumption_tax
  double get _taxPercent {
    final settings = _siteSettings;
    if (settings?.japanConsumptionTax != null &&
        settings!.japanConsumptionTax!.trim().isNotEmpty) {
      final parsed = double.tryParse(settings.japanConsumptionTax!.trim());
      if (parsed != null) return parsed;
    }
    return 0.0;
  }

  double get _discountAmount => _netTotal * (_discountPercent / 100.0);

  double get _referralDiscount =>
      _netTotal * (_referralDiscountPercent / 100.0);

  double get _grandTotal => (_netTotal - _discountAmount - _referralDiscount)
      .clamp(0.0, double.infinity);

  double get _consumptionTax => _grandTotal * (_taxPercent / 100.0);

  double get _totalWithTax => _grandTotal + _consumptionTax;

  // Paid services price summary computed from API data
  double get _paidNetTotal {
    final paidSubs = _subscriptionData?.paidSubscriptions;
    if (paidSubs == null) return 0.0;
    double total = 0.0;
    for (final paidSub in paidSubs) {
      final details = paidSub.subscriptionDetail?.where((d) {
        final s = d.itemSubscriptionStatus;
        if (s == null || s.trim().isEmpty) return false;
        return s != 'Canceled' && s != 'Cancelled';
      }).toList();
      for (final detail in details ?? <SubscriptionDetail>[]) {
        final amount = detail.membershipPlanDetails?.amount ?? '0';
        total += double.tryParse(amount) ?? 0.0;
      }
    }
    return total;
  }

  double get _paidDiscountAmount => _paidNetTotal * (_discountPercent / 100.0);

  double get _paidReferralDiscount =>
      _paidNetTotal * (_referralDiscountPercent / 100.0);

  double get _paidGrandTotal =>
      (_paidNetTotal - _paidDiscountAmount - _paidReferralDiscount).clamp(
        0.0,
        double.infinity,
      );

  double get _paidConsumptionTax => _paidGrandTotal * (_taxPercent / 100.0);

  double get _paidTotalWithTax => _paidGrandTotal + _paidConsumptionTax;

  bool get _hasPaidServices {
    final paidSubs = _subscriptionData?.paidSubscriptions;
    if (paidSubs == null || paidSubs.isEmpty) return false;
    for (final paidSub in paidSubs) {
      final details = paidSub.subscriptionDetail?.where((d) {
        final s = d.itemSubscriptionStatus;
        if (s == null || s.trim().isEmpty) return false;
        return s != 'Canceled' && s != 'Cancelled';
      }).toList();
      if (details != null && details.isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: ThemeRotatingLoader(size: 48, strokeWidth: 4.5),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Error: $_errorMessage',
              style: const TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _errorMessage = null;
                });
                _fetchSubscriptions();
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    // If API returned an unexpected shape, show a clear message instead of silently
    // rendering empty subscriptions (keeps Corporate behavior unchanged).
    if (_subscriptionData?.unsupportedFormat == true) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.info_outline, size: 44),
              const SizedBox(height: 12),
              const Text(
                'Subscriptions response format is not supported yet.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'The server returned a different structure than expected. Please try again later or contact the backend team.',
                style: TextStyle(color: Colors.grey[700]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _errorMessage = null;
                  });
                  _fetchSubscriptions();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            _buildMembershipTypeSelector(),
            const SizedBox(height: 12),

            // Terms Of Services Section
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: TermsOfServiceCardSection(),
            ),

            if (_membershipType == 'Free') ...[
              widget.freeMembershipContent ??
                  _buildFreeMembershipBenefitsForRole(),
            ] else ...[
              if (_hasPaidServices) ...[
                _buildPaidServicesSection(),
                const SizedBox(height: 24),
              ],
              _buildUnpaidServicesSection(),
              if (_selectedUnpaidServices.values.any((v) => v)) ...[
                const SizedBox(height: 24),
                _buildPriceSummary(),
              ],
              const SizedBox(height: 24),
              _buildActionButtons(),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildMembershipTypeSelector() {
    return MembershipTypeSelector(
      selectedType: _membershipType,
      onChanged: (val) {
        setState(() {
          _membershipType = val;
        });
      },
    );
  }

  Widget _buildFreeMembershipBenefitsForRole() {
    final userRole =
        ref.watch(authStateProvider).user?.role?.toLowerCase() ?? '';
    return DynamicFreeMembershipBenefitsWidget(role: userRole);
  }

  /// Shows the billing-cycle confirmation dialog.
  ///
  /// [isNewService] switches between the two message variants:
  ///   false → "Your subscription plan will be updated…next billing cycle"
  ///   true  → "New services will be applicable from the New Billing cycle."
  ///
  /// Returns null if cancelled, or a record `(confirmed: true, applyFromToday: bool)`
  /// when the user presses Confirm.
  Future<({bool applyFromToday})?> _showBillingConfirmDialog({
    required bool isNewService,
  }) {
    bool applyFromToday = false;
    return showDialog<({bool applyFromToday})>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 32,
            vertical: 24,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            decoration: BoxDecoration(
              gradient: AppTheme.inactiveTabGradient,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Inner Message box
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300, width: 1.0),
                  ),
                  child: Text(
                    isNewService
                        ? 'New services will be applicable\nfrom the New Billing cycle.'
                        : 'Your subscription plan will be updated\nchanges will be applicable from\nnext billing cycle',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF0F172A),
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // "Apply Changes From Today" toggle link
                GestureDetector(
                  onTap: () => setDlg(() => applyFromToday = !applyFromToday),
                  child: Text(
                    'Apply Changes From Today',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1D9BF0),
                      decoration: applyFromToday
                          ? TextDecoration.lineThrough
                          : null,
                      decorationColor: const Color(0xFF1D9BF0),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                // Cancel / Confirm buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(null),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 26,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: AppTheme.inactiveTabGradient,
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: Colors.white, width: 1.0),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 4,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    GestureDetector(
                      onTap: () => Navigator.of(
                        ctx,
                      ).pop((applyFromToday: applyFromToday)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 26,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF22284F),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: const Color(0xFF22284F),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Confirm',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    final hasSelection = _selectedUnpaidServices.values.any((v) => v);
    if (!hasSelection) return const SizedBox.shrink();
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: () async {
              // Use the user's actual selection from the tab (do not force all to true)
              final selectedUnpaidServices = Map<String, bool>.from(
                _unpaidServices,
              );

              // Resolve selected unpaid subscriptions to service IDs for saveOptionalPaidServices
              final unpaid = _subscriptionData?.unpaidSubscriptions ?? [];
              final selectedServiceIds = <int>[];
              bool isAccessClubsSelected = false;
              bool isPriorityBookingSelected = false;
              bool isBranchesSelected = false;
              bool isUserCountSelected = false;
              for (final sub in unpaid) {
                final name = sub.name ?? 'Unknown';
                final slug = sub.nameSlug ?? '';
                if (selectedUnpaidServices[name] == true) {
                  selectedServiceIds.add(sub.id);
                  if (_isClubAccessService(slug, name)) {
                    isAccessClubsSelected = true;
                  }
                  if (_isPriorityBookingService(slug, name)) {
                    isPriorityBookingSelected = true;
                  }
                  if (_isBranchesService(slug, name)) {
                    isBranchesSelected = true;
                  }
                  if (_isUserCountService(slug, name) &&
                      !_isBranchesService(slug, name) &&
                      !_isClubAccessService(slug, name)) {
                    isUserCountSelected = true;
                  }
                }
              }
              if (selectedServiceIds.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please select at least one plan to add'),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }

              // Check if Club Access service is selected but no club is selected
              for (final sub in unpaid) {
                final name = sub.name ?? 'Unknown';
                final slug = sub.nameSlug ?? '';
                if (selectedUnpaidServices[name] == true) {
                  if (_isClubAccessService(slug, name)) {
                    if (_selectedAccessClubIds.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please select at least one club for access club',
                          ),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }
                  }
                  if (_isPriorityBookingService(slug, name)) {
                    if (_selectedPriorityBookingClubIds.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please select at least one club for priority booking',
                          ),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }
                  }
                }
              }

              final userRole = ref.read(authStateProvider).user?.role ?? 'club';

              // Show billing-cycle confirmation before proceeding to payment
              final result = await _showBillingConfirmDialog(
                isNewService: true,
              );
              if (result == null || !mounted) return;

              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => UnpaidServicesPaymentScreen(
                    roleColor: widget.roleColor,
                    userRole: userRole,
                    selectedServiceIds: selectedServiceIds,
                    unpaidServices: selectedUnpaidServices,
                    unpaidServicePrices: _unpaidServicePrices,
                    unpaidServiceDescriptions: _unpaidServiceDescriptions,
                    unpaidServiceImageUrls: _unpaidServiceImageUrls,
                    numberOfUsers: _numberOfUsers,
                    selectedClubIds: _selectedAccessClubIds.isNotEmpty
                        ? _selectedAccessClubIds.toList()
                        : null,
                    selectedPriorityBookingClubIds:
                        _selectedPriorityBookingClubIds.isNotEmpty
                        ? _selectedPriorityBookingClubIds.toList()
                        : null,
                    isAccessClubsSelected: isAccessClubsSelected,
                    isPriorityBookingSelected: isPriorityBookingSelected,
                    isUserCountSelected: isUserCountSelected,
                    isBranchesSelected: isBranchesSelected,
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 2,
            ),
            child: const Text(
              'Update Subscription',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaidServicesSection() {
    final paidSubs = _subscriptionData?.paidSubscriptions ?? [];

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.white, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppTheme.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: const BoxDecoration(
              color: Color(0xFF22284F),
              borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
            ),
            child: const Text(
              'Optional Paid Services',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.3,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: AppTheme.inactiveTabGradient,
            ),
            padding: EdgeInsets.all(widget.isMobile ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Following privilege membership has been subscribed',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'You can unselect any plan below to unsubscribe these privilege services.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 15),
                if (paidSubs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('No active subscriptions found.'),
                  )
                else
                  ...() {
                    // Build cards; show branch chips only on the first "Branches" card per role.
                    final userRole =
                        ref.read(authStateProvider).user?.role ?? '';
                    final isMerchandiser =
                        userRole == 'merchandiser' ||
                        userRole == 'merchandizer';
                    final isClub = userRole == 'club';
                    bool merchandiserBranchesChipsShown = false;
                    bool clubBranchesChipsShown = false;
                    bool clubAccessChipsShown = false;
                    final cards = <Widget>[];
                    for (final paidSub in paidSubs) {
                      final details = paidSub.subscriptionDetail?.where((d) {
                        final s = d.itemSubscriptionStatus;
                        if (s == null || s.trim().isEmpty) return false;
                        return s != 'Canceled' && s != 'Cancelled';
                      }).toList();
                      for (final detail in details ?? []) {
                        final planDetails = detail.membershipPlanDetails;
                        final serviceName =
                            planDetails?.name ?? 'Unknown Service';
                        final amount = planDetails?.amount ?? '0';
                        final price = double.tryParse(amount) ?? 0.0;
                        final slug =
                            planDetails?.nameSlug ?? serviceName.toLowerCase();
                        final description = _getEffectiveDescription(
                          planDetails?.description2,
                          planDetails?.description1,
                          slug,
                          serviceName,
                        );
                        final isUserService = _isUserCountService(
                          slug,
                          serviceName,
                        );
                        final isBranchesService = _isBranchesService(
                          slug,
                          serviceName,
                        );
                        final isClubAccessService = _isClubAccessService(
                          slug,
                          serviceName,
                        );

                        final showMerchandiserBranchesHere =
                            isBranchesService &&
                            isMerchandiser &&
                            !merchandiserBranchesChipsShown;
                        final showClubBranchesHere =
                            isBranchesService &&
                            isClub &&
                            !clubBranchesChipsShown;
                        final showClubAccessHere =
                            isClubAccessService && !clubAccessChipsShown;

                        if (showMerchandiserBranchesHere) {
                          merchandiserBranchesChipsShown = true;
                        }
                        if (showClubBranchesHere) clubBranchesChipsShown = true;
                        if (showClubAccessHere) clubAccessChipsShown = true;

                        final List<_BranchChipItem>? branchList =
                            showMerchandiserBranchesHere
                            ? _merchandiserBranches
                                  .map(
                                    (b) => _BranchChipItem(
                                      id: b.id,
                                      name: b.merchandizerBranchName,
                                    ),
                                  )
                                  .toList()
                            : showClubBranchesHere
                            ? _clubBranches
                            : null;
                        final bool showBranchesHere =
                            showMerchandiserBranchesHere ||
                            showClubBranchesHere;
                        final void Function(int)? onRemoveBranch =
                            showMerchandiserBranchesHere
                            ? (int branchId) =>
                                  _removeMerchandiserBranch(detail.id, branchId)
                            : showClubBranchesHere
                            ? (int branchId) =>
                                  _removeClubBranch(detail.id, branchId)
                            : null;
                        final bool branchLoading = showMerchandiserBranchesHere
                            ? _merchandiserBranchesLoading
                            : showClubBranchesHere
                            ? _clubBranchesLoading
                            : false;
                        final String? branchError = showMerchandiserBranchesHere
                            ? _merchandiserBranchesError
                            : showClubBranchesHere
                            ? _clubBranchesError
                            : null;
                        final VoidCallback? onRetryBranches =
                            showMerchandiserBranchesHere
                            ? _fetchMerchandiserBranches
                            : showClubBranchesHere
                            ? _fetchClubBranches
                            : null;

                        final imageUrl = planDetails?.imageUrl;
                        final cardState = _getPaidCardState(paidSub);
                        cards.add(
                          _buildPaidServiceCard(
                            key: slug,
                            title: _toPascalCase(serviceName),
                            description: description,
                            price: price,
                            imageUrl: imageUrl,
                            state: cardState,
                            endDate: paidSub.subscriptionEndDate,
                            subscriptionDetailId: detail.id,
                            onRemove: () =>
                                _removeServiceFromSubscription(detail.id),
                            isUserCountService: isUserService,
                            isClubAccessService: showClubAccessHere,
                            currentUserCount: detail.itemQty ?? 0,
                            subscriptionId: paidSub.id,
                            paymentMethod: paidSub.paymentMethod,
                            onEditUserCount: null,
                            currentItemQty: detail.itemQty ?? 0,
                            onUpdateQuantity: isUserService
                                ? null
                                : () => _showUpdateItemQtyDialog(detail),
                            branchList: branchList,
                            onRemoveBranch: onRemoveBranch,
                            merchandiserBranchesLoading:
                                showBranchesHere && branchLoading,
                            merchandiserBranchesError: showBranchesHere
                                ? branchError
                                : null,
                            onRetryBranches: showBranchesHere
                                ? onRetryBranches
                                : null,
                          ),
                        );
                      }
                    }
                    return cards;
                  }(),
                const SizedBox(height: 16),
                // Payment Details Section
                _buildPaymentDetailsSectionContent(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Determine the visual state of a paid subscription card
  _PaidCardState _getPaidCardState(PaidSubscription sub) {
    // Check if expired
    if (sub.subscriptionEndDate != null) {
      try {
        final endDate = DateTime.parse(sub.subscriptionEndDate!);
        if (endDate.isBefore(DateTime.now())) {
          return _PaidCardState.expired;
        }
      } catch (_) {}
    }

    // Check if payment is pending
    if (sub.paymentStatus != 'Paid' ||
        (sub.subscriptionStatus != 'Approved' &&
            sub.subscriptionStatus != 'Active')) {
      return _PaidCardState.pending;
    }

    return _PaidCardState.active;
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

  /// True when this subscription detail is the "Users" service (club/merchandizer/freelancer/coach users).
  bool _isUserCountService(String slug, String serviceName) {
    final n = '${slug}_$serviceName'.toLowerCase();
    return n.contains('users') || n.contains('user');
  }

  /// True when this subscription detail is the "Branches" paid service (merchandiser).
  bool _isBranchesService(String slug, String serviceName) {
    final n = '${slug}_$serviceName'.toLowerCase();
    return n.contains('branch');
  }

  /// True when this subscription detail is the "Access to any Clubs" / "Access Clubs" service.
  bool _isClubAccessService(String slug, String serviceName) {
    final n = '${slug}_$serviceName'.toLowerCase();
    return n.contains('access') && n.contains('club') && !n.contains('branch');
  }

  /// True when this subscription detail is "Priority Booking Slot for Designated Clubs" / "Priority Booking".
  bool _isPriorityBookingService(String slug, String serviceName) {
    final n = '${slug}_$serviceName'.toLowerCase();
    return n.contains('priority');
  }

  Widget _buildClubAccessSelector(
    Set<int> selectedIds,
    ValueChanged<Set<int>> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        if (_allClubsLoading)
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Center(
              child: ThemeRotatingLoader(size: 24, strokeWidth: 2.5),
            ),
          )
        else if (_allClubsError != null)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Icon(Icons.error_outline, size: 16, color: Colors.red[700]),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _allClubsError!,
                    style: TextStyle(fontSize: 12, color: Colors.red[700]),
                  ),
                ),
                TextButton(
                  onPressed: _fetchAllClubs,
                  child: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (_allClubs.isEmpty)
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Text(
              'No clubs available',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          )
        else ...[
          InkWell(
            onTap: () {
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (ctx) => ClubSelectionSheetWithSearch(
                  clubs: _allClubs,
                  initialSelectedIds: Set<int>.from(selectedIds),
                  onDone: (newSelectedIds) {
                    onChanged(newSelectedIds);
                  },
                ),
              );
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.sports_soccer_outlined,
                    size: 22,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      selectedIds.isEmpty
                          ? 'Select clubs'
                          : '${selectedIds.length} club${selectedIds.length == 1 ? '' : 's'} selected',
                      style: TextStyle(
                        fontSize: 15,
                        color: selectedIds.isEmpty
                            ? Colors.grey.shade600
                            : Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_drop_down,
                    size: 24,
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            ),
          ),
          if (selectedIds.isNotEmpty) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  for (final id in selectedIds)
                    ..._allClubs
                        .where((c) => c.id == id)
                        .map(
                          (club) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _buildClubChip(club, () {
                              final updated = Set<int>.from(selectedIds)
                                ..remove(id);
                              onChanged(updated);
                            }),
                          ),
                        ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildClubChip(Club club, VoidCallback onDeleted) {
    return Chip(
      label: Text(
        club.clubName,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
      backgroundColor: const Color(0xFF8BB6D9),
      deleteIcon: const Icon(Icons.cancel, size: 18, color: Colors.white),
      onDeleted: onDeleted,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildPaidServiceCard({
    required String key,
    required String title,
    required String description,
    required double price,
    required _PaidCardState state,
    String? imageUrl,
    String? endDate,
    int? subscriptionDetailId,
    VoidCallback? onRemove,
    bool isUserCountService = false,
    bool isClubAccessService = false,
    int currentUserCount = 0,
    int? subscriptionId,
    String? paymentMethod,
    VoidCallback? onEditUserCount,
    int currentItemQty = 0,
    VoidCallback? onUpdateQuantity,
    List<_BranchChipItem>? branchList,
    void Function(int branchId)? onRemoveBranch,
    bool merchandiserBranchesLoading = false,
    String? merchandiserBranchesError,
    VoidCallback? onRetryBranches,
  }) {
    // State-based styling
    String badgeText;
    Color badgeColor;
    Color badgeTextColor;
    IconData badgeIcon;

    switch (state) {
      case _PaidCardState.active:
        badgeText = 'Active';
        badgeColor = const Color(0xFF22C55E).withValues(alpha: 0.15);
        badgeTextColor = const Color(0xFF16A34A);
        badgeIcon = Icons.check_circle;
      case _PaidCardState.expired:
        badgeText = 'Expired';
        badgeColor = Colors.grey[200]!;
        badgeTextColor = Colors.grey[600]!;
        badgeIcon = Icons.access_time;
      case _PaidCardState.pending:
        badgeText = 'Pending';
        badgeColor = Colors.amber.withValues(alpha: 0.15);
        badgeTextColor = Colors.amber[800]!;
        badgeIcon = Icons.hourglass_empty;
    }

    final isUserCount = isUserCountService;

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ticked Checkbox on left (clicking triggers unselect/unsubscription prompt)
          GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 22,
              height: 22,
              margin: const EdgeInsets.only(top: 12, right: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF22284F),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFF22284F), width: 1.5),
              ),
              child: const Icon(Icons.check, size: 16, color: Colors.white),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row 1: Icon + Title + User Count Pill (if applicable)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _getUnpaidServiceIcon(
                        key,
                        imageUrl: imageUrl,
                        title: title,
                        size: 30,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      if (isUserCount) ...[
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: Text(
                            '$currentUserCount',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  // Row 2: Red description text
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      description.replaceAll('PRiority', 'Priority'),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFFFF5252),
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  // Row 3: Monthly Fee Pill Bar
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.white, width: 2.0),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Monthly Fee  ',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          'USD ${price.toInt()}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Row 4: Status badge + Until date + action buttons
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(badgeIcon, size: 14, color: badgeTextColor),
                            const SizedBox(width: 4),
                            Text(
                              badgeText,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: badgeTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (endDate != null)
                        Text(
                          'Until $endDate',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[700],
                          ),
                        ),
                      if (!isUserCountService &&
                          state == _PaidCardState.active &&
                          onUpdateQuantity != null)
                        TextButton.icon(
                          onPressed: onUpdateQuantity,
                          icon: const Icon(Icons.edit, size: 18),
                          label: const Text('Update quantity'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.grey.shade700,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                        ),
                      if (widget.isEditMode &&
                          subscriptionDetailId != null &&
                          onRemove != null)
                        TextButton.icon(
                          onPressed: onRemove,
                          icon: const Icon(
                            Icons.remove_circle_outline,
                            size: 18,
                          ),
                          label: const Text('Remove'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.red.shade700,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                        ),
                    ],
                  ),
                  if (isUserCountService) ...[
                    const SizedBox(height: 6),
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

                  if (isClubAccessService)
                    _buildClubAccessSelector(_selectedAccessClubIds, (newSet) {
                      setState(() {
                        _selectedAccessClubIds.clear();
                        _selectedAccessClubIds.addAll(newSet);
                      });
                    })
                  else if (branchList != null) ...[
                    const SizedBox(height: 16),
                    if (merchandiserBranchesLoading)
                      const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Center(
                          child: ThemeRotatingLoader(
                            size: 24,
                            strokeWidth: 2.5,
                          ),
                        ),
                      )
                    else if (merchandiserBranchesError != null)
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 16,
                              color: Colors.red[700],
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                merchandiserBranchesError,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.red[700],
                                ),
                              ),
                            ),
                            if (onRetryBranches != null)
                              TextButton(
                                onPressed: onRetryBranches,
                                child: const Text('Retry'),
                              ),
                          ],
                        ),
                      )
                    else if (branchList.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Text(
                          'No branches',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final branch in branchList)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey[300]!),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    branch.name,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (widget.isEditMode &&
                                      onRemoveBranch != null) ...[
                                    const SizedBox(width: 4),
                                    GestureDetector(
                                      onTap: () => onRemoveBranch(branch.id),
                                      child: Icon(
                                        Icons.cancel,
                                        size: 18,
                                        color: Colors.grey[700],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditUserCountDialog({
    required SubscriptionDetail detail,
    required PaidSubscription paidSub,
  }) async {
    final currentCount = detail.itemQty ?? 0;
    final controller = TextEditingController(text: currentCount.toString());

    final result = await showDialog<({int newCount, bool changesFromToday})?>(
      context: context,
      builder: (ctx) {
        var applyFromToday = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit user count'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current count: $currentCount',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'New user count',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Checkbox(
                        value: applyFromToday,
                        onChanged: (v) {
                          setDialogState(() {
                            applyFromToday = v ?? false;
                          });
                        },
                      ),
                      const Expanded(
                        child: Text(
                          'Apply changes from today (may require payment confirmation)',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(null),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final newCount =
                        int.tryParse(controller.text.trim()) ?? currentCount;
                    Navigator.of(ctx).pop((
                      newCount: newCount,
                      changesFromToday: applyFromToday,
                    ));
                  },
                  child: const Text('Update'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null || !mounted) return;
    final newCount = result.newCount;
    final changesFromToday = result.changesFromToday;

    if (newCount == currentCount) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No change in user count')),
        );
      }
      return;
    }

    AppLoader.show(context);
    try {
      final authService = ref.read(authServiceProvider);
      final detailIdStr = detail.id.toString();

      if (newCount > currentCount) {
        final addCount = newCount - currentCount;
        await authService.updateIncreaseUserCountFromSubscription(
          subscriptionDetailId: detailIdStr,
          userCount: addCount,
          changesApplicableFromToday: changesFromToday ? 'Yes' : 'No',
        );
        if (changesFromToday && mounted) {
          final method = (paidSub.paymentMethod ?? 'Stripe').trim();
          if (method.isNotEmpty) {
            try {
              await authService.savePaymentInformation(
                SavePaymentInformationRequest(
                  paymentMethod: method,
                  subscriptionId: paidSub.id.toString(),
                ),
                validate: false,
              );
            } catch (_) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'User count updated. If payment confirmation is required, please complete it in Bank Details.',
                    ),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            }
          }
        }
      } else {
        final removeCount = currentCount - newCount;
        await authService.updateDecreaseUserCountFromSubscription(
          subscriptionDetailId: detailIdStr,
          userCount: removeCount,
        );
      }

      if (!mounted) return;
      ref.invalidate(subscriptionsProvider);
      await _fetchSubscriptions();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('User count updated'),
          backgroundColor: Color(0xFF22C55E),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update user count: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        AppLoader.hide(context);
      }
    }
  }

  /// Update item quantity for this subscription detail (update/remove service flow).
  Future<void> _showUpdateItemQtyDialog(SubscriptionDetail detail) async {
    final currentQty = detail.itemQty ?? 0;
    final controller = TextEditingController(text: currentQty.toString());

    final newQty = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update quantity'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current quantity: $currentQty',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'New quantity',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final qty = int.tryParse(controller.text.trim()) ?? currentQty;
              Navigator.of(ctx).pop(qty);
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );

    if (newQty == null || !mounted) return;
    if (newQty == currentQty) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('No change in quantity')));
      }
      return;
    }

    // Show billing-cycle confirmation before applying the update
    final billing = await _showBillingConfirmDialog(isNewService: false);
    if (billing == null || !mounted) return;

    AppLoader.show(context);
    try {
      final authService = ref.read(authServiceProvider);
      await authService.updateItemQtyFromSubscription(
        subscriptionDetailId: detail.id.toString(),
        itemQty: newQty,
      );
      if (!mounted) return;
      ref.invalidate(subscriptionsProvider);
      await _fetchSubscriptions();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Quantity updated'),
          backgroundColor: Color(0xFF22C55E),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update quantity: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        AppLoader.hide(context);
      }
    }
  }

  Future<void> _removeServiceFromSubscription(int subscriptionDetailId) async {
    final result = await _showBillingConfirmDialog(isNewService: false);
    if (result == null || !mounted) return;

    AppLoader.show(context);
    try {
      final authService = ref.read(authServiceProvider);
      await authService.removeServiceFromSubscription([subscriptionDetailId]);
      if (!mounted) return;
      ref.invalidate(subscriptionsProvider);
      await _fetchSubscriptions();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Service removed from subscription'),
          backgroundColor: Color(0xFF22C55E),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      // Backend returns 400 "Subscription is already Canceled or its details not found" when item was already removed
      final msg = e.toString().toLowerCase();
      if (msg.contains('already canceled') ||
          msg.contains('already cancelled') ||
          msg.contains('details not found')) {
        ref.invalidate(subscriptionsProvider);
        await _fetchSubscriptions();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Service removed from subscription'),
            backgroundColor: Color(0xFF22C55E),
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to remove service: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        AppLoader.hide(context);
      }
    }
  }

  Widget _buildPriceSummary() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1E2842), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildPriceRow(
            label: 'NET TOTAL AMOUNT TO PAY:',
            amount: _netTotal,
            backgroundColor: const Color(0xFF22284F),
            isDiscount: false,
          ),
          const SizedBox(height: 8),
          _buildPriceRow(
            label: _discountPercent > 0
                ? 'DISCOUNT AMOUNT (${_formatPercent(_discountPercent)}%):'
                : 'DISCOUNT AMOUNT:',
            amount: _discountAmount,
            gradient: AppTheme.inactiveTabGradient,
            labelTextColor: const Color(0xFF0F172A),
            isDiscount: true,
          ),
          const SizedBox(height: 8),
          _buildPriceRow(
            label: _referralDiscountPercent > 0
                ? 'DISCOUNT FOR REFERRAL (${_formatPercent(_referralDiscountPercent)}%):'
                : 'DISCOUNT FOR REFERRAL:',
            amount: _referralDiscount,
            gradient: AppTheme.inactiveTabGradient,
            labelTextColor: const Color(0xFF0F172A),
            isDiscount: true,
          ),
          const SizedBox(height: 8),
          _buildPriceRow(
            label: 'GRAND TOTAL AMOUNT TO PAY:',
            amount: _grandTotal,
            backgroundColor: const Color(0xFF22284F),
            isDiscount: false,
          ),
          const SizedBox(height: 8),
          _buildPriceRow(
            label: 'CONSUMPTION TAX AMOUNT (${_formatPercent(_taxPercent)}%):',
            amount: _consumptionTax,
            backgroundColor: const Color(0xFF22284F),
            isDiscount: false,
          ),
          const SizedBox(height: 8),
          _buildPriceRow(
            label: 'TOTAL AMOUNT INCLUDING TAX:',
            amount: _totalWithTax,
            backgroundColor: const Color(0xFF22C55E),
            isDiscount: false,
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow({
    required String label,
    required double amount,
    Color? backgroundColor,
    Gradient? gradient,
    required bool isDiscount,
    Color labelTextColor = AppTheme.white,
  }) {
    final Color amountTextColor = isDiscount
        ? const Color(0xFFFF5252)
        : const Color(0xFF0F172A);
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 360;
        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: isNarrow ? 10.0 : 14.0,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: backgroundColor,
            gradient: gradient,
            borderRadius: BorderRadius.circular(8),
            border: gradient != null
                ? Border.all(color: AppTheme.white, width: 1)
                : null,
            boxShadow: [
              BoxShadow(
                color: AppTheme.black.withValues(alpha: 0.22),
                blurRadius: 5,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: labelTextColor,
                    fontSize: isNarrow ? 11.0 : 12.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              SizedBox(width: isNarrow ? 6 : 10),
              Container(
                width: isNarrow ? 95.0 : 115.0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.black.withValues(alpha: 0.15),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'USD',
                      style: TextStyle(
                        color: amountTextColor,
                        fontSize: isNarrow ? 11.0 : 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _formatCurrency(amount),
                      style: TextStyle(
                        color: amountTextColor,
                        fontSize: isNarrow ? 12.5 : 14.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatPercent(double val) {
    if (val % 1 == 0) {
      return val.toInt().toString();
    }
    return val.toStringAsFixed(2);
  }

  String _formatCurrency(double amount) {
    final str = (amount % 1 == 0)
        ? amount.toInt().toString()
        : amount.toStringAsFixed(2);
    final parts = str.split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return parts.length > 1 ? '$intPart.${parts[1]}' : intPart;
  }

  Widget _buildPaidPriceSummary() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1E2842), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildPriceRow(
            label: 'NET TOTAL AMOUNT TO PAY:',
            amount: _paidNetTotal,
            backgroundColor: const Color(0xFF22284F),
            isDiscount: false,
          ),
          const SizedBox(height: 8),
          _buildPriceRow(
            label: _discountPercent > 0
                ? 'DISCOUNT AMOUNT (${_formatPercent(_discountPercent)}%):'
                : 'DISCOUNT AMOUNT:',
            amount: _paidDiscountAmount,
            gradient: AppTheme.inactiveTabGradient,
            labelTextColor: const Color(0xFF0F172A),
            isDiscount: true,
          ),
          const SizedBox(height: 8),
          _buildPriceRow(
            label: _referralDiscountPercent > 0
                ? 'DISCOUNT FOR REFERRAL (${_formatPercent(_referralDiscountPercent)}%):'
                : 'DISCOUNT FOR REFERRAL:',
            amount: _paidReferralDiscount,
            gradient: AppTheme.inactiveTabGradient,
            labelTextColor: const Color(0xFF0F172A),
            isDiscount: true,
          ),
          const SizedBox(height: 8),
          _buildPriceRow(
            label: 'GRAND TOTAL AMOUNT TO PAY:',
            amount: _paidGrandTotal,
            backgroundColor: const Color(0xFF22284F),
            isDiscount: false,
          ),
          const SizedBox(height: 8),
          _buildPriceRow(
            label: 'CONSUMPTION TAX AMOUNT (${_formatPercent(_taxPercent)}%):',
            amount: _paidConsumptionTax,
            backgroundColor: const Color(0xFF22284F),
            isDiscount: false,
          ),
          const SizedBox(height: 8),
          _buildPriceRow(
            label: 'TOTAL AMOUNT INCLUDING TAX:',
            amount: _paidTotalWithTax,
            backgroundColor: const Color(0xFF22C55E),
            isDiscount: false,
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentDetailsSectionContent() {
    final method = _paymentMethod.trim().isNotEmpty ? _paymentMethod : '-';
    final status = _paymentStatus.trim().isNotEmpty ? _paymentStatus : '-';
    final startDate = _formattedStartDate.trim().isNotEmpty
        ? _formattedStartDate
        : '-';
    final endDate = _formattedEndDate.trim().isNotEmpty
        ? _formattedEndDate
        : '-';
    final paymentDate = _formattedPaymentDate.trim().isNotEmpty
        ? _formattedPaymentDate
        : '-';
    final paymentTime = _formattedPaymentTime.trim().isNotEmpty
        ? _formattedPaymentTime
        : '-';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payment Details',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: EdgeInsets.all(widget.isMobile ? 10 : 12),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildPaymentDetailRow(
                label: 'Payment Method:',
                value: method,
                isPill: false,
              ),
              const SizedBox(height: 8),
              _buildPaymentDetailRow(
                label: 'Payment Status:',
                value: status,
                isPill: false,
              ),
              const SizedBox(height: 8),
              _buildPaymentDetailRow(
                label: 'Subscription Start Date:',
                value: startDate,
                isPill: true,
              ),
              const SizedBox(height: 8),
              _buildPaymentDetailRow(
                label: 'Subscription End Date:',
                value: endDate,
                isPill: true,
              ),
              const SizedBox(height: 8),
              _buildPaymentDetailRow(
                label: 'Payment Date:',
                value: paymentDate,
                isPill: true,
              ),
              const SizedBox(height: 8),
              _buildPaymentDetailRow(
                label: 'Payment Time:',
                value: paymentTime,
                isPill: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentDetailRow({
    required String label,
    required String value,
    required bool isPill,
  }) {
    final pillWidth = widget.isMobile ? 105.0 : 125.0;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: widget.isMobile ? 10 : 12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: widget.isMobile ? 11.5 : 13,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0F172A),
                height: 1.25,
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (isPill)
            Container(
              width: pillWidth,
              height: 30,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFD6E8F6).withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.8),
                  width: 1,
                ),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text(
                  value,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: GoogleFonts.poppins(
                    fontSize: widget.isMobile ? 11.5 : 12.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ),
            )
          else
            Container(
              height: 30,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 4),
              child: Text(
                value.toUpperCase(),
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: widget.isMobile ? 12.0 : 13.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                  letterSpacing: 0.3,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Format API date string using the global user format
  String _formatApiDate(String? dateStr, [String? userFormat]) {
    return AppDateUtils.formatGlobalDateString(ref, dateStr);
  }

  static String _convertApiDateFormatToIntl(String? userFormat) {
    if (userFormat == null || userFormat.trim().isEmpty) {
      return 'MM/dd/yyyy';
    }
    String fmt = userFormat.trim();
    fmt = fmt.replaceAll('YYYY', 'yyyy').replaceAll('YY', 'yy');
    fmt = fmt.replaceAll('DD', 'dd');
    if (!fmt.contains('MMM') && !fmt.contains('MM') && fmt.contains('M')) {
      fmt = fmt.replaceAll('M', 'MM');
    }
    return fmt;
  }

  /// Extract time from API datetime string (e.g., '2025-11-17T01:12:30')
  String _formatApiTime(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) return '-';
    try {
      final trimmed = dateStr.trim();
      final date = DateTime.tryParse(trimmed);
      if (date != null) {
        return DateFormat('HH:mm:ss').format(date);
      }
      final parts = trimmed.split(RegExp(r'[ T]'));
      if (parts.length > 1 && parts[1].isNotEmpty) {
        return parts[1];
      }
      return trimmed;
    } catch (_) {
      return '-';
    }
  }

  Widget _buildUnpaidServicesSection() {
    final unpaidList = _subscriptionData?.unpaidSubscriptions ?? [];

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.white, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppTheme.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: const BoxDecoration(
              color: Color(0xFF22284F),
              borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
            ),
            child: const Text(
              'Optional Unpaid Services',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.3,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: AppTheme.inactiveTabGradient,
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Following privilege membership has not been subscribed',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Please select the plan below to avail these privilege services.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 15),
                if (unpaidList.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('No unpaid services available.'),
                  )
                else
                  ...unpaidList.map((sub) {
                    final serviceName = sub.name ?? 'Unknown';
                    final isSelected = _unpaidServices[serviceName] ?? false;
                    final price = _getEffectiveServicePrice(sub);
                    final description = _getEffectiveDescription(
                      sub.description2,
                      sub.description1,
                      sub.nameSlug,
                      serviceName,
                    );

                    return _buildUnpaidServiceCard(
                      key: sub.nameSlug ?? serviceName.toLowerCase(),
                      title: _toPascalCase(serviceName),
                      description: description,
                      price: price,
                      isSelected: isSelected,
                      imageUrl: sub.imageUrl,
                      onTap: () {
                        setState(() {
                          _selectedUnpaidServices[serviceName] = !isSelected;
                          if (isSelected) {
                            if (_isClubAccessService(
                              sub.nameSlug ?? '',
                              serviceName,
                            )) {
                              _selectedAccessClubIds.clear();
                            }
                            if (_isPriorityBookingService(
                              sub.nameSlug ?? '',
                              serviceName,
                            )) {
                              _selectedPriorityBookingClubIds.clear();
                            }
                          }
                        });
                        if (!isSelected &&
                            (_isClubAccessService(
                                  sub.nameSlug ?? '',
                                  serviceName,
                                ) ||
                                _isPriorityBookingService(
                                  sub.nameSlug ?? '',
                                  serviceName,
                                ))) {
                          if (_allClubs.isEmpty && !_allClubsLoading) {
                            _fetchAllClubs();
                          }
                        }
                      },
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnpaidServiceCard({
    required String key,
    required String title,
    required String description,
    required double price,
    required bool isSelected,
    String? imageUrl,
    required VoidCallback onTap,
  }) {
    final isClubAccess = _isClubAccessService(key, title);
    final isPriorityBooking = _isPriorityBookingService(key, title);
    final isClubSelectionService = isClubAccess || isPriorityBooking;
    final currentSelectedSet = isClubAccess
        ? _selectedAccessClubIds
        : isPriorityBooking
        ? _selectedPriorityBookingClubIds
        : <int>{};

    final isUserCount = _isUserCountService(key, title);

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: onTap,
                child: Container(
                  width: 22,
                  height: 22,
                  margin: const EdgeInsets.only(top: 12, right: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF22284F)
                        : Colors.white.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF22284F)
                          : const Color(0xFF475569),
                      width: 1.5,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : null,
                ),
              ),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: onTap,
                        behavior: HitTestBehavior.opaque,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                _getUnpaidServiceIcon(
                                  key,
                                  imageUrl: imageUrl,
                                  title: title,
                                  size: 30,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                if (isUserCount) ...[
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.6,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Text(
                                      '$_numberOfUsers',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (description.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                description.replaceAll('PRiority', 'Priority'),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFFFF5252),
                                  fontWeight: FontWeight.w500,
                                  height: 1.35,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.06),
                                    blurRadius: 3,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Monthly Fee  ',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF1E293B),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    'USD ${price.toInt()}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF0F172A),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isClubSelectionService && isSelected) ...[
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        _buildClubAccessSelector(currentSelectedSet, (newSet) {
                          setState(() {
                            if (isClubAccess) {
                              _selectedAccessClubIds.clear();
                              _selectedAccessClubIds.addAll(newSet);
                            } else if (isPriorityBooking) {
                              _selectedPriorityBookingClubIds.clear();
                              _selectedPriorityBookingClubIds.addAll(newSet);
                            }
                          });
                        }),
                      ],
                      if (isUserCount && !isClubAccess && isSelected) ...[
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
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
                                      controller: _numberOfUsersController,
                                      enabled: false,
                                      readOnly: true,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      textAlign: TextAlign.center,
                                      textAlignVertical:
                                          TextAlignVertical.center,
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
                                        final parsed = int.tryParse(val.trim());
                                        if (parsed != null && parsed > 0) {
                                          setState(() {
                                            _numberOfUsers = parsed;
                                          });
                                        }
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
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _getUnpaidServiceIcon(
    String key, {
    String? imageUrl,
    String? title,
    double size = 34,
  }) {
    return ServiceIconWidget(
      serviceName: title ?? key,
      imageUrl: imageUrl,
      size: size,
    );
  }

  Widget _buildReadOnlyField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
