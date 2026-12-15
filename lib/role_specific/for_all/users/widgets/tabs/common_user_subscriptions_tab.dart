import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/auth/screens/membership_plans/common_membership_plan.dart';
import 'package:smart_sports/core/images/images.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/service_icon_widget.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_subscription_model.dart';
import 'package:smart_sports/role_specific/for_all/users/providers/common_users_provider.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/subscription_cards/service_subscription_cards.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/common_user_card_shimmer.dart';
import 'package:smart_sports/shared/widgets/membership_type_selector.dart';
import 'package:smart_sports/shared/widgets/terms_of_service_card_section.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';

class CommonUserSubscriptionsTab extends ConsumerStatefulWidget {
  final int? userId;
  final UserRole role;
  final String? membershipType;
  final bool isEditMode;

  const CommonUserSubscriptionsTab({
    super.key,
    required this.userId,
    required this.role,
    this.membershipType,
    this.isEditMode = false,
  });

  @override
  ConsumerState<CommonUserSubscriptionsTab> createState() =>
      _CommonUserSubscriptionsTabState();
}

class _CommonUserSubscriptionsTabState
    extends ConsumerState<CommonUserSubscriptionsTab> {
  String _internalMembershipType = 'Privilege';

  final Set<int> _selectedPaidItemIds = {};
  final Set<int> _selectedUnpaidItemIds = {};
  bool _paidInitialized = false;
  bool _unpaidInitialized = false;

  String get _effectiveMembershipType =>
      widget.membershipType ?? _internalMembershipType;

  bool get _isFree =>
      _effectiveMembershipType.toLowerCase().contains('free');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.userId != null && widget.userId! > 0) {
        ref.invalidate(commonUserSubscriptionsProvider(widget.userId!));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final userId = widget.userId;
    if (userId == null || userId <= 0) {
      return const Center(
        child: Text(
          'No user selected.',
          style: TextStyle(color: Colors.grey, fontSize: 16),
        ),
      );
    }

    final subAsync = ref.watch(commonUserSubscriptionsProvider(userId));

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: subAsync.when(
        data: (response) {
          final data = response.data;
          final paidList = data?.paidSubscriptions ?? [];
          final unpaidList = data?.unpaidSubscriptions ?? [];

          if (!_paidInitialized && paidList.isNotEmpty) {
            _selectedPaidItemIds.addAll(paidList.map((e) => e.id));
            _paidInitialized = true;
          }

          if (!_unpaidInitialized) {
            _unpaidInitialized = true;
          }

          return RefreshIndicator(
            onRefresh: () async {
              _paidInitialized = false;
              _unpaidInitialized = false;
              _selectedPaidItemIds.clear();
              _selectedUnpaidItemIds.clear();
              ref.invalidate(commonUserSubscriptionsProvider(userId));
            },
            child: ListView(
              padding: const EdgeInsets.only(top: 4, bottom: 24),
              children: [
                if (widget.membershipType == null) ...[
                  MembershipTypeSelector(
                    selectedType: _effectiveMembershipType,
                    onChanged: (val) {
                      setState(() {
                        _internalMembershipType = val;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                ],

                if (_isFree) ...[
                  _buildFreeMembershipCard(),
                ] else ...[
                  if (paidList.isEmpty && unpaidList.isEmpty)
                    _buildEmptyStateCard()
                  else ...[
                    if (paidList.isNotEmpty)
                      _buildSubscriptionSection(
                        title: 'Optional Paid Services',
                        items: paidList,
                        isPaidSection: true,
                        selectedIds: _selectedPaidItemIds,
                        onToggle: (itemId) {
                          if (!widget.isEditMode) return;
                          setState(() {
                            if (_selectedPaidItemIds.contains(itemId)) {
                              _selectedPaidItemIds.remove(itemId);
                            } else {
                              _selectedPaidItemIds.add(itemId);
                            }
                          });
                        },
                      ),
                    if (unpaidList.isNotEmpty) ...[
                      if (paidList.isNotEmpty) const SizedBox(height: 8),
                      _buildSubscriptionSection(
                        title: 'Optional Unpaid Services',
                        items: unpaidList,
                        isPaidSection: false,
                        selectedIds: _selectedUnpaidItemIds,
                        onToggle: (itemId) {
                          if (!widget.isEditMode) return;
                          setState(() {
                            if (_selectedUnpaidItemIds.contains(itemId)) {
                              _selectedUnpaidItemIds.remove(itemId);
                            } else {
                              _selectedUnpaidItemIds.add(itemId);
                            }
                          });
                        },
                      ),
                    ],
                  ],
                ],
                const SizedBox(height: 30),
              ],
            ),
          );
        },
        loading: () => const SubscriptionsTabShimmer(),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(
                'Failed to load subscriptions',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () =>
                    ref.invalidate(commonUserSubscriptionsProvider(userId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getSectionColor(String slug, String name) {
    final lowerSlug = slug.toLowerCase();
    final lowerName = name.toLowerCase();

    if (lowerSlug.contains('club') || lowerName.contains('club')) {
      return const Color(0xFF0277BD); // Deep Blue
    } else if (lowerSlug.contains('member') || lowerName.contains('member')) {
      return const Color(0xFF27AE60); // Green
    } else if (lowerSlug.contains('event') ||
        lowerName.contains('event') ||
        lowerSlug.contains('tournament')) {
      return const Color(0xFF4A148C); // Deep Purple
    } else if (lowerSlug.contains('user') || lowerName.contains('user')) {
      return const Color(0xFF8D6E63); // Brown
    } else if (lowerSlug.contains('forum') || lowerName.contains('forum')) {
      return const Color(0xFFE65100); // Vibrant Orange
    } else if (lowerSlug.contains('slack') ||
        lowerName.contains('slack') ||
        lowerSlug.contains('notification')) {
      return const Color(0xFFE91E63); // Pink
    }
    return const Color(0xFF1E3A8A); // Royal Blue default
  }

  String _getSectionTitle(String slug, String name) {
    final lowerSlug = slug.toLowerCase();
    final lowerName = name.toLowerCase();

    if (lowerSlug.contains('priority') ||
        lowerName.contains('priority') ||
        lowerName.contains('booking')) {
      return 'PRIORITY BOOKINGS';
    } else if (lowerSlug.contains('club') || lowerName.contains('club')) {
      return 'CLUB DETAILS';
    } else if (lowerSlug.contains('member') || lowerName.contains('member')) {
      return 'MEMBER DETAILS';
    } else if (lowerSlug.contains('event') ||
        lowerName.contains('event') ||
        lowerSlug.contains('tournament')) {
      return 'EVENTS & TOURNAMENTS DETAILS';
    } else if (lowerSlug.contains('user') || lowerName.contains('user')) {
      return 'USER DETAILS';
    } else if (lowerSlug.contains('forum') || lowerName.contains('forum')) {
      return 'FORUM DETAILS';
    } else if (lowerSlug.contains('slack') ||
        lowerName.contains('slack') ||
        lowerSlug.contains('notification')) {
      return 'SLACK SERVICES';
    }
    return '${name.toUpperCase()} DETAILS';
  }

  Widget _buildSubscriptionCard(
    SubscriptionItemModel item, {
    required bool isPaid,
  }) {
    final themeColor = _getSectionColor(item.nameSlug, item.name);
    final sectionTitle = _getSectionTitle(item.nameSlug, item.name);

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Title Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
            decoration: BoxDecoration(
              color: themeColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(11),
              ),
            ),
            child: Text(
              sectionTitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.montserrat(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
                letterSpacing: 0.5,
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Right aligned View Transactions Link
                Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    onTap: () {},
                    child: Text(
                      'View ${item.name} Subscription Transactions',
                      style: GoogleFonts.poppins(
                        color: themeColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Feature Grey Box Container
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCFD8DC).withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Row: Checkbox, Badge, Count, Buy/Renew Button
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Checkbox
                          Container(
                            width: 20,
                            height: 20,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: isPaid
                                  ? Colors.grey.shade300
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.grey.shade400),
                            ),
                            child: isPaid
                                ? const Icon(
                                    Icons.check,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                : null,
                          ),

                          // Item Pill Badge (Expanded to allow full text wrapping without truncation or overflow)
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildServiceIcon(item.name, item.imageUrl),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      item.name,
                                      style: GoogleFonts.montserrat(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 10.5,
                                        color: Colors.black87,
                                      ),
                                      maxLines: 2,
                                      softWrap: true,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Optional count badge if item count present
                          if (item.itemCount != null &&
                              item.itemCount! > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.grey.shade400),
                              ),
                              child: Text(
                                '${item.itemCount}',
                                style: GoogleFonts.montserrat(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          ],
                          const Spacer(),

                          // Buy / Renew Button
                          ElevatedButton(
                            onPressed: () {},
                            style: ElevatedButton.styleFrom(
                              backgroundColor: themeColor,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              'Buy / Renew',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Full Description Text Row (100% fully visible without clipping)
                      if ((item.description2 ?? item.description1 ?? '')
                          .isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.only(left: 4, right: 4),
                          child: Text(
                            item.description2 ?? item.description1 ?? '',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: Colors.black87,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Breakdown Table Box (Pure API Direct Values)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    children: [
                      _buildFeeRow(
                        '${item.name.toUpperCase()} FEE',
                        item.amount,
                        const Color(0xFF424242),
                      ),
                      _buildFeeRow(
                        'DISCOUNT AMOUNT',
                        (item.discountAmount ?? 0.0).toStringAsFixed(2),
                        const Color(0xFFE53935),
                      ),
                      _buildFeeRow(
                        'DISCOUNT FOR REFERRAL',
                        (item.discountForReferral ?? 0.0).toStringAsFixed(2),
                        const Color(0xFFE53935),
                      ),
                      _buildFeeRow(
                        'GRAND TOTAL AMOUNT TO PAY',
                        (item.grandTotalAmount ?? 0.0).toStringAsFixed(2),
                        const Color(0xFF424242),
                      ),
                      _buildFeeRow(
                        'CONSUMPTION TAX AMOUNT (10%):',
                        (item.taxAmount ?? 0.0).toStringAsFixed(2),
                        const Color(0xFF424242),
                      ),
                      _buildFeeRow(
                        'TOTAL AMOUNT',
                        (item.totalAmount ?? 0.0).toStringAsFixed(2),
                        const Color(0xFF2E7D32),
                      ),
                    ],
                  ),
                ),

                // Final Payment Details (Shown for Paid Subscriptions)
                if (isPaid ||
                    item.isPaid ||
                    (item.paymentStatus != null &&
                        item.paymentStatus!.toLowerCase() == 'paid')) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Final Payment Details',
                    style: GoogleFonts.montserrat(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildPaymentDetailTile(
                                'Payment Method:',
                                item.paymentMethod ?? 'Stripe',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildPaymentDetailTile(
                                'Payment Status:',
                                (item.paymentStatus ?? 'Paid').toUpperCase(),
                                isStatus: true,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: _buildPaymentDetailTile(
                                'Start Date:',
                                _formatDate(item.startDate),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildPaymentDetailTile(
                                'End Date:',
                                _formatDate(item.endDate),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: _buildPaymentDetailTile(
                                'Payment Date:',
                                _formatDate(item.paymentDate),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildPaymentDetailTile(
                                'Payment Time:',
                                _formatTime(item.paymentTime),
                              ),
                            ),
                          ],
                        ),
                      ],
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

  Widget _buildFeeRow(String label, String amountStr, Color barColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Container(
        height: 34,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: barColor, width: 1.2),
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(4.5),
                  ),
                ),
                child: Text(
                  label,
                  style: GoogleFonts.montserrat(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 9.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            Container(
              width: 110,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.centerRight,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.horizontal(
                  right: Radius.circular(4.5),
                ),
              ),
              child: Text(
                'USD  $amountStr',
                style: GoogleFonts.montserrat(
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                  color: barColor == const Color(0xFF2E7D32)
                      ? const Color(0xFF0277BD)
                      : Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentDetailTile(
    String label,
    String value, {
    bool isStatus = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFFFCDD2), width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: GoogleFonts.montserrat(
                fontWeight: FontWeight.bold,
                fontSize: 9.5,
                color: Colors.black87,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            value,
            style: GoogleFonts.montserrat(
              fontWeight: FontWeight.bold,
              fontSize: 9.5,
              color: isStatus ? const Color(0xFF27AE60) : Colors.black87,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    return AppDateUtils.formatGlobalDateString(ref, raw);
  }

  String _formatTime(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    try {
      final trimmed = raw.trim();
      if (trimmed.contains('T') || trimmed.contains(' ')) {
        final dt = DateTime.tryParse(trimmed);
        if (dt != null) {
          return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
        }
        final parts = trimmed.split(RegExp(r'[ T]'));
        if (parts.length > 1 && parts[1].isNotEmpty) return parts[1];
      }
      return trimmed;
    } catch (_) {
      return '-';
    }
  }

  Widget _buildFreeMembershipCard() {
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.userCardGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 1),
        boxShadow: [
          AppTheme.userCardShadow,
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F2FA),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.card_membership_outlined,
                  color: Color(0xFF1E2B37),
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'FREE MEMBERSHIP',
                      style: GoogleFonts.montserrat(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1E2B37),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Standard Tier Account',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          _buildRoleFreeBenefitsWidget(),
        ],
      ),
    );
  }

  Widget _buildRoleFreeBenefitsWidget() {
    return DynamicFreeMembershipBenefitsWidget(role: widget.role.name);
  }

  Widget _buildSubscriptionSection({
    required String title,
    required List<SubscriptionItemModel> items,
    required bool isPaidSection,
    required Set<int> selectedIds,
    required void Function(int itemId) onToggle,
  }) {
    if (items.isEmpty) return const SizedBox.shrink();

    final selectedItems = items.where((item) => selectedIds.contains(item.id)).toList();

    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 6),
      decoration: BoxDecoration(
        gradient: AppTheme.userCardGradient,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white, width: 1),
        boxShadow: [
          AppTheme.userCardShadow,
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Dark Navy Banner Header
          Container(
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 16),
            color: const Color(0xFF223048),
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.montserrat(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
                letterSpacing: 0.3,
              ),
            ),
          ),

          // List of Cards inside Section Container
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isPaidSection) ...[
                  Padding(
                    padding: const EdgeInsets.only(left: 4.0, top: 4.0, bottom: 10.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Following privilege membership has not been subscribed',
                          style: GoogleFonts.montserrat(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E2838),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Please select the plan below to avail these privilege services.',
                          style: GoogleFonts.montserrat(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E2838),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                ...items.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  final totalCount = items.length;

                  final cardColor = totalCount > 1
                      ? Color.lerp(
                          const Color(0xFFF5F9FC),
                          const Color(0xFFD4E5F5),
                          index / (totalCount - 1),
                        )!
                      : const Color(0xFFF5F9FC);

                  final isPaid = isPaidSection;
                  final isSelected = selectedIds.contains(item.id);

                  final isConfigurable = (item.itemCount != null && item.itemCount! > 0) ||
                      item.nameSlug.toLowerCase().contains('user') ||
                      item.name.toLowerCase().contains('user') ||
                      item.nameSlug.toLowerCase().contains('branch') ||
                      item.name.toLowerCase().contains('branch');

                  if (isConfigurable) {
                    return ConfigurableServiceSubscriptionCard(
                      item: item,
                      isPaid: isPaid,
                      cardColor: cardColor,
                      isSelected: isSelected,
                      onToggle: null,
                    );
                  } else {
                    return StandardServiceSubscriptionCard(
                      item: item,
                      isPaid: isPaid,
                      cardColor: cardColor,
                      isSelected: isSelected,
                      onToggle: null,
                    );
                  }
                }),
                if (isPaidSection) ...[
                  const SizedBox(height: 8),
                  PaymentCalculationCard(items: selectedItems),
                  const SizedBox(height: 8),
                  PaymentDetailsCard(
                    items: selectedItems,
                    paymentStatus: 'PAID',
                  ),
                ],
                /*
                // Action buttons are commented out (hidden in both view and edit modes):
                if (widget.isEditMode) ...[
                  if (isPaidSection) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 4.0, bottom: 4.0),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                               // Cancel Button
                               GestureDetector(
                                onTap: () {
                                  setState(() {
                                    // Re-select all paid items to reset
                                    _selectedPaidItemIds.addAll(
                                      items.map((i) => i.id),
                                    );
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFFEAF1F8),
                                        Color(0xFFCBDCE9),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: Colors.white, width: 1.2),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.12),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    'Cancel',
                                    style: GoogleFonts.montserrat(
                                      color: const Color(0xFF1E2838),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),

                              // Back Button
                              GestureDetector(
                                onTap: () {
                                  if (Navigator.canPop(context)) {
                                    Navigator.pop(context);
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFFEAF1F8),
                                        Color(0xFFCBDCE9),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: Colors.white, width: 1.2),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.12),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    'Back',
                                    style: GoogleFonts.montserrat(
                                      color: const Color(0xFF1E2838),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),

                              // Update Subscription Button
                              GestureDetector(
                                onTap: () => _showPaymentConfirmationDialog(
                                    context, selectedItems, isPaidSection: true),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF243248),
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.20),
                                        blurRadius: 5,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    'Update Subscription',
                                    style: GoogleFonts.montserrat(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ] else if (!isPaidSection && selectedItems.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 4.0, bottom: 4.0),
                        child: GestureDetector(
                          onTap: () => _showPaymentConfirmationDialog(context, selectedItems, isPaidSection: false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF243248),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.20),
                                  blurRadius: 5,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              'Pay',
                              style: GoogleFonts.montserrat(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
                */
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showPaymentConfirmationDialog(
      BuildContext context, List<SubscriptionItemModel> selectedItems,
      {bool isPaidSection = false}) {
    showDialog(
      context: context,
      builder: (ctx) {
        const confirmNavyColor = Color(0xFF243248);

        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          clipBehavior: Clip.antiAlias,
          insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Container(
            height: isPaidSection ? 328 : 278,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFD6E9F8),
                  Color(0xFFE3F9FF),
                ],
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Spacer(),
                // Top Info Container
                Container(
                  width: double.infinity,
                  alignment: Alignment.center,
                  padding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: isPaidSection ? 18 : 16,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x80E5F3FD),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFFBCE3F7),
                      width: 1.0,
                    ),
                  ),
                  child: Text(
                    isPaidSection
                        ? 'Your subscription plan will be\nupdated\nchanges will be applicable from\nnext billing cycle'
                        : 'New services will be applicable\nfrom the New Billing cycle.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF1E2838),
                      height: 1.35,
                    ),
                  ),
                ),
                const Spacer(),

                // Blue Action Link
                Align(
                  alignment: Alignment.center,
                  child: GestureDetector(
                    onTap: () {
                      // Action when user wants to apply changes today
                    },
                    child: Text(
                      'Apply Changes From Today',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.montserrat(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF007DFE),
                      ),
                    ),
                  ),
                ),
                const Spacer(),

                // Bottom Action Buttons Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Cancel Button
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 26,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFFEAF1F8),
                              Color(0xFFCBDCE9),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white, width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          'Cancel',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.montserrat(
                            color: const Color(0xFF1E2838),
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Confirm Button
                    GestureDetector(
                      onTap: () {
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Payment request submitted successfully!'),
                            backgroundColor: Color(0xFF27AE60),
                          ),
                        );
                      },
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 26,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: confirmNavyColor,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          'Confirm',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.montserrat(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyStateCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.subscriptions_outlined,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No optional services found.',
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFreeBenefitRow(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF27AE60)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: const Color(0xFF334155),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceIcon(String name, String? imageUrl, {double size = 20}) {
    return ServiceIconWidget(
      serviceName: name,
      imageUrl: imageUrl,
      size: size,
    );
  }
}
