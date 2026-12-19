// import 'package:json_annotation/json_annotation.dart';
//
// part 'booking_model.g.dart'; // Generated file
//
// enum BookingStatus {
//   @JsonValue('waiting')
//   waiting,
//   @JsonValue('wait_list_confirmed')
//   waitListConfirmed,
//   @JsonValue('confirmed')
//   confirmed,
//   @JsonValue('cancelled')
//   cancelled,
// }
//
// enum CoachRequestStatus {
//   @JsonValue('pending')
//   pending,
//   @JsonValue('accepted')
//   accepted,
//   @JsonValue('rejected')
//   rejected,
// }
//
// @JsonSerializable()
// class BookingModel {
//   final String id;
//
//   @JsonKey(name: 'venue_name')
//   final String venueName;
//
//   final String location;
//   final double rating;
//
//   @JsonKey(name: 'booking_id')
//   final String bookingId;
//
//   final BookingStatus status;
//   final CoachInfo coach;
//   final List<PlayerInfo> players;
//   final BookingSchedule schedule;
//
//   @JsonKey(name: 'reserved_by')
//   final String reservedBy;
//
//   @JsonKey(name: 'sport_type')
//   final String sportType;
//
//   @JsonKey(name: 'booking_as')
//   final String bookingAs;
//
//   @JsonKey(name: 'coach_request_status')
//   final CoachRequestStatus coachRequestStatus;
//
//   @JsonKey(name: 'equipment_actions')
//   final List<EquipmentAction> equipmentActions;
//
//   BookingModel({
//     required this.id,
//     required this.venueName,
//     required this.location,
//     required this.rating,
//     required this.bookingId,
//     required this.status,
//     required this.coach,
//     required this.players,
//     required this.schedule,
//     required this.reservedBy,
//     required this.sportType,
//     required this.bookingAs,
//     required this.coachRequestStatus,
//     required this.equipmentActions,
//   });
//
//   factory BookingModel.fromJson(Map<String, dynamic> json) =>
//       _$BookingModelFromJson(json);
//
//   Map<String, dynamic> toJson() => _$BookingModelToJson(this);
// }
//
// @JsonSerializable()
// class CoachInfo {
//   final String name;
//   final String email;
//
//   @JsonKey(name: 'image_url')
//   final String imageUrl;
//
//   CoachInfo({
//     required this.name,
//     required this.email,
//     required this.imageUrl,
//   });
//
//   factory CoachInfo.fromJson(Map<String, dynamic> json) =>
//       _$CoachInfoFromJson(json);
//
//   Map<String, dynamic> toJson() => _$CoachInfoToJson(this);
// }
//
// @JsonSerializable()
// class PlayerInfo {
//   final String name;
//
//   @JsonKey(name: 'image_url')
//   final String imageUrl;
//
//   PlayerInfo({
//     required this.name,
//     required this.imageUrl,
//   });
//
//   factory PlayerInfo.fromJson(Map<String, dynamic> json) =>
//       _$PlayerInfoFromJson(json);
//
//   Map<String, dynamic> toJson() => _$PlayerInfoToJson(this);
// }
//
// @JsonSerializable()
// class BookingSchedule {
//   final String court;
//   final int slots;
//   final String date;
//   final String time;
//
//   BookingSchedule({
//     required this.court,
//     required this.slots,
//     required this.date,
//     required this.time,
//   });
//
//   factory BookingSchedule.fromJson(Map<String, dynamic> json) =>
//       _$BookingScheduleFromJson(json);
//
//   Map<String, dynamic> toJson() => _$BookingScheduleToJson(this);
// }
//
// @JsonSerializable()
// class EquipmentAction {
//   final String type;
//   final String label;
//
//   EquipmentAction({
//     required this.type,
//     required this.label,
//   });
//
//   factory EquipmentAction.fromJson(Map<String, dynamic> json) =>
//       _$EquipmentActionFromJson(json);
//
//   Map<String, dynamic> toJson() => _$EquipmentActionToJson(this);
// }
//
// // Mock data - kept for backward compatibility during migration
// class MockBookingData {
//   static List<BookingModel> getBookings() {
//     return [
//       BookingModel(
//         id: '1',
//         venueName: 'Elite Sports Arena',
//         location: 'Los Angeles, CA',
//         rating: 4.8,
//         bookingId: '26384624',
//         status: BookingStatus.waiting,
//         coach: CoachInfo(
//           name: 'Elijah Scott',
//           email: 'Elijahscott@Gmail.Com',
//           imageUrl: '',
//         ),
//         players: [
//           PlayerInfo(name: 'Player 1', imageUrl: ''),
//           PlayerInfo(name: 'Player 2', imageUrl: ''),
//           PlayerInfo(name: 'Player 3', imageUrl: ''),
//           PlayerInfo(name: 'Player 4', imageUrl: ''),
//         ],
//         schedule: BookingSchedule(
//           court: 'Court 1',
//           slots: 3,
//           date: 'Thu, Apr 24, 2025',
//           time: '08:30 - 10:30',
//         ),
//         reservedBy: 'Members Sports Academy',
//         sportType: 'Basketball',
//         bookingAs: 'Owner',
//         coachRequestStatus: CoachRequestStatus.pending,
//         equipmentActions: [
//           EquipmentAction(type: 'purchase', label: 'Purchase'),
//           EquipmentAction(type: 'repair', label: 'Repair'),
//         ],
//       ),
//       BookingModel(
//         id: '2',
//         venueName: 'Elite Sports Arena',
//         location: 'Los Angeles, CA',
//         rating: 4.8,
//         bookingId: '26384625',
//         status: BookingStatus.waitListConfirmed,
//         coach: CoachInfo(
//           name: 'Elijah Scott',
//           email: 'Elijahscott@Gmail.Com',
//           imageUrl: '',
//         ),
//         players: [
//           PlayerInfo(name: 'Player 1', imageUrl: ''),
//           PlayerInfo(name: 'Player 2', imageUrl: ''),
//           PlayerInfo(name: 'Player 3', imageUrl: ''),
//           PlayerInfo(name: 'Player 4', imageUrl: ''),
//         ],
//         schedule: BookingSchedule(
//           court: 'Court 1',
//           slots: 3,
//           date: 'Thu, Apr 24, 2025',
//           time: '08:30 - 10:30',
//         ),
//         reservedBy: 'Members Sports Academy',
//         sportType: 'Basketball',
//         bookingAs: 'Owner',
//         coachRequestStatus: CoachRequestStatus.pending,
//         equipmentActions: [
//           EquipmentAction(type: 'purchase', label: 'Purchase'),
//           EquipmentAction(type: 'repair', label: 'Repair'),
//         ],
//       ),
//       BookingModel(
//         id: '3',
//         venueName: 'Elite Sports Arena',
//         location: 'Los Angeles, CA',
//         rating: 4.8,
//         bookingId: '26384626',
//         status: BookingStatus.confirmed,
//         coach: CoachInfo(
//           name: 'Elijah Scott',
//           email: 'Elijahscott@Gmail.Com',
//           imageUrl: '',
//         ),
//         players: [
//           PlayerInfo(name: 'Player 1', imageUrl: ''),
//           PlayerInfo(name: 'Player 2', imageUrl: ''),
//           PlayerInfo(name: 'Player 3', imageUrl: ''),
//           PlayerInfo(name: 'Player 4', imageUrl: ''),
//         ],
//         schedule: BookingSchedule(
//           court: 'Court 1',
//           slots: 3,
//           date: 'Thu, Apr 24, 2025',
//           time: '08:30 - 10:30',
//         ),
//         reservedBy: 'Members Sports Academy',
//         sportType: 'Basketball',
//         bookingAs: 'Owner',
//         coachRequestStatus: CoachRequestStatus.accepted,
//         equipmentActions: [
//           EquipmentAction(type: 'purchase', label: 'Purchase'),
//           EquipmentAction(type: 'repair', label: 'Repair'),
//         ],
//       ),
//     ];
//   }
// }

import 'package:json_annotation/json_annotation.dart';
import 'booking_checkout_details_response_model.dart';

part 'booking_model.g.dart';

enum BookingRequestStatus {
  @JsonValue('pending')
  pending,

  @JsonValue('accepted')
  accepted,

  @JsonValue('rejected')
  rejected,

  @JsonValue('requested')
  requested,

  @JsonValue('waiting')
  waiting,

  @JsonValue('request_to_play')
  requestToPlay,

  @JsonValue('confirmed')
  confirmed,

  @JsonValue('wait_list_confirmed')
  waitListConfirmed,

  @JsonValue('joining')
  joining,
}

@JsonSerializable()
class BookingListResponse {
  final List<BookingModel> data;
  final BookingLinks? links;
  final BookingMeta? meta;

  BookingListResponse({
    required this.data,
    this.links,
    this.meta,
  });

  factory BookingListResponse.fromJson(Map<String, dynamic> json) {
    List<BookingModel> bookingList = [];
    if (json.containsKey('data')) {
      final rawData = json['data'];
      if (rawData is List) {
        bookingList = rawData
            .map((e) => BookingModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } else if (rawData is Map) {
        bookingList = [
          BookingModel.fromJson(Map<String, dynamic>.from(rawData))
        ];
      }
    } else if (json.containsKey('booking_id')) {
      bookingList = [BookingModel.fromJson(json)];
    }

    BookingLinks? links;
    if (json['links'] != null && json['links'] is Map) {
      try {
        links = BookingLinks.fromJson(Map<String, dynamic>.from(json['links'] as Map));
      } catch (_) {}
    }

    BookingMeta? meta;
    if (json['meta'] != null && json['meta'] is Map) {
      try {
        meta = BookingMeta.fromJson(Map<String, dynamic>.from(json['meta'] as Map));
      } catch (_) {}
    }

    return BookingListResponse(
      data: bookingList,
      links: links,
      meta: meta,
    );
  }

  Map<String, dynamic> toJson() => _$BookingListResponseToJson(this);
}

@JsonSerializable()
class BookingModel {
  @JsonKey(name: 'booking_id', defaultValue: 0)
  final int bookingId;

  @JsonKey(name: 'no_guest_inviting')
  final int? noGuestInviting;

  @JsonKey(name: 'max_guest_capacity')
  final int? maxGuestCapacity;

  @JsonKey(name: 'max_teams_allowed')
  final int? maxTeamsAllowed;

  @JsonKey(name: 'max_players')
  final int? maxPlayers;

  @JsonKey(name: 'share_url')
  final String? shareUrl;

  @JsonKey(name: 'club_rating', defaultValue: 0)
  final num clubRating;

  @JsonKey(name: 'booking_as', readValue: _readBookingAs)
  final String bookingAs;

  @JsonKey(name: 'booking_as_role')
  final String? bookingAsRole;

  @JsonKey(name: 'status', fromJson: _statusFromJson, toJson: _statusToJson)
  final BookingRequestStatus? requestStatus;

  @JsonKey(name: 'status_label')
  final String? statusLabel;

  @JsonKey(name: 'booking_type')
  final String? bookingType;

  @JsonKey(name: 'total_slots')
  final int? totalSlots;

  @JsonKey(name: 'confirmed_slots')
  final int? confirmedSlots;

  @JsonKey(name: 'total_waitlisted_slots')
  final int? totalWaitlistedSlots;

  @JsonKey(name: 'confirmed_waitlisted_slots')
  final int? confirmedWaitlistedSlots;

  @JsonKey(name: 'attendance_status')
  final String? attendanceStatus;

  @JsonKey(name: 'can_check_in')
  final bool? canCheckIn;

  @JsonKey(name: 'first_slot_start')
  final String? firstSlotStart;

  @JsonKey(name: 'check_in_available_at')
  final String? checkInAvailableAt;

  @JsonKey(name: 'cancelled_at')
  final String? cancelledAt;

  final ClubInfo club;

  @JsonKey(name: 'sport_type')
  final SportTypeInfo sportType;

  @JsonKey(name: 'coach_count', defaultValue: 0)
  final int coachCount;

  @JsonKey(defaultValue: [])
  final List<CoachInfo> coaches;

  @JsonKey(name: 'player_count', defaultValue: 0)
  final int playerCount;

  @JsonKey(defaultValue: [])
  final List<PlayerInfo> players;

  @JsonKey(name: 'requested_player_count')
  final int? requestedPlayerCount;

  @JsonKey(name: 'requested_players')
  final List<PlayerInfo>? requestedPlayers;

  @JsonKey(name: 'reserved_by')
  final ReservedByInfo reservedBy;

  @JsonKey(name: 'booking_schedule', defaultValue: [])
  final List<BookingSchedule> bookingSchedule;

  final List<BookingTeam>? teams;

  @JsonKey(name: 'distance', fromJson: _distanceFromJson)
  final String? distance;

  @JsonKey(includeFromJson: false, includeToJson: false)
  final List<EquipmentAction> equipmentActions;

  BookingModel({
    required this.bookingId,
    this.noGuestInviting,
    this.maxGuestCapacity,
    this.maxTeamsAllowed,
    this.maxPlayers,
    this.shareUrl,
    required this.clubRating,
    required this.bookingAs,
    this.bookingAsRole,
    required this.requestStatus,
    this.statusLabel,
    this.bookingType,
    this.totalSlots,
    this.confirmedSlots,
    this.totalWaitlistedSlots,
    this.confirmedWaitlistedSlots,
    this.attendanceStatus,
    this.canCheckIn,
    this.firstSlotStart,
    this.checkInAvailableAt,
    required this.cancelledAt,
    required this.club,
    required this.sportType,
    required this.coachCount,
    required this.coaches,
    required this.playerCount,
    required this.players,
    this.requestedPlayerCount,
    this.requestedPlayers,
    required this.reservedBy,
    required this.bookingSchedule,
    this.teams,
    this.equipmentActions = const [],
    this.distance,
  });

  BookingModel copyWith({
    int? bookingId,
    int? noGuestInviting,
    int? maxGuestCapacity,
    int? maxTeamsAllowed,
    int? maxPlayers,
    String? shareUrl,
    num? clubRating,
    String? bookingAs,
    String? bookingAsRole,
    BookingRequestStatus? requestStatus,
    String? statusLabel,
    String? bookingType,
    int? totalSlots,
    int? confirmedSlots,
    int? totalWaitlistedSlots,
    int? confirmedWaitlistedSlots,
    String? attendanceStatus,
    bool? canCheckIn,
    String? firstSlotStart,
    String? checkInAvailableAt,
    String? cancelledAt,
    ClubInfo? club,
    SportTypeInfo? sportType,
    int? coachCount,
    List<CoachInfo>? coaches,
    int? playerCount,
    List<PlayerInfo>? players,
    int? requestedPlayerCount,
    List<PlayerInfo>? requestedPlayers,
    ReservedByInfo? reservedBy,
    List<BookingSchedule>? bookingSchedule,
    List<BookingTeam>? teams,
    List<EquipmentAction>? equipmentActions,
    String? distance,
  }) {
    return BookingModel(
      bookingId: bookingId ?? this.bookingId,
      noGuestInviting: noGuestInviting ?? this.noGuestInviting,
      maxGuestCapacity: maxGuestCapacity ?? this.maxGuestCapacity,
      maxTeamsAllowed: maxTeamsAllowed ?? this.maxTeamsAllowed,
      maxPlayers: maxPlayers ?? this.maxPlayers,
      shareUrl: shareUrl ?? this.shareUrl,
      clubRating: clubRating ?? this.clubRating,
      bookingAs: bookingAs ?? this.bookingAs,
      bookingAsRole: bookingAsRole ?? this.bookingAsRole,
      requestStatus: requestStatus ?? this.requestStatus,
      statusLabel: statusLabel ?? this.statusLabel,
      bookingType: bookingType ?? this.bookingType,
      totalSlots: totalSlots ?? this.totalSlots,
      confirmedSlots: confirmedSlots ?? this.confirmedSlots,
      totalWaitlistedSlots: totalWaitlistedSlots ?? this.totalWaitlistedSlots,
      confirmedWaitlistedSlots:
          confirmedWaitlistedSlots ?? this.confirmedWaitlistedSlots,
      attendanceStatus: attendanceStatus ?? this.attendanceStatus,
      canCheckIn: canCheckIn ?? this.canCheckIn,
      firstSlotStart: firstSlotStart ?? this.firstSlotStart,
      checkInAvailableAt: checkInAvailableAt ?? this.checkInAvailableAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      club: club ?? this.club,
      sportType: sportType ?? this.sportType,
      coachCount: coachCount ?? this.coachCount,
      coaches: coaches ?? this.coaches,
      playerCount: playerCount ?? this.playerCount,
      players: players ?? this.players,
      requestedPlayerCount: requestedPlayerCount ?? this.requestedPlayerCount,
      requestedPlayers: requestedPlayers ?? this.requestedPlayers,
      reservedBy: reservedBy ?? this.reservedBy,
      bookingSchedule: bookingSchedule ?? this.bookingSchedule,
      teams: teams ?? this.teams,
      equipmentActions: equipmentActions ?? this.equipmentActions,
      distance: distance ?? this.distance,
    );
  }

  factory BookingModel.fromJson(Map<String, dynamic> json) =>
      _$BookingModelFromJson(json);

  Map<String, dynamic> toJson() => _$BookingModelToJson(this);
}

@JsonSerializable()
class ClubInfo {
  @JsonKey(defaultValue: 0)
  final int id;
  final String name;

  @JsonKey(name: 'club_branch_image_url')
  final String? clubBranchImageUrl;

  @JsonKey(defaultValue: 0.0)
  final num rating;

  @JsonKey(name: 'rating_summary')
  final RatingSummary ratingSummary;

  final ClubAddress address;

  ClubInfo({
    this.id = 0,
    required this.name,
    this.clubBranchImageUrl,
    this.rating = 0.0,
    required this.ratingSummary,
    required this.address,
  });

  factory ClubInfo.fromJson(Map<String, dynamic> json) =>
      _$ClubInfoFromJson(json);

  Map<String, dynamic> toJson() => _$ClubInfoToJson(this);
}

@JsonSerializable()
class RatingSummary {
  @JsonKey(name: 'average_rating', defaultValue: 0.0)
  final num averageRating;

  @JsonKey(name: 'total_reviews', defaultValue: 0)
  final int totalReviews;

  RatingSummary({this.averageRating = 0.0, this.totalReviews = 0});

  factory RatingSummary.fromJson(Map<String, dynamic> json) =>
      _$RatingSummaryFromJson(json);

  Map<String, dynamic> toJson() => _$RatingSummaryToJson(this);
}

@JsonSerializable()
class ClubAddress {
  final String? line1;
  final String? line2;
  final String? city;
  final String? state;
  final String? zip;

  ClubAddress({
    required this.line1,
    required this.line2,
    required this.city,
    required this.state,
    required this.zip,
  });

  factory ClubAddress.fromJson(Map<String, dynamic> json) =>
      _$ClubAddressFromJson(json);

  Map<String, dynamic> toJson() => _$ClubAddressToJson(this);
}

@JsonSerializable()
class SportTypeInfo {
  @JsonKey(defaultValue: 0)
  final int id;
  final String name;

  SportTypeInfo({this.id = 0, required this.name});

  factory SportTypeInfo.fromJson(Map<String, dynamic> json) =>
      _$SportTypeInfoFromJson(json);

  Map<String, dynamic> toJson() => _$SportTypeInfoToJson(this);
}

class CoachInfo {
  final int id;
  final String name;
  final String? email;
  final String? imageUrl;
  final double? rating;
  final int? reviewsCount;
  final String? genderPreference;
  final String? specialization;
  final String? experience;
  final String? certification;
  final String? certificationUrl;
  final String? language;
  final String? availability;
  final String? distance;
  final String? hourlyRate;

  CoachInfo({
    this.id = 0,
    required this.name,
    this.email,
    this.imageUrl,
    this.rating,
    this.reviewsCount,
    this.genderPreference,
    this.specialization,
    this.experience,
    this.certification,
    this.certificationUrl,
    this.language,
    this.availability,
    this.distance,
    this.hourlyRate,
  });

  factory CoachInfo.fromBookingCoach(BookingCoachModel coach) {
    final resolvedName = (coach.coachName ?? coach.name ?? '').trim();
    return CoachInfo(
      id: coach.coachId ?? coach.id ?? 0,
      name: resolvedName.isNotEmpty ? resolvedName : 'Coach',
      email: coach.email,
      imageUrl: coach.effectiveImageUrl,
      rating: coach.rating,
      reviewsCount: coach.reviewsCount,
      genderPreference: coach.formattedGenderPreference,
      specialization: coach.formattedSpecialization,
      experience: coach.formattedExperience,
      certification: coach.formattedCertification,
      certificationUrl: coach.primaryCertificationUrl,
      language: coach.formattedLanguage,
      availability: coach.formattedAvailability,
      distance: coach.distance,
      hourlyRate: coach.formattedHourlyRate,
    );
  }

  factory CoachInfo.fromJson(Map<String, dynamic> json) {
    final parsed = BookingCoachModel.fromJson(json);
    final rawName = (parsed.coachName ?? parsed.name ?? '').trim();
    return CoachInfo(
      id: parsed.coachId ?? parsed.id ?? 0,
      name: rawName,
      email: parsed.email,
      imageUrl: parsed.effectiveImageUrl,
      rating: parsed.rating,
      reviewsCount: parsed.reviewsCount,
      genderPreference: parsed.formattedGenderPreference,
      specialization: parsed.formattedSpecialization,
      experience: parsed.formattedExperience,
      certification: parsed.formattedCertification,
      certificationUrl: parsed.primaryCertificationUrl,
      language: parsed.formattedLanguage,
      availability: parsed.formattedAvailability,
      distance: parsed.distance,
      hourlyRate: parsed.formattedHourlyRate,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        if (email != null) 'email': email,
        if (imageUrl != null) 'image_url': imageUrl,
        if (rating != null) 'rating': rating,
        if (reviewsCount != null) 'reviews_count': reviewsCount,
        if (genderPreference != null) 'gender_preference': genderPreference,
        if (specialization != null) 'specialization': specialization,
        if (experience != null) 'experience': experience,
        if (certification != null) 'certification': certification,
        if (certificationUrl != null) 'certification_url': certificationUrl,
        if (language != null) 'language': language,
        if (availability != null) 'availability': availability,
        if (distance != null) 'distance': distance,
        if (hourlyRate != null) 'hourly_rate': hourlyRate,
      };
}

@JsonSerializable()
class PlayerInfo {
  final int? id;
  final String name;

  @JsonKey(name: 'image_url')
  final String? imageUrl;

  final String? status;
  final int? age;

  @JsonKey(name: 'primary_sport')
  final String? primarySport;

  @JsonKey(name: 'club_affiliation')
  final String? clubAffiliation;

  @JsonKey(name: 'skill_level')
  final String? skillLevel;

  @JsonKey(name: 'matches_played')
  final int? matchesPlayed;

  final int? goals;
  final int? assists;
  final String? distance;
  final String? location;
  final String? availability;

  @JsonKey(name: 'attendance_participation')
  final String? attendanceParticipation;

  @JsonKey(name: 'medical_notes')
  final String? medicalNotes;

  @JsonKey(name: 'language_spoken')
  final String? languageSpoken;

  PlayerInfo({
    this.id,
    required this.name,
    this.imageUrl,
    this.status,
    this.age,
    this.primarySport,
    this.clubAffiliation,
    this.skillLevel,
    this.matchesPlayed,
    this.goals,
    this.assists,
    this.distance,
    this.location,
    this.availability,
    this.attendanceParticipation,
    this.medicalNotes,
    this.languageSpoken,
  });

  factory PlayerInfo.fromJson(Map<String, dynamic> json) =>
      _$PlayerInfoFromJson(json);

  Map<String, dynamic> toJson() => _$PlayerInfoToJson(this);
}

@JsonSerializable()
class ReservedByInfo {
  @JsonKey(defaultValue: 0)
  final int id;
  final String name;

  @JsonKey(name: 'company_name')
  final String? companyName;

  final String email;

  ReservedByInfo({
    this.id = 0,
    required this.name,
    required this.companyName,
    required this.email,
  });

  factory ReservedByInfo.fromJson(Map<String, dynamic> json) =>
      _$ReservedByInfoFromJson(json);

  Map<String, dynamic> toJson() => _$ReservedByInfoToJson(this);
}

Object? _readBookingAs(Map json, String key) {
  return json['booking_as_role'] ?? json['booking_as'];
}

BookingRequestStatus? _statusFromJson(dynamic value) {
  if (value == null) return null;
  final str = value.toString().toLowerCase().trim();
  switch (str) {
    case 'pending':
      return BookingRequestStatus.pending;
    case 'accepted':
      return BookingRequestStatus.accepted;
    case 'rejected':
    case 'cancelled':
    case 'canceled':
      return BookingRequestStatus.rejected;
    case 'requested':
      return BookingRequestStatus.requested;
    case 'waiting':
      return BookingRequestStatus.waiting;
    case 'request_to_play':
      return BookingRequestStatus.requestToPlay;
    case 'confirmed':
      return BookingRequestStatus.confirmed;
    case 'waiting_list_confirmed':
    case 'wait_list_confirmed':
      return BookingRequestStatus.waitListConfirmed;
    case 'joining':
      return BookingRequestStatus.joining;
    default:
      return null;
  }
}

String? _statusToJson(BookingRequestStatus? status) {
  if (status == null) return null;
  switch (status) {
    case BookingRequestStatus.pending:
      return 'pending';
    case BookingRequestStatus.accepted:
      return 'accepted';
    case BookingRequestStatus.rejected:
      return 'rejected';
    case BookingRequestStatus.requested:
      return 'requested';
    case BookingRequestStatus.waiting:
      return 'waiting';
    case BookingRequestStatus.requestToPlay:
      return 'request_to_play';
    case BookingRequestStatus.confirmed:
      return 'confirmed';
    case BookingRequestStatus.waitListConfirmed:
      return 'waiting_list_confirmed';
    case BookingRequestStatus.joining:
      return 'joining';
  }
}

String? _courtNoFromJson(dynamic value) {
  if (value == null) return null;
  return value.toString();
}

dynamic _courtNoToJson(String? value) => value;

String? _distanceFromJson(dynamic value) {
  if (value == null) return null;
  return value.toString();
}

@JsonSerializable()
class BookingSchedule {
  @JsonKey(name: 'slot_id')
  final int? slotId;

  @JsonKey(name: 'court_id', defaultValue: 0)
  final int courtId;

  @JsonKey(name: 'court_no', fromJson: _courtNoFromJson, toJson: _courtNoToJson)
  final String? courtNo;

  @JsonKey(name: 'slot_date')
  final String slotDate;

  @JsonKey(name: 'attendance_status')
  final String? attendanceStatus;

  @JsonKey(name: 'checked_in_at')
  final String? checkedInAt;

  final SlotInfo booked;
  final SlotInfo waiting;

  BookingSchedule({
    this.slotId,
    this.courtId = 0,
    this.courtNo,
    required this.slotDate,
    this.attendanceStatus,
    this.checkedInAt,
    required this.booked,
    required this.waiting,
  });

  factory BookingSchedule.fromJson(Map<String, dynamic> json) =>
      _$BookingScheduleFromJson(json);

  Map<String, dynamic> toJson() => _$BookingScheduleToJson(this);
}

@JsonSerializable()
class BookingTeam {
  final int? id;
  final String? team;

  @JsonKey(name: 'court_id')
  final int? courtId;

  final List<PlayerInfo>? players;

  BookingTeam({
    this.id,
    this.team,
    this.courtId,
    this.players,
  });

  factory BookingTeam.fromJson(Map<String, dynamic> json) =>
      _$BookingTeamFromJson(json);

  Map<String, dynamic> toJson() => _$BookingTeamToJson(this);
}

@JsonSerializable()
class SlotInfo {
  @JsonKey(defaultValue: 0)
  final int count;

  @JsonKey(defaultValue: [])
  final List<String> slots;

  const SlotInfo({this.count = 0, this.slots = const []});

  factory SlotInfo.fromJson(Map<String, dynamic> json) =>
      _$SlotInfoFromJson(json);

  Map<String, dynamic> toJson() => _$SlotInfoToJson(this);
}

class EquipmentAction {
  final String type;
  final String label;

  EquipmentAction({required this.type, required this.label});
}

@JsonSerializable()
class BookingLinks {
  final String? first;
  final String? last;
  final String? prev;
  final String? next;

  BookingLinks({
    required this.first,
    required this.last,
    required this.prev,
    required this.next,
  });

  factory BookingLinks.fromJson(Map<String, dynamic> json) =>
      _$BookingLinksFromJson(json);

  Map<String, dynamic> toJson() => _$BookingLinksToJson(this);
}

@JsonSerializable()
class BookingMeta {
  @JsonKey(name: 'current_page', defaultValue: 1)
  final int currentPage;

  final int? from;

  @JsonKey(name: 'last_page', defaultValue: 1)
  final int lastPage;

  final List<MetaLink>? links;

  final String? path;

  @JsonKey(name: 'per_page', defaultValue: 10)
  final int perPage;

  final int? to;

  @JsonKey(defaultValue: 0)
  final int total;

  BookingMeta({
    this.currentPage = 1,
    required this.from,
    this.lastPage = 1,
    required this.links,
    this.path,
    this.perPage = 10,
    required this.to,
    this.total = 0,
  });

  factory BookingMeta.fromJson(Map<String, dynamic> json) =>
      _$BookingMetaFromJson(json);

  Map<String, dynamic> toJson() => _$BookingMetaToJson(this);
}

@JsonSerializable()
class MetaLink {
  final String? url;
  final String label;
  final int? page;
  final bool active;

  MetaLink({
    required this.url,
    required this.label,
    required this.page,
    required this.active,
  });

  factory MetaLink.fromJson(Map<String, dynamic> json) =>
      _$MetaLinkFromJson(json);

  Map<String, dynamic> toJson() => _$MetaLinkToJson(this);
}
