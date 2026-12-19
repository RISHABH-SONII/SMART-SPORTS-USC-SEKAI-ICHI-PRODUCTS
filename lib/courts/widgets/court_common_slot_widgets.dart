import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';

import '../models/court_specific_models/court_schedule_response_model.dart';

Color _slotColor(CourtSlotOccupancy occupancy) {
  var hex = occupancy.colorCode?.trim().replaceFirst('#', '') ?? '';
  if (hex.length == 6) hex = 'FF$hex';
  final value = hex.length == 8 ? int.tryParse(hex, radix: 16) : null;
  if (value != null) return Color(value);
  return switch (occupancy.status) {
    0 => const Color(0xFF008000),
    1 || 3 => const Color(0xFFFFA500),
    _ => const Color(0xFFDC3545),
  };
}

String _slotStatus(CourtSlotOccupancy occupancy) {
  final text = occupancy.statusText?.trim().toLowerCase();
  if (text != null && text.isNotEmpty) {
    if (text.contains('wait')) return 'Wait Listed';
    if (text == 'not_available') return AppStrings.notAvailable;
    return text
        .split(RegExp(r'[_ -]+'))
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }
  return switch (occupancy.status) {
    0 => AppStrings.available,
    1 => 'Wait Listed',
    3 => AppStrings.rushing,
    4 => 'Blocked',
    _ => AppStrings.notAvailable,
  };
}

String _formatPrice(num price) =>
    price % 1 == 0 ? price.toInt().toString() : price.toStringAsFixed(2);

class CourtSlotCard extends StatelessWidget {
  final CourtSlotOccupancy occupancy;
  final CourtSlotPrice? pricing;
  final num? discount;
  final String? currency;
  final VoidCallback onTap;

  const CourtSlotCard({
    super.key,
    required this.occupancy,
    this.pricing,
    this.discount,
    this.currency,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = _slotColor(occupancy);
    final statusColor = occupancy.status == 0
        ? color.withValues(alpha: 0.8)
        : color;
    final displayStatusText = _slotStatus(occupancy);
    final price = pricing?.price;
    final displayDiscount = discount ?? pricing?.discountPercent ?? 0;
    final displayDiscountedPrice =
        pricing?.discountedPrice ??
        (price == null ? null : price * (1 - displayDiscount / 100));

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 100.w,
        height: 70.h,
        margin: EdgeInsets.symmetric(horizontal: 4.w),
        padding: EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: statusColor,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: statusColor, width: 1.w),
        ),
        child: Column(
          children: [
            // Top row: discount strip (left) + status text (right, centered)
            Expanded(
              child: Row(
                children: [
                  // Vertical Discount Strip (always shown with actual API discount)
                  Container(
                    width: 14.w,
                    height: 44.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: Center(
                        child: Text(
                          '${_formatPrice(displayDiscount)}% Off',
                          style: GoogleFonts.poppins(
                            fontSize: 8.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Status Text (centered in remaining space)
                  Expanded(
                    child: Center(
                      child: Text(
                        displayStatusText,
                        style: GoogleFonts.poppins(
                          fontSize: 12.sp,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Separator margin
            SizedBox(height: 2.h),

            // Bottom Price Bar — always visible, full-width
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF232526), Color(0xFF414345)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(4.r),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      currency ?? AppStrings.usd,
                      style: GoogleFonts.poppins(
                        fontSize: 8.sp,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: 2.w),
                    if (price != null)
                      Text(
                        _formatPrice(price),
                        style: GoogleFonts.poppins(
                          fontSize: 8.sp,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: Colors.black,
                          decorationThickness: 2.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    if (price != null) SizedBox(width: 4.w),
                    Text(
                      displayDiscountedPrice == null
                          ? '—'
                          : _formatPrice(displayDiscountedPrice),
                      style: GoogleFonts.poppins(
                        fontSize: 8.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CourtRowLabel extends StatelessWidget {
  final String label;

  const CourtRowLabel({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 50.w,
      height: 72.h,
      child: Center(
        child: RotatedBox(
          quarterTurns: 3,
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

class BaseSlotSectionHeader extends ConsumerWidget {
  final String title;
  final DateTime? selectedDate;

  const BaseSlotSectionHeader({
    super.key,
    required this.title,
    this.selectedDate,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(currentUserProvider);
    ref.watch(authStateProvider);

    final String formattedDate = selectedDate != null
        ? AppDateUtils.formatGlobalDate(ref, selectedDate)
        : '';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.montserrat(
            fontSize: 12.sp,
            fontWeight: FontWeight.w700,
            height: 1.0,
            letterSpacing: 0,
            color: AppTheme.slotSectionTitle,
          ),
        ),
        if (selectedDate != null) ...[
          SizedBox(height: 6.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
            decoration: BoxDecoration(
              color: AppTheme.primaryNavy.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(6.r),
              border: Border.all(
                color: AppTheme.primaryNavy.withValues(alpha: 0.15),
                width: 0.8.w,
              ),
            ),
            child: Text(
              'Selected Date:\n$formattedDate',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 9.sp,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryNavy,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class CourtSlotGrid extends StatelessWidget {
  final Widget header;
  final String courtLabel;
  final List<CourtSlot> slots;
  final Set<String> privilegeTimes;
  final String? currency;
  final ValueChanged<List<CourtSlot>> onSlotTap;

  const CourtSlotGrid({
    super.key,
    required this.header,
    required this.courtLabel,
    required this.slots,
    this.privilegeTimes = const {},
    this.currency,
    required this.onSlotTap,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = [...slots]
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          SizedBox(height: 16.h),
          if (sorted.isEmpty)
            const Text('No slots for this date.')
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(width: 50.w),
                      for (final slot in sorted)
                        SizedBox(
                          width: 100.w,
                          child: Text(
                            slot.startTime,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  Stack(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 30.h),
                        child: Row(
                          children: [
                            CourtRowLabel(label: courtLabel),
                            for (final slot in sorted)
                              SizedBox(
                                width: 100.w,
                                child: privilegeTimes.contains(slot.timeRange)
                                    ? _buildPrivilegeSlotPlaceholder()
                                    : CourtSlotCard(
                                        occupancy: slot.occupancy,
                                        pricing: slot.halfHourPrice,
                                        discount: slot.discount,
                                        currency: slot.currency ?? currency,
                                        onTap: () => onSlotTap([slot]),
                                      ),
                              ),
                          ],
                        ),
                      ),
                      for (var i = 0; i + 1 < sorted.length; i++)
                        if (sorted[i].endTime == sorted[i + 1].startTime &&
                            !privilegeTimes.contains(sorted[i].timeRange) &&
                            !privilegeTimes.contains(sorted[i + 1].timeRange))
                          Positioned(
                            top: i.isEven ? 105.h : 7.h,
                            left: 54.w + i * 100.w,
                            width: 192.w,
                            child: _buildBundleBar(sorted[i], sorted[i + 1]),
                          ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPrivilegeSlotPlaceholder() {
    return Container(
      width: 90.w,
      height: 66.h,
      margin: EdgeInsets.symmetric(horizontal: 4.w),
      decoration: BoxDecoration(
        color: const Color(0xFF6A3DE8).withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: const Color(0xFF6A3DE8).withValues(alpha: 0.35),
          width: 1.5.w,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_rounded, color: const Color(0xFF6A3DE8), size: 14.sp),
          SizedBox(height: 3.h),
          Text(
            'Privilege\nSlot',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 7.sp,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF6A3DE8),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBundleBar(CourtSlot first, CourtSlot second) {
    final hourly = first.priceFor(2) ?? second.priceFor(2);
    final firstPrice = first.halfHourPrice;
    final secondPrice = second.halfHourPrice;
    final firstAmount = firstPrice?.price;
    final secondAmount = secondPrice?.price;
    final price =
        hourly?.price ??
        (firstAmount != null && secondAmount != null
            ? firstAmount + secondAmount
            : null);
    final discounted =
        hourly?.discountedPrice ??
        hourly?.price ??
        (firstAmount != null && secondAmount != null
            ? (firstPrice?.discountedPrice ?? firstAmount) +
                  (secondPrice?.discountedPrice ?? secondAmount)
            : null);
    final discount = price != null && price > 0 && discounted != null
        ? ((price - discounted) / price * 100).clamp(0, 100)
        : null;
    final unavailable =
        first.occupancy.status == 2 && second.occupancy.status == 2;
    final priceStyle = GoogleFonts.poppins(
      fontSize: 8.sp,
      fontWeight: FontWeight.bold,
      color: Colors.white,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onSlotTap([first, second]),
      child: Container(
        height: 20.h,
        decoration: BoxDecoration(
          color: unavailable
              ? Colors.grey.shade400
              : const Color(0xFF007BFF).withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              first.currency ?? currency ?? AppStrings.usd,
              style: priceStyle,
            ),
            SizedBox(width: 2.w),
            if (price != null) ...[
              Text(
                _formatPrice(price),
                style: priceStyle.copyWith(
                  decoration: TextDecoration.lineThrough,
                  decorationColor: Colors.black,
                ),
              ),
              SizedBox(width: 4.w),
            ],
            Text(
              discounted == null ? '—' : _formatPrice(discounted),
              style: priceStyle,
            ),
            if (discount != null) ...[
              SizedBox(width: 4.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4.r),
                ),
                child: Text(
                  '${discount.toStringAsFixed(0)}% Off',
                  style: GoogleFonts.poppins(
                    fontSize: 7.sp,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF007BFF),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
