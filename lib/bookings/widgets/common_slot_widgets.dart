import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/bookings/models/schedule_response_model.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:smart_sports/core/utils/extensions.dart';

class _SlotTimeRange {
  final int startMinutes;
  final int endMinutes;

  const _SlotTimeRange(this.startMinutes, this.endMinutes);

  bool overlaps(_SlotTimeRange other) {
    return startMinutes < other.endMinutes && endMinutes > other.startMinutes;
  }
}

List<BookingSlotModel> getGeneralSlotsExcludingPrivilege(CourtModel court) {
  final generalSlots = court.generalSlots ?? const <BookingSlotModel>[];
  final privilegeSlots = court.privilegeSlots ?? const <BookingSlotModel>[];
  final schedulePrivilegeSlots = (court.slots ?? const <ScheduleSlotModel>[])
      .where((slot) => slot.isPrivilegeSlot == 1)
      .toList(growable: false);

  if (generalSlots.isEmpty ||
      (privilegeSlots.isEmpty && schedulePrivilegeSlots.isEmpty)) {
    return generalSlots;
  }

  final privilegeStarts = privilegeSlots
      .map((slot) => _slotStartKey(slot.slot))
      .whereType<String>()
      .toSet();

  // Build privilege time ranges from two sources:
  //  1. Individual BookingSlotModel privilege_slots (each a ~30 min block).
  //  2. ScheduleSlotModel rows with is_privilege_slot == 1.
  //     These carry the window in privilege_start_time / privilege_end_time.
  //     NOTE: We do NOT fall back to slot.startTime / slot.endTime because those
  //     represent the court's overall operating/service hours (e.g. 07:00-19:00),
  //     not privilege hours.
  final List<_SlotTimeRange> privilegeRanges = [
    ...privilegeSlots
        .map((slot) => _parseSlotRange(slot.slot))
        .whereType<_SlotTimeRange>(),
    ...schedulePrivilegeSlots.map((slot) {
      return _parseTimeRange(slot.privilegeStartTime, slot.privilegeEndTime);
    }).whereType<_SlotTimeRange>(),
  ];

  // Nothing to exclude if we could not build any valid privilege ranges.
  if (privilegeRanges.isEmpty) return generalSlots;

  return generalSlots
      .where((slot) {
        // Quick start-key check before doing range math.
        final startKey = _slotStartKey(slot.slot);
        if (startKey != null && privilegeStarts.contains(startKey)) {
          return false;
        }

        final slotRange = _parseSlotRange(slot.slot);
        if (slotRange == null) return true;

        // Keep this slot only if it does NOT overlap any of the privilege ranges.
        return !privilegeRanges.any((range) => slotRange.overlaps(range));
      })
      .toList(growable: false);
}

/// Helper function to check if a specific slot time overlaps with any of the
/// privilege slots configured for a court (either in privilegeSlots or slots list).
bool isTimePrivilegeForCourt(CourtModel court, String time) {
  final privilegeSlots = court.privilegeSlots ?? const <BookingSlotModel>[];
  final schedulePrivilegeSlots = (court.slots ?? const <ScheduleSlotModel>[])
      .where((slot) => slot.isPrivilegeSlot == 1)
      .toList(growable: false);

  if (privilegeSlots.isEmpty && schedulePrivilegeSlots.isEmpty) {
    return false;
  }

  final slotRange = _parseSlotRange(time);
  if (slotRange == null) return false;

  final List<_SlotTimeRange> privilegeRanges = [
    ...privilegeSlots
        .map((slot) => _parseSlotRange(slot.slot))
        .whereType<_SlotTimeRange>(),
    ...schedulePrivilegeSlots.map((slot) {
      return _parseTimeRange(slot.privilegeStartTime, slot.privilegeEndTime);
    }).whereType<_SlotTimeRange>(),
  ];

  return privilegeRanges.any((range) => slotRange.overlaps(range));
}

String? _slotStartKey(String? slot) {
  final start = _slotStartText(slot);
  final minutes = _parseTimeToMinutes(start);
  if (minutes == null) return null;

  final hours = (minutes ~/ 60).toString().padLeft(2, '0');
  final mins = (minutes % 60).toString().padLeft(2, '0');
  return '$hours:$mins';
}

String? _slotStartText(String? slot) {
  final value = slot?.trim();
  if (value == null || value.isEmpty) return null;
  return value.split('-').first.trim();
}

_SlotTimeRange? _parseSlotRange(String? slot) {
  final value = slot?.trim();
  if (value == null || value.isEmpty) return null;

  final parts = value.split('-').map((part) => part.trim()).toList();
  if (parts.length >= 2) {
    return _parseTimeRange(parts[0], parts[1]);
  }

  final startMinutes = _parseTimeToMinutes(parts.first);
  if (startMinutes == null) return null;

  return _SlotTimeRange(startMinutes, startMinutes + 30);
}

_SlotTimeRange? _parseTimeRange(String? start, String? end) {
  final startMinutes = _parseTimeToMinutes(start);
  final endMinutes = _parseTimeToMinutes(end);
  if (startMinutes == null ||
      endMinutes == null ||
      endMinutes <= startMinutes) {
    return null;
  }

  return _SlotTimeRange(startMinutes, endMinutes);
}

int? _parseTimeToMinutes(String? time) {
  final value = time?.trim();
  if (value == null || value.isEmpty) return null;

  final match = RegExp(r'^(\d{1,2})(?::?(\d{2}))?').firstMatch(value);
  if (match == null) return null;

  final hours = int.tryParse(match.group(1) ?? '');
  final minutes = int.tryParse(match.group(2) ?? '0');
  if (hours == null || minutes == null) return null;
  if (hours < 0 || hours > 23 || minutes < 0 || minutes > 59) return null;

  return hours * 60 + minutes;
}

/// Centralized discount configuration for 30-min single slots vs 1-hour bundle bars.
/// Set either value to a non-null percentage (e.g. `10.0` for 10%) to override
/// the API-provided slot discount. When `null`, the API discount is used as-is.
class SlotDiscountConfig {
  static const double? singleSlotDiscountPercent = null;
  static const double? oneHourBundleDiscountPercent = null;

  static double resolveSingleSlotDiscount(double apiDiscount) =>
      singleSlotDiscountPercent ?? apiDiscount;

  static double resolveBundleDiscount(double apiDiscount) =>
      oneHourBundleDiscountPercent ?? apiDiscount;

  static double applyDiscount(double price, double discountPercent) =>
      price * (1.0 - (discountPercent / 100.0));
}

class SlotBundleModel {
  final String startSlot;
  final int numSlots;
  final num _rawPrice;
  final num _rawDiscountedPrice;
  final num _rawDiscount;
  final bool isBottom;
  final bool isSelected;
  final List<String> slotTimes;
  final String uniqueKey;
  final BookingSlotModel? firstSlot;
  final BookingSlotModel? secondSlot;

  SlotBundleModel({
    required this.startSlot,
    required this.numSlots,
    required num price,
    required num discountedPrice,
    required num discount,
    required this.uniqueKey,
    this.isBottom = false,
    this.isSelected = false,
    this.slotTimes = const [],
    this.firstSlot,
    this.secondSlot,
  }) : _rawPrice = price,
       _rawDiscountedPrice = discountedPrice,
       _rawDiscount = discount;

  bool get isBothNotAvailable {
    final firstUnavailable = firstSlot == null || firstSlot!.isNotAvailableSlot;
    final secondUnavailable =
        secondSlot == null || secondSlot!.isNotAvailableSlot;
    return firstUnavailable && secondUnavailable;
  }

  bool get hasSelectableSlot => !isBothNotAvailable;

  List<BookingSlotModel> get selectableSlots {
    final list = <BookingSlotModel>[];
    if (firstSlot != null && !firstSlot!.isNotAvailableSlot) {
      list.add(firstSlot!);
    }
    if (secondSlot != null && !secondSlot!.isNotAvailableSlot) {
      list.add(secondSlot!);
    }
    return list;
  }

  List<String> get selectableSlotTimes {
    return selectableSlots
        .map((s) => s.slot ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }

  num get price {
    if (selectableSlots.isNotEmpty) {
      return selectableSlots.fold<num>(0, (sum, s) => sum + (s.price ?? 0));
    }
    return _rawPrice;
  }

  num get discountedPrice {
    if (selectableSlots.isNotEmpty) {
      return selectableSlots.fold<num>(
        0,
        (sum, s) => sum + (s.discountedPrice ?? s.price ?? 0),
      );
    }
    return _rawDiscountedPrice;
  }

  num get discount {
    if (selectableSlots.isNotEmpty) {
      final totalOrig = price;
      if (totalOrig <= 0) return 0;
      final totalDisc = discountedPrice;
      final diff = totalOrig - totalDisc;
      if (diff <= 0) return 0;
      return (diff / totalOrig) * 100;
    }
    return _rawDiscount;
  }

  static Map<int, List<SlotBundleModel>> generateBundles({
    required List<CourtModel> courts,
    required List<BookingSlotModel> Function(CourtModel) getSlots,
    Map<String, bool>? selectedBundlesMap,
  }) {
    final Map<int, List<SlotBundleModel>> bundles = {};
    for (int i = 0; i < courts.length; i++) {
      final court = courts[i];
      final slots = getSlots(court);
      final courtBundles = <SlotBundleModel>[];
      final sortedSlots = List<BookingSlotModel>.from(slots)
        ..sort((a, b) => (a.slot ?? '').compareTo(b.slot ?? ''));
      for (int j = 0; j < sortedSlots.length; j++) {
        final slot = sortedSlots[j];
        // Sliding window of pairs (2-slot wide)
        if (j + 1 < sortedSlots.length) {
          final nextSlot = sortedSlots[j + 1];
          final bool isBottom = j % 2 == 0;
          final String startSlot = slot.slot ?? '';
          final String bundleKey =
              '${court.courtNo ?? i}_${startSlot}_$isBottom';
          bool isSelected = selectedBundlesMap?[bundleKey] == true;
          final double totalPrice = ((slot.price ?? 0) + (nextSlot.price ?? 0))
              .toDouble();
          final double apiAvgDiscount =
              ((slot.discount ?? 0) + (nextSlot.discount ?? 0)) / 2;
          final double effectiveBundleDiscount =
              SlotDiscountConfig.resolveBundleDiscount(apiAvgDiscount);
          final double effectiveDiscountedPrice =
              SlotDiscountConfig.oneHourBundleDiscountPercent != null
              ? SlotDiscountConfig.applyDiscount(
                  totalPrice,
                  effectiveBundleDiscount,
                )
              : ((slot.discountedPrice ?? 0) + (nextSlot.discountedPrice ?? 0))
                    .toDouble();
          courtBundles.add(
            SlotBundleModel(
              startSlot: startSlot,
              numSlots: 2,
              price: totalPrice,
              discountedPrice: effectiveDiscountedPrice,
              discount: effectiveBundleDiscount,
              isBottom: isBottom,
              isSelected: isSelected,
              uniqueKey: bundleKey,
              firstSlot: slot,
              secondSlot: nextSlot,
              slotTimes: [
                if (slot.slot != null && slot.slot!.isNotEmpty) slot.slot!,
                if (nextSlot.slot != null && nextSlot.slot!.isNotEmpty)
                  nextSlot.slot!,
              ],
            ),
          );
        }
      }
      if (courtBundles.isNotEmpty) {
        bundles[i] = courtBundles;
      }
    }
    return bundles;
  }

  // static Map<int, List<SlotBundleModel>> generateBundles({
  //   required List<CourtModel> courts,
  //   required List<BookingSlotModel> Function(CourtModel) getSlots,
  //   Map<String, bool>? selectedBundlesMap,
  // })
  // {
  //   final Map<int, List<SlotBundleModel>> bundles = {};
  //
  //   for (int i = 0; i < courts.length; i++) {
  //     final court = courts[i];
  //     final slots = getSlots(court);
  //     final courtBundles = <SlotBundleModel>[];
  //
  //     // Sort slots by time to ensure we find consecutive ones
  //     final sortedSlots = List<BookingSlotModel>.from(slots)
  //       ..sort((a, b) => a.slot.compareTo(b.slot));
  //
  //     for (int j = 0; j < sortedSlots.length; j++) {
  //       final slot = sortedSlots[j];
  //       final bool isBottom = j % 2 == 0;
  //
  //       if (j == 0) {
  //         // First bundle is 2-slot wide visually but 1-slot in data (as per user request)
  //         final String bundleKey = '${court.courtNo}_${slot.slot}_$isBottom';
  //         bool isSelected = selectedBundlesMap?[bundleKey] == true;
  //
  //         courtBundles.add(
  //           SlotBundleModel(
  //             startSlot: slot.slot,
  //             numSlots: 2,
  //             price: slot.price,
  //             discountedPrice: slot.discountedPrice,
  //             discount: slot.discount,
  //             isBottom: isBottom,
  //             isSelected: isSelected,
  //             uniqueKey: bundleKey,
  //             slotTimes: [slot.slot],
  //           ),
  //         );
  //       } else {
  //         // Subsequent bundles are 2-slot sliding window (j-1 and j)
  //         final prevSlot = sortedSlots[j - 1];
  //         final String bundleKey = '${court.courtNo}_${prevSlot.slot}_${slot.slot}_$isBottom';
  //         bool isSelected = selectedBundlesMap?[bundleKey] == true;
  //
  //         courtBundles.add(
  //           SlotBundleModel(
  //             startSlot: prevSlot.slot,
  //             numSlots: 2,
  //             price: prevSlot.price + slot.price,
  //             discountedPrice: prevSlot.discountedPrice + slot.discountedPrice,
  //             discount: prevSlot.discount,
  //             isBottom: isBottom,
  //             isSelected: isSelected,
  //             uniqueKey: bundleKey,
  //             slotTimes: [prevSlot.slot, slot.slot],
  //           ),
  //         );
  //       }
  //     }
  //     if (courtBundles.isNotEmpty) {
  //       bundles[i] = courtBundles;
  //     }
  //   }
  //   return bundles;
  // }
}

class BaseSlotCard extends ConsumerWidget {
  final int status;
  final String statusText;
  final num price;
  final num discountedPrice;
  final num discount;
  final num? originalDiscount;
  final bool isSelected;
  final bool showSelectedBorder;
  final bool isDisabled;
  final bool isTapEnabled;
  final VoidCallback? onTap;
  final double? height;
  final bool isCourtDetails;
  final String? colorCode;
  final String? apiStatusText;
  final String? currency;

  const BaseSlotCard({
    super.key,
    required this.status,
    required this.statusText,
    required this.price,
    required this.discountedPrice,
    required this.discount,
    this.originalDiscount,
    required this.isSelected,
    this.showSelectedBorder = true,
    this.isDisabled = false,
    this.isTapEnabled = true,
    this.onTap,
    this.height,
    this.isCourtDetails = false,
    this.colorCode,
    this.apiStatusText,
    this.currency,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Color statusColor;
    if (colorCode != null && colorCode!.isNotEmpty) {
      String hexString = colorCode!.replaceAll('#', '');
      if (hexString.length == 6) {
        hexString = 'FF$hexString'; // Add alpha channel if missing
      }
      statusColor = Color(int.parse(hexString, radix: 16));
    } else if (apiStatusText != null && apiStatusText!.isNotEmpty) {
      if (apiStatusText == 'available') {
        statusColor = const Color(0xFF008000);
      } else if (apiStatusText == 'waiting_listed') {
        statusColor = const Color(0xFFFFA500);
      } else {
        statusColor = const Color(0xFFDC3545);
      }
    } else {
      final isAvailable = status == 0;
      final isWaitListed = status == 1;
      final isRushing = status == 3;
      statusColor = isAvailable
          ? const Color(0xFF008000)
          : ((isWaitListed || isRushing)
                ? const Color(0xFFFFA500)
                : const Color(0xFFDC3545));
    }

    if (status == 0 ||
        (apiStatusText != null && apiStatusText == 'available')) {
      statusColor = statusColor.withValues(alpha: 0.8);
    }

    String displayStatusText = statusText;
    if (apiStatusText != null && apiStatusText!.trim().isNotEmpty) {
      final normalizedApiStatusText = apiStatusText!.trim().toLowerCase();
      if (normalizedApiStatusText.contains('wait')) {
        displayStatusText = 'Wait Listed';
      } else if (normalizedApiStatusText == 'available') {
        displayStatusText = AppStrings.available;
      } else if (normalizedApiStatusText == 'not_available' ||
          normalizedApiStatusText == 'not available') {
        displayStatusText = AppStrings.notAvailable;
      } else {
        displayStatusText = apiStatusText!
            .split('_')
            .map(
              (word) => word.isNotEmpty
                  ? '${word[0].toUpperCase()}${word.substring(1)}'
                  : '',
            )
            .join(' ');
      }
    }

    final signInResponse = ref.read(signInResponseProvider);
    final hasSpecialDiscounts =
        signInResponse?.isServiceAccessible('special_discounts') ?? false;

    // Use displayDiscount to determine if we show the stripe and what is inside
    final displayDiscount = (discount > 0) ? discount : (originalDiscount ?? 0);
    final bool showDiscountStripe = displayDiscount > 0;

    final displayDiscountedPrice = showDiscountStripe
        ? price - (price * (displayDiscount / 100))
        : price;

    String formatValue(num val) {
      if (val % 1 == 0) {
        return val.toInt().toString();
      }
      return val.toStringAsFixed(1);
    }

    return GestureDetector(
      onTap: (!isDisabled && isTapEnabled) ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 100.w,
        height: height ?? 70.h,
        margin: EdgeInsets.symmetric(horizontal: 4.w),
        padding: EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: isDisabled ? Colors.grey.shade400 : statusColor,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(
            color: (isSelected && showSelectedBorder)
                ? Colors.blue.shade900
                : (isDisabled ? Colors.grey.shade700 : statusColor),
            width: (isSelected && showSelectedBorder) ? 2.w : 1.w,
          ),
          boxShadow: (isSelected && showSelectedBorder)
              ? [
                  BoxShadow(
                    color: Colors.blue.withValues(alpha: 0.3),
                    blurRadius: 4,
                  ),
                ]
              : null,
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
                          '${formatValue(displayDiscount)}% Off',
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
                    Text(
                      formatValue(price),
                      style: GoogleFonts.poppins(
                        fontSize: 8.sp,
                        decoration: TextDecoration.lineThrough,
                        decorationColor: Colors.black,
                        decorationThickness: 2.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      formatValue(displayDiscountedPrice),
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
  final dynamic courtNo;
  final String? courtLabelStr;
  final double width;
  final double height;
  final bool isSelected;

  const CourtRowLabel({
    super.key,
    required this.courtNo,
    this.courtLabelStr,
    this.width = 50,
    this.height = 60,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width.w,
      height: (height + 12).h, // Slightly taller to match card padding
      alignment: Alignment.center,
      child: RotatedBox(
        quarterTurns: 3,
        child: Text(
          courtLabelStr ??
              (int.tryParse(courtNo.toString()) != null
                  ? '${AppStrings.courtLabel} $courtNo'
                  : courtNo.toString()),
          style: GoogleFonts.poppins(
            fontSize: 12.sp,
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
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

class SlotTimeHeaderRow extends StatelessWidget {
  final List<String> sortedTimes;
  final String? selectedTime;
  final Set<String> selectedTimesSet;
  final double leftPadding;
  final double slotWidth;

  const SlotTimeHeaderRow({
    super.key,
    required this.sortedTimes,
    this.selectedTime,
    this.selectedTimesSet = const {},
    this.leftPadding = 60,
    this.slotWidth = 100,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 50.w, bottom: 8.h),
      child: Row(
        children: sortedTimes.map((time) {
          String displayTime = time.contains('-') ? time.split('-')[0] : time;
          if (displayTime.length == 4) {
            displayTime =
                '${displayTime.substring(0, 2)}:${displayTime.substring(2)}';
          }

          final isSelected =
              (selectedTime != null &&
                  (selectedTime == time || selectedTime == displayTime)) ||
              selectedTimesSet.contains(time);

          return SizedBox(
            width: slotWidth.w,
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
                decoration: isSelected
                    ? BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(8.r),
                      )
                    : null,
                child: Text(
                  displayTime,
                  style: GoogleFonts.poppins(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : Colors.black87,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class BaseSlotGridSection extends ConsumerWidget {
  final Widget header;
  final List<CourtModel> courts;
  final List<BookingSlotModel> Function(CourtModel) getSlots;
  final bool isEnabled;
  final bool isCourtDetails;

  /// Optional: if supplied, its results are used to build the time-header row
  /// and decide which courts are visible. This lets you show ALL time columns
  /// (including privilege-slot times) while [getSlots] still controls which
  /// cards are rendered — privilege-time cells appear as blank spaces.
  final List<BookingSlotModel> Function(CourtModel)? getAllSlotsForTimeHeaders;

  /// Optional: when supplied, returns true if the given time slot for the court
  /// is a privilege slot, showing a "Privilege Slot" placeholder card.
  final bool Function(CourtModel, String time)? isPrivilegeSlot;

  final Widget Function(
    CourtModel,
    BookingSlotModel,
    String time,
    bool isSelected,
  )
  buildSlotCard;
  final String? selectedTime;
  final String? selectedCourt;
  final Map<String, bool>? selectedSlots;
  final Map<int, List<SlotBundleModel>>? bundles;
  final void Function(CourtModel, SlotBundleModel)? onBundleTap;

  const BaseSlotGridSection({
    super.key,
    required this.header,
    required this.courts,
    required this.getSlots,
    required this.buildSlotCard,
    this.getAllSlotsForTimeHeaders,
    this.isPrivilegeSlot,
    this.selectedTime,
    this.selectedCourt,
    this.selectedSlots,
    this.bundles,
    this.onBundleTap,
    this.currency,
    this.isEnabled = true,
    this.isCourtDetails = false,
  });

  final String? currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signInResponse = ref.watch(signInResponseProvider);
    final hasSpecialDiscounts =
        signInResponse?.isServiceAccessible('special_discounts') ?? false;
    // Use getAllSlotsForTimeHeaders (unfiltered) when provided so that courts
    // with only privilege-time slots are still considered "visible".  Fall back
    // to getSlots when no override is given.
    final headerSlots = getAllSlotsForTimeHeaders ?? getSlots;

    final filteredCourts = courts
        .where((court) => headerSlots(court).isNotEmpty)
        .toList();

    if (filteredCourts.isEmpty) return const SizedBox();

    // Build the time-header columns from the UNFILTERED slot list so that
    // privilege-time columns still appear; the card layer (getSlots) will
    // return nothing for those times and _buildCourtRow renders a blank cell.
    final allTimes = <String>{};
    for (var court in filteredCourts) {
      for (var slot in headerSlots(court)) {
        final time = slot.slot;
        if (time != null && time.isNotEmpty) {
          allTimes.add(time);
        }
      }
    }
    final sortedTimes = allTimes.toList()..sort();

    // Helper to check if a slot is selected through ANY bundle
    final selectedBundlesMap = bundles != null
        ? _flattenBundles(bundles!)
        : <String, bool>{};

    final selectedTimesSet = <String>{};
    if (bundles != null) {
      for (var courtBundles in bundles!.values) {
        for (var bundle in courtBundles) {
          if (bundle.isSelected) {
            selectedTimesSet.addAll(bundle.selectableSlotTimes);
          }
        }
      }
    }
    if (selectedSlots != null) {
      for (final entry in selectedSlots!.entries) {
        if (entry.value) {
          final underscoreIndex = entry.key.indexOf('_');
          if (underscoreIndex != -1 && underscoreIndex + 1 < entry.key.length) {
            selectedTimesSet.add(entry.key.substring(underscoreIndex + 1));
          }
        }
      }
    }

    return Opacity(
      opacity: isEnabled ? 1.0 : 0.5,
      child: AbsorbPointer(
        absorbing: !isEnabled,
        child: Container(
          margin: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          padding: EdgeInsets.all(12.r),
          decoration: BoxDecoration(
            color: isEnabled ? Colors.white : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: isEnabled ? Colors.grey.shade200 : Colors.grey.shade300,
            ),
            boxShadow: isEnabled
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              header,
              SizedBox(height: 16.h),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SlotTimeHeaderRow(
                      sortedTimes: sortedTimes,
                      selectedTime: selectedTime,
                      selectedTimesSet: selectedTimesSet,
                    ),
                    ...filteredCourts.map(
                      (court) => _buildCourtRow(
                        court,
                        sortedTimes,
                        filteredCourts.indexOf(court),
                        selectedBundlesMap,
                        hasSpecialDiscounts,
                        context,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Map<String, bool> _flattenBundles(Map<int, List<SlotBundleModel>> bundleMap) {
    final result = <String, bool>{};
    bundleMap.forEach((courtIndex, bundles) {
      for (var bundle in bundles) {
        if (bundle.isSelected) {
          result[bundle.uniqueKey] = true;
        }
      }
    });
    return result;
  }

  Widget _buildCourtRow(
    CourtModel court,
    List<String> sortedTimes,
    int courtIndex,
    Map<String, bool> selectedBundlesMap,
    bool hasSpecialDiscounts,
    BuildContext context,
  ) {
    final courtSlots = getSlots(court);
    final courtSlotsMap = <String, BookingSlotModel>{};
    for (final s in courtSlots) {
      if (s.slot != null) {
        courtSlotsMap[s.slot!] = s;
      }
    }

    final bool isCourtSelected =
        selectedCourt == '${AppStrings.courtLabel} ${court.courtNo}';
    final courtBundles = bundles?[courtIndex] ?? [];

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // The main row of slots - wrapped in padding to expand Stack height
        // This ensures bundle bars (positioned above/below) are within hit-test bounds
        Padding(
          padding: EdgeInsets.symmetric(vertical: 30.h),
          child: Row(
            children: [
              CourtRowLabel(
                courtNo: court.courtNo ?? courtIndex + 1,
                courtLabelStr:
                    (court.courtNo != null &&
                        court.courtNo!.toString().isNotEmpty &&
                        court.courtNo!.toString() != '0')
                    ? (int.tryParse(court.courtNo!.toString()) != null
                          ? '${AppStrings.courtLabel} ${court.courtNo}'
                          : court.courtNo!.toString().toTitleCase())
                    : ((court.courtName != null &&
                              court.courtName!.isNotEmpty &&
                              court.courtName != '0')
                          ? court.courtName!.toTitleCase()
                          : '${AppStrings.courtLabel} ${court.id ?? (courtIndex + 1)}'),
                width: 50,
                isSelected: isCourtSelected,
              ),
              ...sortedTimes.map((time) {
                final slot =
                    courtSlotsMap[time] ??
                    BookingSlotModel(
                      slot: '',
                      status: -1,
                      price: 0,
                      discount: 0,
                      discountedPrice: 0,
                    );

                if ((slot.slot ?? '').isEmpty) {
                  // Show a privilege-slot placeholder when this time belongs to
                  // the court's privilege window; otherwise show a blank cell.
                  final isPrivilege =
                      isPrivilegeSlot?.call(court, time) ?? false;
                  if (isPrivilege) {
                    return SizedBox(
                      width: 100.w,
                      child: Center(child: _buildPrivilegeSlotPlaceholder()),
                    );
                  }
                  return SizedBox(width: 100.w);
                }

                // Determine if this specific slot is selected individually or via ANY active bundle
                final slotKey = '${court.courtNo}_$time';
                bool isSlotSelected = selectedSlots?[slotKey] == true;

                if (!isSlotSelected) {
                  for (var bundle in courtBundles) {
                    if (bundle.isSelected &&
                        bundle.selectableSlotTimes.contains(time)) {
                      isSlotSelected = true;
                      break;
                    }
                  }
                }

                return SizedBox(
                  width: 100.w,
                  child: buildSlotCard(court, slot, time, isSlotSelected),
                );
              }),
            ],
          ),
        ),

        // Bundle Bars
        if (courtBundles.isNotEmpty)
          ...courtBundles.map((bundle) {
            final startIndex = sortedTimes.indexOf(bundle.startSlot);
            if (startIndex == -1) return const SizedBox();

            // Slot Row has vertical: 30.h padding, so:
            //   Top bar → 7.h (just above the padded row start at 30.h)
            //   Bottom bar → 105.h (clears 30.h bottom padding + 70.h card + 5.h gap)
            return Positioned(
              top: bundle.isBottom ? 105.h : 7.h,
              left: 54.w + (startIndex * 100.w),
              width: (bundle.numSlots * 100.w) - 8.w,
              child: _buildBundleBar(court, bundle, hasSpecialDiscounts),
            );
          }),
      ],
    );
  }

  /// A placeholder card shown in the General Slot grid for times that are
  /// reserved as Privilege Slots. It visually indicates the slot is reserved
  /// without being selectable.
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

  Widget _buildBundleBar(
    CourtModel court,
    SlotBundleModel bundle,
    bool hasSpecialDiscounts,
  ) {
    final orig1 =
        bundle.firstSlot?.originalDiscount ?? bundle.firstSlot?.discount ?? 0;
    final orig2 =
        bundle.secondSlot?.originalDiscount ?? bundle.secondSlot?.discount ?? 0;
    final displayBundleDiscount = bundle.discount > 0
        ? bundle.discount
        : (orig1 + orig2) / 2;
    final bool showBundleDiscountStripe = displayBundleDiscount > 0;
    final num displayBundleDiscountedPrice = bundle.discount > 0
        ? bundle.discountedPrice
        : bundle.price * (1.0 - (displayBundleDiscount / 100.0));
    final bool isBothNotAvailable = bundle.isBothNotAvailable;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: (!isEnabled || isBothNotAvailable || onBundleTap == null)
          ? null
          : () => onBundleTap!(court, bundle),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: bundle.isSelected ? 0.3 : 0.1,
              ),
              blurRadius: bundle.isSelected ? 6 : 4,
              offset: Offset(0, bundle.isSelected ? 3 : 2),
            ),
          ],
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 20.h,
          padding: EdgeInsets.symmetric(horizontal: 4.w),
          decoration: BoxDecoration(
            color: isBothNotAvailable
                ? Colors.grey.shade400
                : (bundle.isSelected
                      ? const Color(0xFF007BFF)
                      : const Color(0xFF007BFF).withValues(alpha: 0.7)),
            borderRadius: BorderRadius.circular(10.r),
            border: bundle.isSelected
                ? Border.all(color: Colors.white, width: 2.w)
                : Border.all(
                    color: Colors.white.withValues(alpha: 0.5),
                    width: 1.w,
                  ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (bundle.isSelected) ...[
                Icon(Icons.check_circle, color: Colors.white, size: 10.sp),
                SizedBox(width: 4.w),
              ],
              Text(
                currency ?? AppStrings.usd,
                style: GoogleFonts.poppins(
                  fontSize: 8.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 2.w),
              Text(
                bundle.price.toInt().toString(),
                style: GoogleFonts.poppins(
                  fontSize: 8.sp,
                  fontWeight: FontWeight.bold,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: Colors.black,
                  decorationThickness: 2.5,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 4.w),
              Text(
                displayBundleDiscountedPrice % 1 == 0
                    ? displayBundleDiscountedPrice.toInt().toString()
                    : displayBundleDiscountedPrice.toStringAsFixed(1),
                style: GoogleFonts.poppins(
                  fontSize: 8.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 4.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4.r),
                ),
                child: Text(
                  '${displayBundleDiscount.toStringAsFixed(0)}% Off',
                  style: GoogleFonts.poppins(
                    fontSize: 7.sp,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF007BFF),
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
