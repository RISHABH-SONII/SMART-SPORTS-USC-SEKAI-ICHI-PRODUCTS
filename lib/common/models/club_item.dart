
// import 'package:json_annotation/json_annotation.dart';
//
// import 'address_item.dart';
//
// part 'club_item.g.dart';
//
// @JsonSerializable(explicitToJson: true)
// class ClubItem {
//   // ---- existing API fields (NO CHANGE) ----
//   final int id;
//   @JsonKey(name: 'user_id') final int userId;
//   @JsonKey(name: 'club_name') final String clubName;
//   @JsonKey(name: 'club_parent_id') final int clubParentId;
//   @JsonKey(name: 'no_of_users') final int noOfUsers;
//   @JsonKey(name: 'is_address_is_same_as_user') final int isAddressSameAsUser;
//   @JsonKey(name: 'address_id') final int addressId;
//   @JsonKey(name: 'is_contact_details_is_same_user') final int isContactDetailsSameUser;
//   @JsonKey(name: 'contact_details_id') final int contactDetailsId;
//   @JsonKey(name: 'sports_is_same_as_user') final int sportsIsSameAsUser;
//   @JsonKey(name: 'sports_names', defaultValue: <String>[]) final List<String> sportsNames;
//   @JsonKey(name: 'subscription_detail_id') final int? subscriptionDetailId;
//   @JsonKey(name: 'is_deleted') final int isDeleted;
//   @JsonKey(name: 'created_at') final String createdAt;
//   @JsonKey(name: 'updated_at') final String updatedAt;
//   final int branches;
//   final int coaches;
//   final AddressItem address;
//
//   ClubItem({
//     required this.id,
//     required this.userId,
//     required this.clubName,
//     required this.clubParentId,
//     required this.noOfUsers,
//     required this.isAddressSameAsUser,
//     required this.addressId,
//     required this.isContactDetailsSameUser,
//     required this.contactDetailsId,
//     required this.sportsIsSameAsUser,
//     required this.sportsNames,
//     this.subscriptionDetailId,
//     required this.isDeleted,
//     required this.createdAt,
//     required this.updatedAt,
//     required this.branches,
//     required this.coaches,
//     required this.address,
//   });
//
//   factory ClubItem.fromJson(Map<String, dynamic> json) =>
//       _$ClubItemFromJson(json);
//
//   Map<String, dynamic> toJson() => _$ClubItemToJson(this);
//
//   // ---------------- UI GETTERS ----------------
//
//   String get name => clubName;
//
//   String get location =>
//       '${address.city}, ${address.state}, ${address.country}';
//
//   bool get isFavorite => false;
//
//   double get distance => 0.0;
//
//   String get discount => '';
//
//   String get imageUrl => 'assets/images/elite_sports_arena.jpg';
//
//   List<String> get coachImages => const [];
//
// // Remove fake availability
//   String get displayStatus => isDeleted == 1 ? 'Inactive' : 'Active';
//
// // You can calculate later from API
//   int get courts => branches; // temporary if API not providing
//
//   double? rating; // remove hardcoded
// }

import 'dart:convert';

import '../../clubs/models/club_address.dart';

String formatImageUrl(String? rawUrl) {
  if (rawUrl == null || rawUrl.trim().isEmpty) return '';
  final url = rawUrl.trim();
  if (url.startsWith('http://') || url.startsWith('https://')) {
    return url;
  }
  const baseUrl = 'https://stg-sports-admin.sekai-ichi.com';
  if (url.startsWith('/')) {
    return '$baseUrl$url';
  }
  if (url.startsWith('images/') || url.startsWith('storage/')) {
    return '$baseUrl/$url';
  }
  return '$baseUrl/images/$url';
}

class ClubCoachItem {
  final int id;
  final int? coachUserId;
  final String name;
  final String sportType;
  final String imageUrl;
  final String? experience;
  final String? certification;
  final String? language;
  final String? availability;
  final double rating;
  final int reviews;
  final String? distance;
  final String? hourlyRate;
  final String? genderPrefer;
  final bool isBlocked;

  const ClubCoachItem({
    required this.id,
    this.coachUserId,
    required this.name,
    required this.sportType,
    required this.imageUrl,
    this.experience,
    this.certification,
    this.language,
    this.availability,
    this.rating = 0.0,
    this.reviews = 0,
    this.distance,
    this.hourlyRate,
    this.genderPrefer,
    this.isBlocked = false,
  });

  static bool _parseBool(dynamic val) {
    if (val == null) return false;
    if (val is bool) return val;
    if (val is num) return val == 1;
    final s = val.toString().trim().toLowerCase();
    return s == 'true' || s == '1' || s == 'yes';
  }

  factory ClubCoachItem.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> coachObj =
        (json['coach'] is Map) ? (json['coach'] as Map<String, dynamic>) : json;

    final String firstName = coachObj['firstname']?.toString() ??
        coachObj['first_name']?.toString() ??
        '';
    final String lastName = coachObj['lastname']?.toString() ??
        coachObj['last_name']?.toString() ??
        '';

    String name = coachObj['name']?.toString() ??
        coachObj['coach_name']?.toString() ??
        '';
    if (name.isEmpty && (firstName.isNotEmpty || lastName.isNotEmpty)) {
      name = '$firstName $lastName'.trim();
    }

    final rawImg = coachObj['company_logo_url']?.toString() ??
        coachObj['company_logo']?.toString() ??
        coachObj['company_image_url']?.toString() ??
        coachObj['img_url']?.toString() ??
        coachObj['image_url']?.toString() ??
        coachObj['avatar']?.toString() ??
        '';

    final String sportType = json['sport_type']?.toString() ??
        json['sport']?.toString() ??
        coachObj['sport_type']?.toString() ??
        coachObj['sport']?.toString() ??
        '';

    final rawCoachUserId = json['coach_user_id'] ?? coachObj['coach_user_id'];
    final int? parsedCoachUserId = rawCoachUserId is int
        ? rawCoachUserId
        : int.tryParse(rawCoachUserId?.toString() ?? '');

    final rawId = json['coach_id'] ??
        json['id'] ??
        coachObj['coach_id'] ??
        coachObj['id'] ??
        coachObj['user_id'] ??
        rawCoachUserId;
    final int parsedId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ?? 0;

    final double parsedRating = (coachObj['avg_rating'] is num)
        ? (coachObj['avg_rating'] as num).toDouble()
        : (coachObj['rating'] is num)
            ? (coachObj['rating'] as num).toDouble()
            : double.tryParse(coachObj['avg_rating']?.toString() ??
                    coachObj['rating']?.toString() ??
                    '') ??
                0.0;

    final int parsedReviews = (coachObj['total_reviews'] is num)
        ? (coachObj['total_reviews'] as num).toInt()
        : int.tryParse(coachObj['total_reviews']?.toString() ?? '') ?? 0;

    final rateVal = coachObj['hourly_session_rate']?.toString();
    final curr = coachObj['currency']?.toString();
    String? hourlyRate;
    if (rateVal != null && rateVal.isNotEmpty && rateVal != 'null') {
      hourlyRate = '${curr != null && curr.isNotEmpty ? curr : "\$"} $rateVal';
    }

    final distVal = coachObj['distance']?.toString();
    final distUnit = coachObj['distance_unit']?.toString() ?? 'KM';
    String? distance;
    if (distVal != null && distVal.isNotEmpty && distVal != 'null') {
      distance = '$distVal $distUnit';
    }

    return ClubCoachItem(
      id: parsedId,
      coachUserId: parsedCoachUserId,
      name: name,
      sportType: sportType,
      imageUrl: formatImageUrl(rawImg),
      rating: parsedRating,
      reviews: parsedReviews,
      hourlyRate: hourlyRate,
      distance: distance,
      language: coachObj['language_spoken']?.toString(),
      genderPrefer: coachObj['gender_preference']?.toString(),
      isBlocked: _parseBool(json['is_availability_blocked']) ||
          _parseBool(coachObj['is_availability_blocked']) ||
          _parseBool(json['blocked']) ||
          _parseBool(coachObj['blocked']) ||
          _parseBool(json['is_block']) ||
          _parseBool(coachObj['is_block']) ||
          _parseBool(json['is_blocked']) ||
          _parseBool(coachObj['is_blocked']),
    );
  }
}

class ClubItem {
  final int id;
  final int userId;
  final String clubName;
  final int clubParentId;
  final int noOfUsers;
  final List<String> sportsNames;
  final int branches;
  final int noOfCoaches;
  final int noOfCourts;
  final int isDeleted;
  final int isFavouriteRaw;
  final double ratingValue;
  final int totalReviews;
  final List<String> coachImageUrls;
  final List<ClubCoachItem> coachDetails;
  final String? clubBranchImageUrl;
  final ClubAddress? address;
  final List<int> branchIds;
  final String? shareUrl;
  final String? discountValue;

  ClubItem({
    required this.id,
    required this.userId,
    required this.clubName,
    required this.clubParentId,
    required this.noOfUsers,
    required this.sportsNames,
    required this.branches,
    required this.noOfCoaches,
    required this.noOfCourts,
    required this.isDeleted,
    required this.isFavouriteRaw,
    required this.ratingValue,
    required this.totalReviews,
    required this.coachImageUrls,
    required this.coachDetails,
    this.clubBranchImageUrl,
    this.address,
    this.branchIds = const [],
    this.shareUrl,
    this.discountValue,
  });

  factory ClubItem.fromJson(Map<String, dynamic> json) {
    final coachesList = json['coaches'] is List
        ? json['coaches'] as List
        : (json['parent_assigned_coaches'] is List
            ? json['parent_assigned_coaches'] as List
            : []);

    final coachImages = coachesList
        .map((c) {
          if (c is Map) {
            final Map<String, dynamic> coachObj = (c['coach'] is Map)
                ? (c['coach'] as Map<String, dynamic>)
                : c as Map<String, dynamic>;
            final raw = coachObj['company_logo_url']?.toString() ??
                coachObj['company_logo']?.toString() ??
                coachObj['company_image_url']?.toString() ??
                coachObj['image_url']?.toString() ??
                '';
            return formatImageUrl(raw);
          }
          return '';
        })
        .where((url) => url.isNotEmpty)
        .toList();

    final coachDetailsList = coachesList
        .whereType<Map<String, dynamic>>()
        .map((c) => ClubCoachItem.fromJson(c))
        .toList();

    double parsedRating = 0.0;
    int parsedReviews = 0;
    final ratingRaw = json['rating'];
    if (ratingRaw != null) {
      parsedRating = (ratingRaw as num).toDouble();
    }
    final summary = json['rating_summary'];
    if (summary is Map) {
      final avg = summary['average_rating'];
      if (avg != null && parsedRating == 0.0)
        parsedRating = (avg as num).toDouble();
      final reviews = summary['total_reviews'];
      if (reviews != null) parsedReviews = (reviews as num).toInt();
    }

    final List<int> parsedBranchIds = [];
    if (json['branches'] is List) {
      for (final b in json['branches']) {
        if (b is Map && b['id'] != null) {
          final bId = (b['id'] as num).toInt();
          parsedBranchIds.add(bId);
        }
      }
    }

    return ClubItem(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 0,
      clubName: json['club_name'] ?? '',
      clubParentId: json['club_parent_id'] ?? 0,
      noOfUsers: json['no_of_users'] ?? 0,
      sportsNames: _parseSportsNames(json['sports_names']),
      branches: json['branches'] is List
          ? (json['branches'] as List).length
          : (json['branches'] as int? ?? 0),
      noOfCoaches: json['no_of_coaches'] as int? ?? coachesList.length,
      noOfCourts: json['no_of_courts'] as int? ?? 0,
      isDeleted: json['is_deleted'] ?? 0,
      isFavouriteRaw: json['is_favourite'] as int? ?? 0,
      ratingValue: parsedRating,
      totalReviews: parsedReviews,
      coachImageUrls: coachImages,
      coachDetails: coachDetailsList,
      clubBranchImageUrl: json['club_branch_image_url']?.toString(),
      address: json['address'] != null
          ? ClubAddress.fromJson(json['address'])
          : null,
      branchIds: parsedBranchIds,
      shareUrl: json['share_url']?.toString(),
      discountValue: parseClubDiscountLabel(
        json['discount'] ??
            json['discount_percent'] ??
            json['discount_percentage'] ??
            json['max_discount'] ??
            json['special_discount'],
        sports: json['sports'] is List ? json['sports'] as List : null,
      ),
    );
  }

  // =============================
  // UI GETTERS
  // =============================

  String get name => clubName;

  String get location {
    final addr = address;
    if (addr == null) return 'No address available';

    final parts = [addr.city, addr.state].where((e) => e.isNotEmpty).toList();

    return parts.join(', ');
  }

  int get coaches => noOfCoaches;
  int get courts => noOfCourts;
  String get displayStatus => isDeleted == 1 ? 'Inactive' : 'Active';

  double get distance => 0.0;

  String get discount => discountValue ?? '';

  bool get isFavorite => isFavouriteRaw == 1;

  double get rating => ratingValue;

  List<String> get coachImages => coachImageUrls;

  String get imageUrl => clubBranchImageUrl ?? '';
}

List<String> _parseSportsNames(dynamic value) {
  if (value == null) return [];
  if (value is List) return value.map((e) => e.toString()).toList();
  if (value is String) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {}
  }
  return [];
}

String? parseClubDiscountLabel(dynamic rawDiscount, {List<dynamic>? sports}) {
  String formatNum(num val) {
    if (val <= 0) return '';
    final formatted = val == val.truncateToDouble()
        ? val.toInt().toString()
        : val.toStringAsFixed(1);
    return '$formatted% off';
  }

  if (rawDiscount != null) {
    if (rawDiscount is num) return formatNum(rawDiscount);
    final str = rawDiscount.toString().trim();
    if (str.isNotEmpty && str.toLowerCase() != 'null') {
      final parsed = num.tryParse(
        str.replaceAll('%', '').replaceAll(RegExp('off', caseSensitive: false), '').trim(),
      );
      if (parsed != null) return formatNum(parsed);
      return str;
    }
  }

  if (sports != null) {
    double maxDiscount = 0;
    bool foundDiscountField = false;
    for (final sport in sports) {
      if (sport is! Map) continue;
      final schedules = sport['schedules'];
      if (schedules is! List) continue;
      for (final sched in schedules) {
        if (sched is! Map) continue;
        final courts = sched['courts'];
        if (courts is! List) continue;
        for (final court in courts) {
          if (court is! Map || court['discount'] == null) continue;
          foundDiscountField = true;
          final d = double.tryParse(court['discount'].toString()) ?? 0;
          if (d > maxDiscount) maxDiscount = d;
        }
      }
    }
    if (maxDiscount > 0) return formatNum(maxDiscount);
    if (foundDiscountField) return '';
  }

  return null;
}
