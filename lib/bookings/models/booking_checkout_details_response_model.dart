/// Top-level response wrapper for `GET /api/bookings/{id}`.
class BookingCheckoutDetailsResponse {
  final bool success;
  final BookingCheckoutDetailsModel? data;

  BookingCheckoutDetailsResponse({
    required this.success,
    this.data,
  });

  factory BookingCheckoutDetailsResponse.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    BookingCheckoutDetailsModel? parsedData;
    if (rawData is Map) {
      parsedData = BookingCheckoutDetailsModel.fromJson(
        Map<String, dynamic>.from(rawData),
      );
    } else if (json.containsKey('booking_id')) {
      parsedData = BookingCheckoutDetailsModel.fromJson(json);
    }

    return BookingCheckoutDetailsResponse(
      success: _parseBool(json['success'], true),
      data: parsedData,
    );
  }

  Map<String, dynamic> toJson() => {
        'success': success,
        if (data != null) 'data': data!.toJson(),
      };
}

/// Detailed booking model returned by `GET /api/bookings/{id}`.
class BookingCheckoutDetailsModel {
  final int bookingId;
  final BookingBillingMethodsModel? billingMethods;
  final String? discountForReferral;
  final String? discountForReferralInPercent;
  final String? japanConsumptionTaxInPercent;
  final String? japanConsumptionTax;
  final bool hasWaitingSlots;
  final String? waitingSlotsMessage;
  final BookingClubModel? club;
  final List<BookingCheckoutCourtModel> waitingSlots;
  final List<BookingCancelledSlotModel> cancelledSlots;
  final List<BookingCheckoutCourtModel> courts;
  final List<BookingMultiSlotModel> multiSlots;
  final List<BookingCoachModel> coaches;
  final String? bookingTotalBeforeReferral;
  final String? bookingTotalAfterReferral;
  final String? paidAmount;
  final String? totalAmountAfterWaitlist;
  final String? balanceAmountToPay;
  final int? noGuestInviting;
  final String? shareUrl;
  final num? clubRating;
  final String? bookingAs;
  final String? bookingAsRole;
  final String? status;
  final String? attendanceStatus;
  final bool? canCheckIn;
  final String? firstSlotStart;
  final String? bookingType;
  final BookingSportTypeModel? sportType;
  final BookingReservedByModel? reservedBy;
  final List<Map<String, dynamic>> players;
  final List<Map<String, dynamic>>? requestedPlayers;
  final List<Map<String, dynamic>>? teams;
  final Map<String, dynamic> rawJson;

  BookingCheckoutDetailsModel({
    required this.bookingId,
    this.billingMethods,
    this.discountForReferral,
    this.discountForReferralInPercent,
    this.japanConsumptionTaxInPercent,
    this.japanConsumptionTax,
    this.hasWaitingSlots = false,
    this.waitingSlotsMessage,
    this.club,
    this.waitingSlots = const [],
    this.cancelledSlots = const [],
    this.courts = const [],
    this.multiSlots = const [],
    this.coaches = const [],
    this.bookingTotalBeforeReferral,
    this.bookingTotalAfterReferral,
    this.paidAmount,
    this.totalAmountAfterWaitlist,
    this.balanceAmountToPay,
    this.noGuestInviting,
    this.shareUrl,
    this.clubRating,
    this.bookingAs,
    this.bookingAsRole,
    this.status,
    this.attendanceStatus,
    this.canCheckIn,
    this.firstSlotStart,
    this.bookingType,
    this.sportType,
    this.reservedBy,
    this.players = const [],
    this.requestedPlayers,
    this.teams,
    this.rawJson = const {},
  });

  factory BookingCheckoutDetailsModel.fromJson(Map<String, dynamic> json) {
    // Parse billing methods
    BookingBillingMethodsModel? billing;
    if (json['billing_methods'] is Map) {
      billing = BookingBillingMethodsModel.fromJson(
        Map<String, dynamic>.from(json['billing_methods'] as Map),
      );
    }

    // Parse club
    BookingClubModel? club;
    if (json['club'] is Map) {
      club = BookingClubModel.fromJson(
        Map<String, dynamic>.from(json['club'] as Map),
      );
    }

    // Parse waiting slots
    final List<BookingCheckoutCourtModel> waitingSlots = [];
    final rawWaiting = json['waiting_slots'] ?? json['waiting_slotes'];
    if (rawWaiting is List) {
      for (final item in rawWaiting) {
        if (item is Map) {
          waitingSlots.add(
            BookingCheckoutCourtModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        }
      }
    }

    // Parse regular / available courts
    final List<BookingCheckoutCourtModel> courts = [];
    final rawCourts = json['courts'];
    if (rawCourts is List) {
      for (final item in rawCourts) {
        if (item is Map) {
          courts.add(
            BookingCheckoutCourtModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        }
      }
    }

    // Parse cancelled slots
    final List<BookingCancelledSlotModel> cancelledSlots = [];
    final rawCancelled = json['cancelled_slots'];
    if (rawCancelled is List) {
      for (final item in rawCancelled) {
        if (item is Map) {
          cancelledSlots.add(
            BookingCancelledSlotModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        }
      }
    }

    // Parse multi slots
    final List<BookingMultiSlotModel> multiSlots = [];
    final rawMulti = json['multi_slots'];
    if (rawMulti is List) {
      for (final item in rawMulti) {
        if (item is Map) {
          multiSlots.add(
            BookingMultiSlotModel.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    // Parse coaches
    final List<BookingCoachModel> coaches = [];
    final rawCoaches = json['coaches'];
    if (rawCoaches is List) {
      for (final item in rawCoaches) {
        if (item is Map) {
          coaches.add(
            BookingCoachModel.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    BookingSportTypeModel? sportType;
    if (json['sport_type'] is Map) {
      sportType = BookingSportTypeModel.fromJson(
        Map<String, dynamic>.from(json['sport_type'] as Map),
      );
    } else if (json['sport_type'] is String &&
        json['sport_type'].toString().trim().isNotEmpty) {
      sportType = BookingSportTypeModel(
        id: 0,
        name: json['sport_type'].toString().trim(),
      );
    }

    BookingReservedByModel? reservedBy;
    if (json['reserved_by'] is Map) {
      reservedBy = BookingReservedByModel.fromJson(
        Map<String, dynamic>.from(json['reserved_by'] as Map),
      );
    }

    List<Map<String, dynamic>> parseMapList(dynamic rawList) {
      if (rawList is! List) return const [];
      return rawList
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    }

    return BookingCheckoutDetailsModel(
      bookingId: _parseInt(json['booking_id']),
      billingMethods: billing,
      discountForReferral: json['discount_for_referral']?.toString(),
      discountForReferralInPercent:
          json['discount_for_referral_in_percent']?.toString(),
      japanConsumptionTaxInPercent:
          json['japan_consumption_tax_in_percent']?.toString(),
      japanConsumptionTax: json['japan_consumption_tax']?.toString(),
      hasWaitingSlots: _parseBool(json['has_waiting_slots']),
      waitingSlotsMessage: json['waiting_slots_message']?.toString(),
      club: club,
      waitingSlots: waitingSlots,
      cancelledSlots: cancelledSlots,
      courts: courts,
      multiSlots: multiSlots,
      coaches: coaches,
      bookingTotalBeforeReferral:
          json['booking_total_before_referral']?.toString(),
      bookingTotalAfterReferral:
          json['booking_total_after_referral']?.toString(),
      paidAmount: json['paid_amount']?.toString(),
      totalAmountAfterWaitlist: json['total_amount_after_waitlist']?.toString(),
      balanceAmountToPay: json['balance_amount_to_pay']?.toString(),
      noGuestInviting: _parseIntNullable(json['no_guest_inviting']),
      shareUrl: json['share_url']?.toString(),
      clubRating: _parseNum(json['club_rating']),
      bookingAs: json['booking_as']?.toString(),
      bookingAsRole: json['booking_as_role']?.toString(),
      status: json['status']?.toString(),
      attendanceStatus: json['attendance_status']?.toString(),
      canCheckIn: json['can_check_in'] is bool
          ? json['can_check_in'] as bool
          : (json['can_check_in'] != null
              ? _parseBool(json['can_check_in'])
              : null),
      firstSlotStart: json['first_slot_start']?.toString(),
      bookingType: json['booking_type']?.toString(),
      sportType: sportType,
      reservedBy: reservedBy,
      players: parseMapList(json['players']),
      requestedPlayers: json['requested_players'] is List
          ? parseMapList(json['requested_players'])
          : null,
      teams: json['teams'] is List ? parseMapList(json['teams']) : null,
      rawJson: json,
    );
  }

  Map<String, dynamic> toJson() => {
        'booking_id': bookingId,
        if (billingMethods != null) 'billing_methods': billingMethods!.toJson(),
        if (discountForReferral != null)
          'discount_for_referral': discountForReferral,
        if (discountForReferralInPercent != null)
          'discount_for_referral_in_percent': discountForReferralInPercent,
        if (japanConsumptionTaxInPercent != null)
          'japan_consumption_tax_in_percent': japanConsumptionTaxInPercent,
        if (japanConsumptionTax != null)
          'japan_consumption_tax': japanConsumptionTax,
        'has_waiting_slots': hasWaitingSlots,
        if (waitingSlotsMessage != null)
          'waiting_slots_message': waitingSlotsMessage,
        if (club != null) 'club': club!.toJson(),
        'waiting_slots': waitingSlots.map((c) => c.toJson()).toList(),
        'cancelled_slots': cancelledSlots.map((c) => c.toJson()).toList(),
        'courts': courts.map((c) => c.toJson()).toList(),
        'multi_slots': multiSlots.map((m) => m.toJson()).toList(),
        'coaches': coaches.map((c) => c.toJson()).toList(),
        if (bookingTotalBeforeReferral != null)
          'booking_total_before_referral': bookingTotalBeforeReferral,
        if (bookingTotalAfterReferral != null)
          'booking_total_after_referral': bookingTotalAfterReferral,
        if (paidAmount != null) 'paid_amount': paidAmount,
        if (totalAmountAfterWaitlist != null)
          'total_amount_after_waitlist': totalAmountAfterWaitlist,
        if (balanceAmountToPay != null)
          'balance_amount_to_pay': balanceAmountToPay,
        if (noGuestInviting != null) 'no_guest_inviting': noGuestInviting,
        if (shareUrl != null) 'share_url': shareUrl,
        if (clubRating != null) 'club_rating': clubRating,
        if (bookingAs != null) 'booking_as': bookingAs,
        if (bookingAsRole != null) 'booking_as_role': bookingAsRole,
        if (status != null) 'status': status,
        if (attendanceStatus != null) 'attendance_status': attendanceStatus,
        if (canCheckIn != null) 'can_check_in': canCheckIn,
        if (firstSlotStart != null) 'first_slot_start': firstSlotStart,
        if (bookingType != null) 'booking_type': bookingType,
        if (sportType != null) 'sport_type': sportType!.toJson(),
        if (reservedBy != null) 'reserved_by': reservedBy!.toJson(),
        'players': players,
        if (requestedPlayers != null) 'requested_players': requestedPlayers,
        if (teams != null) 'teams': teams,
        ...rawJson,
      };

  // ---------------------------------------------------------------------------
  // Helper Getters
  // ---------------------------------------------------------------------------

  double get referralPercentValue =>
      double.tryParse(discountForReferralInPercent ?? '0') ?? 0.0;

  double get referralAmountValue =>
      double.tryParse(discountForReferral ?? '0') ?? 0.0;

  double get taxPercentValue =>
      double.tryParse(japanConsumptionTaxInPercent ?? '0') ?? 0.0;

  double get taxAmountValue =>
      double.tryParse(japanConsumptionTax ?? '0') ?? 0.0;

  double get totalBeforeReferralValue =>
      double.tryParse(bookingTotalBeforeReferral ?? '0') ?? 0.0;

  double get totalAfterReferralValue =>
      double.tryParse(bookingTotalAfterReferral ?? '0') ?? 0.0;

  double get paidAmountValue => double.tryParse(paidAmount ?? '0') ?? 0.0;

  double get totalAmountAfterWaitlistValue =>
      double.tryParse(totalAmountAfterWaitlist ?? '0') ?? 0.0;

  double get balanceAmountToPayValue =>
      double.tryParse(balanceAmountToPay ?? '0') ?? 0.0;

  bool get hasOnlyWaitingSlots =>
      (hasWaitingSlots || waitingSlots.isNotEmpty) &&
      courts.isEmpty &&
      multiSlots.isEmpty;
}

/// Billing methods with rates for different slot durations and packages.
class BookingBillingMethodsModel {
  final num? thirtyMinutes;
  final num? hour;
  final num? fullDay;
  final num? fullWeek;
  final num? fullMonth;
  final Map<String, dynamic> raw;

  BookingBillingMethodsModel({
    this.thirtyMinutes,
    this.hour,
    this.fullDay,
    this.fullWeek,
    this.fullMonth,
    this.raw = const {},
  });

  factory BookingBillingMethodsModel.fromJson(Map<String, dynamic> json) {
    return BookingBillingMethodsModel(
      thirtyMinutes: _parseNum(json['30_minutes']),
      hour: _parseNum(json['hour']),
      fullDay: _parseNum(json['full_day']),
      fullWeek: _parseNum(json['full_week']),
      fullMonth: _parseNum(json['full_month']),
      raw: json,
    );
  }

  Map<String, dynamic> toJson() => {
        '30_minutes': thirtyMinutes,
        'hour': hour,
        'full_day': fullDay,
        'full_week': fullWeek,
        'full_month': fullMonth,
        ...raw,
      };
}

/// Club branch address attached to booking details.
class BookingClubAddressModel {
  final String? line1;
  final String? line2;
  final String? city;
  final String? state;
  final String? zip;

  BookingClubAddressModel({
    this.line1,
    this.line2,
    this.city,
    this.state,
    this.zip,
  });

  factory BookingClubAddressModel.fromJson(Map<String, dynamic> json) {
    return BookingClubAddressModel(
      line1: json['line1']?.toString(),
      line2: json['line2']?.toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      zip: json['zip']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (line1 != null) 'line1': line1,
        if (line2 != null) 'line2': line2,
        if (city != null) 'city': city,
        if (state != null) 'state': state,
        if (zip != null) 'zip': zip,
      };
}

/// Sport type attached to booking details.
class BookingSportTypeModel {
  final int id;
  final String name;

  BookingSportTypeModel({
    this.id = 0,
    required this.name,
  });

  factory BookingSportTypeModel.fromJson(Map<String, dynamic> json) {
    return BookingSportTypeModel(
      id: _parseInt(json['id']),
      name: json['name']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
      };
}

/// User who reserved the booking.
class BookingReservedByModel {
  final int id;
  final String name;
  final String? companyName;
  final String? email;

  BookingReservedByModel({
    this.id = 0,
    required this.name,
    this.companyName,
    this.email,
  });

  factory BookingReservedByModel.fromJson(Map<String, dynamic> json) {
    return BookingReservedByModel(
      id: _parseInt(json['id']),
      name: json['name']?.toString() ?? '',
      companyName: json['company_name']?.toString(),
      email: json['email']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (companyName != null) 'company_name': companyName,
        if (email != null) 'email': email,
      };
}

/// Club branch information attached to checkout details.
class BookingClubModel {
  final int id;
  final String name;
  final String currency;
  final num? rating;
  final BookingClubAddressModel? address;
  final String? clubBranchImageUrl;
  final Map<String, dynamic>? ratingSummary;

  BookingClubModel({
    required this.id,
    required this.name,
    required this.currency,
    this.rating,
    this.address,
    this.clubBranchImageUrl,
    this.ratingSummary,
  });

  factory BookingClubModel.fromJson(Map<String, dynamic> json) {
    return BookingClubModel(
      id: _parseInt(json['id']),
      name: json['name']?.toString() ?? '',
      currency: json['currency']?.toString() ?? 'USD',
      rating: _parseNum(json['rating']),
      address: json['address'] is Map
          ? BookingClubAddressModel.fromJson(
              Map<String, dynamic>.from(json['address'] as Map),
            )
          : null,
      clubBranchImageUrl:
          (json['club_branch_image_url'] ?? json['image_url'])?.toString(),
      ratingSummary: json['rating_summary'] is Map
          ? Map<String, dynamic>.from(json['rating_summary'] as Map)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'currency': currency,
        if (rating != null) 'rating': rating,
        if (address != null) 'address': address!.toJson(),
        if (clubBranchImageUrl != null)
          'club_branch_image_url': clubBranchImageUrl,
        if (ratingSummary != null) 'rating_summary': ratingSummary,
      };
}

/// Represents a court item inside `courts` or `waiting_slots`.
///
/// Supports polymorphic `slots`:
/// - Format A (nested date groups): `[ { "date": "...", "slots": ["09:00-09:30"] } ]`
/// - Format B (flat list of slot strings): `[ "08:00-08:30", ... ]` with `date` on the court object.
class BookingCheckoutCourtModel {
  final int courtId;
  final String? courtNo;
  final int isPrivilege;
  final int? noSlots;
  final int? totalSlots;
  final num? discount;
  final String? discountAmount;
  final String? perSlotAmt;
  final String? amount;
  final String? discountedAmount;
  final String? totalAmt;
  final String? date;
  final List<BookingCheckoutDateSlotModel> dateSlots;
  final Map<String, dynamic> raw;

  BookingCheckoutCourtModel({
    required this.courtId,
    this.courtNo,
    this.isPrivilege = 0,
    this.noSlots,
    this.totalSlots,
    this.discount,
    this.discountAmount,
    this.perSlotAmt,
    this.amount,
    this.discountedAmount,
    this.totalAmt,
    this.date,
    this.dateSlots = const [],
    this.raw = const {},
  });

  factory BookingCheckoutCourtModel.fromJson(Map<String, dynamic> json) {
    final courtDate = json['date']?.toString();
    final rawSlots = json['slots'];
    final List<BookingCheckoutDateSlotModel> parsedDateSlots = [];

    if (rawSlots is List) {
      final List<String> flatStringSlots = [];
      for (final slotItem in rawSlots) {
        if (slotItem is Map) {
          final slotMap = Map<String, dynamic>.from(slotItem);
          // Format A: Nested date item
          final itemDate = slotMap['date']?.toString() ?? courtDate ?? '';
          final List<String> times = [];
          final rawTimes = slotMap['slots'];
          if (rawTimes is List) {
            for (final t in rawTimes) {
              if (t != null) times.add(t.toString());
            }
          }
          parsedDateSlots.add(
            BookingCheckoutDateSlotModel(
              date: itemDate,
              slots: times,
              paymentDeadline: slotMap['payment_deadline']?.toString(),
            ),
          );
        } else if (slotItem != null) {
          // Format B: Flat slot time string
          flatStringSlots.add(slotItem.toString());
        }
      }

      // If flat strings were found, create a date-slot entry using court-level date
      if (flatStringSlots.isNotEmpty) {
        parsedDateSlots.add(
          BookingCheckoutDateSlotModel(
            date: courtDate ?? '',
            slots: flatStringSlots,
          ),
        );
      }
    }

    return BookingCheckoutCourtModel(
      courtId: _parseInt(json['court_id']),
      courtNo: json['court_no']?.toString(),
      isPrivilege: _parseInt(json['is_privilege']),
      noSlots: _parseIntNullable(json['no_slots']),
      totalSlots: _parseIntNullable(json['total_slots']),
      discount: _parseNum(json['discount']),
      discountAmount: json['discount_amount']?.toString(),
      perSlotAmt: json['per_slot_amt']?.toString(),
      amount: json['amount']?.toString(),
      discountedAmount: json['discounted_amount']?.toString(),
      totalAmt: json['total_amt']?.toString(),
      date: courtDate,
      dateSlots: parsedDateSlots,
      raw: json,
    );
  }

  Map<String, dynamic> toJson() => {
        'court_id': courtId,
        if (courtNo != null) 'court_no': courtNo,
        'is_privilege': isPrivilege,
        if (noSlots != null) 'no_slots': noSlots,
        if (totalSlots != null) 'total_slots': totalSlots,
        if (discount != null) 'discount': discount,
        if (discountAmount != null) 'discount_amount': discountAmount,
        if (perSlotAmt != null) 'per_slot_amt': perSlotAmt,
        if (amount != null) 'amount': amount,
        if (discountedAmount != null) 'discounted_amount': discountedAmount,
        if (totalAmt != null) 'total_amt': totalAmt,
        if (date != null) 'date': date,
        'slots': dateSlots.map((d) => d.toJson()).toList(),
        ...raw,
      };

  // ---------------------------------------------------------------------------
  // Helper Getters
  // ---------------------------------------------------------------------------

  List<BookingCheckoutDateSlotModel> get normalizedDateSlots {
    if (dateSlots.isNotEmpty) return dateSlots;
    if (date != null && date!.isNotEmpty) {
      return [BookingCheckoutDateSlotModel(date: date!, slots: const [])];
    }
    return const [];
  }

  int get computedSlotsCount {
    if (totalSlots != null && totalSlots! > 0) return totalSlots!;
    if (noSlots != null && noSlots! > 0) return noSlots!;
    int count = 0;
    for (final ds in normalizedDateSlots) {
      count += ds.slots.length;
    }
    return count > 0 ? count : 1;
  }

  double get effectiveAmount => double.tryParse(amount ?? '0') ?? 0.0;

  double get effectivePerSlotAmt => double.tryParse(perSlotAmt ?? '0') ?? 0.0;

  double get effectiveDiscount => discount?.toDouble() ?? 0.0;

  double get effectiveDiscountAmount =>
      double.tryParse(discountAmount ?? '0') ?? 0.0;

  double get effectiveDiscountedAmount =>
      double.tryParse(discountedAmount ?? '0') ?? 0.0;

  String get effectiveCourtNo =>
      (courtNo != null && courtNo!.trim().isNotEmpty) ? courtNo! : '$courtId';

  String get displayName => 'Court $effectiveCourtNo';
}

/// Date and time slots for a specific date inside a court booking.
class BookingCheckoutDateSlotModel {
  final String date;
  final List<String> slots;
  final String? paymentDeadline;

  BookingCheckoutDateSlotModel({
    required this.date,
    required this.slots,
    this.paymentDeadline,
  });

  factory BookingCheckoutDateSlotModel.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'];
    final List<String> times = [];
    if (rawSlots is List) {
      for (final s in rawSlots) {
        if (s != null) times.add(s.toString());
      }
    }
    return BookingCheckoutDateSlotModel(
      date: json['date']?.toString() ?? '',
      slots: times,
      paymentDeadline: json['payment_deadline']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'date': date,
        'slots': slots,
        if (paymentDeadline != null) 'payment_deadline': paymentDeadline,
      };
}

/// Represents a cancelled slot entry inside `cancelled_slots`.
class BookingCancelledSlotModel {
  final int? courtId;
  final String? courtNo;
  final String date;
  final String? paymentDeadline;
  final List<String> slots;
  final String? reason;

  BookingCancelledSlotModel({
    this.courtId,
    this.courtNo,
    required this.date,
    this.paymentDeadline,
    this.slots = const [],
    this.reason,
  });

  factory BookingCancelledSlotModel.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'];
    final List<String> times = [];
    if (rawSlots is List) {
      for (final s in rawSlots) {
        if (s != null) times.add(s.toString());
      }
    }
    return BookingCancelledSlotModel(
      courtId: _parseIntNullable(json['court_id']),
      courtNo: json['court_no']?.toString(),
      date: json['date']?.toString() ?? '',
      paymentDeadline: json['payment_deadline']?.toString(),
      slots: times,
      reason: json['reason']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (courtId != null) 'court_id': courtId,
        if (courtNo != null) 'court_no': courtNo,
        'date': date,
        if (paymentDeadline != null) 'payment_deadline': paymentDeadline,
        'slots': slots,
        if (reason != null) 'reason': reason,
      };
}

/// Repeated slots parameter specification.
class BookingMultiSlotModel {
  final String? slotType;
  final String? slotDays;
  final String? startDate;
  final String? endDate;
  final String? startTime;
  final String? endTime;

  BookingMultiSlotModel({
    this.slotType,
    this.slotDays,
    this.startDate,
    this.endDate,
    this.startTime,
    this.endTime,
  });

  factory BookingMultiSlotModel.fromJson(Map<String, dynamic> json) {
    return BookingMultiSlotModel(
      slotType: json['slot_type']?.toString(),
      slotDays: (json['slot_days'] ?? json['days'])?.toString(),
      startDate: json['start_date']?.toString(),
      endDate: json['end_date']?.toString(),
      startTime: json['start_time']?.toString(),
      endTime: json['end_time']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'slot_type': slotType,
        'slot_days': slotDays,
        'start_date': startDate,
        'end_date': endDate,
        'start_time': startTime,
        'end_time': endTime,
      };
}

/// Certification item attached to a coach in booking details.
class BookingCoachCertificationModel {
  final String? name;
  final String? fileName;
  final String? url;

  BookingCoachCertificationModel({
    this.name,
    this.fileName,
    this.url,
  });

  factory BookingCoachCertificationModel.fromJson(Map<String, dynamic> json) {
    return BookingCoachCertificationModel(
      name: json['name']?.toString(),
      fileName: json['file_name']?.toString(),
      url: json['url']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (name != null) 'name': name,
        if (fileName != null) 'file_name': fileName,
        if (url != null) 'url': url,
      };
}

/// Weekly availability window for a coach in booking details.
class BookingCoachAvailabilityModel {
  final String day;
  final String startTime;
  final String endTime;

  BookingCoachAvailabilityModel({
    required this.day,
    required this.startTime,
    required this.endTime,
  });

  factory BookingCoachAvailabilityModel.fromJson(Map<String, dynamic> json) {
    return BookingCoachAvailabilityModel(
      day: (json['day'] ?? json['service_days'] ?? '').toString(),
      startTime: (json['start_time'] ?? json['service_start_time'] ?? '')
          .toString(),
      endTime: (json['end_time'] ?? json['service_end_time'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'day': day,
        'start_time': startTime,
        'end_time': endTime,
      };
}

/// Coach assigned to a booking slot.
class BookingCoachModel {
  final int? id;
  final int? coachId;
  final String? name;
  final String? coachName;
  final String? email;
  final String? imageUrl;
  final String? companyLogoUrl;
  final double? rating;
  final int? reviewsCount;
  final List<String> genderPreference;
  final List<String> specialization;
  final List<String> experience;
  final List<BookingCoachCertificationModel> certification;
  final List<String> language;
  final List<BookingCoachAvailabilityModel> availability;
  final String? distance;
  final double? hourlyRate;
  final double? sessionRate;
  final String? hourlySessionRate;
  final double? thirtyMinSessionRate;
  final String? currency;
  final Map<String, dynamic> raw;

  BookingCoachModel({
    this.id,
    this.coachId,
    this.name,
    this.coachName,
    this.email,
    this.imageUrl,
    this.companyLogoUrl,
    this.rating,
    this.reviewsCount,
    this.genderPreference = const [],
    this.specialization = const [],
    this.experience = const [],
    this.certification = const [],
    this.language = const [],
    this.availability = const [],
    this.distance,
    this.hourlyRate,
    this.sessionRate,
    this.hourlySessionRate,
    this.thirtyMinSessionRate,
    this.currency,
    this.raw = const {},
  });

  factory BookingCoachModel.fromJson(Map<String, dynamic> json) {
    final parsedCerts = <BookingCoachCertificationModel>[];
    final rawCerts = json['certification'];
    if (rawCerts is List) {
      for (final item in rawCerts) {
        if (item is Map<String, dynamic>) {
          parsedCerts.add(BookingCoachCertificationModel.fromJson(item));
        } else if (item is Map) {
          parsedCerts.add(
            BookingCoachCertificationModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        } else if (item != null && item.toString().trim().isNotEmpty) {
          parsedCerts.add(
            BookingCoachCertificationModel(name: item.toString().trim()),
          );
        }
      }
    } else if (rawCerts is String && rawCerts.trim().isNotEmpty) {
      parsedCerts.add(BookingCoachCertificationModel(name: rawCerts.trim()));
    }

    final parsedAvailability = <BookingCoachAvailabilityModel>[];
    final rawAvail = json['availability'];
    if (rawAvail is List) {
      for (final item in rawAvail) {
        if (item is Map<String, dynamic>) {
          parsedAvailability.add(BookingCoachAvailabilityModel.fromJson(item));
        } else if (item is Map) {
          parsedAvailability.add(
            BookingCoachAvailabilityModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        }
      }
    }

    return BookingCoachModel(
      id: _parseIntNullable(json['id'] ?? json['coach_id']),
      coachId: _parseIntNullable(json['coach_id'] ?? json['id']),
      name: (json['name'] ?? json['coach_name'])?.toString(),
      coachName: (json['coach_name'] ?? json['name'])?.toString(),
      email: json['email']?.toString(),
      imageUrl: json['image_url']?.toString(),
      companyLogoUrl: (json['company_logo_url'] ??
              json['image_url'] ??
              json['logo'])
          ?.toString(),
      rating: _parseDoubleNullable(json['rating'] ?? json['avg_rating']),
      reviewsCount: _parseIntNullable(
        json['reviews_count'] ?? json['total_reviews'],
      ),
      genderPreference: _parseStringList(json['gender_preference']),
      specialization: _parseStringList(
        json['specialization'] ?? json['specialisation'],
      ),
      experience: _parseStringList(json['experience']),
      certification: parsedCerts,
      language: _parseStringList(
        json['language'] ?? json['language_spoken'],
      ),
      availability: parsedAvailability,
      distance: json['distance']?.toString(),
      hourlyRate: _parseDoubleNullable(json['hourly_rate']),
      sessionRate: _parseDoubleNullable(json['session_rate']),
      hourlySessionRate: json['hourly_session_rate']?.toString(),
      thirtyMinSessionRate: _parseDoubleNullable(json['30mins_session_rate']),
      currency: json['currency']?.toString(),
      raw: json,
    );
  }

  String? get effectiveImageUrl {
    final img = imageUrl?.trim();
    if (img != null && img.isNotEmpty) return img;
    final logo = companyLogoUrl?.trim();
    if (logo != null && logo.isNotEmpty) return logo;
    return null;
  }

  String? get formattedGenderPreference =>
      genderPreference.isNotEmpty ? genderPreference.join(', ') : null;

  String? get formattedSpecialization =>
      specialization.isNotEmpty ? specialization.join(', ') : null;

  String? get formattedExperience =>
      experience.isNotEmpty ? experience.join(', ') : null;

  String? get formattedCertification {
    final names = certification
        .map((c) => (c.name ?? c.fileName ?? '').trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return names.isNotEmpty ? names.join(', ') : null;
  }

  String? get primaryCertificationUrl {
    for (final c in certification) {
      final url = c.url?.trim();
      if (url != null && url.isNotEmpty) return url;
    }
    return null;
  }

  String? get formattedLanguage =>
      language.isNotEmpty ? language.join(', ') : null;

  String? get formattedAvailability {
    if (availability.isNotEmpty) {
      final entries = availability
          .where((a) => a.day.trim().isNotEmpty)
          .map((a) => '${a.day.trim()}: ${a.startTime.trim()} - ${a.endTime.trim()}')
          .toList();
      if (entries.isNotEmpty) return entries.join(', ');
    }
    final rawAvail = raw['availability'];
    if (rawAvail is String && rawAvail.trim().isNotEmpty) {
      return rawAvail.trim();
    }
    return null;
  }

  String? get formattedHourlyRate {
    final rawRate = (hourlySessionRate ?? '').trim();
    final rateStr = rawRate.isNotEmpty
        ? rawRate
        : (hourlyRate != null
            ? hourlyRate!.toStringAsFixed(2)
            : (sessionRate != null ? sessionRate!.toStringAsFixed(2) : ''));
    if (rateStr.isEmpty) return null;
    final curr = (currency ?? '').trim();
    return curr.isNotEmpty ? '$curr $rateStr' : rateStr;
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'coach_id': coachId,
        if (name != null) 'name': name,
        'coach_name': coachName,
        if (email != null) 'email': email,
        if (imageUrl != null) 'image_url': imageUrl,
        'company_logo_url': companyLogoUrl,
        if (rating != null) 'rating': rating,
        if (reviewsCount != null) 'reviews_count': reviewsCount,
        'gender_preference': genderPreference,
        'specialization': specialization,
        'experience': experience,
        'certification': certification.map((c) => c.toJson()).toList(),
        'language': language,
        'availability': availability.map((a) => a.toJson()).toList(),
        if (distance != null) 'distance': distance,
        if (hourlyRate != null) 'hourly_rate': hourlyRate,
        if (sessionRate != null) 'session_rate': sessionRate,
        if (hourlySessionRate != null) 'hourly_session_rate': hourlySessionRate,
        '30mins_session_rate': thirtyMinSessionRate,
        if (currency != null) 'currency': currency,
        ...raw,
      };
}

// -----------------------------------------------------------------------------
// Parsing Utilities
// -----------------------------------------------------------------------------

int _parseInt(dynamic val, [int fallback = 0]) {
  if (val == null) return fallback;
  if (val is int) return val;
  if (val is num) return val.toInt();
  return int.tryParse(val.toString()) ?? fallback;
}

int? _parseIntNullable(dynamic val) {
  if (val == null) return null;
  if (val is int) return val;
  if (val is num) return val.toInt();
  return int.tryParse(val.toString());
}

double? _parseDoubleNullable(dynamic val) {
  if (val == null) return null;
  if (val is double) return val;
  if (val is num) return val.toDouble();
  return double.tryParse(val.toString());
}

num? _parseNum(dynamic val) {
  if (val == null) return null;
  if (val is num) return val;
  return num.tryParse(val.toString());
}

bool _parseBool(dynamic val, [bool fallback = false]) {
  if (val == null) return fallback;
  if (val is bool) return val;
  if (val is num) return val == 1;
  final str = val.toString().trim().toLowerCase();
  return str == 'true' || str == '1';
}

List<String> _parseStringList(dynamic val) {
  if (val == null) return const [];
  if (val is List) {
    return val
        .map((e) => e?.toString().trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }
  if (val is String && val.trim().isNotEmpty) {
    return val
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }
  return const [];
}
