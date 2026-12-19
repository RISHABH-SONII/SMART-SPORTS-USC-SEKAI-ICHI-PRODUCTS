import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/auth/repository/auth_repository.dart';
import 'package:smart_sports/auth/screens/payment/payment_method_page.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/exceptions/api_exception.dart';
import 'package:smart_sports/core/services/payment_settings_service.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/service_icon_widget.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

class UnpaidServicesPaymentScreen extends ConsumerStatefulWidget {
  final Color roleColor;

  /// Current user role for saveOptionalPaidServices (e.g. 'club', 'corporate').
  final String userRole;

  /// Service IDs for selected unpaid services (passed to saveOptionalPaidServices).
  final List<int> selectedServiceIds;
  final Map<String, bool> unpaidServices;
  final Map<String, double> unpaidServicePrices;
  final Map<String, String> unpaidServiceDescriptions;
  final Map<String, String?> unpaidServiceImageUrls;
  final int numberOfUsers;
  final List<int>? selectedClubIds;
  final List<int>? selectedPriorityBookingClubIds;
  final bool? isAccessClubsSelected;
  final bool? isPriorityBookingSelected;
  final bool? isUserCountSelected;
  final bool? isBranchesSelected;
  final int? selectedBranchesCount;

  const UnpaidServicesPaymentScreen({
    super.key,
    required this.roleColor,
    required this.userRole,
    required this.selectedServiceIds,
    required this.unpaidServices,
    required this.unpaidServicePrices,
    required this.unpaidServiceDescriptions,
    required this.unpaidServiceImageUrls,
    required this.numberOfUsers,
    this.selectedClubIds,
    this.selectedPriorityBookingClubIds,
    this.isAccessClubsSelected,
    this.isPriorityBookingSelected,
    this.isUserCountSelected,
    this.isBranchesSelected,
    this.selectedBranchesCount,
  });

  @override
  ConsumerState<UnpaidServicesPaymentScreen> createState() =>
      _UnpaidServicesPaymentScreenState();
}

class _UnpaidServicesPaymentScreenState
    extends ConsumerState<UnpaidServicesPaymentScreen> {
  final AuthRepository _authRepository = AuthRepository();
  bool _isSaving = false;

  double _getServicePrice(String service) {
    final passedPrice = widget.unpaidServicePrices[service] ?? 0.0;
    if (passedPrice > 0) return passedPrice;

    final s = service.toLowerCase();
    if (s.contains('priority')) {
      return 100.0;
    } else if (s.contains('access') || s.contains('club')) {
      return 200.0;
    } else if (s.contains('user')) { 
      return 10.0;
    }

    return 100.0;
  }

  double get _netTotal {
    double total = 0.0;
    widget.unpaidServices.forEach((service, isSelected) {
      if (isSelected) {
        total += _getServicePrice(service);
      }
    });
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

  Future<void> _onPayPressed() async {
    if (widget.selectedServiceIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one service'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    setState(() => _isSaving = true);
    AppLoader.show(context);
    bool isLoaderShowing = true;
    void hideLoader() {
      if (isLoaderShowing && mounted) {
        isLoaderShowing = false;
        AppLoader.hide(context);
      }
    }

    try {
      final normalizedRole = widget.userRole.toLowerCase();
      final isMerch =
          normalizedRole == 'merchandiser' ||
          normalizedRole == 'merchandizer' ||
          normalizedRole == 'merchandise';
      final apiRoleString = isMerch ? 'merchandizer' : normalizedRole;

      final selectedNames = widget.unpaidServices.entries
          .where((e) => e.value == true)
          .map((e) => e.key.toLowerCase())
          .toList();

      final isAccessClubsSelected =
          widget.isAccessClubsSelected ??
          selectedNames.any(
            (n) =>
                n.contains('access') &&
                n.contains('club') &&
                !n.contains('branch'),
          );
      final isPriorityBookingSelected =
          widget.isPriorityBookingSelected ??
          selectedNames.any((n) => n.contains('priority'));
      final isBranchesSelected =
          widget.isBranchesSelected ??
          selectedNames.any((n) => n.contains('branch'));
      final isUserCountSelected =
          widget.isUserCountSelected ??
          selectedNames.any(
            (n) =>
                (n.contains('users') || n.contains('user')) &&
                !n.contains('branch') &&
                !(n.contains('access') && n.contains('club')),
          );

      final SaveOptionalPaidServicesRequest request;
      if (apiRoleString == 'member') {
        request = SaveOptionalPaidServicesRequest(
          userRole: apiRoleString,
          optionalServicesIds: widget.selectedServiceIds,
          memberPriorityBookingCount: isPriorityBookingSelected
              ? (widget.selectedPriorityBookingClubIds?.length ?? 0)
              : null,
          memberPriorityBookingClubIds: isPriorityBookingSelected
              ? widget.selectedPriorityBookingClubIds
              : null,
        );
      } else if (apiRoleString == 'club') {
        request = SaveOptionalPaidServicesRequest(
          userRole: apiRoleString,
          optionalServicesIds: widget.selectedServiceIds,
          clubUsersCount: isUserCountSelected ? widget.numberOfUsers : null,
          branchesCountForClubBranches: isBranchesSelected
              ? (widget.selectedBranchesCount ?? 1)
              : null,
          clubPriorityBookingClubIds: isPriorityBookingSelected
              ? widget.selectedPriorityBookingClubIds
              : null,
        );
      } else if (apiRoleString == 'corporate') {
        request = SaveOptionalPaidServicesRequest(
          userRole: apiRoleString,
          optionalServicesIds: widget.selectedServiceIds,
          corporatePriorityBookingClubIds: isPriorityBookingSelected
              ? widget.selectedPriorityBookingClubIds
              : null,
        );
      } else if (apiRoleString == 'merchandizer') {
        request = SaveOptionalPaidServicesRequest(
          userRole: apiRoleString,
          optionalServicesIds: widget.selectedServiceIds,
          merchandizerClubIds:
              isAccessClubsSelected ? widget.selectedClubIds : null,
          merchandizerUserCount:
              isUserCountSelected ? widget.numberOfUsers : null,
          merchandizerAccessClubsCount: isAccessClubsSelected
              ? (widget.selectedClubIds?.length ?? 0)
              : null,
          merchandizerPriorityBookingClubIds: isPriorityBookingSelected
              ? widget.selectedPriorityBookingClubIds
              : null,
          branchesCountForMerchandizerBranches: isBranchesSelected
              ? (widget.selectedBranchesCount ?? 1)
              : null,
        );
      } else if (apiRoleString == 'coach') {
        request = SaveOptionalPaidServicesRequest(
          userRole: apiRoleString,
          optionalServicesIds: widget.selectedServiceIds,
          coachUsersCount: isUserCountSelected ? widget.numberOfUsers : null,
          coachAccessClubsCount: isAccessClubsSelected
              ? (widget.selectedClubIds?.length ?? 0)
              : null,
          coachPriorityBookingClubIds: isPriorityBookingSelected
              ? widget.selectedPriorityBookingClubIds
              : null,
        );
      } else if (apiRoleString == 'freelancer') {
        request = SaveOptionalPaidServicesRequest(
          userRole: apiRoleString,
          optionalServicesIds: widget.selectedServiceIds,
          freelancerUsersCount:
              isUserCountSelected ? widget.numberOfUsers : null,
          freelancerClubIds:
              isAccessClubsSelected ? widget.selectedClubIds : null,
          freelancerAccessClubsCount: isAccessClubsSelected
              ? (widget.selectedClubIds?.length ?? 0)
              : null,
          freelancerPriorityBookingClubIds: isPriorityBookingSelected
              ? widget.selectedPriorityBookingClubIds
              : null,
        );
      } else {
        request = SaveOptionalPaidServicesRequest(
          userRole: apiRoleString,
          optionalServicesIds: widget.selectedServiceIds,
        );
      }
      final response = await _authRepository.saveOptionalPaidServices(request);
      if (!mounted) return;
      final subscriptionId = response.data?['subscription_id']?.toString();
      final container = ProviderScope.containerOf(context);
      final paymentPage = PaymentMethodPage(
        amount: _totalWithTax,
        subscriptionId: subscriptionId,
      );
      hideLoader();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => UncontrolledProviderScope(
            container: container,
            child: paymentPage,
          ),
        ),
      );
    } on ApiException catch (e) {
      hideLoader();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      hideLoader();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save subscription: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      hideLoader();
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppTheme.profileBackgroundGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF0F172A)),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text(
            'Unpaid Services Payment',
            style: TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildUnpaidServicesSection(),
                const SizedBox(height: 20),
                _buildBillingSummarySection(),
                const SizedBox(height: 20),
                _buildPayButtonSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPayButtonSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1E2842), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total (incl. tax)',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'USD ${_formatCurrency(_totalWithTax)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton(
            onPressed: _isSaving || widget.selectedServiceIds.isEmpty
                ? null
                : _onPayPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF22284F),
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey.shade300,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              elevation: 2,
            ),
            child: _isSaving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: ThemeRotatingLoader(size: 22, strokeWidth: 2.5),
                  )
                : const Text(
                    'Continue',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnpaidServicesSection() {
    final selectedEntries = widget.unpaidServices.entries
        .where((e) => e.value)
        .toList();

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
              'Unpaid Services',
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
                if (selectedEntries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('No service selected.'),
                  )
                else
                  ...selectedEntries.map(
                    (entry) => _buildServiceItem(entry.key, true),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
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

  Widget _buildServiceItem(String service, bool isSelected) {
    final price = _getServicePrice(service);
    var description = widget.unpaidServiceDescriptions[service] ?? '';
    if (description.trim().isEmpty) {
      for (final entry in widget.unpaidServiceDescriptions.entries) {
        if (entry.key.toLowerCase().trim() == service.toLowerCase().trim() &&
            entry.value.trim().isNotEmpty) {
          description = entry.value;
          break;
        }
      }
    }
    if (description.trim().isEmpty) {
      final s = service.toLowerCase();
      if (s.contains('priority')) {
        description =
            'You Will Be Allowed To Avail Priority Booking Slots For Your Preferred Clubs Selected @USD 50/Club .';
      } else if (s.contains('access') || s.contains('club')) {
        description =
            'You will be able to promote your brand and sponsor player/Team for selected clubs in our platform.';
      } else if (s.contains('forum') || s.contains('discussion')) {
        description =
            'You will have access to forum discussions within our platform & able to save your Stories with Photos.';
      }
    }
    var title = service == 'Users'
        ? 'Users ${widget.numberOfUsers}'
        : _toPascalCase(service);
    if (service.toLowerCase().contains('priority') && !title.endsWith('*')) {
      title = '$title *';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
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
            // Row 1: Icon + Title
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildServiceIconWidget(service, size: 30),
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
              ],
            ),
            // Row 2: Red description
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
            // Row 3: Monthly Fee Pill box
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                    'USD ${_formatCurrency(price)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceIconWidget(String service, {double size = 30}) {
    final imageUrl = widget.unpaidServiceImageUrls[service];
    return ServiceIconWidget(
      serviceName: service,
      imageUrl: imageUrl,
      size: size,
    );
  }

  Widget _buildBillingSummarySection() {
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
}
