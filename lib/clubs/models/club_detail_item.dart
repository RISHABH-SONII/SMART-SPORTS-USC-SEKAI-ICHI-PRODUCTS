import 'dart:convert';

import 'package:smart_sports/common/models/club_item.dart';

import 'club_address.dart';

int _safeInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is bool) return value ? 1 : 0;
  final str = value.toString().toLowerCase().trim();
  if (str == 'true' || str == '1') return 1;
  return int.tryParse(str) ?? double.tryParse(str)?.toInt() ?? 0;
}

double _safeDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0.0;
}

bool _safeBool(dynamic value) {
  if (value == null) return false;
  if (value is bool) return value;
  if (value is num) return value == 1;

  final text = value.toString().toLowerCase().trim();
  return text == 'true' || text == '1' || text == 'yes';
}

String _safeString(dynamic value) {
  if (value == null) return '';
  final text = value.toString();
  if (text.toLowerCase().trim() == 'null') return '';
  return text;
}

List<String> _safeStringList(dynamic value) {
  if (value == null) return [];

  if (value is List) {
    return value.map((e) => _safeString(e).trim()).where((e) => e.isNotEmpty).toList();
  }

  if (value is String) {
    final text = value.trim();

    if (text.isEmpty || text.toLowerCase() == 'null') return [];

    if (text.startsWith('[') && text.endsWith(']')) {
      try {
        final decoded = jsonDecode(text);

        if (decoded is List) {
          return decoded
              .map((e) => _safeString(e).trim())
              .where((e) => e.isNotEmpty)
              .toList();
        }
      } catch (_) {
        return [];
      }
    }

    return text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  }

  return [];
}

List<T> _safeModelList<T>(dynamic value, T Function(Map<String, dynamic> json) fromJson) {
  if (value is! List) return [];

  return value.whereType<Map<String, dynamic>>().map(fromJson).toList();
}

class CoachAvailabilityItem {
  final int id;
  final String serviceDays;
  final String serviceStartTime;
  final String serviceEndTime;
  final String summary;

  CoachAvailabilityItem({
    this.id = 0,
    required this.serviceDays,
    required this.serviceStartTime,
    required this.serviceEndTime,
    this.summary = '',
  });

  factory CoachAvailabilityItem.fromJson(Map<String, dynamic> json) {
    return CoachAvailabilityItem(
      id: _safeInt(json['id']),
      serviceDays: _safeString(json['service_days'] ?? json['day'] ?? json['days']),
      serviceStartTime: _safeString(json['service_start_time'] ?? json['start_time']),
      serviceEndTime: _safeString(json['service_end_time'] ?? json['end_time']),
      summary: _safeString(json['summary']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'service_days': serviceDays,
    'service_start_time': serviceStartTime,
    'service_end_time': serviceEndTime,
    'summary': summary,
  };
}

List<CoachAvailabilityItem> _parseAvailabilityList(dynamic value) {
  if (value is! List) return [];
  final List<CoachAvailabilityItem> result = [];
  for (final item in value) {
    if (item is Map<String, dynamic>) {
      result.add(CoachAvailabilityItem.fromJson(item));
    } else if (item is Map) {
      result.add(CoachAvailabilityItem.fromJson(Map<String, dynamic>.from(item)));
    } else if (item is String) {
      final s = item.trim();
      if (s.isNotEmpty) {
        final parts = s.split(':');
        final day = parts.isNotEmpty ? parts[0].trim() : '';
        result.add(
          CoachAvailabilityItem(
            serviceDays: day,
            serviceStartTime: '',
            serviceEndTime: '',
            summary: s,
          ),
        );
      }
    }
  }
  return result;
}

String formatCoachAvailability(
  dynamic rawValue, [
  List<CoachAvailabilityItem>? parsedList,
]) {
  if (rawValue == null) return '-';

  if (rawValue is String) {
    final text = rawValue.trim();
    if (text.isEmpty ||
        text == '-' ||
        text.toLowerCase() == 'n/a' ||
        text.toLowerCase() == 'null') {
      return '-';
    }
    return text;
  }

  final items = parsedList ?? _parseAvailabilityList(rawValue);
  if (items.isEmpty) {
    if (rawValue is List && rawValue.isNotEmpty) {
      final joined = rawValue
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .join('\n');
      return joined.isNotEmpty ? joined : '-';
    }
    return '-';
  }

  String to12H(String t) {
    final parts = t.split(':');
    if (parts.isEmpty) return t;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final period = (h >= 12 && h < 24) ? 'PM' : 'AM';
    final displayH = (h == 0 || h == 24) ? 12 : (h > 12 ? h - 12 : h);
    final mStr = m.toString().padLeft(2, '0');
    return '$displayH:$mStr $period';
  }

  final lines = items.map((item) {
    if (item.summary.trim().isNotEmpty) {
      String s = item.summary.trim();
      if (s.isNotEmpty) {
        s = s[0].toUpperCase() + s.substring(1);
      }
      final match = RegExp(
        r'^(Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday|Weekend|Weekends|Weekday|Weekdays|Daily|Everyday|Holiday|Holidays)\s*[:\-]?\s*(.+)$',
        caseSensitive: false,
      ).firstMatch(s);
      if (match != null) {
        final day = match.group(1)!;
        final rest = match.group(2)!.trim();
        final capDay = day[0].toUpperCase() + day.substring(1).toLowerCase();
        return '$capDay: $rest';
      }
      return s;
    }

    String day = item.serviceDays.trim();
    if (day.isNotEmpty) {
      day = day[0].toUpperCase() + day.substring(1).toLowerCase();
    }

    final start = item.serviceStartTime.trim();
    final end = item.serviceEndTime.trim();

    if (start.isEmpty && end.isEmpty) {
      return day.isNotEmpty ? day : '-';
    }

    final startStr = start.isNotEmpty ? to12H(start) : '';
    final endStr = end.isNotEmpty ? to12H(end) : '';

    if (startStr.isNotEmpty && endStr.isNotEmpty) {
      return day.isNotEmpty ? '$day: $startStr - $endStr' : '$startStr - $endStr';
    } else if (startStr.isNotEmpty) {
      return day.isNotEmpty ? '$day: $startStr' : startStr;
    } else if (endStr.isNotEmpty) {
      return day.isNotEmpty ? '$day: $endStr' : endStr;
    }
    return day;
  }).toList();

  final result = lines.where((l) => l.trim().isNotEmpty).join('\n');
  return result.isNotEmpty ? result : '-';
}

class ClubDetailItem {
  final int id;
  final int userId;
  final String clubName;
  final int clubParentId;
  final int noOfUsers; // not included in response
  final int isAddressIsSameAsUser;
  final int addressId;
  final int isContactDetailsIsSameUser;
  final int contactDetailsId;
  final int sportsIsSameAsUser;
  final List<String> sportsNames;
  final String? currency;
  final int? subscriptionDetailId; // not included
  final String? stripeAccountId; // not included
  final int isAccountOnboarding; // not included
  final int isDeleted; // not included
  final String createdAt;
  final String updatedAt;
  final int countOfBranches;
  final int coachesCount;
  final int courtsCount;
  final bool isFavourite;
  final RatingSummary ratingSummary;
  final double rating;
  final String? clubBranchImageUrl;
  final ClubAddress? address;
  final List<ClubSport> sports;
  final List<ParentAssignedCoach> parentAssignedCoaches;
  final List<dynamic> favourites;
  final String? discountValue;
  final double avgRating;
  final int totalReviews;
  final String shareUrl;
  final List<ClubPlayer> playersList;
  final List<ClubReview> reviews;

  ClubDetailItem({
    required this.id,
    required this.userId,
    required this.clubName,
    required this.clubParentId,
    required this.noOfUsers,
    required this.isAddressIsSameAsUser,
    required this.addressId,
    required this.isContactDetailsIsSameUser,
    required this.contactDetailsId,
    required this.sportsIsSameAsUser,
    required this.sportsNames,
    required this.currency,
    required this.subscriptionDetailId,
    required this.stripeAccountId,
    required this.isAccountOnboarding,
    required this.isDeleted,
    required this.createdAt,
    required this.updatedAt,
    required this.countOfBranches,
    required this.coachesCount,
    required this.courtsCount,
    required this.isFavourite,
    required this.ratingSummary,
    required this.rating,
    required this.clubBranchImageUrl,
    required this.address,
    required this.sports,
    required this.parentAssignedCoaches,
    required this.favourites,
    this.discountValue,
    this.avgRating = 0.0,
    this.totalReviews = 0,
    this.shareUrl = '',
    this.playersList = const [],
    this.reviews = const [],
  });

  factory ClubDetailItem.fromJson(Map<String, dynamic> json) {
    return ClubDetailItem(
      id: _safeInt(json['id']),
      userId: _safeInt(json['user_id']),
      clubName: _safeString(json['club_name']),
      clubParentId: _safeInt(json['club_parent_id']),
      noOfUsers: _safeInt(json['no_of_users']),
      isAddressIsSameAsUser: _safeInt(json['is_address_is_same_as_user']),
      addressId: _safeInt(json['address_id']),
      isContactDetailsIsSameUser: _safeInt(json['is_contact_details_is_same_user']),
      contactDetailsId: _safeInt(json['contact_details_id']),
      sportsIsSameAsUser: _safeInt(json['sports_is_same_as_user']),
      sportsNames: _safeStringList(json['sports_names']),
      currency: json['currency']?.toString(),
      subscriptionDetailId: json['subscription_detail_id'] == null
          ? null
          : _safeInt(json['subscription_detail_id']),
      stripeAccountId: json['stripe_account_id']?.toString(),
      isAccountOnboarding: _safeInt(json['is_account_onboarding']),
      isDeleted: _safeInt(json['is_deleted']),
      createdAt: _safeString(json['created_at']),
      updatedAt: _safeString(json['updated_at']),
      countOfBranches: _safeInt(json['count_of_branches'] ?? json['no_of_branches']),
      coachesCount: _safeInt(json['no_of_coaches'] ?? json['coaches']),
      courtsCount: _safeInt(
        json['no_of_courts'] ?? json['courts_count'] ?? json['no_courts'],
      ),
      isFavourite: _safeBool(json['is_favourite'] ?? json['is_favorite']),
      ratingSummary: RatingSummary.fromJson(
        json['rating_summary'] is Map<String, dynamic>
            ? json['rating_summary'] as Map<String, dynamic>
            : {},
      ),
      rating: _safeDouble(json['rating']),
      clubBranchImageUrl: json['club_branch_image_url']?.toString(),
      address: json['address'] is Map<String, dynamic>
          ? ClubAddress.fromJson(json['address'] as Map<String, dynamic>)
          : null,
      sports: _safeModelList(json['sports'], ClubSport.fromJson),
      parentAssignedCoaches: _safeModelList(
        json['parent_assigned_coaches'],
        ParentAssignedCoach.fromJson,
      ),
      favourites: json['favourites'] is List ? json['favourites'] as List : [],
      discountValue: parseClubDiscountLabel(
        json['discount'] ??
            json['discount_percent'] ??
            json['discount_percentage'] ??
            json['max_discount'] ??
            json['special_discount'],
      ),
      avgRating: _safeDouble(json['avg_rating']),
      totalReviews: _safeInt(json['total_reviews']),
      shareUrl: _safeString(json['share_url']),
      playersList: _safeModelList(json['players_list'], ClubPlayer.fromJson),
      reviews: _safeModelList(json['reviews'], ClubReview.fromJson),
    );
  }

  String get name => clubName;

  String get location {
    final addr = address;
    if (addr == null) return 'No address available';

    final parts = [
      addr.city,
      addr.state,
      addr.country,
    ].where((e) => e.trim().isNotEmpty).toList();

    return parts.isEmpty ? 'No address available' : parts.join(', ');
  }
}

class ClubSport {
  final int id;
  final String sportsName;
  final String imagePath;
  final int isApprove;
  final int isActive;
  final int isDeleted;
  final String createdAt;
  final String updatedAt;
  final List<ClubCoach> coaches;
  final List<ClubSchedule> schedules;
  final List<CourtUtilization> courtsWithUtilization;
  final List<CourtUtilization> utilization;
  final double perDay;
  final double perWeek;
  final double perMonth;
  final int noCourts;

  ClubSport({
    required this.id,
    required this.sportsName,
    required this.imagePath,
    required this.isApprove,
    required this.isActive,
    required this.isDeleted,
    required this.createdAt,
    required this.updatedAt,
    required this.coaches,
    required this.schedules,
    this.courtsWithUtilization = const [],
    this.utilization = const [],
    this.perDay = 0.0,
    this.perWeek = 0.0,
    this.perMonth = 0.0,
    this.noCourts = 0,
  });

  factory ClubSport.fromJson(Map<String, dynamic> json) {
    return ClubSport(
      id: _safeInt(json['id']),
      sportsName: _safeString(json['sports_name']),
      imagePath: _safeString(json['image_path']),
      isApprove: _safeInt(json['is_approve']),
      isActive: _safeInt(json['is_active']),
      isDeleted: _safeInt(json['is_deleted']),
      createdAt: _safeString(json['created_at']),
      updatedAt: _safeString(json['updated_at']),
      coaches: _safeModelList(json['coaches'], ClubCoach.fromJson),
      schedules: _safeModelList(json['schedules'], ClubSchedule.fromJson),
      courtsWithUtilization: _safeModelList(
        json['courtsWithUtilization'],
        CourtUtilization.fromJson,
      ),
      utilization: _safeModelList(json['utilization'], CourtUtilization.fromJson),
      perDay: _safeDouble(json['per_day']),
      perWeek: _safeDouble(json['per_week']),
      perMonth: _safeDouble(json['per_month']),
      noCourts: _safeInt(json['no_courts']),
    );
  }
}

class ClubCoach {
  final int coachId;
  final int coachUserId;
  final String coachName;
  final bool blocked;
  final double rating;
  final int totalReviews;
  final RatingSummary ratingSummary;
  final String companyImageUrl;
  final String experience;
  final String hourlySessionRate;
  final String sessionRate30Mins;
  final String currency;
  final String genderPreference;
  final String languageSpoken;
  final String certificateName;
  final String certificateUrl;
  final String distance;
  final String distanceUnit;
  final String sportType;
  final List<CoachAvailabilityItem> availability;
  final String availabilityString;
  final String firstname;
  final String lastname;
  final String companyLogo;

  ClubCoach({
    required this.coachId,
    required this.coachUserId,
    required this.coachName,
    required this.blocked,
    required this.rating,
    required this.totalReviews,
    required this.ratingSummary,
    required this.companyImageUrl,
    required this.experience,
    required this.hourlySessionRate,
    required this.sessionRate30Mins,
    required this.currency,
    this.genderPreference = '',
    this.languageSpoken = '',
    this.certificateName = '',
    this.certificateUrl = '',
    this.distance = '',
    this.distanceUnit = '',
    this.sportType = '',
    this.availability = const [],
    this.availabilityString = '-',
    this.firstname = '',
    this.lastname = '',
    this.companyLogo = '',
  });

  factory ClubCoach.fromJson(Map<String, dynamic> json) {
    final parsedAvailability = _parseAvailabilityList(json['availability']);
    final formattedAvailability = formatCoachAvailability(
      json['availability'],
      parsedAvailability,
    );

    return ClubCoach(
      coachId: _safeInt(json['coach_id'] ?? json['id']),
      coachUserId: _safeInt(json['coach_user_id'] ?? json['user_id']),
      coachName: () {
        final name = _safeString(json['coach_name'] ?? json['name']);
        if (name.isNotEmpty) return name;
        final fn = _safeString(json['firstname']);
        final ln = _safeString(json['lastname']);
        final full = '$fn $ln'.trim();
        return full.isNotEmpty ? full : 'Coach';
      }(),
      blocked:
          _safeBool(json['is_availability_blocked']) ||
          _safeBool(json['blocked']) ||
          _safeBool(json['is_block']) ||
          _safeBool(json['is_blocked']),
      rating: _safeDouble(json['rating']),
      totalReviews: _safeInt(json['total_reviews']),
      ratingSummary: RatingSummary.fromJson(
        json['rating_summary'] is Map<String, dynamic>
            ? json['rating_summary'] as Map<String, dynamic>
            : {},
      ),
      companyImageUrl: _safeString(
        json['company_image_url'] ?? json['company_logo_url'] ?? json['company_logo'],
      ),
      experience: _safeString(json['experience']),
      hourlySessionRate: _safeString(json['hourly_session_rate']),
      sessionRate30Mins: _safeString(json['30mins_session_rate']),
      currency: _safeString(json['currency']),
      genderPreference: _safeString(json['gender_preference']),
      languageSpoken: _safeString(json['language_spoken']),
      certificateName: _safeString(json['certificate_name'] ?? json['certi_filename']),
      certificateUrl: _safeString(
        json['certi_filename_url'] ??
            json['certificate_url'] ??
            json['certificate_file_url'] ??
            json['certi_url'],
      ),
      distance: _safeString(json['distance']?.toString()),
      distanceUnit: _safeString(json['distance_unit']),
      sportType: _safeString(
        json['sport_type'] ??
            (json['sports'] != null &&
                    json['sports'] is List &&
                    (json['sports'] as List).isNotEmpty
                ? (json['sports'] as List)[0]['sport_type']
                : ''),
      ),
      availability: parsedAvailability,
      availabilityString: formattedAvailability,
      firstname: _safeString(json['firstname']),
      lastname: _safeString(json['lastname']),
      companyLogo: _safeString(json['company_logo']),
    );
  }
}

class ClubSchedule {
  final int id;
  final String guestSeating;
  final String capacity;
  final ClubBilling billing;
  final List<ClubCourt> courts;
  final List<MyOffer> offers;

  ClubSchedule({
    required this.id,
    required this.guestSeating,
    required this.capacity,
    required this.billing,
    required this.courts,
    required this.offers,
  });

  factory ClubSchedule.fromJson(Map<String, dynamic> json) {
    return ClubSchedule(
      id: _safeInt(json['id']),
      guestSeating: _safeString(json['guest_seating']),
      capacity: _safeString(json['capacity']),
      billing: ClubBilling.fromJson(
        json['billing'] is Map<String, dynamic>
            ? json['billing'] as Map<String, dynamic>
            : {},
      ),
      courts: _safeModelList(json['courts'], ClubCourt.fromJson),
      offers: _safeModelList(json['offers'], MyOffer.fromJson),
    );
  }
}

class ClubBilling {
  final List<BillingMeterItem> billingMeter;

  ClubBilling({required this.billingMeter});

  factory ClubBilling.fromJson(Map<String, dynamic> json) {
    return ClubBilling(
      billingMeter: _safeModelList(json['billing_meter'], BillingMeterItem.fromJson),
    );
  }
}

class BillingMeterItem {
  final int billingMeter;
  final String type;
  final String billingType;
  final double charges;

  BillingMeterItem({
    required this.billingMeter,
    required this.type,
    required this.billingType,
    required this.charges,
  });

  factory BillingMeterItem.fromJson(Map<String, dynamic> json) {
    final type = _safeString(json['type'] ?? json['billing_type']);

    return BillingMeterItem(
      billingMeter: _safeInt(json['billing_meter']),
      type: type,
      billingType: type,
      charges: _safeDouble(json['charges']),
    );
  }
}

class ClubCourt {
  final int id;
  final String courtNo;
  final int maxPlayers;
  final int maxTeams;
  final String status;
  final String scheduleStatus;
  final String sportsType;
  final int discount;
  final double discountPercent;
  final int breakAfterEachBooking;
  final List<CourtSlot> slots;
  final String courtImageUrl;
  final SlotAvailability? slotAvailability;

  ClubCourt({
    required this.id,
    required this.courtNo,
    required this.maxPlayers,
    required this.maxTeams,
    required this.status,
    required this.scheduleStatus,
    required this.sportsType,
    required this.discount,
    double? discountPercent,
    required this.breakAfterEachBooking,
    required this.slots,
    this.courtImageUrl = '',
    this.slotAvailability,
  }) : discountPercent = discountPercent ?? discount.toDouble();

  factory ClubCourt.fromJson(Map<String, dynamic> json) {
    final status = _safeString(json['status'] ?? json['schedule_status']);

    List<CourtSlot> parsedSlots = [];
    if (json['slots'] is List) {
      parsedSlots = _safeModelList(json['slots'], CourtSlot.fromJson);
    } else if (json['slot_details'] is List) {
      for (final detail in json['slot_details']) {
        if (detail is Map && detail['slots'] is List) {
          parsedSlots.addAll(_safeModelList(detail['slots'], CourtSlot.fromJson));
        }
      }
    }

    return ClubCourt(
      id: _safeInt(json['id'] ?? json['court_id']),
      courtNo: _safeString(json['court_no']),
      maxPlayers: _safeInt(json['max_players']),
      maxTeams: _safeInt(json['max_teams']),
      status: status,
      scheduleStatus: status,
      sportsType: _safeString(json['sports_type']),
      discount: _safeInt(json['discount']),
      discountPercent: _safeDouble(json['discount']),
      breakAfterEachBooking: _safeInt(json['break_after_each_booking']),
      slots: parsedSlots,
      courtImageUrl: _safeString(json['court_image_url']),

      slotAvailability: json['slot_availability'] is Map<String, dynamic>
          ? SlotAvailability.fromJson(json['slot_availability'])
          : null,
    );
  }
}

class CourtSlot {
  final int id;
  final String startTime;
  final String endTime;
  final String day;
  final String scheduleDay;
  final int isPrivilegeSlot;
  final String preStartTime;
  final String preEndTime;

  CourtSlot({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.day,
    required this.scheduleDay,
    required this.isPrivilegeSlot,
    required this.preStartTime,
    required this.preEndTime,
  });

  factory CourtSlot.fromJson(Map<String, dynamic> json) {
    final day = _safeString(json['day'] ?? json['schedule_day']);
    final isPrivilegeVal = json['is_privilege_slot'] ?? json['is_privilege'];
    final preStart = _safeString(json['pre_start_time'] ?? json['privilege_start_time']);
    final preEnd = _safeString(json['pre_end_time'] ?? json['privilege_end_time']);
    int privilege = _safeInt(isPrivilegeVal);
    if (privilege == 0 && preStart.isNotEmpty && preEnd.isNotEmpty) {
      privilege = 1;
    }

    return CourtSlot(
      id: _safeInt(json['id']),
      startTime: _safeString(json['start_time']),
      endTime: _safeString(json['end_time']),
      day: day,
      scheduleDay: day,
      isPrivilegeSlot: privilege,
      preStartTime: preStart,
      preEndTime: preEnd,
    );
  }
}

class MyOffer {
  final int id;
  final int userId;
  final String role;
  final int scheduleId;
  final String type;
  final List<String> applicableToRole;
  final String inclusions;
  final String? currency;
  final double perBookingAmt;
  final double perDayAmt;
  final double perWeekAmt;
  final double perMonthAmt;
  final double perYearAmt;
  final int isDeleted;
  final String createdAt;
  final String updatedAt;

  MyOffer({
    required this.id,
    required this.userId,
    required this.role,
    required this.scheduleId,
    required this.type,
    required this.applicableToRole,
    required this.inclusions,
    required this.currency,
    required this.perBookingAmt,
    required this.perDayAmt,
    required this.perWeekAmt,
    required this.perMonthAmt,
    required this.perYearAmt,
    required this.isDeleted,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MyOffer.fromJson(Map<String, dynamic> json) {
    return MyOffer(
      id: _safeInt(json['id']),
      userId: _safeInt(json['user_id']),
      role: _safeString(json['role']),
      scheduleId: _safeInt(json['schedule_id']),
      type: _safeString(json['type']),
      applicableToRole: _safeStringList(json['applicable_to_role']),
      inclusions: _safeString(json['inclusions']),
      currency: json['currency']?.toString(),
      perBookingAmt: _safeDouble(json['per_booking_amt']),
      perDayAmt: _safeDouble(json['per_day_amt']),
      perWeekAmt: _safeDouble(json['per_week_amt']),
      perMonthAmt: _safeDouble(json['per_month_amt']),
      perYearAmt: _safeDouble(json['per_year_amt']),
      isDeleted: _safeInt(json['is_deleted']),
      createdAt: _safeString(json['created_at']),
      updatedAt: _safeString(json['updated_at']),
    );
  }
}

class ParentAssignedCoach {
  final int id;
  final int userId;
  final int coachId;
  final int clubId;
  final String sportType;
  final int subscriptionDetailId;
  final int isDeleted;
  final String createdAt;
  final String updatedAt;
  final ParentCoach? coach;
  final String experience;
  final String hourlySessionRate;
  final String sessionRate30Mins;
  final String genderPreference;
  final String languageSpoken;
  final String distance;
  final String currency;
  final String certificateName;
  final String certificateUrl;
  final String distanceUnit;
  final double rating;
  final int totalReviews;
  final RatingSummary ratingSummary;
  final bool blocked;
  final List<CoachAvailabilityItem> availability;
  final String availabilityString;

  ParentAssignedCoach({
    required this.id,
    required this.userId,
    required this.coachId,
    required this.clubId,
    required this.sportType,
    required this.subscriptionDetailId,
    required this.isDeleted,
    required this.createdAt,
    required this.updatedAt,
    required this.coach,
    this.experience = '',
    this.hourlySessionRate = '',
    this.sessionRate30Mins = '',
    this.genderPreference = '',
    this.languageSpoken = '',
    this.distance = '',
    this.currency = '',
    this.certificateName = '',
    this.certificateUrl = '',
    this.distanceUnit = '',
    this.rating = 0.0,
    this.totalReviews = 0,
    required this.ratingSummary,
    this.blocked = false,
    this.availability = const [],
    this.availabilityString = '-',
  });

  factory ParentAssignedCoach.fromJson(Map<String, dynamic> json) {
    final coachObj = json['coach'] is Map<String, dynamic>
        ? json['coach'] as Map<String, dynamic>
        : json;

    final parsedAvailability = _parseAvailabilityList(
      json['availability'] ?? coachObj['availability'],
    );
    final formattedAvailability = formatCoachAvailability(
      json['availability'] ?? coachObj['availability'],
      parsedAvailability,
    );

    return ParentAssignedCoach(
      id: _safeInt(json['id']),
      userId: _safeInt(json['user_id']),
      coachId: _safeInt(json['coach_id'] ?? json['id']), // fallback for flat structure
      clubId: _safeInt(json['club_id']),
      sportType: _safeString(json['sport_type']),
      subscriptionDetailId: _safeInt(json['subscription_detail_id']),
      isDeleted: _safeInt(json['is_deleted']),
      createdAt: _safeString(json['created_at']),
      updatedAt: _safeString(json['updated_at']),
      coach: ParentCoach.fromJson(coachObj),
      experience: _safeString(json['experience']),
      hourlySessionRate: _safeString(json['hourly_session_rate']),
      sessionRate30Mins: _safeString(json['30mins_session_rate']),
      genderPreference: _safeString(json['gender_preference']),
      languageSpoken: _safeString(json['language_spoken']),
      distance: _safeString(json['distance']?.toString()),
      currency: _safeString(json['currency']),
      certificateName: _safeString(json['certificate_name'] ?? json['certi_filename']),
      certificateUrl: _safeString(
        json['certi_filename_url'] ??
            json['certificate_url'] ??
            json['certificate_file_url'] ??
            json['certi_url'],
      ),
      distanceUnit: _safeString(json['distance_unit']),
      rating: _safeDouble(json['rating']),
      totalReviews: _safeInt(json['total_reviews']),
      ratingSummary: RatingSummary.fromJson(
        json['rating_summary'] is Map<String, dynamic>
            ? json['rating_summary'] as Map<String, dynamic>
            : {},
      ),
      blocked:
          _safeBool(json['is_availability_blocked']) ||
          _safeBool(json['blocked']) ||
          _safeBool(json['is_block']) ||
          _safeBool(json['is_blocked']),
      availability: parsedAvailability,
      availabilityString: formattedAvailability,
    );
  }
}

class ParentCoach {
  final int id;
  final String name;
  final String firstname;
  final String lastname;
  final String companyLogo;

  ParentCoach({
    required this.id,
    required this.name,
    required this.firstname,
    required this.lastname,
    required this.companyLogo,
  });

  factory ParentCoach.fromJson(Map<String, dynamic> json) {
    return ParentCoach(
      id: _safeInt(json['id']),
      name: _safeString(json['name']),
      firstname: _safeString(json['firstname']),
      lastname: _safeString(json['lastname']),
      companyLogo: formatImageUrl(
        _safeString(json['company_logo_url'] ?? json['company_logo']),
      ),
    );
  }

  String get fullName {
    if (name.isNotEmpty) return name;
    final parts = [firstname, lastname].where((e) => e.trim().isNotEmpty);
    return parts.isEmpty ? '' : parts.join(' ');
  }
}

class RatingSummary {
  final double averageRating;
  final int totalReviews;

  RatingSummary({required this.averageRating, required this.totalReviews});

  factory RatingSummary.fromJson(Map<String, dynamic> json) {
    return RatingSummary(
      averageRating: _safeDouble(json['average_rating']),
      totalReviews: _safeInt(json['total_reviews']),
    );
  }
}

class SlotAvailability {
  final String date;
  final int totalSlots;
  final int bookedSlots;
  final int availableSlots;
  final double percentage;
  final String colorCode;

  SlotAvailability({
    this.date = '',
    this.totalSlots = 0,
    this.bookedSlots = 0,
    this.availableSlots = 0,
    this.percentage = 0.0,
    this.colorCode = '',
  });

  factory SlotAvailability.fromJson(Map<String, dynamic> json) {
    return SlotAvailability(
      date: _safeString(json['date']),
      totalSlots: _safeInt(json['total_slots']),
      bookedSlots: _safeInt(json['booked_slots']),
      availableSlots: _safeInt(json['available_slots']),
      percentage: _safeDouble(json['percentage']),
      colorCode: _safeString(json['color_code']),
    );
  }
}

class CourtUtilization {
  final String courtName;
  final int? courtId;
  final double perDay;
  final double perWeek;
  final double perMonth;

  final String perDayColor;
  final String perDayTextColor;
  final String perWeekColor;
  final String perWeekTextColor;
  final String perMonthColor;
  final String perMonthTextColor;

  CourtUtilization({
    this.courtName = '',
    this.courtId,
    this.perDay = 0.0,
    this.perWeek = 0.0,
    this.perMonth = 0.0,
    this.perDayColor = '',
    this.perDayTextColor = '',
    this.perWeekColor = '',
    this.perWeekTextColor = '',
    this.perMonthColor = '',
    this.perMonthTextColor = '',
  });

  factory CourtUtilization.fromJson(Map<String, dynamic> json) {
    return CourtUtilization(
      courtName: _safeString(json['court_name']),
      courtId: json['court_id'] == null ? null : _safeInt(json['court_id']),
      perDay: _safeDouble(json['per_day']),
      perWeek: _safeDouble(json['per_week']),
      perMonth: _safeDouble(json['per_month']),
      perDayColor: _safeString(json['per_day_color']),
      perDayTextColor: _safeString(json['per_day_text_color']),
      perWeekColor: _safeString(json['per_week_color']),
      perWeekTextColor: _safeString(json['per_week_text_color']),
      perMonthColor: _safeString(json['per_month_color']),
      perMonthTextColor: _safeString(json['per_month_text_color']),
    );
  }
}

class ClubPlayer {
  final int userId;
  final String firstname;
  final String lastname;
  final String email;
  final String imageUrl;
  final int age;
  final String primarySport;
  final String clubAffiliation;
  final String? skillLevel;
  final PlayerStats? playerStats;
  final PlayerLocationDistance? locationDistance;
  final String availability;
  final String attendanceParticipation;
  final String medicalNotes;
  final String languageSpoken;

  ClubPlayer({
    this.userId = 0,
    this.firstname = '',
    this.lastname = '',
    this.email = '',
    this.imageUrl = '',
    this.age = 0,
    this.primarySport = '',
    this.clubAffiliation = '',
    this.skillLevel,
    this.playerStats,
    this.locationDistance,
    this.availability = '',
    this.attendanceParticipation = '',
    this.medicalNotes = '',
    this.languageSpoken = '',
  });

  factory ClubPlayer.fromJson(Map<String, dynamic> json) {
    return ClubPlayer(
      userId: _safeInt(json['user_id']),
      firstname: _safeString(json['firstname']),
      lastname: _safeString(json['lastname']),
      email: _safeString(json['email']),
      imageUrl: _safeString(json['image_url']),
      age: _safeInt(json['age']),
      primarySport: _safeString(json['primary_sport']),
      clubAffiliation: _safeString(json['club_affiliation']),
      skillLevel: json['skill_level']?.toString(),

      playerStats: json['player_stats'] is Map<String, dynamic>
          ? PlayerStats.fromJson(json['player_stats'])
          : null,

      locationDistance: json['location_distance'] is Map<String, dynamic>
          ? PlayerLocationDistance.fromJson(json['location_distance'])
          : null,

      availability: _safeString(json['availability']),
      attendanceParticipation: _safeString(json['attendance_participation']),
      medicalNotes: _safeString(json['medical_notes']),
      languageSpoken: _safeString(json['language_spoken']),
    );
  }
}

class PlayerStats {
  final int matchesPlayed;
  final int goals;
  final int assists;

  PlayerStats({this.matchesPlayed = 0, this.goals = 0, this.assists = 0});

  factory PlayerStats.fromJson(Map<String, dynamic> json) {
    return PlayerStats(
      matchesPlayed: _safeInt(json['matches_played']),
      goals: _safeInt(json['goals']),
      assists: _safeInt(json['assists']),
    );
  }
}

class PlayerLocationDistance {
  final String location;
  final String? distance;

  PlayerLocationDistance({this.location = '', this.distance});

  factory PlayerLocationDistance.fromJson(Map<String, dynamic> json) {
    return PlayerLocationDistance(
      location: _safeString(json['location']),
      distance: json['distance']?.toString(),
    );
  }
}

class ClubReview {
  final int id;
  final String roleType;
  final int roleId;
  final int reviewerUserId;
  final String reviewerName;
  final String reviewerRole;
  final String reviewerEmail;
  final String reviewerCompanyName;
  final String reviewerCompanyLogo;
  final String? reviewerCompanyLogoUrl;
  final double rating;
  final String review;
  final String reviewStatus;
  final String? statusReason;
  final int? reviewedBy;
  final String? reviewedAt;
  final String createdAt;
  final String updatedAt;

  ClubReview({
    this.id = 0,
    this.roleType = '',
    this.roleId = 0,
    this.reviewerUserId = 0,
    this.reviewerName = '',
    this.reviewerRole = '',
    this.reviewerEmail = '',
    this.reviewerCompanyName = '',
    this.reviewerCompanyLogo = '',
    this.reviewerCompanyLogoUrl,
    this.rating = 0.0,
    this.review = '',
    this.reviewStatus = '',
    this.statusReason,
    this.reviewedBy,
    this.reviewedAt,
    this.createdAt = '',
    this.updatedAt = '',
  });

  factory ClubReview.fromJson(Map<String, dynamic> json) {
    return ClubReview(
      id: _safeInt(json['id']),
      roleType: _safeString(json['role_type']),
      roleId: _safeInt(json['role_id']),
      reviewerUserId: _safeInt(json['reviewer_user_id']),
      reviewerName: _safeString(json['reviewer_name']),
      reviewerRole: _safeString(json['reviewer_role']),
      reviewerEmail: _safeString(json['reviewer_email']),
      reviewerCompanyName: _safeString(json['reviewer_company_name']),
      reviewerCompanyLogo: _safeString(json['reviewer_company_logo']),
      reviewerCompanyLogoUrl: json['reviewer_company_logo_url']?.toString(),
      rating: _safeDouble(json['rating']),
      review: _safeString(json['review']),
      reviewStatus: _safeString(json['review_status']),
      statusReason: json['status_reason']?.toString(),
      reviewedBy: json['reviewed_by'] == null ? null : _safeInt(json['reviewed_by']),
      reviewedAt: json['reviewed_at']?.toString(),
      createdAt: _safeString(json['created_at']),
      updatedAt: _safeString(json['updated_at']),
    );
  }
}
