import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:smart_sports/common/models/club_item.dart';
import 'package:smart_sports/onboarding/models/landing_data_model.dart';

import '../../clubs/models/club_address.dart';

class NearbyClubBranch {
  final int clubId;
  final String clubName;
  final int branchId;
  final String branchName;
  final bool isFavorite;
  final double distanceMiles;
  final LatLng coordinates;
  final String fullAddress;
  final String city;
  final String state;
  final List<String> sports;
  final int coachesCount;
  final int courtsCount;
  final double rating;
  final String? slotStatusDate;
  final String slotsStatus;
  final int slotsAvailable;
  final int slotsRushing;
  final int slotsNotAvailable;
  final String? clubBranchImageUrl;
  final String? shareUrl;
  final int maxDiscount;
  final String? discountValue;

  NearbyClubBranch({
    required this.clubId,
    required this.clubName,
    required this.branchId,
    required this.branchName,
    required this.isFavorite,
    required this.distanceMiles,
    required this.coordinates,
    required this.fullAddress,
    this.city = '',
    this.state = '',
    required this.sports,
    required this.coachesCount,
    required this.courtsCount,
    required this.rating,
    this.slotStatusDate,
    this.slotsStatus = 'available',
    this.slotsAvailable = 0,
    this.slotsRushing = 0,
    this.slotsNotAvailable = 0,
    this.clubBranchImageUrl,
    this.shareUrl,
    this.maxDiscount = 0,
    this.discountValue,
  });

  factory NearbyClubBranch.fromJson(Map<String, dynamic> json) {
    final coords = json['coordinates'] as Map<String, dynamic>?;
    final address = json['address'] as Map<String, dynamic>?;

    final rawDiscount = json['max_discount'] ??
        json['discount'] ??
        json['discount_percent'] ??
        json['discount_percentage'] ??
        json['special_discount'];
    final int parsedDiscount = rawDiscount is num
        ? rawDiscount.toInt()
        : (double.tryParse(rawDiscount?.toString() ?? '')?.toInt() ?? 0);

    return NearbyClubBranch(
      clubId: json['club_id'] ?? 0,
      clubName: json['club_name'] ?? '',
      branchId: json['branch_id'] ?? 0,
      branchName: json['branch_name'] ?? '',
      isFavorite: json['is_favorite'] ?? false,
      distanceMiles: (json['distance_miles'] as num?)?.toDouble() ?? 0.0,
      coordinates: LatLng(
        (coords?['latitude'] as num?)?.toDouble() ?? 0.0,
        (coords?['longitude'] as num?)?.toDouble() ?? 0.0,
      ),
      fullAddress: address?['full_address'] ?? '',
      city: address?['city']?.toString() ?? '',
      state: address?['state']?.toString() ?? '',
      sports: (json['sports'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      coachesCount: json['coaches_count'] ?? 0,
      courtsCount: json['courts_count'] ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      slotsStatus: json['slots_status'] ?? 'available',
      slotsAvailable: json['slots_available'] ?? 0,
      slotsRushing: json['slots_rushing'] ?? 0,
      slotsNotAvailable: json['slots_not_available'] ?? 0,
      slotStatusDate: json['slot_status_date'],
      clubBranchImageUrl: json['club_branch_image_url'],
      shareUrl: json['share_url']?.toString(),
      maxDiscount: parsedDiscount,
      discountValue: parseClubDiscountLabel(rawDiscount),
    );
  }

  // UI Getters for compatibility
  String get name => branchName;
  String get location {
    final parts = [city, state].where((e) => e.isNotEmpty).toList();
    if (parts.isNotEmpty) {
      return parts.join(', ');
    }
    return fullAddress;
  }

  String get imageUrl =>
      (clubBranchImageUrl != null && clubBranchImageUrl!.isNotEmpty)
      ? clubBranchImageUrl!
      : 'assets/images/elite_sports_arena.jpg';
  String get normalizedSlotsStatus {
    final rawStatus = slotsStatus.trim().toLowerCase();
    if (rawStatus.isEmpty) return 'unknown';

    final normalized = rawStatus.replaceAll('-', '_').replaceAll(' ', '_');
    switch (normalized) {
      case 'available':
        return 'available';
      case 'rushing':
      case 'partial':
        return 'rushing';
      case 'busy':
      case 'booked':
      case 'full':
      case 'unavailable':
      case 'not_available':
      case 'notavailable':
        return 'busy';
      default:
        return normalized;
    }
  }

  String get mapMarkerCode {
    switch (normalizedSlotsStatus) {
      case 'available':
        return 'A';
      case 'rushing':
        return 'R';
      default:
        return 'X';
    }
  }

  String get mapStatusLabel {
    switch (normalizedSlotsStatus) {
      case 'available':
        return 'Available';
      case 'rushing':
        return 'Rushing';
      default:
        return 'Busy';
    }
  }

  String get displayStatus => mapStatusLabel;
  String get discount => discountValue ?? '';
  int get branches => 1; // It's a branch itself
  int get courts => courtsCount;
  int get coaches => coachesCount;
  double get distance => distanceMiles;
  List<String> get sportsNames => sports;

  ClubItem toClubItem() {
    return ClubItem(
      id: branchId,
      userId: 0, // Not provided by nearby branches API
      clubName: branchName,
      clubParentId: clubId,
      noOfUsers: 0,
      sportsNames: sports,
      branches: 1,
      noOfCoaches: coachesCount,
      noOfCourts: courtsCount,
      isDeleted: 0,
      isFavouriteRaw: isFavorite ? 1 : 0,
      ratingValue: rating,
      totalReviews: 0,
      coachImageUrls: const [],
      coachDetails: const [],
      clubBranchImageUrl: clubBranchImageUrl,
      address: ClubAddress(city: city, state: state, country: '', zipCode: ''),
      shareUrl: shareUrl,
      discountValue: discountValue,
    );
  }

  MapData toMapData() {
    return MapData(
      clubId: clubId,
      branchId: branchId,
      branchName: branchName,
      distanceMiles: distanceMiles,
      coordinates: Coordinates(
        latitude: coordinates.latitude,
        longitude: coordinates.longitude,
      ),
      address: MapAddress(
        addressLine1: fullAddress,
        city: city,
        state: state,
        fullAddress: fullAddress,
      ),
      rating: rating.round(),
      exactRating: rating,
      discount: maxDiscount,
      slotsStatus: normalizedSlotsStatus,
    );
  }
}
