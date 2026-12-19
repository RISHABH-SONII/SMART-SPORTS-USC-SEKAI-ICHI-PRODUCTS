/// The date-specific `slots` object returned by the court details endpoint.
class CourtScheduleResponseModel {
  final String date;
  final String? courtName;
  final List<CourtSlot> generalSlots;
  final List<CourtSlot> privilegeSlots;

  const CourtScheduleResponseModel({
    required this.date,
    this.courtName,
    required this.generalSlots,
    required this.privilegeSlots,
  });

  factory CourtScheduleResponseModel.fromJson(
    Map<String, dynamic> json, {
    String? selectedDate,
  }) {
    final date = json['date']?.toString() ?? selectedDate ?? '';

    List<CourtSlot> slots(String key) {
      final items = json[key];
      if (items is! List) return const [];
      return items
          .whereType<Map<String, dynamic>>()
          .map(CourtSlot.fromJson)
          .where(
            (slot) =>
                slot.startTime.isNotEmpty &&
                slot.endTime.isNotEmpty &&
                (slot.date == null || slot.date == date),
          )
          .toList();
    }

    return CourtScheduleResponseModel(
      date: date,
      courtName: json['court_name']?.toString(),
      generalSlots: slots('general_slots'),
      privilegeSlots: slots('privilege_slots'),
    );
  }

  Map<String, dynamic> toJson() => {
    'date': date,
    'court_name': courtName,
    'general_slots': generalSlots.map((slot) => slot.toJson()).toList(),
    'privilege_slots': privilegeSlots.map((slot) => slot.toJson()).toList(),
  };
}

class CourtSlot {
  final String? date;
  final String startTime;
  final String endTime;
  final String? currency;
  final num? discount;
  final List<CourtSlotPrice> pricing;
  final CourtSlotOccupancy occupancy;

  const CourtSlot({
    this.date,
    required this.startTime,
    required this.endTime,
    this.currency,
    this.discount,
    required this.pricing,
    required this.occupancy,
  });

  factory CourtSlot.fromJson(Map<String, dynamic> json) => CourtSlot(
    date: json['slot_date']?.toString(),
    startTime: json['start_time']?.toString() ?? '',
    endTime: json['end_time']?.toString() ?? '',
    currency: json['currency']?.toString(),
    discount: num.tryParse(json['discount']?.toString() ?? ''),
    pricing: (json['pricing'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(CourtSlotPrice.fromJson)
        .toList(),
    occupancy: CourtSlotOccupancy.fromJson(json),
  );

  String get timeRange => '$startTime-$endTime';
  CourtSlotPrice? get halfHourPrice =>
      priceFor(1) ?? (pricing.isEmpty ? null : pricing.first);

  CourtSlotPrice? priceFor(int billingTypeId) {
    for (final price in pricing) {
      if (price.billingTypeId == billingTypeId) return price;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    ...occupancy.toJson(),
    'slot_date': date,
    'start_time': startTime,
    'end_time': endTime,
    'currency': currency,
    'discount': discount,
    'pricing': pricing.map((price) => price.toJson()).toList(),
  };
}

class CourtSlotPrice {
  final int? billingTypeId;
  final num? price;
  final num? discountedPrice;

  const CourtSlotPrice({this.billingTypeId, this.price, this.discountedPrice});

  factory CourtSlotPrice.fromJson(Map<String, dynamic> json) => CourtSlotPrice(
    billingTypeId: int.tryParse(json['billing_type_id']?.toString() ?? ''),
    price: num.tryParse(json['price']?.toString() ?? ''),
    discountedPrice: num.tryParse(json['discounted_price']?.toString() ?? ''),
  );

  num get discountPercent {
    final original = price;
    final discounted = discountedPrice;
    if (original == null || original <= 0 || discounted == null) return 0;
    return ((original - discounted) / original * 100).clamp(0, 100);
  }

  Map<String, dynamic> toJson() => {
    'billing_type_id': billingTypeId,
    'price': price,
    'discounted_price': discountedPrice,
  };
}

/// A slot or full-period status. Both person fields are optional. Each field
/// is either null or an object with a nested `user` containing the person's name.
class CourtSlotOccupancy {
  final int status;
  final String? statusText;
  final String? colorCode;
  final CourtSlotPerson? bookedBy;
  final CourtSlotPerson? waitingBy;

  const CourtSlotOccupancy({
    required this.status,
    this.statusText,
    this.colorCode,
    this.bookedBy,
    this.waitingBy,
  });

  factory CourtSlotOccupancy.fromJson(Map<String, dynamic> json) {
    final statusText = json['status_text']?.toString();
    final status = json['status']?.toString().trim().toLowerCase();
    final normalizedText = (statusText ?? status ?? '').trim().toLowerCase();
    final textStatus = switch (normalizedText) {
      'available' => 0,
      'waiting' || 'waiting_listed' || 'wait_listed' || 'waitlisted' => 1,
      'rushing' => 3,
      'blocked' => 4,
      'not_available' || 'not available' => 2,
      _ => null,
    };
    final isBlocked =
        json['is_blocked'] == true || json['is_blocked']?.toString() == '1';

    return CourtSlotOccupancy(
      status: isBlocked ? 4 : textStatus ?? int.tryParse(status ?? '') ?? 2,
      statusText: isBlocked
          ? 'blocked'
          : statusText ??
                (status != null && int.tryParse(status) == null
                    ? status
                    : null),
      colorCode: (json['color_code'] ?? json['color'])?.toString(),
      bookedBy: CourtSlotPerson.fromEntry(json['booked_by']),
      waitingBy: CourtSlotPerson.fromEntry(json['waiting_by']),
    );
  }

  Map<String, dynamic> toJson() => {
    'status': status,
    'status_text': statusText,
    'color_code': colorCode,
    'booked_by': bookedBy?.toJson(),
    'waiting_by': waitingBy?.toJson(),
  };
}

class CourtSlotPerson {
  final String? firstName;
  final String? lastName;
  final String? email;

  const CourtSlotPerson({this.firstName, this.lastName, this.email});

  static CourtSlotPerson? fromEntry(Object? entry) {
    if (entry is! Map || entry['user'] is! Map) return null;
    final user = entry['user'] as Map;
    return CourtSlotPerson(
      firstName: user['firstname']?.toString(),
      lastName: user['lastname']?.toString(),
      email: user['email']?.toString(),
    );
  }

  String? get displayName {
    final name = [firstName, lastName]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' ');
    if (name.isNotEmpty) return name;
    final address = email?.trim();
    return address == null || address.isEmpty ? null : address;
  }

  Map<String, dynamic> toJson() => {
    'user': {'firstname': firstName, 'lastname': lastName, 'email': email},
  };
}
