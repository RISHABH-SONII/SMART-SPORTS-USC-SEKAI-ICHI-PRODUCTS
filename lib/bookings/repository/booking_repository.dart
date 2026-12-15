import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../common/repository/base_repository.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/exceptions/api_exception.dart';
import '../models/booking_checkout_details_response_model.dart';
import '../models/booking_model.dart';
import '../models/calendar_response_model.dart';
import '../models/full_slots_response_model.dart';
import '../models/player_list_response_model.dart';
import '../models/repeated_slots_response_model.dart';
import '../models/schedule_response_model.dart';
import '../widgets/coach_card.dart';

/// Booking repository for handling all booking-related API calls
class BookingRepository extends BaseRepository {
  /// Get all bookings with optional filters
  Future<List<BookingModel>> getBookings({
    Map<String, String>? filters,
    int? page,
    int? limit,
  }) async {
    final queryParams = <String, String>{};
    if (page != null) queryParams['page'] = page.toString();
    if (limit != null) queryParams['limit'] = limit.toString();
    if (filters != null) queryParams.addAll(filters);

    return await handleListResponse<BookingModel>(
      networkClient.get<List<dynamic>>(
        ApiEndpoints.getBookingsUrl(),
        queryParameters: queryParams.isEmpty ? null : queryParams,
        fromJson: (data) => data as List<dynamic>,
      ),
      (json) => BookingModel.fromJson(json),
    );
  }

  /// Get paginated bookings with metadata
  Future<BookingListResponse> fetchPaginatedBookings({
    int page = 1,
    int perPage = 10,
    String eventTime = 'upcoming',
    String bookingType = 'my_bookings',
    String? commonSearch,
    String? searchBySports,
    String? searchByClubName,
    String? searchByCoach,
    String? searchByRating,
    String? searchByLocationCity,
    String? bookingDateFrom,
    String? bookingDateTo,
    String? bookingTimeFrom,
    String? bookingTimeTo,
    String? bookingDay,
    String? bookingStatus,
    bool? isCancelled,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'per_page': perPage.toString(),
      'sort_by': 'id',
      'sort_order': 'desc',
      'event_time': eventTime,
      'booking_type': bookingType,
      if (commonSearch != null && commonSearch.trim().isNotEmpty)
        'common_search': commonSearch.trim(),
      if (searchBySports != null && searchBySports.trim().isNotEmpty)
        'search_by_sports': searchBySports.trim(),
      if (searchByClubName != null && searchByClubName.trim().isNotEmpty)
        'search_by_club_name': searchByClubName.trim(),
      if (searchByCoach != null && searchByCoach.trim().isNotEmpty)
        'search_by_coach': searchByCoach.trim(),
      if (searchByRating != null && searchByRating.trim().isNotEmpty)
        'search_by_rating': searchByRating.trim(),
      if (searchByLocationCity != null &&
          searchByLocationCity.trim().isNotEmpty)
        'search_by_location_city': searchByLocationCity.trim(),
      if (bookingDateFrom != null && bookingDateFrom.trim().isNotEmpty)
        'booking_date_from': bookingDateFrom.trim(),
      if (bookingDateTo != null && bookingDateTo.trim().isNotEmpty)
        'booking_date_to': bookingDateTo.trim(),
      if (bookingTimeFrom != null && bookingTimeFrom.trim().isNotEmpty)
        'booking_time_from': bookingTimeFrom.trim(),
      if (bookingTimeTo != null && bookingTimeTo.trim().isNotEmpty)
        'booking_time_to': bookingTimeTo.trim(),
      if (bookingDay != null && bookingDay.trim().isNotEmpty)
        'booking_day': bookingDay.trim(),
      if (bookingStatus != null && bookingStatus.trim().isNotEmpty)
        'booking_status': bookingStatus.trim(),
      if (isCancelled == true) 'is_cancelled': 'true',
    };

    return await handleResponse(
      networkClient.get<BookingListResponse>(
        ApiEndpoints.getBookingsUrl(),
        queryParameters: queryParams,
        fromJson: (data) {
          if (data is List) {
            return BookingListResponse(
              data: data
                  .map(
                    (e) => BookingModel.fromJson(
                      Map<String, dynamic>.from(e as Map),
                    ),
                  )
                  .toList(),
            );
          }
          return BookingListResponse.fromJson(data as Map<String, dynamic>);
        },
      ),
    );
  }

  /// Get booking details by ID
  Future<BookingModel> getBookingDetails(String bookingId) async {
    return await handleResponse(
      networkClient.get<BookingModel>(
        ApiEndpoints.getBookingDetailsUrl(bookingId),
        fromJson: (data) => BookingModel.fromJson(data as Map<String, dynamic>),
      ),
    );
  }

  /// Get booking checkout details by ID (returns raw map for payment details screen)
  Future<Map<String, dynamic>> getBookingCheckoutDetails(
    String bookingId,
  ) async {
    return await handleResponse(
      networkClient.get<Map<String, dynamic>>(
        ApiEndpoints.getBookingDetailsUrl(bookingId),
        fromJson: (data) => data as Map<String, dynamic>,
      ),
    );
  }

  /// Get typed booking checkout details by ID
  Future<BookingCheckoutDetailsResponse> getBookingCheckoutDetailsResponse(
    String bookingId, {
    bool showMoreDetails = false,
  }) async {
    return await handleResponse(
      networkClient.get<BookingCheckoutDetailsResponse>(
        ApiEndpoints.getBookingDetailsUrl(
          bookingId,
          showMoreDetails: showMoreDetails,
        ),
        fromJson: (data) => BookingCheckoutDetailsResponse.fromJson(
          data as Map<String, dynamic>,
        ),
      ),
    );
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
    return cleaned;
  }

  String _formatYearMonth(dynamic value, [String fallback = '']) {
    if (value == null) return fallback;
    final str = value.toString().trim();
    if (str.isEmpty) return fallback;

    final match = RegExp(r'^(\d{4})-(\d{1,2})').firstMatch(str);
    if (match != null) {
      final year = match.group(1)!;
      final month = match.group(2)!.padLeft(2, '0');
      return '$year-$month';
    }

    try {
      final dt = DateFormat('MMMM, yyyy').parse(str);
      return DateFormat('yyyy-MM').format(dt);
    } catch (_) {}

    try {
      final dt = DateTime.parse(str);
      return DateFormat('yyyy-MM').format(dt);
    } catch (_) {}

    return fallback.isNotEmpty ? fallback : str;
  }

  /// Formats the payload strictly according to the backend specification:
  /// - Full slots (full_day, full_week, full_month): single entry per court, date_ranges, no extra keys.
  /// - Single slots (is_multiple_slot == 0): selected_slotes (available) and waiting_slotes (waiting).
  /// - Recurring slots (is_multiple_slot == 1): selected_slotes.available & selected_slotes.waiting.
  /// - All extra fields not in the API contract are stripped.
  Map<String, dynamic> formatBookingPayloadForApi(
    Map<String, dynamic> rawPayload,
  ) {
    final clean = Map<String, dynamic>.from(rawPayload);

    final sportId = int.tryParse(clean['sport_id']?.toString() ?? '0') ?? 0;
    final branchId = int.tryParse(clean['branch_id']?.toString() ?? '0') ?? 0;
    final isMultipleSlot =
        int.tryParse(clean['is_multiple_slot']?.toString() ?? '0') ?? 0;
    final slotTypeRaw =
        clean['slot_type']?.toString().trim().toLowerCase() ?? '';

    final bool isFullSlot =
        isMultipleSlot == 0 &&
        (slotTypeRaw == 'full_day' ||
            slotTypeRaw == 'full day' ||
            slotTypeRaw == 'fullday' ||
            slotTypeRaw == 'full_week' ||
            slotTypeRaw == 'full week' ||
            slotTypeRaw == 'fullweek' ||
            slotTypeRaw == 'full_month' ||
            slotTypeRaw == 'full month' ||
            slotTypeRaw == 'whole_month' ||
            slotTypeRaw == 'whole month');

    final bool isRecurring = isMultipleSlot == 1;

    // --- Collect Common Fields ---
    final List<Map<String, dynamic>> formattedCoachForSlots = [];
    final rawCoachForSlots = clean['coach_for_slots'];
    if (rawCoachForSlots is List) {
      for (final item in rawCoachForSlots) {
        if (item is Map) {
          final cId = int.tryParse(item['coach_id']?.toString() ?? '0') ?? 0;
          final crtId = int.tryParse(item['court_id']?.toString() ?? '0') ?? 0;
          final sDate = item['slot_date']?.toString() ?? '';
          final sTime = _formatSlotTimeRange(
            item['slot_time']?.toString() ?? '',
          );
          if (cId > 0 && crtId > 0) {
            formattedCoachForSlots.add({
              'coach_id': cId,
              'court_id': crtId,
              'slot_date': sDate,
              'slot_time': sTime,
            });
          }
        }
      }
    }

    final List<Map<String, int>> formattedPlayers = [];
    final rawPlayers = clean['players'] ?? clean['selected_players'];
    if (rawPlayers is List) {
      for (final p in rawPlayers) {
        if (p is Map) {
          final uId =
              int.tryParse(
                p['user_id']?.toString() ?? p['player_id']?.toString() ?? '0',
              ) ??
              0;
          if (uId > 0 && !formattedPlayers.any((fp) => fp['user_id'] == uId)) {
            formattedPlayers.add({'user_id': uId});
          }
        }
      }
    }
    if (formattedPlayers.isEmpty && clean['user_id'] != null) {
      final uId = int.tryParse(clean['user_id'].toString()) ?? 0;
      if (uId > 0) {
        formattedPlayers.add({'user_id': uId});
      }
    }

    final int noCoachRequest =
        int.tryParse(clean['no_coach_request']?.toString() ?? '0') ?? 0;
    final int isLocalCoachesAllowed =
        int.tryParse(clean['is_local_coaches_allowed']?.toString() ?? '0') ?? 0;
    final int noPlayers =
        int.tryParse(clean['no_players']?.toString() ?? '') ??
        (formattedPlayers.isNotEmpty ? formattedPlayers.length : 1);
    final int noPlayersRequest =
        int.tryParse(clean['no_players_request']?.toString() ?? '0') ?? 0;
    final int noGuestInviting =
        int.tryParse(clean['no_guest_inviting']?.toString() ?? '0') ?? 0;
    final int isLocalPlayersAllowed =
        int.tryParse(clean['is_local_players_allowed']?.toString() ?? '0') ?? 0;

    // Collect all court IDs from raw slots to ensure teams can be properly populated if needed
    final Set<int> allCourtIds = {};
    void extractCourtId(dynamic s) {
      if (s is Map && s['court_id'] != null) {
        final cid = int.tryParse(s['court_id'].toString()) ?? 0;
        if (cid > 0) allCourtIds.add(cid);
      }
    }

    final rawForCourtIds = clean['selected_slotes'];
    if (rawForCourtIds is List) {
      rawForCourtIds.forEach(extractCourtId);
    } else if (rawForCourtIds is Map) {
      if (rawForCourtIds['available'] is List) {
        (rawForCourtIds['available'] as List).forEach(extractCourtId);
      }
      if (rawForCourtIds['waiting'] is List) {
        (rawForCourtIds['waiting'] as List).forEach(extractCourtId);
      }
    }
    if (clean['waiting_slotes'] is List) {
      (clean['waiting_slotes'] as List).forEach(extractCourtId);
    }

    final List<Map<String, dynamic>> formattedTeams = [];
    final rawTeams = clean['teams'];
    if (rawTeams is List && rawTeams.isNotEmpty) {
      for (final t in rawTeams) {
        if (t is Map) {
          final courtId = int.tryParse(t['court_id']?.toString() ?? '0') ?? 0;
          final teamList = t['team_list'];
          final List<Map<String, dynamic>> formattedTeamList = [];
          if (teamList is List) {
            for (final tl in teamList) {
              if (tl is Map) {
                final teamName =
                    tl['team']?.toString() ??
                    (courtId > 0 ? 'Court $courtId Team 1' : 'Team 1');
                final playersList = tl['players'];
                final List<String> formattedPlayerNames = [];
                if (playersList is List) {
                  for (final pl in playersList) {
                    if (pl != null && pl.toString().trim().isNotEmpty) {
                      formattedPlayerNames.add(pl.toString().trim());
                    }
                  }
                }
                formattedTeamList.add({
                  'team': teamName,
                  'players': formattedPlayerNames.isNotEmpty
                      ? formattedPlayerNames
                      : ['Player 1'],
                });
              }
            }
          }
          if (courtId > 0) {
            formattedTeams.add({
              'court_id': courtId,
              'team_list': formattedTeamList.isNotEmpty
                  ? formattedTeamList
                  : [
                      {
                        'team': 'Court $courtId Team 1',
                        'players': ['Player 1'],
                      },
                    ],
            });
          }
        }
      }
    }
    if (formattedTeams.isEmpty && allCourtIds.isNotEmpty) {
      for (final cid in allCourtIds) {
        formattedTeams.add({
          'court_id': cid,
          'team_list': [
            {
              'team': 'Court $cid Team 1',
              'players': ['Player 1'],
            },
          ],
        });
      }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // CASE 1: Full Day / Full Week / Full Month
    // ─────────────────────────────────────────────────────────────────────────
    if (isFullSlot) {
      String normSlotType = 'full_day';
      if (slotTypeRaw.contains('week')) {
        normSlotType = 'full_week';
      } else if (slotTypeRaw.contains('month')) {
        normSlotType = 'full_month';
      }

      final List<Map<String, String>> formattedDateRanges = [];
      final rawDateRanges = clean['date_ranges'];
      if (rawDateRanges is List) {
        for (final r in rawDateRanges) {
          if (r is Map) {
            final start = r['start_date']?.toString() ?? '';
            final end = normSlotType == 'full_day'
                ? ''
                : (r['end_date']?.toString() ?? '');
            if (start.isNotEmpty) {
              formattedDateRanges.add({'start_date': start, 'end_date': end});
            }
          }
        }
      }

      final List<dynamic> slotList = [];
      final rawSlots = clean['selected_slotes'];
      if (rawSlots is List) {
        slotList.addAll(rawSlots);
      } else if (rawSlots is Map) {
        if (rawSlots['available'] is List) {
          slotList.addAll(rawSlots['available']);
        }
        if (rawSlots['waiting'] is List) {
          slotList.addAll(rawSlots['waiting']);
        }
      }

      final Map<int, Map<String, dynamic>> courtMap = {};
      for (final s in slotList) {
        if (s is Map) {
          final courtId = int.tryParse(s['court_id']?.toString() ?? '0') ?? 0;
          if (courtId > 0 && !courtMap.containsKey(courtId)) {
            courtMap[courtId] = {
              'court_id': courtId,
              'is_privilege':
                  int.tryParse(s['is_privilege']?.toString() ?? '0') ?? 0,
              'per_slot_amt':
                  int.tryParse(s['per_slot_amt']?.toString() ?? '0') ?? 0,
              'no_guest_inviting':
                  int.tryParse(s['no_guest_inviting']?.toString() ?? '0') ?? 0,
            };
          }
        }
      }

      return {
        'sport_id': sportId,
        'branch_id': branchId,
        'is_multiple_slot': 0,
        'slot_type': normSlotType,
        'date_ranges': formattedDateRanges,
        'selected_slotes': courtMap.values.toList(),
        'coach_for_slots': formattedCoachForSlots,
        'players': formattedPlayers,
        'no_coach_request': noCoachRequest,
        'is_local_coaches_allowed': isLocalCoachesAllowed,
        'no_players': noPlayers,
        'no_players_request': noPlayersRequest,
        'no_guest_inviting': noGuestInviting,
        'is_local_players_allowed': isLocalPlayersAllowed,
        'teams': formattedTeams,
        'is_booking_for_event': 0,
        'sponsorship_data': [],
      };
    }

    // ─────────────────────────────────────────────────────────────────────────
    // CASE 2: Recurring Slots (is_multiple_slot == 1)
    // ─────────────────────────────────────────────────────────────────────────
    if (isRecurring) {
      String normSlotType = 'everyday';
      if (slotTypeRaw.contains('week')) {
        normSlotType = 'every week';
      } else if (slotTypeRaw.contains('month')) {
        normSlotType = 'every month';
      }

      final Map<String, dynamic> payload = {
        'sport_id': sportId,
        'branch_id': branchId,
        'is_multiple_slot': 1,
        'slot_type': normSlotType,
      };

      if (normSlotType == 'everyday' || normSlotType == 'every week') {
        final List<String> days = [];
        final rawDays = clean['days'];
        if (rawDays is List) {
          for (final d in rawDays) {
            if (d != null) days.add(d.toString().toLowerCase());
          }
        }
        payload['days'] = days;
        payload['start_date'] = clean['start_date']?.toString() ?? '';
        payload['end_date'] = clean['end_date']?.toString() ?? '';
        payload['start_time'] = _formatSingleTime(
          clean['start_time']?.toString() ?? '00:00:00',
        );
        payload['end_time'] = _formatSingleTime(
          clean['end_time']?.toString() ?? '00:00:00',
        );
      } else {
        // every month
        final monthType = clean['month_type']?.toString() ?? 'fixed_dates';
        payload['month_type'] = monthType;

        final List<String> fixedDates = [];
        if (monthType == 'fixed_dates') {
          final rawDates = clean['fixed_dates'];
          if (rawDates is List) {
            for (final fd in rawDates) {
              if (fd != null) fixedDates.add(fd.toString());
            }
          }
          payload['fixed_dates'] = fixedDates;
        } else {
          payload['fixed_weeks'] = clean['fixed_weeks'] ?? {};
        }

        String startDate = _formatYearMonth(clean['start_date']);
        if (startDate.isEmpty && clean['start_month'] != null) {
          startDate = _formatYearMonth(clean['start_month']);
        }
        if (startDate.isEmpty && fixedDates.isNotEmpty) {
          startDate = _formatYearMonth(fixedDates.first);
        }

        String endDate = _formatYearMonth(clean['end_date']);
        if (endDate.isEmpty && clean['end_month'] != null) {
          endDate = _formatYearMonth(clean['end_month']);
        }
        if (endDate.isEmpty && fixedDates.isNotEmpty) {
          endDate = _formatYearMonth(fixedDates.last);
        }

        payload['start_date'] = startDate;
        payload['end_date'] = endDate;
        payload['start_time'] = _formatSingleTime(
          clean['start_time']?.toString() ?? '00:00:00',
        );
        payload['end_time'] = _formatSingleTime(
          clean['end_time']?.toString() ?? '00:00:00',
        );
      }

      final List<Map<String, dynamic>> recurringAvailable = [];
      final List<Map<String, dynamic>> recurringWaiting = [];

      final rawSlots = clean['selected_slotes'];
      if (rawSlots is Map) {
        final avList = rawSlots['available'] as List? ?? [];
        for (final item in avList) {
          if (item is Map) {
            final courtId =
                int.tryParse(item['court_id']?.toString() ?? '0') ?? 0;
            final isPriv =
                int.tryParse(item['is_privilege']?.toString() ?? '0') ?? 0;
            final noSlots =
                int.tryParse(item['no_slots']?.toString() ?? '0') ?? 0;
            final perSlotAmt =
                int.tryParse(item['per_slot_amt']?.toString() ?? '0') ?? 0;
            final totalAmt =
                int.tryParse(item['total_amt']?.toString() ?? '') ??
                (perSlotAmt * noSlots);
            final guestInviting =
                int.tryParse(item['no_guest_inviting']?.toString() ?? '0') ?? 0;
            recurringAvailable.add({
              'court_id': courtId,
              'is_privilege': isPriv,
              'no_slots': noSlots,
              'per_slot_amt': perSlotAmt,
              'total_amt': totalAmt,
              'no_guest_inviting': guestInviting,
            });
          }
        }
        final wtList = rawSlots['waiting'] as List? ?? [];
        for (final item in wtList) {
          if (item is Map) {
            final courtId =
                int.tryParse(item['court_id']?.toString() ?? '0') ?? 0;
            final isPriv =
                int.tryParse(item['is_privilege']?.toString() ?? '0') ?? 0;
            final noSlots =
                int.tryParse(item['no_slots']?.toString() ?? '0') ?? 0;
            final perSlotAmt =
                int.tryParse(item['per_slot_amt']?.toString() ?? '0') ?? 0;
            final totalAmt =
                int.tryParse(item['total_amt']?.toString() ?? '') ??
                (perSlotAmt * noSlots);
            final guestInviting =
                int.tryParse(item['no_guest_inviting']?.toString() ?? '0') ?? 0;
            recurringWaiting.add({
              'court_id': courtId,
              'is_privilege': isPriv,
              'no_slots': noSlots,
              'per_slot_amt': perSlotAmt,
              'total_amt': totalAmt,
              'no_guest_inviting': guestInviting,
            });
          }
        }
      } else if (rawSlots is List) {
        for (final item in rawSlots) {
          if (item is Map) {
            final isWaitingVal =
                item['isWaiting'] == true || item['is_waiting'] == true;
            final target = isWaitingVal ? recurringWaiting : recurringAvailable;
            final courtId =
                int.tryParse(item['court_id']?.toString() ?? '0') ?? 0;
            final isPriv =
                int.tryParse(item['is_privilege']?.toString() ?? '0') ?? 0;
            final noSlots =
                int.tryParse(item['no_slots']?.toString() ?? '0') ?? 0;
            final perSlotAmt =
                int.tryParse(item['per_slot_amt']?.toString() ?? '0') ?? 0;
            final totalAmt =
                int.tryParse(item['total_amt']?.toString() ?? '') ??
                (perSlotAmt * noSlots);
            final guestInviting =
                int.tryParse(item['no_guest_inviting']?.toString() ?? '0') ?? 0;
            target.add({
              'court_id': courtId,
              'is_privilege': isPriv,
              'no_slots': noSlots,
              'per_slot_amt': perSlotAmt,
              'total_amt': totalAmt,
              'no_guest_inviting': guestInviting,
            });
          }
        }
      }

      payload['selected_slotes'] = {
        'available': recurringAvailable,
        'waiting': recurringWaiting,
      };

      payload['coach_for_slots'] = formattedCoachForSlots;
      payload['players'] = formattedPlayers;
      payload['no_coach_request'] = noCoachRequest;
      payload['is_local_coaches_allowed'] = isLocalCoachesAllowed;
      payload['no_players'] = noPlayers;
      payload['no_players_request'] = noPlayersRequest;
      payload['no_guest_inviting'] = noGuestInviting;
      payload['is_local_players_allowed'] = isLocalPlayersAllowed;
      payload['teams'] = formattedTeams;
      payload['is_booking_for_event'] = 0;
      payload['sponsorship_data'] = [];

      return payload;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // CASE 3: Single / Regular Slots (is_multiple_slot == 0 and not full slot)
    // ─────────────────────────────────────────────────────────────────────────
    final List<Map<String, dynamic>> singleAvailable = [];
    final List<Map<String, dynamic>> singleWaiting = [];

    void processSlotEntry(Map s, bool isWaitingExplicit) {
      final courtId = int.tryParse(s['court_id']?.toString() ?? '0') ?? 0;
      final isPrivilege =
          int.tryParse(s['is_privilege']?.toString() ?? '0') ?? 0;
      final slotDate = s['slot_date']?.toString() ?? '';
      final rawTimes = s['slot_time'] as List? ?? [];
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
      final noSlots =
          int.tryParse(s['no_slots']?.toString() ?? '${slotTimes.length}') ??
          slotTimes.length;
      final perSlotAmt =
          int.tryParse(s['per_slot_amt']?.toString() ?? '0') ?? 0;
      final totalAmt =
          int.tryParse(
            s['total_amt']?.toString() ??
                '${perSlotAmt * (noSlots > 0 ? noSlots : 1)}',
          ) ??
          (perSlotAmt * (noSlots > 0 ? noSlots : 1));
      final noGuestInvitingSlot =
          int.tryParse(s['no_guest_inviting']?.toString() ?? '0') ?? 0;

      final isWaiting =
          isWaitingExplicit ||
          s['isWaiting'] == true ||
          s['is_waiting'] == true;

      final slotObj = <String, dynamic>{
        'is_privilege': isPrivilege,
        'court_id': courtId,
        'slot_date': slotDate,
        'slot_time': slotTimes,
        'no_slots': noSlots > 0
            ? noSlots
            : (slotTimes.isNotEmpty ? slotTimes.length : 1),
        'per_slot_amt': perSlotAmt,
        'total_amt': totalAmt,
        'no_guest_inviting': noGuestInvitingSlot,
      };

      if (isWaiting) {
        singleWaiting.add(slotObj);
      } else {
        singleAvailable.add(slotObj);
      }
    }

    final rawSelectedSlots = clean['selected_slotes'];
    final rawWaitingSlots = clean['waiting_slotes'];

    if (rawSelectedSlots is List) {
      for (final item in rawSelectedSlots) {
        if (item is Map) processSlotEntry(item, false);
      }
    } else if (rawSelectedSlots is Map) {
      final av = rawSelectedSlots['available'] as List? ?? [];
      for (final item in av) {
        if (item is Map) processSlotEntry(item, false);
      }
      final wt = rawSelectedSlots['waiting'] as List? ?? [];
      for (final item in wt) {
        if (item is Map) processSlotEntry(item, true);
      }
    }

    if (rawWaitingSlots is List) {
      for (final item in rawWaitingSlots) {
        if (item is Map) processSlotEntry(item, true);
      }
    }

    List<Map<String, dynamic>> consolidateSingleSlots(
      List<Map<String, dynamic>> slots,
    ) {
      final Map<String, Map<String, dynamic>> map = {};
      for (final item in slots) {
        final courtId = item['court_id'];
        final date = item['slot_date'];
        final isPriv = item['is_privilege'];
        final key = '${courtId}_${date}_$isPriv';
        if (!map.containsKey(key)) {
          map[key] = {
            'is_privilege': isPriv,
            'court_id': courtId,
            'slot_date': date,
            'slot_time': List<Map<String, String>>.from(
              item['slot_time'] as List,
            ),
            'no_slots': item['no_slots'],
            'per_slot_amt': item['per_slot_amt'],
            'total_amt': item['total_amt'],
            'no_guest_inviting': item['no_guest_inviting'],
          };
        } else {
          final existing = map[key]!;
          final existingTimes =
              existing['slot_time'] as List<Map<String, String>>;
          final newTimes = item['slot_time'] as List<Map<String, String>>;
          for (final nt in newTimes) {
            if (!existingTimes.any(
              (et) => et['slot_time'] == nt['slot_time'],
            )) {
              existingTimes.add(nt);
            }
          }
          final existingNo = int.tryParse(existing['no_slots'].toString()) ?? 0;
          final newNo = int.tryParse(item['no_slots'].toString()) ?? 0;
          existing['no_slots'] = existingTimes.isNotEmpty
              ? existingTimes.length
              : (existingNo + newNo);

          final existingTotal =
              int.tryParse(existing['total_amt'].toString()) ?? 0;
          final newTotal = int.tryParse(item['total_amt'].toString()) ?? 0;
          existing['total_amt'] = existingTotal + newTotal;
        }
      }
      return map.values.toList();
    }

    final consolidatedAvailable = consolidateSingleSlots(singleAvailable);
    final consolidatedWaiting = consolidateSingleSlots(singleWaiting);

    return {
      'sport_id': sportId,
      'branch_id': branchId,
      'is_multiple_slot': 0,
      'selected_slotes': consolidatedAvailable,
      'waiting_slotes': consolidatedWaiting,
      'coach_for_slots': formattedCoachForSlots,
      'players': formattedPlayers,
      'no_coach_request': noCoachRequest,
      'is_local_coaches_allowed': isLocalCoachesAllowed,
      'no_players': noPlayers,
      'no_players_request': noPlayersRequest,
      'no_guest_inviting': noGuestInviting,
      'is_local_players_allowed': isLocalPlayersAllowed,
      'teams': formattedTeams,
      'is_booking_for_event': 0,
      'sponsorship_data': [],
    };
  }

  Future<BookingModel> createBooking(Map<String, dynamic> bookingData) async {
    final finalPayload = formatBookingPayloadForApi(bookingData);

    debugPrint('=== API createBooking Payload: ===');
    debugPrint(json.encode(finalPayload));
    debugPrint('==================================');

    return await handleResponse(
      networkClient.post<BookingModel>(
        ApiEndpoints.getCreateBookingUrl(),
        body: finalPayload,
        fromJson: (data) {
          if (data is Map<String, dynamic> &&
              data.containsKey('booking_id') &&
              !data.containsKey('club')) {
            return BookingModel(
              bookingId: data['booking_id'] as int,
              clubRating: 0.0,
              bookingAs: '',
              requestStatus: BookingRequestStatus.pending,
              cancelledAt: null,
              club: ClubInfo(
                id: 0,
                name: '',
                rating: 0.0,
                ratingSummary: RatingSummary(
                  averageRating: 0.0,
                  totalReviews: 0,
                ),
                address: ClubAddress(
                  line1: null,
                  line2: null,
                  city: null,
                  state: null,
                  zip: null,
                ),
              ),
              sportType: SportTypeInfo(id: 0, name: ''),
              coachCount: 0,
              coaches: [],
              playerCount: 0,
              players: [],
              reservedBy: ReservedByInfo(
                id: 0,
                name: '',
                companyName: null,
                email: '',
              ),
              bookingSchedule: [],
            );
          }
          return BookingModel.fromJson(data as Map<String, dynamic>);
        },
      ),
    );
  }

  Future<Map<String, dynamic>> createSetupIntentForBooking(
    Map<String, dynamic> body,
  ) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getStripeCreateSetupIntentUrl(),
      body: body,
      fromJson: (data) => data as Map<String, dynamic>,
    );
    return response.dataOrThrow;
  }

  Future<Map<String, dynamic>> createBookingPayment(
    String bookingId,
    Map<String, dynamic> body,
  ) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getCreateBookingPaymentUrl(bookingId),
      body: body,
      fromJson: (data) => data as Map<String, dynamic>,
    );
    return response.dataOrThrow;
  }

  Future<Map<String, dynamic>> postStripeWebhook(
    Map<String, dynamic> body,
  ) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getBookingStripeWebhookUrl(),
      body: body,
      fromJson: (data) => data as Map<String, dynamic>,
    );
    return response.dataOrThrow;
  }

  Future<Map<String, dynamic>> saveStripePaymentDetails(
    String bookingId, [
    Map<String, dynamic>? body,
  ]) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getSaveStripePaymentDetailsUrl(bookingId),
      body: body,
      fromJson: (data) => data as Map<String, dynamic>,
    );
    return response.dataOrThrow;
  }

  /// Update booking
  Future<BookingModel> updateBooking(
    String bookingId,
    Map<String, dynamic> bookingData,
  ) async {
    return await handleResponse(
      networkClient.put<BookingModel>(
        ApiEndpoints.getUpdateBookingUrl(bookingId),
        body: bookingData,
        fromJson: (data) => BookingModel.fromJson(data as Map<String, dynamic>),
      ),
    );
  }

  /// Cancel booking
  Future<void> cancelBooking(String bookingId, {String? reason}) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getCancelBookingUrl(bookingId),
      body: reason != null ? {'reason': reason} : null,
    );

    if (!response.success) {
      throw ApiException(
        message: response.message,
        statusCode: response.statusCode ?? 0,
      );
    }
  }

  /// Get booking history
  Future<List<BookingModel>> getBookingHistory({
    Map<String, String>? filters,
    int? page,
    int? limit,
  }) async {
    final queryParams = <String, String>{};
    if (page != null) queryParams['page'] = page.toString();
    if (limit != null) queryParams['limit'] = limit.toString();
    if (filters != null) queryParams.addAll(filters);

    return await handleListResponse<BookingModel>(
      networkClient.get<List<dynamic>>(
        ApiEndpoints.getBookingHistoryUrl(),
        queryParameters: queryParams.isEmpty ? null : queryParams,
        fromJson: (data) => data as List<dynamic>,
      ),
      (json) => BookingModel.fromJson(json),
    );
  }

  /// Get slots with new parameters (Sport ID, Branch ID, Date Range, etc.)
  Future<ScheduleResponseModel> getSlotsNew({
    required int sportId,
    required int branchId,
    String? date,
    int isMultipleRepeatedSlot = 1,
    List<String>? days,
    List<int>? courtIds,
    String? startDate,
    String? endDate,
    String? startTime,
    String? endTime,
    String? type,
    String? monthType,
    List<String>? fixedDates,
    Map<String, List<String>>? fixedWeeks,
  }) async {
    final queryParams = <String, dynamic>{
      'sport_id': sportId.toString(),
      'branch_id': branchId.toString(),
      'is_multiple_repeated_slot': isMultipleRepeatedSlot.toString(),
    };

    if (date != null) queryParams['date'] = date.replaceAll(RegExp(r'\s+'), '');
    if (startDate != null) {
      queryParams['start_date'] = startDate.replaceAll(RegExp(r'\s+'), '');
    }
    if (endDate != null) {
      queryParams['end_date'] = endDate.replaceAll(RegExp(r'\s+'), '');
    }
    if (startTime != null) {
      queryParams['start_time'] = startTime.trim().replaceAll(
        RegExp(r'\s+'),
        '',
      );
    }
    if (endTime != null) {
      queryParams['end_time'] = endTime.trim().replaceAll(RegExp(r'\s+'), '');
    }

    if (type != null) {
      queryParams['type'] = type;
    }
    if (monthType != null) {
      queryParams['month_type'] = monthType;
    }
    if (fixedDates != null && fixedDates.isNotEmpty) {
      queryParams['fixed_dates[]'] = fixedDates;
    }
    if (fixedWeeks != null && fixedWeeks.isNotEmpty) {
      fixedWeeks.forEach((weekNum, daysList) {
        queryParams['fixed_weeks[$weekNum][]'] = daysList;
      });
    }

    if (days != null && days.isNotEmpty) {
      queryParams['days[]'] = days
          .map((d) => d.replaceAll(RegExp(r'\s+'), ''))
          .toList();
    }

    if (courtIds != null && courtIds.isNotEmpty) {
      queryParams['court_ids[]'] = courtIds.map((id) => id.toString()).toList();
      queryParams['selected_courts[]'] = courtIds
          .map((id) => id.toString())
          .toList();
    }

    return await handleResponse(
      networkClient.get<ScheduleResponseModel>(
        ApiEndpoints.getSlotsUrl(),
        queryParameters: queryParams,
        fromJson: (data) =>
            ScheduleResponseModel.fromJson(data as Map<String, dynamic>),
      ),
    );
  }

  /// Get slots specifically for Multiple Repeated Slot booking
  Future<RepeatedSlotsResponseModel> getMultipleRepeatedSlots({
    required int sportId,
    required int branchId,
    String? date,
    List<String>? days,
    List<int>? courtIds,
    String? startDate,
    String? endDate,
    String? startTime,
    String? endTime,
    String? type,
    String? monthType,
    List<String>? fixedDates,
    Map<String, List<String>>? fixedWeeks,
  }) async {
    final queryParams = <String, dynamic>{
      'sport_id': sportId.toString(),
      'branch_id': branchId.toString(),
      'is_multiple_repeated_slot': '1',
    };

    if (date != null) queryParams['date'] = date.replaceAll(RegExp(r'\s+'), '');
    if (startDate != null) {
      queryParams['start_date'] = startDate.replaceAll(RegExp(r'\s+'), '');
    }
    if (endDate != null) {
      queryParams['end_date'] = endDate.replaceAll(RegExp(r'\s+'), '');
    }
    if (startTime != null) {
      queryParams['start_time'] = startTime.trim().replaceAll(
        RegExp(r'\s+'),
        '',
      );
    }
    if (endTime != null) {
      queryParams['end_time'] = endTime.trim().replaceAll(RegExp(r'\s+'), '');
    }

    if (type != null) {
      queryParams['type'] = type;
    }
    if (monthType != null) {
      queryParams['month_type'] = monthType;
    }
    if (fixedDates != null && fixedDates.isNotEmpty) {
      queryParams['fixed_dates[]'] = fixedDates;
    }
    if (fixedWeeks != null && fixedWeeks.isNotEmpty) {
      fixedWeeks.forEach((weekNum, daysList) {
        queryParams['fixed_weeks[$weekNum][]'] = daysList;
      });
    }

    if (days != null && days.isNotEmpty) {
      queryParams['days[]'] = days
          .map((d) => d.replaceAll(RegExp(r'\s+'), ''))
          .toList();
    }

    if (courtIds != null && courtIds.isNotEmpty) {
      queryParams['court_ids[]'] = courtIds.map((id) => id.toString()).toList();
      queryParams['selected_courts[]'] = courtIds
          .map((id) => id.toString())
          .toList();
    }

    return await handleResponse(
      networkClient.get<RepeatedSlotsResponseModel>(
        ApiEndpoints.getSlotsUrl(),
        queryParameters: queryParams,
        fromJson: (data) =>
            RepeatedSlotsResponseModel.fromJson(data as Map<String, dynamic>),
      ),
    );
  }

  /// Get calendar data for single slot booking
  Future<CalendarResponseModel> getCalendarData({
    required int sportId,
    required int branchId,
    String? date, // kept for backward-compat but not sent to API
    String? action, // defaults to 'prev' (initial load = current month)
    int? pageMonth, // defaults to 0 (current month)
  }) async {
    final queryParams = <String, dynamic>{
      'sport_id': sportId.toString(),
      'branch_id': branchId.toString(),
      'action': action ?? 'prev', // Always required by the API
      'page_month': (pageMonth ?? 0).toString(), // Always required by the API
    };

    return await handleResponse(
      networkClient.get<CalendarResponseModel>(
        ApiEndpoints.getCalendarDataUrl(),
        queryParameters: queryParams,
        fromJson: (data) =>
            CalendarResponseModel.fromJson(data as Map<String, dynamic>),
      ),
    );
  }

  /// Get full slots data for the selected club booking screen
  Future<FullSlotsResponseModel> getFullSlotsData({
    required int sportId,
    required int branchId,
    List<String>? dates,
    List<int>? weeks,
    List<String>? months,
  }) async {
    final queryParams = <String, dynamic>{
      'sport_id': sportId.toString(),
      'branch_id': branchId.toString(),
    };

    if (dates != null && dates.isNotEmpty) {
      queryParams['date[]'] = dates;
    }
    if (weeks != null && weeks.isNotEmpty) {
      queryParams['weekno[]'] = weeks.map((w) => w.toString()).toList();
    }
    if (months != null && months.isNotEmpty) {
      queryParams['monthyear[]'] = months;
    }

    return await handleResponse(
      networkClient.get<FullSlotsResponseModel>(
        ApiEndpoints.getFullSlotsUrl(),
        queryParameters: queryParams,
        fromJson: (data) =>
            FullSlotsResponseModel.fromJson(data as Map<String, dynamic>),
      ),
    );
  }

  /// Get players for a specific booking
  Future<PlayerListResponseModel> getBookingPlayers({
    required int branchId,
    required int sportId,
    required String date,
    List<String>? slots,
  }) async {
    final queryParams = <String, dynamic>{
      'sport_id': sportId.toString(),
      'dates[0][date]': date,
    };

    if (slots != null) {
      for (int i = 0; i < slots.length; i++) {
        queryParams['dates[0][slots][$i]'] = slots[i];
      }
    }

    return await handleResponse(
      networkClient.get<PlayerListResponseModel>(
        ApiEndpoints.getBookingPlayersUrl(branchId),
        queryParameters: queryParams,
        fromJson: (data) =>
            PlayerListResponseModel.fromJson(data as Map<String, dynamic>),
      ),
    );
  }

  /// Extracts dates and slots list from booking request data across all booking types
  List<MapEntry<String, List<String>>> extractDatesAndSlotsFromBookingData(
    Map<String, dynamic> bookingData, {
    List<String>? defaultSlots,
  }) {
    final Map<String, Set<String>> dateToSlots = {};

    // 1. Check selected_slotes (List format)
    if (bookingData['selected_slotes'] is List) {
      final list = bookingData['selected_slotes'] as List;
      for (final item in list) {
        if (item is Map) {
          final dateStr = item['slot_date']?.toString();
          final times = item['slot_time'];
          if (dateStr != null && times is List) {
            final Set<String> slotsSet = dateToSlots.putIfAbsent(
              dateStr,
              () => {},
            );
            for (final t in times) {
              if (t is Map && t['slot_time'] != null) {
                slotsSet.add(_formatSlotTimeRange(t['slot_time'].toString()));
              } else if (t != null) {
                slotsSet.add(_formatSlotTimeRange(t.toString()));
              }
            }
          }
        }
      }
    } else if (bookingData['selected_slotes'] is Map) {
      // 2. Check selected_slotes (Map format: {'available': [...], 'waiting': [...]})
      final Map slMap = bookingData['selected_slotes'] as Map;
      for (final key in ['available', 'waiting']) {
        final list = slMap[key];
        if (list is List) {
          for (final item in list) {
            if (item is Map) {
              final dateStr = item['slot_date']?.toString();
              final times = item['slot_time'];
              if (dateStr != null) {
                final Set<String> slotsSet = dateToSlots.putIfAbsent(
                  dateStr,
                  () => {},
                );
                if (times is List) {
                  for (final t in times) {
                    if (t is Map && t['slot_time'] != null) {
                      slotsSet.add(
                        _formatSlotTimeRange(t['slot_time'].toString()),
                      );
                    } else if (t != null) {
                      slotsSet.add(_formatSlotTimeRange(t.toString()));
                    }
                  }
                } else if (times != null) {
                  slotsSet.add(_formatSlotTimeRange(times.toString()));
                }
              }
            }
          }
        }
      }
    }

    // 3. Check dates directly if already in bookingData
    if (dateToSlots.isEmpty && bookingData['dates'] is List) {
      for (final d in bookingData['dates'] as List) {
        if (d is Map && d['date'] != null) {
          final dateStr = d['date'].toString();
          final slots = d['slots'];
          final Set<String> slotsSet = dateToSlots.putIfAbsent(
            dateStr,
            () => {},
          );
          if (slots is List) {
            for (final s in slots) {
              if (s != null) slotsSet.add(_formatSlotTimeRange(s.toString()));
            }
          }
        }
      }
    }

    // 4. Check full slot date_ranges
    if (dateToSlots.isEmpty && bookingData['date_ranges'] is List) {
      final List<String> slotsToUse =
          (defaultSlots != null && defaultSlots.isNotEmpty)
          ? defaultSlots.map(_formatSlotTimeRange).toList()
          : [];

      final ranges = bookingData['date_ranges'] as List;
      for (final r in ranges) {
        if (r is Map) {
          final startStr = r['start_date']?.toString();
          final endStr = r['end_date']?.toString();
          if (startStr != null) {
            final startDate = DateTime.tryParse(startStr);
            final endDate = (endStr != null && endStr.isNotEmpty)
                ? DateTime.tryParse(endStr)
                : null;
            if (startDate != null) {
              if (endDate != null) {
                var current = startDate;
                while (!current.isAfter(endDate)) {
                  final dateKey = DateFormat('yyyy-MM-dd').format(current);
                  if (slotsToUse.isNotEmpty) {
                    dateToSlots
                        .putIfAbsent(dateKey, () => {})
                        .addAll(slotsToUse);
                  }
                  current = current.add(const Duration(days: 1));
                }
              } else {
                final dateKey = DateFormat('yyyy-MM-dd').format(startDate);
                if (slotsToUse.isNotEmpty) {
                  dateToSlots.putIfAbsent(dateKey, () => {}).addAll(slotsToUse);
                }
              }
            }
          }
        }
      }
    }

    // 5. Check start_date, end_date, start_time, end_time (recurring slots)
    if (dateToSlots.isEmpty) {
      final String? startDateStr = bookingData['start_date']?.toString();
      final String? endDateStr = bookingData['end_date']?.toString();
      final String? startTimeStr = bookingData['start_time']?.toString();
      final String? endTimeStr = bookingData['end_time']?.toString();

      if (startDateStr != null &&
          endDateStr != null &&
          startTimeStr != null &&
          endTimeStr != null) {
        final DateTime? startDate = startDateStr.length == 7
            ? DateTime.tryParse('$startDateStr-01')
            : DateTime.tryParse(startDateStr);
        final DateTime? parsedEndDate = endDateStr.length == 7
            ? DateTime.tryParse('$endDateStr-01')
            : DateTime.tryParse(endDateStr);
        final DateTime? endDate =
            (parsedEndDate != null && endDateStr.length == 7)
            ? DateTime(parsedEndDate.year, parsedEndDate.month + 1, 0)
            : parsedEndDate;

        if (startDate != null && endDate != null) {
          final List<String> generatedSlots = [];
          try {
            final startParts = startTimeStr.split(':');
            final endParts = endTimeStr.split(':');
            if (startParts.length >= 2 && endParts.length >= 2) {
              int startHour = int.parse(startParts[0]);
              int startMin = int.parse(startParts[1]);
              int endHour = int.parse(endParts[0]);
              int endMin = int.parse(endParts[1]);

              var current = DateTime(2026, 1, 1, startHour, startMin);
              final target = DateTime(2026, 1, 1, endHour, endMin);
              while (current.isBefore(target)) {
                final next = current.add(const Duration(minutes: 30));
                final currentStr =
                    '${current.hour.toString().padLeft(2, '0')}:${current.minute.toString().padLeft(2, '0')}:00';
                final nextStr =
                    '${next.hour.toString().padLeft(2, '0')}:${next.minute.toString().padLeft(2, '0')}:00';
                generatedSlots.add('$currentStr-$nextStr');
                current = next;
              }
            }
          } catch (_) {}

          if (generatedSlots.isEmpty) {
            generatedSlots.add(
              '${_formatSingleTime(startTimeStr)}-${_formatSingleTime(endTimeStr)}',
            );
          }

          // Case 5A: fixed_dates
          if (bookingData['fixed_dates'] is List &&
              (bookingData['fixed_dates'] as List).isNotEmpty) {
            for (final fd in bookingData['fixed_dates'] as List) {
              if (fd != null && fd.toString().trim().isNotEmpty) {
                final fdStr = fd.toString().trim();
                if (fdStr.contains('-')) {
                  dateToSlots
                      .putIfAbsent(fdStr, () => {})
                      .addAll(generatedSlots);
                } else {
                  final dayNum = int.tryParse(fdStr);
                  if (dayNum != null) {
                    var curMonth = DateTime(startDate.year, startDate.month, 1);
                    final endMonth = DateTime(endDate.year, endDate.month, 1);
                    while (!curMonth.isAfter(endMonth)) {
                      final maxDay = DateTime(
                        curMonth.year,
                        curMonth.month + 1,
                        0,
                      ).day;
                      final targetDay = dayNum <= maxDay ? dayNum : maxDay;
                      final d = DateTime(
                        curMonth.year,
                        curMonth.month,
                        targetDay,
                      );
                      final key = DateFormat('yyyy-MM-dd').format(d);
                      dateToSlots
                          .putIfAbsent(key, () => {})
                          .addAll(generatedSlots);
                      curMonth = DateTime(curMonth.year, curMonth.month + 1, 1);
                    }
                  }
                }
              }
            }
          } else if (bookingData['fixed_weeks'] is Map &&
              (bookingData['fixed_weeks'] as Map).isNotEmpty) {
            // Case 5B: fixed_weeks
            final fixedWeeks = bookingData['fixed_weeks'] as Map;
            var currentMonth = DateTime(startDate.year, startDate.month, 1);
            final endMonth = DateTime(endDate.year, endDate.month, 1);

            while (!currentMonth.isAfter(endMonth)) {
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
                    fixedWeeks['week_$occIndex'];

                if (weekList is List &&
                    weekList.any(
                      (item) => item.toString().toLowerCase() == dayName,
                    )) {
                  final key = DateFormat('yyyy-MM-dd').format(date);
                  dateToSlots.putIfAbsent(key, () => {}).addAll(generatedSlots);
                }
              }
              currentMonth = DateTime(
                currentMonth.year,
                currentMonth.month + 1,
                1,
              );
            }
          } else {
            // Case 5C: everyday or every week with days
            final List<String> days = [];
            if (bookingData['days'] is List) {
              days.addAll(
                (bookingData['days'] as List).map(
                  (d) => d.toString().toLowerCase(),
                ),
              );
            }

            final Map<String, int> dayToWeekday = {
              'monday': 1,
              'tuesday': 2,
              'wednesday': 3,
              'thursday': 4,
              'friday': 5,
              'saturday': 6,
              'sunday': 7,
            };

            final List<int> targetWeekdays = days
                .map((d) => dayToWeekday[d])
                .whereType<int>()
                .toList();

            var dateCursor = startDate;
            while (!dateCursor.isAfter(endDate)) {
              if (targetWeekdays.isEmpty ||
                  targetWeekdays.contains(dateCursor.weekday)) {
                final dateKey = DateFormat('yyyy-MM-dd').format(dateCursor);
                dateToSlots
                    .putIfAbsent(dateKey, () => {})
                    .addAll(generatedSlots);
              }
              dateCursor = dateCursor.add(const Duration(days: 1));
            }
          }
        }
      }
    }

    return dateToSlots.entries
        .map((e) => MapEntry(e.key, e.value.toList()))
        .toList();
  }

  Future<List<CoachCardData>> getBookingCoaches({
    required int branchId,
    required String sport,
    required List<int> coachIds,
    required List<MapEntry<String, List<String>>> datesAndSlots,
    Map<String, dynamic>? bookingRequestData,
  }) async {
    final body = <String, dynamic>{'sport': sport};

    final validCoachIds = coachIds
        .map((id) => int.tryParse(id.toString()))
        .whereType<int>()
        .where((id) => id > 0)
        .toList();
    if (validCoachIds.isNotEmpty) {
      body['coach_ids'] = validCoachIds;
    }

    final bool isMultipleRepeatedSlot =
        bookingRequestData != null &&
        (bookingRequestData['is_multiple_slot'] == 1 ||
            bookingRequestData['is_multiple_slot'] == true ||
            bookingRequestData['is_multiple_repeated_slot'] == 1 ||
            bookingRequestData['is_multiple_repeated_slot'] == true);

    body['is_multiple_repeated_slot'] = isMultipleRepeatedSlot ? 1 : 0;

    // Build dates array for all booking types
    final List<Map<String, dynamic>> datesList = [];
    if (datesAndSlots.isNotEmpty) {
      for (final entry in datesAndSlots) {
        final formattedSlots = entry.value
            .map((s) => _formatSlotTimeRange(s.toString()))
            .toList();
        datesList.add({
          'date': entry.key,
          'slots': formattedSlots.isEmpty
              ? ['09:00:00-09:30:00']
              : formattedSlots,
        });
      }
    } else if (bookingRequestData != null) {
      final extracted = extractDatesAndSlotsFromBookingData(bookingRequestData);
      for (final entry in extracted) {
        final formattedSlots = entry.value
            .map((s) => _formatSlotTimeRange(s.toString()))
            .toList();
        datesList.add({
          'date': entry.key,
          'slots': formattedSlots.isEmpty
              ? ['09:00:00-09:30:00']
              : formattedSlots,
        });
      }
    }

    body['dates'] = datesList;

    if (isMultipleRepeatedSlot) {
      body['start_date'] = bookingRequestData['start_date']?.toString() ?? '';
      body['end_date'] = bookingRequestData['end_date']?.toString() ?? '';
      body['start_time'] = _formatSingleTime(
        bookingRequestData['start_time']?.toString() ?? '00:00:00',
      );
      body['end_time'] = _formatSingleTime(
        bookingRequestData['end_time']?.toString() ?? '00:00:00',
      );

      final List<String> formattedDays = [];
      if (bookingRequestData['days'] is List) {
        for (final d in bookingRequestData['days'] as List) {
          final s = d.toString().trim();
          if (s.isNotEmpty) {
            formattedDays.add(
              s[0].toUpperCase() + s.substring(1).toLowerCase(),
            );
          }
        }
      }

      final List<String> formattedFixedDates = [];
      if (bookingRequestData['fixed_dates'] is List) {
        for (final fd in bookingRequestData['fixed_dates'] as List) {
          if (fd != null && fd.toString().trim().isNotEmpty) {
            formattedFixedDates.add(fd.toString().trim());
          }
        }
      }
      body['fixed_dates'] = formattedFixedDates;

      // Extract day names for selected fixed_dates and include them in days
      const dayNames = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ];
      for (final fdStr in formattedFixedDates) {
        if (fdStr.contains('-')) {
          final parsedDate = DateTime.tryParse(fdStr);
          if (parsedDate != null) {
            final dayName = dayNames[parsedDate.weekday - 1];
            if (!formattedDays.contains(dayName)) {
              formattedDays.add(dayName);
            }
          }
        } else {
          final dayNum = int.tryParse(fdStr);
          final startDateStr = bookingRequestData['start_date']?.toString();
          final endDateStr = bookingRequestData['end_date']?.toString();
          if (dayNum != null && startDateStr != null && endDateStr != null) {
            final DateTime? startDate = startDateStr.length == 7
                ? DateTime.tryParse('$startDateStr-01')
                : DateTime.tryParse(startDateStr);
            final DateTime? parsedEndDate = endDateStr.length == 7
                ? DateTime.tryParse('$endDateStr-01')
                : DateTime.tryParse(endDateStr);
            final DateTime? endDate =
                (parsedEndDate != null && endDateStr.length == 7)
                ? DateTime(parsedEndDate.year, parsedEndDate.month + 1, 0)
                : parsedEndDate;

            if (startDate != null && endDate != null) {
              var curMonth = DateTime(startDate.year, startDate.month, 1);
              final endMonth = DateTime(endDate.year, endDate.month, 1);
              while (!curMonth.isAfter(endMonth)) {
                final maxDay = DateTime(
                  curMonth.year,
                  curMonth.month + 1,
                  0,
                ).day;
                final targetDay = dayNum <= maxDay ? dayNum : maxDay;
                final d = DateTime(curMonth.year, curMonth.month, targetDay);
                final dayName = dayNames[d.weekday - 1];
                if (!formattedDays.contains(dayName)) {
                  formattedDays.add(dayName);
                }
                curMonth = DateTime(curMonth.year, curMonth.month + 1, 1);
              }
            }
          }
        }
      }
      body['days'] = formattedDays;

      final Map<String, List<String>> formattedFixedWeeks = {};
      if (bookingRequestData['fixed_weeks'] is Map) {
        final rawWeeks = bookingRequestData['fixed_weeks'] as Map;
        rawWeeks.forEach((weekKey, daysValue) {
          if (daysValue is List) {
            final capitalizedDays = daysValue.map((d) {
              final s = d.toString().trim();
              if (s.isEmpty) return s;
              return s[0].toUpperCase() + s.substring(1).toLowerCase();
            }).toList();
            formattedFixedWeeks[weekKey.toString()] = capitalizedDays;
          }
        });
      }
      body['fixed_weeks'] = formattedFixedWeeks;
    }

    if (kDebugMode) {
      debugPrint('=== API getBookingCoaches Body: ===');
      debugPrint(json.encode(body));
      debugPrint('===================================');
    }

    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getBookingCoachesUrl(branchId),
      body: body,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (!response.success || response.data == null) {
      throw ApiException(
        message: response.message,
        statusCode: response.statusCode ?? 0,
      );
    }

    final data = response.data!;
    final dynamic innerData = data['data'];
    List<dynamic> coachesList = [];
    if (innerData is Map<String, dynamic>) {
      coachesList = innerData['coaches'] as List<dynamic>? ?? [];
    } else if (innerData is List<dynamic>) {
      coachesList = innerData;
    } else if (data['coaches'] is List<dynamic>) {
      coachesList = data['coaches'] as List<dynamic>;
    }

    return coachesList.map((c) {
      final coachMap = c as Map<String, dynamic>;
      final user = coachMap['user'] as Map<String, dynamic>? ?? {};
      final firstName =
          (coachMap['firstname'] ?? user['firstname'] ?? '')?.toString() ?? '';
      final lastName =
          (coachMap['lastname'] ?? user['lastname'] ?? '')?.toString() ?? '';
      final coachName = (coachMap['coach_name'] ?? '')?.toString() ?? '';
      String fullName = '$firstName $lastName'.trim();
      if (fullName.isEmpty) {
        fullName = coachName.trim();
      }

      final ratingMap = coachMap['rating'] as Map<String, dynamic>? ?? {};
      final avgRating =
          (ratingMap['avg_rating'] ?? coachMap['avg_rating'] as num?)
              ?.toDouble() ??
          0.0;
      final totalReviews =
          (ratingMap['total_reviews'] ?? coachMap['total_reviews'] as num?)
              ?.toInt() ??
          0;

      final expLevels = coachMap['experience_levels'] as List<dynamic>? ?? [];
      String experience = 'N/A';
      String certification = 'N/A';
      String? certificationUrl;
      if (expLevels.isNotEmpty) {
        final exp = expLevels[0] as Map<String, dynamic>;
        experience = exp['exp_level_name'] as String? ?? 'N/A';
        certification = exp['certi_filename'] as String? ?? 'N/A';
        certificationUrl =
            (exp['certi_filename_url'] ??
                    exp['certificate_url'] ??
                    exp['certi_url'] ??
                    coachMap['certi_filename_url'] ??
                    coachMap['certificate_url'] ??
                    coachMap['certi_url'])
                ?.toString();
      } else {
        if (coachMap['exp_level_name'] != null) {
          experience = coachMap['exp_level_name'].toString();
        }
        if (coachMap['certi_filename'] != null) {
          certification = coachMap['certi_filename'].toString();
        }
        certificationUrl =
            (coachMap['certi_filename_url'] ??
                    coachMap['certificate_url'] ??
                    coachMap['certi_url'])
                ?.toString();
      }

      final serviceDays = (user['service_days'] ?? coachMap['service_days']);
      String availability = 'N/A';
      if (serviceDays is List && serviceDays.isNotEmpty) {
        availability = serviceDays
            .map((d) {
              if (d is Map<String, dynamic>) {
                final day = d['day'] ?? d['service_days'] ?? '';
                final start = d['start_time'] ?? d['service_start_time'] ?? '';
                final end = d['end_time'] ?? d['service_end_time'] ?? '';
                return '$day: $start - $end';
              }
              return d.toString();
            })
            .join(', ');
      } else if (coachMap['service_days'] != null) {
        final day = coachMap['service_days']?.toString() ?? '';
        final start = coachMap['service_start_time']?.toString() ?? '';
        final end = coachMap['service_end_time']?.toString() ?? '';
        availability = '$day: $start - $end'.trim();
        if (availability == ':  -') availability = 'N/A';
      }

      final dist = coachMap['distance']?.toString() ?? 'N/A';
      final distUnit = coachMap['distance_unit']?.toString() ?? 'km';
      final distanceString = dist != 'N/A' ? '$dist $distUnit' : 'N/A';

      final rate = coachMap['hourly_session_rate']?.toString() ?? 'N/A';
      final currency = coachMap['currency']?.toString() ?? '';
      final rateString = rate != 'N/A' ? '$currency $rate' : 'N/A';

      final coachId =
          (coachMap['coach_id'] ?? coachMap['id'] as num?)?.toInt() ?? 0;
      final logoUrl =
          (coachMap['company_logo'] ??
                  user['company_logo_url'] ??
                  user['company_logo'] ??
                  coachMap['coach_image'])
              ?.toString();
      final email = (coachMap['email'] ?? user['email'])?.toString();

      return CoachCardData(
        id: coachId,
        name: fullName.isNotEmpty ? fullName : 'Coach',
        status: CoachStatus.pending,
        rating: avgRating,
        reviewsCount: totalReviews,
        genderPreference: coachMap['gender_preference']?.toString() ?? 'N/A',
        specialisation: sport,
        experience: experience,
        certification: certification,
        language: coachMap['language_spoken']?.toString() ?? 'N/A',
        availability: availability,
        distance: distanceString,
        hourlyRate: rateString,
        imageUrl: logoUrl,
        email: email,
        certificationUrl: certificationUrl,
      );
    }).toList();
  }

  /// Submit payment details for a booking
  Future<Map<String, dynamic>> submitPaymentDetails(
    Map<String, dynamic> paymentData,
  ) async {
    return await handleResponse(
      networkClient.post<Map<String, dynamic>>(
        ApiEndpoints.getBookingPaymentDetailsUrl(),
        body: paymentData,
        fromJson: (data) => data as Map<String, dynamic>,
      ),
    );
  }

  /// Request collaboration for a booking (Request Play)
  Future<Map<String, dynamic>> requestCollaboration(int bookingId) async {
    return await handleResponse(
      networkClient.post<Map<String, dynamic>>(
        ApiEndpoints.getBookingCollaborationUrl(),
        body: {'booking_id': bookingId},
        fromJson: (data) => data as Map<String, dynamic>,
      ),
    );
  }

  /// Cancel coaching / collaboration for a booking
  Future<Map<String, dynamic>> cancelCollaboration(int bookingId) async {
    return await handleResponse(
      networkClient.post<Map<String, dynamic>>(
        ApiEndpoints.getBookingCollaborationCancelUrl(),
        body: {'booking_id': bookingId},
        fromJson: (data) => data as Map<String, dynamic>,
      ),
    );
  }

  /// Accept or reject booking collaboration
  Future<Map<String, dynamic>> acceptRejectBooking({
    required int bookingId,
    required String status,
    int? userId,
  }) async {
    final body = <String, dynamic>{'booking_id': bookingId, 'status': status};
    if (userId != null) {
      body['user_id'] = userId;
    }

    return await handleResponse(
      networkClient.post<Map<String, dynamic>>(
        ApiEndpoints.getBookingAcceptRejectUrl(),
        body: body,
        fromJson: (data) => data as Map<String, dynamic>,
      ),
    );
  }

  /// Check in for a booking
  Future<Map<String, dynamic>> checkInBooking(int bookingId) async {
    return await handleResponse(
      networkClient.post<Map<String, dynamic>>(
        ApiEndpoints.getBookingCheckInUrl(bookingId),
        fromJson: (data) => data as Map<String, dynamic>,
      ),
    );
  }

  /// Create court owner account for Stripe onboarding
  Future<Map<String, dynamic>> createCourtOwnerAccount(
    Map<String, dynamic> data,
  ) async {
    return await handleResponse(
      networkClient.post<Map<String, dynamic>>(
        ApiEndpoints.getCreateCourtOwnerAccountUrl(),
        body: data,
        fromJson: (json) => json as Map<String, dynamic>,
      ),
    );
  }

  /// Create onboarding account link
  Future<Map<String, dynamic>> createOnboardingAccount(
    Map<String, dynamic> data,
  ) async {
    return await handleResponse(
      networkClient.post<Map<String, dynamic>>(
        ApiEndpoints.getOnboardingAccountUrl(),
        body: data,
        fromJson: (json) => json as Map<String, dynamic>,
      ),
    );
  }

  /// Verify account onboarding status
  Future<Map<String, dynamic>> verifyOnboard() async {
    return await handleResponse(
      networkClient.get<Map<String, dynamic>>(
        ApiEndpoints.getVerifyOnboardUrl(),
        fromJson: (json) => json as Map<String, dynamic>,
      ),
    );
  }

  /// Check onboarding link status for a booking
  Future<Map<String, dynamic>> checkOnboardingLink({
    required String type,
    required int id,
  }) async {
    return await handleResponse(
      networkClient.post<Map<String, dynamic>>(
        ApiEndpoints.getCheckOnboardingLinkUrl(),
        body: {'type': type, 'id': id},
        fromJson: (json) => json as Map<String, dynamic>,
      ),
    );
  }
}
