import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/bookings/models/booking_checkout_details_response_model.dart';
import 'package:smart_sports/bookings/models/full_slots_response_model.dart';
import 'package:smart_sports/bookings/providers/booking_provider.dart';
import 'package:smart_sports/bookings/screens/booking_management_screen.dart';
import 'package:smart_sports/bookings/screens/un_used_screens/payment_method_screen.dart';
import 'package:smart_sports/bookings/services/reservation_timer_manager.dart';
import 'package:smart_sports/core/exceptions/api_exception.dart';
import 'package:smart_sports/core/services/storage_service.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/main.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/payment_calculation_card.dart';

import '../../../role_specific/common/role_router.dart';

class PaymentDetailsScreen extends ConsumerStatefulWidget {
  final String selectedClub;
  final String selectedSport;
  final String selectedArea;
  final DateTime? selectedDate;
  final RangeValues distanceRange;
  final UserRole? role;
  final Map<String, dynamic>? bookingRequestData;
  final int? bookingId;
  final bool isFromBookingManagement;

  const PaymentDetailsScreen({
    super.key,
    this.selectedClub = '',
    this.selectedSport = '',
    this.selectedArea = '',
    this.selectedDate,
    this.distanceRange = const RangeValues(0, 100),
    this.role,
    this.bookingRequestData,
    this.bookingId,
    this.isFromBookingManagement = false,
  });

  @override
  ConsumerState<PaymentDetailsScreen> createState() =>
      _PaymentDetailsScreenState();
}

class _PaymentDetailsScreenState extends ConsumerState<PaymentDetailsScreen> {
  List<bool> selectedBookings = [];
  List<Map<String, dynamic>> dynamicBookings = [];
  bool _isPaying = false;
  bool _isCancelling = false;
  bool _isLoading = true;
  String? _branchCurrency;
  double? _exchangeRate;
  String? _applicableCurrency;
  double? _apiReferralPercent;
  double? _apiReferralAmount;
  double? _apiTaxPercent;
  double? _apiTaxAmount;
  int? _createdBookingId;
  bool _hasOnlyWaitingSlots = false;
  String? _waitingSlotsMessage;
  Map<String, dynamic>? _apiBookingData;
  String? _clubName;

  String get _displayCurrency {
    if (_exchangeRate != null &&
        _exchangeRate != 1.0 &&
        _applicableCurrency != null &&
        _applicableCurrency!.trim().isNotEmpty) {
      return _applicableCurrency!.trim().toUpperCase();
    }
    return (_applicableCurrency ?? _branchCurrency ?? 'USD')
        .trim()
        .toUpperCase();
  }

  @override
  void initState() {
    super.initState();
    debugPrint(
      'PaymentDetailsScreen received bookingRequestData: ${widget.bookingRequestData}',
    );
    // dynamicBookings = _parseBookingsFromPayload();
    // int totalItems = 0;
    // for (var b in dynamicBookings) {
    //   totalItems += (b['items'] as List).length;
    // }
    // selectedBookings = List.filled(totalItems, true);

    _fetchBookingDetails();
  }

  Future<void> _fetchExchangeRate(String branchCurr, String userCurr) async {
    final bCurr = branchCurr.trim().toUpperCase();
    final uCurr = userCurr.trim().toUpperCase();
    if (bCurr == uCurr) {
      _exchangeRate = 1.0;
      return;
    }
    try {
      final url = 'https://api.exchangerate-api.com/v4/latest/$bCurr';
      debugPrint('=== Exchange Rate API Call ===');
      debugPrint(
        'URL: $url (Branch Currency: $bCurr -> User Currency: $uCurr)',
      );

      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 3));

      debugPrint('Status Code: ${response.statusCode}');
      debugPrint('Response Body: ${response.body}');
      debugPrint('==============================');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final rates = data['rates'] as Map<String, dynamic>?;
        if (rates != null) {
          final rateVal = rates[uCurr];
          if (rateVal != null && mounted) {
            setState(() {
              _exchangeRate = (rateVal as num).toDouble();
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching exchange rate: $e');
    }
  }

  Future<void> _fetchBookingDetails() async {
    final signInResponse = ref.read(signInResponseProvider);
    _applicableCurrency = signInResponse?.user.applicableCurrency ?? 'USD';

    if (widget.bookingId == null) {
      final payload = widget.bookingRequestData;
      if (payload != null) {
        _branchCurrency ??=
            payload['branch_currency']?.toString() ??
            payload['currency']?.toString();
      }
      if (_branchCurrency != null &&
          _applicableCurrency != null &&
          _branchCurrency!.trim().toLowerCase() !=
              _applicableCurrency!.trim().toLowerCase()) {
        await _fetchExchangeRate(_branchCurrency!, _applicableCurrency!);
      }
      dynamicBookings = _parseBookingsFromPayload();
      int totalItems = 0;
      for (var b in dynamicBookings) {
        totalItems += (b['items'] as List).length;
      }
      selectedBookings = List.filled(totalItems, true);
      if (dynamicBookings.isNotEmpty) {
        final allItemsWaiting = dynamicBookings.every((group) {
          final items = group['items'] as List<Map<String, dynamic>>? ?? [];
          return items.isNotEmpty &&
              items.every((item) => item['isWaiting'] == true);
        });
        if (allItemsWaiting) {
          _hasOnlyWaitingSlots = true;
          _waitingSlotsMessage ??=
              'once the waiting is clear then you can pay for waitlisted slots';
        }
      }
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      final responseData = await ref
          .read(bookingRepositoryProvider)
          .getBookingCheckoutDetails(widget.bookingId.toString());

      debugPrint('=== API Booking Checkout Details Response: ===');
      debugPrint(json.encode(responseData));
      debugPrint('==============================================');

      final Map<String, dynamic> data = responseData['data'] ?? responseData;
      _apiBookingData = data;
      if (data['club'] != null) {
        if (data['club']['currency'] != null) {
          _branchCurrency = data['club']['currency'].toString();
        }
        if (data['club']['name'] != null) {
          _clubName = data['club']['name'].toString();
        }
      }
      _branchCurrency ??=
          widget.bookingRequestData?['branch_currency']?.toString() ??
          widget.bookingRequestData?['currency']?.toString();

      // Parse bookings immediately so the screen is ready without waiting
      _parseBookingsFromApiResponse(responseData);

      // Fetch exchange rate with a 3-second timeout so UI is never blocked indefinitely
      if (_branchCurrency != null &&
          _applicableCurrency != null &&
          _branchCurrency!.trim().toLowerCase() !=
              _applicableCurrency!.trim().toLowerCase()) {
        await _fetchExchangeRate(_branchCurrency!, _applicableCurrency!);
        if (_exchangeRate != null) {
          _parseBookingsFromApiResponse(responseData);
        }
      }
    } catch (e) {
      debugPrint('Error fetching booking details: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _parseBookingsFromApiResponse(Map<String, dynamic> responsePayload) {
    final Map<String, dynamic> data =
        responsePayload['data'] is Map<String, dynamic>
        ? responsePayload['data'] as Map<String, dynamic>
        : responsePayload;
    _apiBookingData = data;

    final checkoutResponse = BookingCheckoutDetailsResponse.fromJson(
      responsePayload,
    );
    final model = checkoutResponse.data;

    final rawWaitingMsg = data['waiting_slots_message']?.toString();
    if (rawWaitingMsg != null && rawWaitingMsg.trim().isNotEmpty) {
      _waitingSlotsMessage = rawWaitingMsg.trim();
    } else if (model?.waitingSlotsMessage != null &&
        model!.waitingSlotsMessage!.trim().isNotEmpty) {
      _waitingSlotsMessage = model.waitingSlotsMessage!.trim();
    }

    final rawHasWaitingSlots = data['has_waiting_slots'];
    final bool hasWaitingFlag =
        model?.hasWaitingSlots ??
        (rawHasWaitingSlots == true ||
            rawHasWaitingSlots == 1 ||
            rawHasWaitingSlots == 'true' ||
            rawHasWaitingSlots == '1');

    if (data['discount_for_referral_in_percent'] != null) {
      _apiReferralPercent = double.tryParse(
        data['discount_for_referral_in_percent'].toString(),
      );
    } else if (model != null) {
      _apiReferralPercent = model.referralPercentValue;
    }

    if (data['discount_for_referral'] != null) {
      _apiReferralAmount = double.tryParse(
        data['discount_for_referral'].toString(),
      );
    } else if (model != null) {
      _apiReferralAmount = model.referralAmountValue;
    }

    if (data['japan_consumption_tax_in_percent'] != null) {
      _apiTaxPercent = double.tryParse(
        data['japan_consumption_tax_in_percent'].toString(),
      );
    } else if (model != null) {
      _apiTaxPercent = model.taxPercentValue;
    }

    if (data['japan_consumption_tax'] != null) {
      _apiTaxAmount = double.tryParse(data['japan_consumption_tax'].toString());
    } else if (model != null) {
      _apiTaxAmount = model.taxAmountValue;
    }

    if (model?.club != null) {
      _branchCurrency = model!.club!.currency;
      _clubName = model.club!.name;
    } else if (data['club'] is Map) {
      if (data['club']['currency'] != null) {
        _branchCurrency = data['club']['currency'].toString();
      }
      if (data['club']['name'] != null) {
        _clubName = data['club']['name'].toString();
      }
    }

    final rateMultiplier = _exchangeRate ?? 1.0;
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    bool hasAnyWaitingSlots = hasWaitingFlag;
    bool hasAnyRegularSlots = false;

    final multiSlots = model?.multiSlots ?? [];
    final hasMultiSlots =
        multiSlots.isNotEmpty ||
        (data['multi_slots'] is List &&
            (data['multi_slots'] as List).isNotEmpty);
    if (hasMultiSlots) {
      hasAnyRegularSlots = true;
    }

    // 1. Process Regular / Available Courts
    final courtModels = model?.courts ?? [];
    for (final court in courtModels) {
      hasAnyRegularSlots = true;
      final totalCourtSlots = court.computedSlotsCount;
      final courtTotalAmt = court.effectiveAmount * rateMultiplier;
      final perSlotAmt = court.effectivePerSlotAmt * rateMultiplier;
      final discountPercent = court.effectiveDiscount;
      final discountAmt = court.effectiveDiscountAmount * rateMultiplier;

      final normalizedSlots = court.normalizedDateSlots;
      for (final dateSlot in normalizedSlots) {
        final dateStr = dateSlot.date.isNotEmpty
            ? dateSlot.date
            : (court.date ??
                  (widget.selectedDate != null
                      ? DateFormat(
                          'EEEE MMMM dd, yyyy',
                        ).format(widget.selectedDate!)
                      : 'Booking Date'));
        if (!grouped.containsKey(dateStr)) {
          grouped[dateStr] = [];
        }
        final dateSlotsCount = dateSlot.slots.length;
        final itemTotal = (totalCourtSlots > 0 && courtTotalAmt > 0)
            ? (dateSlotsCount / totalCourtSlots) * courtTotalAmt
            : (perSlotAmt * (dateSlotsCount > 0 ? dateSlotsCount : 1));
        final itemPrice = dateSlotsCount > 0
            ? (itemTotal / dateSlotsCount)
            : (perSlotAmt > 0 ? perSlotAmt : itemTotal);
        final itemDiscountAmt = (totalCourtSlots > 0 && discountAmt > 0)
            ? (dateSlotsCount / totalCourtSlots) * discountAmt
            : 0.0;

        grouped[dateStr]!.add({
          'court_id': court.courtId,
          'court_no': court.effectiveCourtNo,
          'name': court.displayName,
          'price': itemPrice,
          'slots': dateSlotsCount > 0 ? dateSlotsCount : totalCourtSlots,
          'slot_times': dateSlot.slots,
          'total': itemTotal,
          'discount': discountPercent,
          'discount_amt': itemDiscountAmt,
          'isWaiting': false,
          'is_privilege': court.isPrivilege,
        });
      }
    }

    // 2. Process Waiting Slots
    final waitingCourtModels = model?.waitingSlots ?? [];
    if (waitingCourtModels.isNotEmpty) {
      hasAnyWaitingSlots = true;
    }
    for (final court in waitingCourtModels) {
      final totalCourtSlots = court.computedSlotsCount;
      final courtTotalAmt = court.effectiveAmount * rateMultiplier;
      final perSlotAmt = court.effectivePerSlotAmt * rateMultiplier;
      final discountPercent = court.effectiveDiscount;
      final discountAmt = court.effectiveDiscountAmount * rateMultiplier;

      final normalizedSlots = court.normalizedDateSlots;
      for (final dateSlot in normalizedSlots) {
        final dateStr = dateSlot.date.isNotEmpty
            ? dateSlot.date
            : (court.date ??
                  (widget.selectedDate != null
                      ? DateFormat(
                          'EEEE MMMM dd, yyyy',
                        ).format(widget.selectedDate!)
                      : 'Booking Date'));
        if (!grouped.containsKey(dateStr)) {
          grouped[dateStr] = [];
        }
        final dateSlotsCount = dateSlot.slots.length;
        final itemTotal = (totalCourtSlots > 0 && courtTotalAmt > 0)
            ? (dateSlotsCount / totalCourtSlots) * courtTotalAmt
            : (perSlotAmt * (dateSlotsCount > 0 ? dateSlotsCount : 1));
        final itemPrice = dateSlotsCount > 0
            ? (itemTotal / dateSlotsCount)
            : (perSlotAmt > 0 ? perSlotAmt : itemTotal);
        final itemDiscountAmt = (totalCourtSlots > 0 && discountAmt > 0)
            ? (dateSlotsCount / totalCourtSlots) * discountAmt
            : 0.0;

        grouped[dateStr]!.add({
          'court_id': court.courtId,
          'court_no': court.effectiveCourtNo,
          'name': court.displayName,
          'price': itemPrice,
          'slots': dateSlotsCount > 0 ? dateSlotsCount : totalCourtSlots,
          'slot_times': dateSlot.slots,
          'total': itemTotal,
          'discount': discountPercent,
          'discount_amt': itemDiscountAmt,
          'isWaiting': true,
          'is_privilege': court.isPrivilege,
        });
      }
    }

    // 3. Process Coaches
    final coachModels = model?.coaches ?? [];
    for (final coach in coachModels) {
      hasAnyRegularSlots = true;
      final thirtyMinRate =
          (coach.thirtyMinSessionRate ?? coach.sessionRate ?? 0.0) *
          rateMultiplier;
      final firstDate = grouped.keys.isNotEmpty
          ? grouped.keys.first
          : DateFormat('yyyy-MM-dd').format(DateTime.now());
      if (!grouped.containsKey(firstDate)) {
        grouped[firstDate] = [];
      }
      grouped[firstDate]!.add({
        'name': coach.coachName ?? 'Coach',
        'email': '',
        'imageUrl': coach.companyLogoUrl,
        'price': thirtyMinRate,
        'slots': 1,
        'total': thirtyMinRate,
        'discount_amt': 0.0,
        'discount': 0.0,
        'isWaiting': false,
      });
    }

    // 4. Backwards-compatibility fallback if courts had nested selected_slots/waiting_slots
    if (grouped.isEmpty && data['courts'] is List) {
      final legacyCourts = data['courts'] as List;
      for (final courtGroup in legacyCourts) {
        if (courtGroup is! Map) continue;
        final rawDate = courtGroup['date'] ?? '';
        final coaches = courtGroup['coaches'] as List? ?? [];
        final selectedSlots =
            courtGroup['selected_slots'] as List? ??
            courtGroup['available_slots'] as List? ??
            [];
        final waitingSlots =
            courtGroup['waiting_slots'] as List? ??
            courtGroup['waiting_slotes'] as List? ??
            [];

        if (waitingSlots.isNotEmpty) hasAnyWaitingSlots = true;
        if (selectedSlots.isNotEmpty || coaches.isNotEmpty) {
          hasAnyRegularSlots = true;
        }

        String formattedDate = rawDate.toString();
        if (!grouped.containsKey(formattedDate)) {
          grouped[formattedDate] = [];
        }

        for (final slotData in selectedSlots) {
          final courtId = slotData['court_id'] ?? 0;
          final courtNo = slotData['court_no'] ?? courtId;
          final perSlotAmt =
              (double.tryParse(slotData['per_slot_amt']?.toString() ?? '0') ??
                  0.0) *
              rateMultiplier;
          final slotsCount = (slotData['slots'] as List?)?.length ?? 1;
          final rawAmount = double.tryParse(
            slotData['amount']?.toString() ?? '0',
          );
          final totalAmt =
              (rawAmount != null && rawAmount > 0
                  ? rawAmount
                  : perSlotAmt *
                        ((slotData['total_slots'] as num?)?.toDouble() ??
                            slotsCount.toDouble())) *
              rateMultiplier;
          final discountPercent =
              double.tryParse(slotData['discount']?.toString() ?? '0') ?? 0.0;
          final discountedPriceAmt =
              (double.tryParse(
                    slotData['discount_amount']?.toString() ?? '0',
                  ) ??
                  0.0) *
              rateMultiplier;
          final discountAmt = discountPercent > 0
              ? (totalAmt - discountedPriceAmt)
              : 0.0;

          grouped[formattedDate]!.add({
            'name': 'Court $courtNo',
            'price': perSlotAmt,
            'slots': slotsCount,
            'total': totalAmt,
            'discount': discountPercent,
            'discount_amt': discountAmt,
            'isWaiting': false,
          });
        }

        for (final slotData in waitingSlots) {
          final courtId = slotData['court_id'] ?? 0;
          final courtNo = slotData['court_no'] ?? courtId;
          final perSlotAmt =
              (double.tryParse(slotData['per_slot_amt']?.toString() ?? '0') ??
                  0.0) *
              rateMultiplier;
          final slotsCount = (slotData['slots'] as List?)?.length ?? 1;
          final rawAmountW = double.tryParse(
            slotData['amount']?.toString() ?? '0',
          );
          final totalAmt =
              (rawAmountW != null && rawAmountW > 0
                  ? rawAmountW
                  : perSlotAmt *
                        ((slotData['total_slots'] as num?)?.toDouble() ??
                            slotsCount.toDouble())) *
              rateMultiplier;
          final discountPercent =
              double.tryParse(slotData['discount']?.toString() ?? '0') ?? 0.0;
          final discountedPriceAmtW =
              (double.tryParse(
                    slotData['discount_amount']?.toString() ?? '0',
                  ) ??
                  0.0) *
              rateMultiplier;
          final discountAmt = discountPercent > 0
              ? (totalAmt - discountedPriceAmtW)
              : 0.0;

          grouped[formattedDate]!.add({
            'name': 'Court $courtNo',
            'price': perSlotAmt,
            'slots': slotsCount,
            'total': totalAmt,
            'discount': discountPercent,
            'discount_amt': discountAmt,
            'isWaiting': true,
          });
        }
      }
    }

    final List<Map<String, dynamic>> result = [];
    int globalIndex = 0;
    grouped.forEach((date, items) {
      final List<Map<String, dynamic>> itemsWithIndex = [];
      for (var item in items) {
        itemsWithIndex.add({...item, 'globalIndex': globalIndex++});
      }
      result.add({'date': date, 'items': itemsWithIndex});
    });

    dynamicBookings = result;
    if (globalIndex == 0 && hasMultiSlots) {
      selectedBookings = [true];
    } else {
      selectedBookings = List.filled(globalIndex, true);
    }

    final bool allItemsAreWaiting =
        dynamicBookings.isNotEmpty &&
        dynamicBookings.every((group) {
          final items = group['items'] as List<Map<String, dynamic>>? ?? [];
          return items.isNotEmpty &&
              items.every((item) => item['isWaiting'] == true);
        });

    if ((hasAnyWaitingSlots ||
            hasWaitingFlag ||
            _waitingSlotsMessage != null) &&
        !hasAnyRegularSlots &&
        !hasMultiSlots) {
      _hasOnlyWaitingSlots = true;
    } else if (allItemsAreWaiting) {
      _hasOnlyWaitingSlots = true;
    } else {
      _hasOnlyWaitingSlots = false;
    }
    debugPrint(
      '=== [PaymentDetailsScreen] _hasOnlyWaitingSlots: $_hasOnlyWaitingSlots, message: $_waitingSlotsMessage, dynamicBookings count: ${dynamicBookings.length} ===',
    );
  }

  List<Map<String, dynamic>> _parseBookingsFromPayload() {
    final payload = widget.bookingRequestData;
    if (payload == null || payload.isEmpty) {
      return [];
    }

    final List<dynamic> slotsList = [];
    final rawSlots = payload['selected_slotes'];
    if (rawSlots is List) {
      slotsList.addAll(
        rawSlots.map(
          (s) => s is Map
              ? {...s, 'isWaiting': s['isWaiting'] ?? s['is_waiting'] ?? false}
              : s,
        ),
      );
    } else if (rawSlots is Map) {
      if (rawSlots['available'] is List) {
        for (var s in rawSlots['available']) {
          if (s is Map) {
            slotsList.add({
              ...s,
              'isWaiting': s['isWaiting'] ?? s['is_waiting'] ?? false,
            });
          }
        }
      }
      if (rawSlots['waiting'] is List) {
        for (var s in rawSlots['waiting']) {
          if (s is Map) {
            slotsList.add({
              ...s,
              'isWaiting': s['isWaiting'] ?? s['is_waiting'] ?? true,
            });
          }
        }
      }
    }

    final rawWaitingSlots = payload['waiting_slotes'];
    if (rawWaitingSlots is List) {
      for (var s in rawWaitingSlots) {
        if (s is Map) {
          slotsList.add({...s, 'isWaiting': true});
        }
      }
    }

    // Determine if it is multiple slot / recurring flow
    final isMultipleSlot =
        payload['is_multiple_slot'] == 1 || payload['is_multiple_slot'] == '1';

    final isMultipleRepeatedSlot =
        payload['is_multiple_repeated_slot'] == 1 ||
        payload['is_multiple_repeated_slot'] == '1';

    // Group slots by date
    final Map<String, List<Map<String, dynamic>>> grouped = {};

    if (isMultipleRepeatedSlot) {
      const formattedDate = "Repeated Slots";
      grouped[formattedDate] = [];

      for (var slot in slotsList) {
        if (slot is! Map) continue;
        final courtId = slot['court_id'] ?? 0;
        final courtNo = slot['court_no'] ?? courtId;
        final rateMultiplier = _exchangeRate ?? 1.0;
        final rawPrice = (slot['per_slot_amt'] ?? slot['price'] ?? 0) as num;
        final price = rawPrice * rateMultiplier;
        final slotsCount = (slot['no_slots'] ?? slot['slots'] ?? 1) as num;
        final rawTotal =
            (slot['total_amt'] ?? slot['total'] ?? (rawPrice * slotsCount))
                as num;
        final total = rawTotal * rateMultiplier;
        final discountAmt =
            ((slot['discount_amt'] ?? 0.0) as num) * rateMultiplier;
        final discountPercent = (slot['discount'] ?? 0.0) as num;

        grouped[formattedDate]!.add({
          'name': 'Court $courtNo',
          'price': price,
          'slots': slotsCount.toInt(),
          'total': total,
          'discount': discountPercent.toDouble(),
          'discount_amt': discountAmt.toDouble(),
          'isWaiting': slot['isWaiting'] ?? false,
        });
      }
    } else if (isMultipleSlot) {
      final slotType = payload['slot_type']?.toString().toLowerCase();
      final monthType = payload['month_type']?.toString();
      final List<DateTime> targetDates = [];

      DateTime? parseMonthStr(String? dateStr, {bool isEnd = false}) {
        if (dateStr == null || dateStr.isEmpty) return null;
        final parts = dateStr.split('-');
        if (parts.length == 2) {
          final year = int.tryParse(parts[0]);
          final month = int.tryParse(parts[1]);
          if (year != null && month != null) {
            if (isEnd) {
              return DateTime(year, month + 1, 0);
            } else {
              return DateTime(year, month, 1);
            }
          }
        }
        try {
          return DateTime.parse(dateStr);
        } catch (_) {
          return null;
        }
      }

      if (slotType == 'every month') {
        if (monthType == 'fixed_dates') {
          if (payload['fixed_dates'] is List) {
            for (final dateStr in payload['fixed_dates']) {
              try {
                targetDates.add(DateTime.parse(dateStr.toString()));
              } catch (_) {}
            }
          }
        } else if (monthType == 'fixed_days_of_weeks' ||
            payload['fixed_weeks'] != null) {
          final startMonth = parseMonthStr(payload['start_date']?.toString());
          final endMonth = parseMonthStr(
            payload['end_date']?.toString(),
            isEnd: true,
          );

          if (startMonth != null &&
              endMonth != null &&
              payload['fixed_weeks'] is Map) {
            final fixedWeeks = payload['fixed_weeks'] as Map;
            DateTime currentMonth = DateTime(
              startMonth.year,
              startMonth.month,
              1,
            );
            final limitMonth = DateTime(endMonth.year, endMonth.month, 1);

            while (currentMonth.isBefore(limitMonth) ||
                currentMonth.isAtSameMomentAs(limitMonth)) {
              final year = currentMonth.year;
              final month = currentMonth.month;
              final lastDay = DateTime(year, month + 1, 0).day;
              final Map<int, int> weekdayCounts = {};

              for (int d = 1; d <= lastDay; d++) {
                final date = DateTime(year, month, d);
                final weekday = date.weekday;
                final dayNamesMap = {
                  1: 'monday',
                  2: 'tuesday',
                  3: 'wednesday',
                  4: 'thursday',
                  5: 'friday',
                  6: 'saturday',
                  7: 'sunday',
                };
                final dayName = dayNamesMap[weekday]!;
                weekdayCounts[weekday] = (weekdayCounts[weekday] ?? 0) + 1;
                final occIndex = weekdayCounts[weekday]!;

                final weekList =
                    fixedWeeks[occIndex.toString()] ??
                    fixedWeeks[occIndex] ??
                    fixedWeeks['week_$occIndex'] ??
                    fixedWeeks['week $occIndex'] ??
                    fixedWeeks['${occIndex}st Week'] ??
                    fixedWeeks['${occIndex}nd Week'] ??
                    fixedWeeks['${occIndex}rd Week'] ??
                    fixedWeeks['${occIndex}th Week'];

                bool isSelected = false;
                if (weekList is List) {
                  final lowerWeekList = weekList
                      .map((e) => e.toString().toLowerCase().trim())
                      .toList();
                  if (lowerWeekList.contains(dayName)) {
                    isSelected = true;
                  }
                }

                if (!isSelected && occIndex == 1) {
                  final prevMonthDate = DateTime(year, month - 1, 1);
                  final startMonthDate = DateTime(
                    startMonth.year,
                    startMonth.month,
                    1,
                  );
                  if (!prevMonthDate.isBefore(startMonthDate)) {
                    int prevOccs = 0;
                    final lastDayOfPrevMonth = DateTime(year, month, 0).day;
                    for (int pd = 1; pd <= lastDayOfPrevMonth; pd++) {
                      if (DateTime(year, month - 1, pd).weekday == weekday) {
                        prevOccs++;
                      }
                    }
                    if (prevOccs == 4) {
                      final prevWeek5List =
                          fixedWeeks['5'] ??
                          fixedWeeks[5] ??
                          fixedWeeks['week_5'] ??
                          fixedWeeks['week 5'] ??
                          fixedWeeks['5th Week'];
                      if (prevWeek5List is List) {
                        final lowerPrevWeek5List = prevWeek5List
                            .map((e) => e.toString().toLowerCase().trim())
                            .toList();
                        if (lowerPrevWeek5List.contains(dayName)) {
                          isSelected = true;
                        }
                      }
                    }
                  }
                }

                if (isSelected) {
                  if (!date.isBefore(startMonth) && !date.isAfter(endMonth)) {
                    targetDates.add(date);
                  }
                }
              }
              currentMonth = DateTime(year, month + 1, 1);
            }
          }
        }
      } else {
        DateTime start = widget.selectedDate ?? DateTime.now();
        if (payload['start_date'] != null) {
          try {
            start = DateTime.parse(payload['start_date'].toString());
          } catch (_) {}
        }
        DateTime end = start.add(const Duration(days: 7));
        if (payload['end_date'] != null) {
          try {
            end = DateTime.parse(payload['end_date'].toString());
          } catch (_) {}
        }

        List<String> days = [];
        if (payload['days'] is List) {
          days = (payload['days'] as List).map((e) => e.toString()).toList();
        }

        if (days.isEmpty) {
          days = [
            DateFormat('EEEE').format(widget.selectedDate ?? DateTime.now()),
          ];
        }

        for (int i = 0; i <= end.difference(start).inDays; i++) {
          final date = start.add(Duration(days: i));
          final dayName = DateFormat('EEEE').format(date).toLowerCase();
          if (days.map((d) => d.toLowerCase().trim()).contains(dayName)) {
            targetDates.add(date);
          }
        }
      }

      if (targetDates.isEmpty) {
        targetDates.add(widget.selectedDate ?? DateTime.now());
      }

      // Replicate the selected courts for each recurring date
      for (final date in targetDates) {
        final formattedDate = DateFormat('E, MMMM d ,y').format(date);
        if (!grouped.containsKey(formattedDate)) {
          grouped[formattedDate] = [];
        }

        for (var slot in slotsList) {
          if (slot is! Map) continue;
          final courtId = slot['court_id'] ?? 0;
          final courtNo = slot['court_no'] ?? courtId;
          final price = (slot['per_slot_amt'] ?? slot['price'] ?? 0) as num;
          final slotsCount = (slot['no_slots'] ?? slot['slots'] ?? 1) as num;
          final total =
              (slot['total_amt'] ?? slot['total'] ?? (price * slotsCount))
                  as num;
          final discountAmt = (slot['discount_amt'] ?? 0.0) as num;
          final discountPercent = (slot['discount'] ?? 0.0) as num;

          grouped[formattedDate]!.add({
            'name': 'Court $courtNo',
            'price': price.toInt(),
            'slots': slotsCount.toInt(),
            'total': total.toInt(),
            'discount': discountPercent.toDouble(),
            'discount_amt': discountAmt.toDouble(),
            'isWaiting': slot['isWaiting'] ?? false,
          });
        }
      }
    } else {
      // Single slot flow: each slot specifies its own date
      for (var slot in slotsList) {
        if (slot is! Map) continue;

        final rawDate =
            slot['slot_date'] ??
            slot['date'] ??
            DateFormat(
              'yyyy-MM-dd',
            ).format(widget.selectedDate ?? DateTime.now());
        String formattedDate = rawDate.toString();
        try {
          final parsedDate = DateTime.parse(rawDate.toString());
          formattedDate = DateFormat('E, MMMM d ,y').format(parsedDate);
        } catch (_) {}

        final courtId = slot['court_id'] ?? 0;
        final courtNo = slot['court_no'] ?? courtId;
        final rateMultiplier = _exchangeRate ?? 1.0;
        final rawPrice = (slot['per_slot_amt'] ?? slot['price'] ?? 0) as num;
        final price = rawPrice * rateMultiplier;
        final slotsCount = (slot['no_slots'] ?? slot['slots'] ?? 1) as num;
        final rawTotal =
            (slot['total_amt'] ?? slot['total'] ?? (rawPrice * slotsCount))
                as num;
        final total = rawTotal * rateMultiplier;
        final discountAmt =
            ((slot['discount_amt'] ?? 0.0) as num) * rateMultiplier;
        final discountPercent = (slot['discount'] ?? 0.0) as num;

        if (!grouped.containsKey(formattedDate)) {
          grouped[formattedDate] = [];
        }

        final courtName = 'Court $courtNo';
        final isWaiting = slot['isWaiting'] ?? slot['is_waiting'] ?? false;

        final existingItemIndex = grouped[formattedDate]!.indexWhere(
          (item) => item['name'] == courtName && item['isWaiting'] == isWaiting,
        );

        if (existingItemIndex != -1) {
          final existingItem = grouped[formattedDate]![existingItemIndex];
          final currentSlots = (existingItem['slots'] as num).toInt();
          final currentTotal = (existingItem['total'] as num).toDouble();
          final currentDiscountAmt = (existingItem['discount_amt'] as num)
              .toDouble();
          final currentDiscount = (existingItem['discount'] as num).toDouble();

          final newSlots = currentSlots + slotsCount.toInt();
          final newTotal = currentTotal + total.toDouble();
          final newDiscountAmt = currentDiscountAmt + discountAmt.toDouble();
          final newDiscount = newSlots > 0
              ? (currentDiscount * currentSlots +
                        discountPercent.toDouble() * slotsCount.toInt()) /
                    newSlots
              : 0.0;

          grouped[formattedDate]![existingItemIndex] = {
            ...existingItem,
            'slots': newSlots,
            'total': newTotal,
            'discount': newDiscount,
            'discount_amt': newDiscountAmt,
          };
        } else {
          grouped[formattedDate]!.add({
            'name': courtName,
            'price': price,
            'slots': slotsCount.toInt(),
            'total': total,
            'discount': discountPercent.toDouble(),
            'discount_amt': discountAmt.toDouble(),
            'isWaiting': isWaiting,
          });
        }
      }
    }

    final List<dynamic> selectedCoachesList = [];
    if (payload['selected_coaches'] is List) {
      selectedCoachesList.addAll(payload['selected_coaches']);
    }

    final noCoaches =
        int.tryParse(payload['no_coach_request']?.toString() ?? '0') ?? 0;
    final dates = grouped.keys.toList();
    if (dates.isNotEmpty) {
      if (selectedCoachesList.isNotEmpty) {
        for (final dateKey in dates) {
          int slotsCount = 1;
          final dateItems = grouped[dateKey] ?? [];
          if (dateItems.isNotEmpty) {
            slotsCount = dateItems.first['slots'] ?? 1;
          }

          for (final coach in selectedCoachesList) {
            if (coach is! Map) continue;
            final rateMultiplier = _exchangeRate ?? 1.0;
            final rawPrice = (coach['price'] ?? 0) as num;
            final price = rawPrice * rateMultiplier;
            final total = price * slotsCount;
            grouped[dateKey]!.add({
              'name': coach['name'] ?? 'Coach',
              'email': coach['email'] ?? '',
              'price': price,
              'slots': slotsCount.toInt(),
              'total': total,
              'discount_amt': 0.0,
            });
          }
        }
      } else if (noCoaches > 0) {
        for (int i = 0; i < noCoaches; i++) {
          final dateKey = dates[i % dates.length];
          int slotsCount = 1;
          final dateItems = grouped[dateKey] ?? [];
          if (dateItems.isNotEmpty) {
            slotsCount = dateItems.first['slots'] ?? 1;
          }

          grouped[dateKey]!.add({
            'name': 'Requested Coach',
            'email': '',
            'price': 0,
            'slots': slotsCount,
            'total': 0,
            'discount_amt': 0.0,
          });
        }
      }
    }

    final List<Map<String, dynamic>> result = [];
    int globalIndex = 0;
    grouped.forEach((date, items) {
      final List<Map<String, dynamic>> itemsWithIndex = [];
      for (var item in items) {
        itemsWithIndex.add({...item, 'globalIndex': globalIndex++});
      }
      result.add({'date': date, 'items': itemsWithIndex});
    });

    return result;
  }

  Map<String, double> _calculateAmounts() {
    final signInResponse = ref.read(signInResponseProvider);
    final hasSpecialDiscounts =
        signInResponse?.isServiceAccessible('special_discounts') ?? false;

    double netTotal = 0.0;
    double discountAmount = 0.0;
    double coachAmount = 0.0;
    for (var booking in dynamicBookings) {
      for (var item in booking['items']) {
        final gIndex = item['globalIndex'] as int;
        final isWaiting = item['isWaiting'] == true;
        if (!isWaiting &&
            gIndex < selectedBookings.length &&
            selectedBookings[gIndex]) {
          final total = (item['total'] as num).toDouble();
          netTotal += total;

          if (item.containsKey('email')) {
            // Coach items have 'email'
            coachAmount += total;
          }

          if (hasSpecialDiscounts) {
            discountAmount += (item['discount_amt'] as num? ?? 0.0).toDouble();
          }
        }
      }
    }

    // Fallback to API totals if netTotal is 0
    if (netTotal == 0.0) {
      final apiTotalBefore = double.tryParse(
        _apiBookingData?['booking_total_before_referral']?.toString() ?? '',
      );
      if (apiTotalBefore != null && apiTotalBefore > 0) {
        netTotal = apiTotalBefore * (_exchangeRate ?? 1.0);
      }
    }

    double discountReferral = 0.0;

    if (_apiBookingData != null ||
        _apiReferralPercent != null ||
        _apiReferralAmount != null) {
      // Use ONLY the referral discount from the API response
      if (_apiReferralPercent != null && _apiReferralPercent! > 0) {
        discountReferral = netTotal * (_apiReferralPercent! / 100.0);
      } else if (_apiReferralAmount != null) {
        discountReferral = _apiReferralAmount! * (_exchangeRate ?? 1.0);
      } else {
        final apiReferralAmt = double.tryParse(
          _apiBookingData?['discount_for_referral']?.toString() ?? '',
        );
        if (apiReferralAmt != null) {
          discountReferral = apiReferralAmt * (_exchangeRate ?? 1.0);
        }
      }
    } else {
      // Fallback only if this is a newly created booking request payload (no API booking data)
      final payload = widget.bookingRequestData;
      if (payload != null) {
        if (payload['discount_referral'] != null) {
          discountReferral =
              double.tryParse(payload['discount_referral'].toString()) ?? 0.0;
        } else if (payload['referral_discount'] != null) {
          discountReferral =
              double.tryParse(payload['referral_discount'].toString()) ?? 0.0;
        } else if (payload['discount_for_referral'] != null) {
          discountReferral =
              double.tryParse(payload['discount_for_referral'].toString()) ??
              0.0;
        }
      }
    }

    double taxPercent = 10.0;

    if (_apiTaxPercent != null) {
      taxPercent = _apiTaxPercent!;
    } else if (widget.bookingRequestData != null) {
      final payload = widget.bookingRequestData!;
      if (payload['consumption_tax_percent'] != null) {
        taxPercent =
            double.tryParse(payload['consumption_tax_percent'].toString()) ??
            10.0;
      } else if (payload['tax_percent'] != null) {
        taxPercent = double.tryParse(payload['tax_percent'].toString()) ?? 10.0;
      }
    }

    double grandTotal = netTotal - discountAmount - discountReferral;
    if (grandTotal < 0) grandTotal = 0;
    double tax =
        (_apiTaxAmount != null &&
            (_apiTaxPercent == null || _apiTaxPercent == 0))
        ? _apiTaxAmount! * (_exchangeRate ?? 1.0)
        : grandTotal * (taxPercent / 100.0);
    double totalIncludingTax = grandTotal + tax;

    if (totalIncludingTax == 0.0 && grandTotal == 0.0) {
      final apiTotalAfter = double.tryParse(
        _apiBookingData?['booking_total_after_referral']?.toString() ?? '',
      );
      if (apiTotalAfter != null && apiTotalAfter > 0) {
        grandTotal = apiTotalAfter * (_exchangeRate ?? 1.0);
        totalIncludingTax = grandTotal + tax;
      }
    }

    return {
      'netTotal': netTotal,
      'coachAmount': coachAmount,
      'discountAmount': discountAmount,
      'discountReferral': discountReferral,
      'grandTotal': grandTotal,
      'tax': tax,
      'taxPercent': taxPercent,
      'totalIncludingTax': totalIncludingTax,
    };
  }

  Future<bool> _onBackPress() async {
    if (_isCancelling || _isPaying) return false;

    if (widget.isFromBookingManagement) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => BookingManagementScreen(role: widget.role),
          ),
          (Route<dynamic> route) => route.isFirst,
        );
      }
      return false;
    }

    final bool? shouldPop = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
          ),
          backgroundColor: const Color(0xFFE5EFF6),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Cancel Booking?',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF27354F),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Are you sure you want to cancel this booking?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF27354F)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => Navigator.of(context).pop(false),
                        child: Text(
                          'No',
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF27354F),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF27354F),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => Navigator.of(context).pop(true),
                        child: Text(
                          'Yes',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (shouldPop == true) {
      setState(() {
        _isCancelling = true;
      });

      final int? bookingId = _createdBookingId ?? widget.bookingId;
      if (bookingId != null && bookingId > 0) {
        try {
          debugPrint(
            '=== [PaymentDetailsScreen] Calling cancelBooking API (POST: /bookings/$bookingId/cancel) ===',
          );
          await ref
              .read(bookingRepositoryProvider)
              .cancelBooking(bookingId.toString());
          debugPrint(
            '=== [PaymentDetailsScreen] Booking $bookingId cancelled successfully ===',
          );
        } catch (e) {
          debugPrint(
            '=== [PaymentDetailsScreen] Error calling cancelBooking API: $e ===',
          );
        }
      }

      final payload =
          widget.bookingRequestData ?? await _buildFinalBookingPayload();
      if (payload != null) {
        ReservationTimerManager().releaseReservation(
          payload,
          id: bookingId ?? 0,
        );
      }

      if (mounted) {
        scaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Text(
              'Booking cancelled successfully',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: const Color(0xFF27354F),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => BookingManagementScreen(role: widget.role),
          ),
          (Route<dynamic> route) => route.isFirst,
        );
      }
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final signInResponse = ref.watch(signInResponseProvider);
    final hasSpecialDiscounts =
        signInResponse?.isServiceAccessible('special_discounts') ?? false;

    final amounts = _calculateAmounts();

    return WillPopScope(
      onWillPop: _onBackPress,
      child: Scaffold(
        backgroundColor: const Color(0xFFE5EFF6),
        appBar: CustomAppBar(
          title: 'PAYMENT DETAILS',
          role: widget.role,
          backgroundColor: const Color(0xFFE5EFF6),
          onBackTap: () {
            _onBackPress();
          },
        ),
        body: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.only(
                            left: 16.0,
                            right: 16.0,
                            top: 24.0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Text(
                                  'Bookings',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10.0,
                                  vertical: 16.0,
                                ),
                                decoration: BoxDecoration(
                                  gradient: AppTheme.collapseArrowGradient,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.grey.shade400,
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.white.withOpacity(0.8),
                                      spreadRadius: 2,
                                      blurRadius: 5,
                                      offset: const Offset(-2, -2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _clubName ??
                                          (widget.selectedClub.isNotEmpty
                                              ? widget.selectedClub
                                              : 'Club'),
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _buildBookingsSection(),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Total Payments',
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _buildTotalPaymentsSection(
                                      amounts,
                                      hasSpecialDiscounts,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 12.0,
                      ),
                      child: _buildBottomButtons(),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  String _formatCourtName(String name) {
    if (name.toLowerCase().startsWith('court ')) {
      String courtNoStr = name.substring(6).trim();
      List<String> words = courtNoStr.split(' ');
      if (words.length > 1) {
        return 'Court ${words.first}..';
      }
    }
    return name;
  }

  Widget _buildBookingsSection() {
    final payload = widget.bookingRequestData;
    final multiSlots = _apiBookingData?['multi_slots'] as List?;
    final hasMultiSlots = multiSlots != null && multiSlots.isNotEmpty;
    final isMultipleRepeatedSlot =
        (payload != null &&
            (payload['is_multiple_repeated_slot'] == 1 ||
                payload['is_multiple_repeated_slot'] == '1')) ||
        hasMultiSlots;

    final hasWaiting = dynamicBookings.any(
      (b) => (b['items'] as List? ?? []).any((it) => it['isWaiting'] == true),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_waitingSlotsMessage != null &&
            _waitingSlotsMessage!.trim().isNotEmpty &&
            (hasWaiting || _hasOnlyWaitingSlots))
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3CD),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFFEEBA)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: Color(0xFF856404),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _waitingSlotsMessage!,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF856404),
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (isMultipleRepeatedSlot)
          _buildRepeatedSlotsSection()
        else
          _buildStandardBookingsList(),
      ],
    );
  }

  Widget _buildStandardBookingsList() {
    List<Widget> dateSections = [];

    for (var booking in dynamicBookings) {
      final List<dynamic> items = booking['items'] ?? [];
      final normalItems = items
          .where((item) => item['isWaiting'] != true)
          .toList();
      final waitingItems = items
          .where((item) => item['isWaiting'] == true)
          .toList();

      if (normalItems.isEmpty && waitingItems.isEmpty) continue;

      dateSections.add(_buildDateHeader(booking['date']));

      // Add normal items
      for (var item in normalItems) {
        final globalIndex = item['globalIndex'] as int;
        dateSections.add(_buildBookingItem(item, globalIndex));
      }

      // Add waiting items
      if (waitingItems.isNotEmpty) {
        dateSections.add(
          Padding(
            padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC3545),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'WAITING SLOTS (Not Charged Until Confirmed)',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFDC3545),
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        );

        for (var item in waitingItems) {
          dateSections.add(_buildWaitingBookingItem(item));
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: dateSections,
    );
  }

  Widget _buildWaitingBookingItem(Map<String, dynamic> item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: const Color(0xFFFEE8E6),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.access_time_filled,
              size: 14,
              color: Color(0xFFDC3545),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        _formatCourtName(item['name']),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  'Booked under waitlist',
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${(item['price'] is num) ? (item['price'] as num).toStringAsFixed(2) : item['price']} $_displayCurrency/Slot',
            style: GoogleFonts.poppins(
              fontSize: 9,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
          const SizedBox(width: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey.shade400, width: 1.5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Center(
                  child: Text(
                    '${item['slots']}',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Slots',
                style: GoogleFonts.poppins(
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$_displayCurrency 0',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              Text(
                'Not Charged',
                style: GoogleFonts.poppins(
                  fontSize: 7,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF28A745),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDateString(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '';
    try {
      final parsed = DateTime.parse(dateStr);
      return DateFormat('E, MMMM d, y').format(parsed);
    } catch (_) {}
    return dateStr;
  }

  String _formatTimeString(String? timeStr) {
    if (timeStr == null || timeStr.isEmpty) return '';
    try {
      final parts = timeStr.split(':');
      if (parts.isNotEmpty) {
        final hour = int.tryParse(parts[0]);
        final minute = parts.length > 1 ? int.tryParse(parts[1]) : 0;
        if (hour != null && minute != null) {
          final now = DateTime.now();
          final dt = DateTime(now.year, now.month, now.day, hour, minute);
          return DateFormat('hh:mm a').format(dt);
        }
      }
    } catch (_) {}
    return timeStr;
  }

  Widget _buildRepeatedSlotsSection() {
    final payload = widget.bookingRequestData ?? {};
    final multiSlots = _apiBookingData?['multi_slots'] as List?;

    final List<Map<String, dynamic>> slotsToRender = [];
    if (multiSlots != null && multiSlots.isNotEmpty) {
      for (var ms in multiSlots) {
        if (ms is Map) {
          slotsToRender.add(Map<String, dynamic>.from(ms));
        }
      }
    } else {
      slotsToRender.add(payload);
    }

    final List<Widget> children = [];
    for (int i = 0; i < slotsToRender.length; i++) {
      if (i > 0) children.add(const SizedBox(height: 12));
      children.add(_buildRepeatedSlotItemCard(slotsToRender[i]));
    }

    for (var booking in dynamicBookings) {
      final List<dynamic> items = booking['items'] ?? [];
      final normalItems = items
          .where((item) => item['isWaiting'] != true)
          .toList();
      final waitingItems = items
          .where((item) => item['isWaiting'] == true)
          .toList();

      if (normalItems.isEmpty && waitingItems.isEmpty) continue;

      children.add(_buildDateHeader(booking['date'] ?? ''));

      for (var item in normalItems) {
        children.add(_buildBookingItem(item, item['globalIndex'] as int));
        children.add(const SizedBox(height: 4));
      }

      if (waitingItems.isNotEmpty) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC3545),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'WAITING SLOTS (Not Charged Until Confirmed)',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFDC3545),
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        );
        for (var item in waitingItems) {
          children.add(_buildWaitingBookingItem(item));
          children.add(const SizedBox(height: 4));
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  Widget _buildRepeatedSlotItemCard(Map<String, dynamic> slotData) {
    final startDateStr = _formatDateString(slotData['start_date']?.toString());
    final endDateStr = _formatDateString(slotData['end_date']?.toString());
    final startTimeStr = _formatTimeString(slotData['start_time']?.toString());
    final endTimeStr = _formatTimeString(slotData['end_time']?.toString());
    final slotTypeStr = _formatSlotType(slotData['slot_type']?.toString());
    final slotDaysStr = _formatSlotDays(
      (slotData['slot_days'] ?? slotData['days'])?.toString(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _buildInfoBox('Start Date', startDateStr)),
            const SizedBox(width: 8),
            Expanded(child: _buildInfoBox('End Date', endDateStr)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _buildInfoBox('Start Time', startTimeStr)),
            const SizedBox(width: 8),
            Expanded(child: _buildInfoBox('End Time', endTimeStr)),
          ],
        ),
        if (slotTypeStr.isNotEmpty || slotDaysStr.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              if (slotTypeStr.isNotEmpty)
                Expanded(child: _buildInfoBox('Slot Type', slotTypeStr)),
              if (slotTypeStr.isNotEmpty && slotDaysStr.isNotEmpty)
                const SizedBox(width: 8),
              if (slotDaysStr.isNotEmpty)
                Expanded(child: _buildInfoBox('Days', slotDaysStr)),
            ],
          ),
        ],
      ],
    );
  }

  String _formatSlotType(String? slotType) {
    if (slotType == null || slotType.trim().isEmpty) return '';
    final lower = slotType.trim().toLowerCase();
    if (lower == 'everyday' || lower == 'every day') return 'Everyday';
    if (lower == 'everyweek' || lower == 'every week') return 'Every Week';
    if (lower == 'everymonth' || lower == 'every month') return 'Every Month';
    return lower
        .split(' ')
        .map((word) {
          if (word.isEmpty) return '';
          return word[0].toUpperCase() + word.substring(1);
        })
        .join(' ');
  }

  String _formatSlotDays(String? daysStr) {
    if (daysStr == null || daysStr.trim().isEmpty) return '';
    final days = daysStr.split(',').map((d) => d.trim().toLowerCase()).toList();

    if (days.length == 7 &&
        days.contains('sunday') &&
        days.contains('monday') &&
        days.contains('tuesday') &&
        days.contains('wednesday') &&
        days.contains('thursday') &&
        days.contains('friday') &&
        days.contains('saturday')) {
      return 'All Days (Mon - Sun)';
    }

    final dayNames = days
        .map((d) {
          if (d.isEmpty) return '';
          final cap = d[0].toUpperCase() + d.substring(1);
          if (cap.length > 3) {
            return cap.substring(0, 3);
          }
          return cap;
        })
        .join(', ');

    return dayNames;
  }

  Widget _buildInfoBox(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade800,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateHeader(String date) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        children: [
          Expanded(child: Divider(color: Colors.grey.shade600, thickness: 1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Text(
              date,
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          Expanded(child: Divider(color: Colors.grey.shade600, thickness: 1)),
        ],
      ),
    );
  }

  Widget _buildBookingItem(Map<String, dynamic> item, int globalIndex) {
    final signInResponse = ref.read(signInResponseProvider);
    final hasSpecialDiscounts =
        signInResponse?.isServiceAccessible('special_discounts') ?? false;

    final isSelected = selectedBookings[globalIndex];
    final isCoach = item['email'] != null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: Transform.scale(
                  scale: 0.85,
                  child: Checkbox(
                    value: isSelected,
                    onChanged: (val) {
                      setState(() {
                        selectedBookings[globalIndex] = val ?? false;
                      });
                    },
                    activeColor: Colors.black87,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(3),
                    ),
                    side: const BorderSide(color: Colors.black54, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (isCoach) ...[
                CircleAvatar(
                  radius: 10,
                  backgroundImage:
                      item['imageUrl'] != null &&
                          item['imageUrl'].toString().isNotEmpty
                      ? NetworkImage(item['imageUrl'])
                      : const NetworkImage(
                          'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=100&fit=crop&q=80',
                        ),
                  backgroundColor: Colors.grey.shade200,
                  child:
                      (item['imageUrl'] == null ||
                          item['imageUrl'].toString().isEmpty)
                      ? Text(
                          item['name'].isNotEmpty
                              ? item['name'][0].toUpperCase()
                              : 'C',
                          style: GoogleFonts.poppins(
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatCourtName(item['name']),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: isCoach ? 9 : 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    if (isCoach)
                      Text(
                        item['email'],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 6.5,
                          color: Colors.grey.shade600,
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                '${(item['price'] as num).toStringAsFixed(2)} $_displayCurrency/Slot',
                style: GoogleFonts.poppins(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(
                        color: Colors.grey.shade400,
                        width: 1.5,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Center(
                      child: Text(
                        '${item['slots']}',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Slots',
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Text(
                '$_displayCurrency ${(item['total'] as num).toStringAsFixed(2)}',
                textAlign: TextAlign.right,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),

          if (!isCoach &&
              item['discount'] != null &&
              (item['discount'] as num) > 0 &&
              hasSpecialDiscounts)
            Padding(
              padding: EdgeInsets.only(top: 2.h, left: 23.w),
              child: Text(
                '${(item['discount'] as num).toStringAsFixed(0)}% Off ($_displayCurrency -${(item['discount_amt'] as num).toStringAsFixed(2)})',
                style: GoogleFonts.poppins(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFD32F2F),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTotalPaymentsSection(
    Map<String, double> amounts,
    bool hasSpecialDiscounts,
  ) {
    return PaymentCalculationCard(
      netTotalAmount: amounts['netTotal'],
      discountAmount: amounts['discountAmount'],
      discountReferralAmount: amounts['discountReferral'],
      grandTotalAmount: amounts['grandTotal'],
      taxAmount: amounts['tax'],
      taxPercent: amounts['taxPercent'],
      totalIncludingTaxAmount: amounts['totalIncludingTax'],
      exchangeRate: _exchangeRate,
      originalCurrency: _branchCurrency ?? _displayCurrency,
      convertedCurrency: _displayCurrency,
    );
  }

  Widget _buildBottomButtons() {
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [Color(0xFFCBE1F0), Color(0xFF9FBAD1)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: (_isPaying || _isCancelling)
                    ? null
                    : () {
                        _onBackPress();
                      },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Center(
                    child: _isCancelling
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF2B3349),
                              ),
                            ),
                          )
                        : Text(
                            'Cancel',
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF2B3349),
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: const Color(0xFF2B3349),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: (_isPaying || _isCancelling) ? null : _handlePay,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Center(
                    child: _isPaying
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : Text(
                            _hasOnlyWaitingSlots ? 'Continue' : 'Pay',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<Map<String, dynamic>?> _buildFinalBookingPayload() async {
    final payload = widget.bookingRequestData;
    if (payload == null) return null;

    final finalPayload = Map<String, dynamic>.from(payload);

    final List<dynamic> rawSelectedSlots = [];
    final rawSlots = finalPayload['selected_slotes'];
    if (rawSlots is List) {
      rawSelectedSlots.addAll(rawSlots);
    } else if (rawSlots is Map) {
      if (rawSlots['available'] is List) {
        rawSelectedSlots.addAll(rawSlots['available']);
      }
      if (rawSlots['waiting'] is List) {
        rawSelectedSlots.addAll(rawSlots['waiting']);
      }
    }
    final List<Map<String, dynamic>> finalSlots = [];

    // Extract Dates
    final List<String> bookingDates = [];
    final dateRanges = finalPayload['date_ranges'] as List? ?? [];
    if (dateRanges.isNotEmpty) {
      for (final range in dateRanges) {
        if (range is! Map) continue;
        final startStr = range['start_date']?.toString();
        final endStr = range['end_date']?.toString();
        if (startStr != null && startStr.isNotEmpty) {
          if (endStr != null && endStr.isNotEmpty) {
            try {
              final startDt = DateTime.parse(startStr);
              final endDt = DateTime.parse(endStr);
              for (int i = 0; i <= endDt.difference(startDt).inDays; i++) {
                bookingDates.add(
                  DateFormat(
                    'yyyy-MM-dd',
                  ).format(startDt.add(Duration(days: i))),
                );
              }
            } catch (_) {
              bookingDates.add(startStr);
            }
          } else {
            bookingDates.add(startStr);
          }
        }
      }
    } else {
      bookingDates.add(
        DateFormat('yyyy-MM-dd').format(widget.selectedDate ?? DateTime.now()),
      );
    }

    final slotType = finalPayload['slot_type']?.toString();

    // 1. Check if we need to resolve slot times using fullSlotsDataProvider
    if (finalPayload['is_multiple_slot'] == 0 &&
        (slotType == 'full_day' ||
            slotType == 'full_week' ||
            slotType == 'full_month')) {
      final sportId =
          int.tryParse(finalPayload['sport_id']?.toString() ?? '') ?? 0;
      final branchId =
          int.tryParse(finalPayload['branch_id']?.toString() ?? '') ?? 0;
      final datesStr = finalPayload['_requestDatesStr']?.toString();
      final weeksStr = finalPayload['_requestWeeksStr']?.toString();
      final monthsStr = finalPayload['_requestMonthsStr']?.toString();

      debugPrint('=== Re-fetching Full Slots for API Payload resolving ===');
      debugPrint(
        'sportId=$sportId, branchId=$branchId, dates=$datesStr, weeks=$weeksStr, months=$monthsStr',
      );

      if (sportId > 0 && branchId > 0) {
        try {
          final slotsResponse = await ref.read(
            fullSlotsDataProvider((
              sportId: sportId,
              branchId: branchId,
              dates: datesStr,
              weeks: weeksStr,
              months: monthsStr,
            )).future,
          );

          for (final slot in rawSelectedSlots) {
            if (slot is! Map) continue;
            final courtId =
                int.tryParse(slot['court_id']?.toString() ?? '0') ?? 0;
            final isPrivilege =
                int.tryParse(slot['is_privilege']?.toString() ?? '0') ?? 0;
            final guestCount =
                int.tryParse(slot['no_guest_inviting']?.toString() ?? '0') ?? 0;
            final isWaitingVal =
                slot['isWaiting'] ?? slot['is_waiting'] ?? false;

            // Fetch and aggregate slot times for each day
            for (final dateStr in bookingDates) {
              final dayCategory = _getSelectedCategoryLocal(
                slotsResponse,
                dateStr,
                courtId,
                slotType ?? '',
              );
              final List<Map<String, String>> slotTimes = [];
              if (dayCategory?.slots != null) {
                for (final slotItem in dayCategory!.slots!) {
                  final slotTimeStr = slotItem.slotTime;
                  if (slotTimeStr != null && slotTimeStr.isNotEmpty) {
                    final bool isSlotAvailable =
                        slotItem.isAvailable == true &&
                        slotItem.isBooked != true &&
                        slotItem.isReserved != true;
                    if ((isWaitingVal && !isSlotAvailable) ||
                        (!isWaitingVal && isSlotAvailable)) {
                      slotTimes.add({
                        'slot_time': _formatSlotTimeRange(slotTimeStr),
                      });
                    }
                  }
                }
              }

              final price =
                  int.tryParse(slot['per_slot_amt']?.toString() ?? '0') ?? 0;
              int slotsCount = slotTimes.length;
              if (slotTimes.isEmpty && dayCategory != null) {
                final total = dayCategory.noOfSlots ?? 0;
                final available = dayCategory.availableNoOfSlots ?? 0;
                slotsCount = isWaitingVal ? (total - available) : available;
              }

              final total = price * slotsCount;
              final perSlotAmt = price;

              final discountPercent = dayCategory?.discount?.toDouble() ?? 0.0;
              final discountAmt = (total) * (discountPercent / 100.0);

              finalSlots.add({
                'is_privilege': isPrivilege,
                'court_id': courtId,
                'slot_date': dateStr,
                'slot_time': slotTimes,
                'no_slots': slotsCount,
                'per_slot_amt': perSlotAmt,
                'total_amt': total,
                'discount': discountPercent,
                'discount_amt': discountAmt,
                'no_guest_inviting': guestCount,
                'isWaiting': isWaitingVal,
                'is_waiting': isWaitingVal,
              });
            }
          }
        } catch (e) {
          debugPrint('Error re-fetching full slots provider: $e');
        }
      }
    }

    // 2. If it's single slot or multiple slots, we map directly from rawSelectedSlots
    if (finalSlots.isEmpty) {
      if (rawSlots is Map) {
        final List<Map<String, dynamic>> finalAvailable = [];
        final List<Map<String, dynamic>> finalWaiting = [];

        final rawAvailable = rawSlots['available'] as List? ?? [];
        for (final slot in rawAvailable) {
          if (slot is! Map) continue;
          final processed = _processSlotItem(slot);
          finalSlots.add(processed);

          // Build clean version for payload available array (no slot_date/slot_time)
          finalAvailable.add({
            'court_id': processed['court_id'],
            'court_no': processed['court_no'],
            'is_privilege': processed['is_privilege'],
            'no_slots': processed['no_slots'],
            'per_slot_amt': processed['per_slot_amt'],
            'total_amt': processed['total_amt'],
            'discount': processed['discount'],
            'discount_amt': processed['discount_amt'],
            'no_guest_inviting': processed['no_guest_inviting'],
            'isWaiting': processed['isWaiting'] ?? false,
            'is_waiting': processed['is_waiting'] ?? false,
          });
        }

        final rawWaiting = rawSlots['waiting'] as List? ?? [];
        for (final slot in rawWaiting) {
          if (slot is! Map) continue;
          final processed = _processSlotItem(slot);
          finalSlots.add(processed);

          // Build clean version for payload waiting array (no slot_date/slot_time)
          finalWaiting.add({
            'court_id': processed['court_id'],
            'court_no': processed['court_no'],
            'is_privilege': processed['is_privilege'],
            'no_slots': processed['no_slots'],
            'per_slot_amt': processed['per_slot_amt'],
            'total_amt': processed['total_amt'],
            'discount': processed['discount'],
            'discount_amt': processed['discount_amt'],
            'no_guest_inviting': processed['no_guest_inviting'],
            'isWaiting': processed['isWaiting'] ?? true,
            'is_waiting': processed['is_waiting'] ?? true,
          });
        }

        finalPayload['selected_slotes'] = {
          'available': finalAvailable,
          'waiting': finalWaiting,
        };
      } else {
        final List<Map<String, dynamic>> listSlots = [];
        final List<Map<String, dynamic>> waitingSlotsList = [];
        final rawList = rawSlots as List? ?? [];
        for (final slot in rawList) {
          if (slot is! Map) continue;
          final processed = _processSlotItem(slot);
          final isWaiting =
              processed['isWaiting'] == true || processed['is_waiting'] == true;
          if (isWaiting) {
            waitingSlotsList.add(processed);
          } else {
            listSlots.add(processed);
          }
          finalSlots.add(processed);
        }
        finalPayload['selected_slotes'] = listSlots;
        finalPayload['waiting_slotes'] = waitingSlotsList;
      }
    } else {
      // In this case (isMultipleSlot == 0 and full_day/full_week/full_month), finalSlots is populated.
      final List<Map<String, dynamic>> cleanSlots = [];
      for (final slot in rawSelectedSlots) {
        if (slot is! Map) continue;
        final courtId = int.tryParse(slot['court_id']?.toString() ?? '0') ?? 0;
        cleanSlots.add({
          'court_id': courtId,
          'is_privilege':
              int.tryParse(slot['is_privilege']?.toString() ?? '0') ?? 0,
          'per_slot_amt':
              int.tryParse(slot['per_slot_amt']?.toString() ?? '0') ?? 0,
          'no_guest_inviting':
              int.tryParse(slot['no_guest_inviting']?.toString() ?? '0') ?? 0,
        });
      }
      finalPayload['selected_slotes'] = cleanSlots;
      finalPayload.remove('waiting_slotes');
    }

    // Remove internal routing parameters
    finalPayload.remove('_requestDatesStr');
    finalPayload.remove('_requestWeeksStr');
    finalPayload.remove('_requestMonthsStr');

    final int isMultipleSlotVal =
        int.tryParse(finalPayload['is_multiple_slot']?.toString() ?? '0') ?? 0;
    if (isMultipleSlotVal == 1 ||
        (slotType != 'full_day' &&
            slotType != 'full_week' &&
            slotType != 'full_month')) {
      finalPayload.remove('date_ranges');
    }

    // Build coach_for_slots mapping
    final List<Map<String, dynamic>> coachForSlots = [];
    final rawCoaches = finalPayload['selected_coaches'] as List? ?? [];

    for (final slot in finalSlots) {
      final courtId = slot['court_id'];
      final dateStr = slot['slot_date'];
      var times = slot['slot_time'] as List? ?? [];
      if (times.isEmpty) {
        final startTime = finalPayload['start_time']?.toString();
        final endTime = finalPayload['end_time']?.toString();
        if (startTime != null && endTime != null) {
          times = [
            {
              'slot_time':
                  '${_formatSingleTime(startTime)}-${_formatSingleTime(endTime)}',
            },
          ];
        }
      }
      for (final t in times) {
        final timeStr = t['slot_time']?.toString();
        if (timeStr == null) continue;
        for (final coach in rawCoaches) {
          if (coach is! Map) continue;
          final coachId =
              int.tryParse(coach['coach_id']?.toString() ?? '0') ?? 0;
          if (coachId > 0) {
            coachForSlots.add({
              'coach_id': coachId,
              'court_id': courtId,
              'slot_date': dateStr,
              'slot_time': timeStr,
            });
          }
        }
      }
    }

    finalPayload['coach_for_slots'] = coachForSlots;

    // Build teams/players mapping
    final List<Map<String, dynamic>> finalTeamsList = [];
    final List<Map<String, dynamic>> finalPlayers = [];
    final rawPlayers = finalPayload['selected_players'] as List? ?? [];

    // 1. Build top-level players list
    for (final p in rawPlayers) {
      if (p is Map) {
        final playerId =
            int.tryParse(
              p['player_id']?.toString() ?? p['user_id']?.toString() ?? '0',
            ) ??
            0;
        if (playerId > 0) {
          finalPlayers.add({'user_id': playerId});
        }
      }
    }
    finalPayload['players'] = finalPlayers;

    // 2. Build teams list grouped by court_id
    if (finalSlots.isNotEmpty) {
      // Get all unique court IDs from finalSlots
      final Set<int> courtIds = {};
      for (final slot in finalSlots) {
        final courtId = int.tryParse(slot['court_id']?.toString() ?? '0') ?? 0;
        if (courtId > 0) {
          courtIds.add(courtId);
        }
      }

      // Collect all player names
      final List<String> playerNames = [];
      for (final p in rawPlayers) {
        if (p is Map) {
          final name = p['name']?.toString() ?? '';
          if (name.isNotEmpty) {
            playerNames.add(name);
          }
        }
      }
      if (playerNames.isEmpty) {
        playerNames.add('Player 1'); // Fallback if no players selected
      }

      for (final cid in courtIds) {
        final matchingSlot = finalSlots.firstWhere(
          (s) => (int.tryParse(s['court_id']?.toString() ?? '0') ?? 0) == cid,
          orElse: () => <String, dynamic>{},
        );
        final courtNo = matchingSlot['court_no'] ?? cid;
        finalTeamsList.add({
          'court_id': cid,
          'team_list': [
            {'team': 'Court $courtNo Team 1', 'players': playerNames},
          ],
        });
      }
    }
    finalPayload['teams'] = finalTeamsList;

    finalPayload['is_booking_for_event'] = 0;
    finalPayload['sponsorship_data'] = [];

    return finalPayload;
  }

  FullSlotsCategoryModel? _getSelectedCategoryLocal(
    FullSlotsResponseModel response,
    String dateStr,
    int courtId,
    String slotType,
  ) {
    final fullSlotsList = response.fullSlots;
    if (fullSlotsList == null) return null;

    final courtData = fullSlotsList.firstWhere(
      (c) => c.courtId == courtId,
      orElse: () => CourtFullSlotsModel(),
    );

    final lowerSlotType = slotType.toLowerCase();
    List<FullSlotsCategoryModel>? listToSearch;
    if (lowerSlotType.contains('day')) {
      listToSearch = courtData.fullDay;
    } else if (lowerSlotType.contains('week')) {
      listToSearch = courtData.fullWeek;
    } else if (lowerSlotType.contains('month')) {
      listToSearch = courtData.fullMonth;
    }

    if (listToSearch == null) return null;

    for (final item in listToSearch) {
      if (item.date == dateStr) {
        return item;
      }
      if (item.days != null) {
        for (final day in item.days!) {
          if (day.date == dateStr) {
            return day;
          }
        }
      }
    }
    return null;
  }

  Map<String, dynamic> _processSlotItem(Map slot) {
    final courtId = int.tryParse(slot['court_id']?.toString() ?? '0') ?? 0;
    final dateStr =
        slot['slot_date']?.toString() ??
        DateFormat('yyyy-MM-dd').format(widget.selectedDate ?? DateTime.now());
    final rawTimes = slot['slot_time'] as List? ?? [];
    final List<Map<String, String>> slotTimes = [];
    for (final t in rawTimes) {
      if (t is Map && t.containsKey('slot_time')) {
        slotTimes.add({
          'slot_time': _formatSlotTimeRange(t['slot_time'].toString()),
        });
      } else if (t != null) {
        slotTimes.add({'slot_time': _formatSlotTimeRange(t.toString())});
      }
    }

    final price = int.tryParse(slot['per_slot_amt']?.toString() ?? '0') ?? 0;
    final finalNoSlots = int.tryParse(slot['no_slots']?.toString() ?? '1') ?? 1;
    var total = int.tryParse(slot['total_amt']?.toString() ?? '0') ?? 0;
    if (total == 0 || total == price) {
      total = price * (slotTimes.isNotEmpty ? slotTimes.length : finalNoSlots);
    }

    final discountPercent = slot['discount']?.toDouble() ?? 0.0;
    final discountAmt = slot['discount_amt']?.toDouble() ?? 0.0;
    final isWaitingVal = slot['isWaiting'] ?? slot['is_waiting'] ?? false;

    return {
      'is_privilege':
          int.tryParse(slot['is_privilege']?.toString() ?? '0') ?? 0,
      'court_id': courtId,
      'court_no': slot['court_no'],
      'slot_date': dateStr,
      'slot_time': slotTimes,
      'no_slots': slotTimes.isNotEmpty ? slotTimes.length : finalNoSlots,
      'per_slot_amt': price,
      'total_amt': total,
      'discount': discountPercent,
      'discount_amt': discountAmt,
      'no_guest_inviting':
          int.tryParse(slot['no_guest_inviting']?.toString() ?? '0') ?? 0,
      'isWaiting': isWaitingVal,
      'is_waiting': isWaitingVal,
    };
  }

  String _formatSlotTimeRange(String slot) {
    if (slot.contains('-')) {
      final parts = slot.split('-');
      final start = parts[0].trim();
      final end = parts[1].trim();
      return '${_formatSingleTime(start)}-${_formatSingleTime(end)}';
    }
    return _formatSingleTime(slot);
  }

  String _formatSingleTime(String time) {
    final cleaned = time.trim();
    if (RegExp(r'^\d{2}:\d{2}:\d{2}$').hasMatch(cleaned)) {
      return cleaned;
    }
    if (RegExp(r'^\d{2}:\d{2}$').hasMatch(cleaned)) {
      return '$cleaned:00';
    }
    if (cleaned.contains(':')) {
      final parts = cleaned.split(':');
      if (parts.isEmpty) return '00:00:00';
      final hour = parts[0].padLeft(2, '0');
      final minute = parts.length > 1 ? parts[1].padLeft(2, '0') : '00';
      final second = parts.length > 2 ? parts[2].padLeft(2, '0') : '00';
      return '$hour:$minute:$second';
    } else {
      final digits = cleaned.replaceAll(RegExp(r'\D'), '');
      if (digits.length == 3 || digits.length == 4) {
        final padded = digits.padLeft(4, '0');
        final hour = padded.substring(0, 2);
        final minute = padded.substring(2, 4);
        return '$hour:$minute:00';
      }
      if (digits.isNotEmpty) {
        final hour = digits.padLeft(2, '0');
        return '$hour:00:00';
      }
    }
    try {
      final format = DateFormat('HH:mm');
      final parsed = format.parse(cleaned);
      return DateFormat('HH:mm:ss').format(parsed);
    } catch (_) {}
    try {
      final format = DateFormat('h:mm a');
      final parsed = format.parse(cleaned);
      return DateFormat('HH:mm:ss').format(parsed);
    } catch (_) {}
    return cleaned;
  }

  Future<void> _showWaitingSlotsDialog() async {
    final message =
        (_waitingSlotsMessage != null &&
            _waitingSlotsMessage!.trim().isNotEmpty)
        ? _waitingSlotsMessage!
        : 'once the waiting is clear then you can pay for waitlisted slots';

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.r),
          ),
          elevation: 10,
          backgroundColor: Colors.white,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 26.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64.w,
                  height: 64.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2B3349), Color(0xFF1E2435)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2B3349).withValues(alpha: 0.25),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.access_time_filled_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                SizedBox(height: 18.h),
                Text(
                  'Waitlist Information',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF2B3349),
                  ),
                ),
                SizedBox(height: 12.h),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5.sp,
                    height: 1.45,
                    color: const Color(0xFF555F7E),
                    fontWeight: FontWeight.w400,
                  ),
                ),
                SizedBox(height: 24.h),
                Container(
                  width: double.infinity,
                  height: 48.h,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24.r),
                    color: const Color(0xFF2B3349),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24.r),
                      onTap: () {
                        Navigator.of(dialogContext).pop();
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                            builder: (context) =>
                                BookingManagementScreen(role: widget.role),
                          ),
                          (Route<dynamic> route) => route.isFirst,
                        );
                      },
                      child: Center(
                        child: Text(
                          'OK',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14.sp,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handlePay() async {
    final payload = widget.bookingRequestData;
    final multiSlots = _apiBookingData?['multi_slots'] as List?;
    final hasMultiSlots = multiSlots != null && multiSlots.isNotEmpty;
    final isMultipleRepeatedSlot =
        (payload != null &&
            (payload['is_multiple_repeated_slot'] == 1 ||
                payload['is_multiple_repeated_slot'] == '1')) ||
        hasMultiSlots;

    final selectedCount = selectedBookings.where((selected) => selected).length;

    if (selectedCount == 0 &&
        (!isMultipleRepeatedSlot || dynamicBookings.isNotEmpty)) {
      scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            'Please select at least one booking to proceed',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
      return;
    }

    if (_hasOnlyWaitingSlots) {
      final payload =
          widget.bookingRequestData ?? await _buildFinalBookingPayload();
      if (payload != null) {
        ReservationTimerManager().markAsCompleted(payload);
      }
      if (mounted) {
        await _showWaitingSlotsDialog();
      }
      return;
    }

    setState(() {
      _isPaying = true;
    });

    try {
      int finalBookingId = _createdBookingId ?? widget.bookingId ?? 0;
      Map<String, dynamic>? resolvedPayload = await _buildFinalBookingPayload();
      if (resolvedPayload == null) {
        if (_apiBookingData != null && finalBookingId > 0) {
          final int userId =
              ref.read(signInResponseProvider)?.user.id ??
              ref.read(currentUserProvider)?.id ??
              0;
          final int branchId = _apiBookingData?['club']?['id'] is int
              ? _apiBookingData!['club']['id']
              : int.tryParse(
                      _apiBookingData?['club']?['id']?.toString() ?? '0',
                    ) ??
                    0;
          final int sportId =
              int.tryParse(_apiBookingData?['sport_id']?.toString() ?? '') ?? 0;
          resolvedPayload = {
            'user_id': userId,
            'branch_id': branchId,
            'sport_id': sportId,
            'booking_id': finalBookingId,
            'is_multiple_slot': 0,
            'is_multiple_repeated_slot': hasMultiSlots ? 1 : 0,
            ..._apiBookingData!,
            'user_currency': _branchCurrency?.toLowerCase() ?? 'usd',
            'currency_rate': _exchangeRate ?? 1.0,
          };
        } else {
          throw Exception('Invalid booking data');
        }
      } else {
        resolvedPayload['user_currency'] =
            _branchCurrency?.toLowerCase() ?? 'usd';
        resolvedPayload['currency_rate'] = _exchangeRate ?? 1.0;
      }

      if (finalBookingId == 0) {
        debugPrint(
          '=== Submitting Booking Payload directly from PaymentDetailsScreen ===',
        );
        debugPrint('=== API Called: createBooking (POST: /bookings) ===');
        debugPrint(
          '=== Request Body (resolvedPayload) ===\n${jsonEncode(resolvedPayload)}\n=======================================',
        );
        final booking = await ref
            .read(bookingRepositoryProvider)
            .createBooking(resolvedPayload);
        finalBookingId = booking.bookingId;
        _createdBookingId = finalBookingId;
        debugPrint('Booking created successfully: $finalBookingId');
      }

      final amounts = _calculateAmounts();

      final int userId =
          int.tryParse(resolvedPayload['user_id']?.toString() ?? '0') ?? 0;
      final int branchId =
          int.tryParse(resolvedPayload['branch_id']?.toString() ?? '0') ?? 0;
      final int sportId =
          int.tryParse(resolvedPayload['sport_id']?.toString() ?? '0') ?? 0;

      final int isMultipleSlot =
          int.tryParse(
            resolvedPayload['is_multiple_slot']?.toString() ?? '0',
          ) ??
          0;

      int isWaitingSlotBooking = 0;
      if (resolvedPayload['is_waiting_slot_booking'] != null) {
        isWaitingSlotBooking =
            int.tryParse(
              resolvedPayload['is_waiting_slot_booking'].toString(),
            ) ??
            0;
      } else if (resolvedPayload['is_wating_slot_booking'] != null) {
        isWaitingSlotBooking =
            int.tryParse(
              resolvedPayload['is_wating_slot_booking'].toString(),
            ) ??
            0;
      } else {
        // Check within waiting_slotes or selected_slotes to determine if there are waiting slots
        final rawWaiting = resolvedPayload['waiting_slotes'];
        if (rawWaiting is List && rawWaiting.isNotEmpty) {
          isWaitingSlotBooking = 1;
        } else {
          final rawSlots = resolvedPayload['selected_slotes'];
          if (rawSlots is List) {
            for (final slot in rawSlots) {
              if (slot is Map) {
                final isWaiting = slot['isWaiting'] ?? slot['is_waiting'];
                if (isWaiting == true || isWaiting == 1 || isWaiting == '1') {
                  isWaitingSlotBooking = 1;
                  break;
                }
              }
            }
          } else if (rawSlots is Map) {
            final waitingList = rawSlots['waiting'] as List? ?? [];
            if (waitingList.isNotEmpty) {
              isWaitingSlotBooking = 1;
            }
          }
        }
      }

      final String userCurrency =
          _branchCurrency?.toLowerCase() ??
          resolvedPayload['user_currency']?.toString() ??
          'usd';
      final double currencyRate =
          double.tryParse(resolvedPayload['currency_rate']?.toString() ?? '') ??
          (_exchangeRate ?? 1.0);

      final Map<String, dynamic> paymentPayload = {
        'net_total_amount': amounts['netTotal']?.round() ?? 0,
        'coach_amount': 50,
        'discount_amount': amounts['discountAmount']?.round() ?? 0,
        'discount_for_referral': amounts['discountReferral']?.round() ?? 0,
        'grand_total_amount': amounts['grandTotal']?.round() ?? 0,
        'consumption_tax_amount_in_percent':
            amounts['taxPercent']?.round() ?? 0,
        'consumption_tax_amount': amounts['tax']?.round() ?? 0,
        'total_amount_including_tax':
            amounts['totalIncludingTax']?.round() ?? 0,
        'user_currency': userCurrency,
        'currency_rate': currencyRate == currencyRate.roundToDouble()
            ? currencyRate.round()
            : currencyRate,
        'total_amt_in_user_currency':
            amounts['totalIncludingTax']?.round() ?? 0,
        'user_id': userId,
        'booking_id': finalBookingId,
        'branch_id': branchId,
        'sport_id': sportId,
        'is_multiple_slot': isMultipleSlot,
        'is_wating_slot_booking': isWaitingSlotBooking,
        'is_waiting_slot_booking': isWaitingSlotBooking,
      };

      debugPrint('=== Submitting Payment Details Payload ===');
      debugPrint(
        '=== API Called: ApiEndpoints.getBookingPaymentDetailsUrl() (POST: /bookings/payment/details) ===',
      );
      debugPrint(
        '=== Request Body (paymentPayload) ===\n${jsonEncode(paymentPayload)}\n=======================================',
      );

      await ref
          .read(bookingRepositoryProvider)
          .submitPaymentDetails(paymentPayload);

      // Check whether the club/branch for this booking has Stripe ready for payment
      debugPrint('=== Calling checkOnboardingLink API ===');
      final Map<String, dynamic> checkRes = await ref
          .read(bookingRepositoryProvider)
          .checkOnboardingLink(type: 'booking', id: finalBookingId);
      debugPrint('=== checkOnboardingLink Response ===\n$checkRes');

      final bool isReady =
          (checkRes['success'] == true ||
          checkRes['status'] == true ||
          checkRes['success'] == 1 ||
          checkRes['success'] == 'true');

      if (!isReady) {
        setState(() {
          _isPaying = false;
        });
        final errorMsg =
            checkRes['message']?.toString() ??
            'Stripe account is not ready for payments.';
        debugPrint('checkOnboardingLink not ready: $errorMsg');
        if (!mounted) return;
        scaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Text(errorMsg, style: GoogleFonts.poppins()),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
        return;
      }

      // Reset state and navigate to PaymentMethodScreen
      setState(() {
        _isPaying = false;
      });

      if (!mounted) return;
      final rate = _exchangeRate ?? 1.0;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PaymentMethodScreen(
            selectedClub:
                _clubName ??
                (widget.selectedClub.isNotEmpty ? widget.selectedClub : 'Club'),
            selectedSport: widget.selectedSport,
            selectedArea: widget.selectedArea,
            selectedDate: widget.selectedDate ?? DateTime.now(),
            distanceRange: widget.distanceRange,
            role: widget.role,
            amountToPay: amounts['totalIncludingTax'] ?? 0.0,
            bookingRequestData: resolvedPayload,
            bookingId: finalBookingId,
            totalAmt: (amounts['totalIncludingTax'] ?? 0.0) / rate,
            userCurrency: _displayCurrency,
            totalAmtInUserCurrency: amounts['totalIncludingTax'] ?? 0.0,
          ),
        ),
      );
    } catch (e) {
      setState(() {
        _isPaying = false;
      });
      if (!mounted) return;
      final errorMessage = e is ApiException
          ? e.message
          : e.toString().replaceFirst('Exception: ', '');
      scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(errorMessage, style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }
}
