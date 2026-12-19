import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../auth/providers/auth_provider.dart';
import '../../clubs/models/club_detail_item.dart' show ClubDetailItem, ClubSport, ClubCourt;
import '../../clubs/providers/club_detail_provider.dart';
import '../../common/widgets/certificate_preview_dialog.dart';
import '../../core/config/app_config.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/subscription_provider.dart';
import '../../onboarding/screens/onboarding_screen.dart';
import '../../role_specific/common/role_router.dart';
import '../../shared/navigation/role_navigation_manager.dart';
import '../../shared/widgets/custom_app_bar.dart';
import '../../shared/widgets/role_sidebar_theme.dart';
import '../../shared/widgets/share_link_dialog.dart';
import '../models/booking_checkout_details_response_model.dart';
import '../models/booking_model.dart';
import '../providers/booking_provider.dart';
import '../widgets/booked_club_card.dart';
import '../widgets/coach_card.dart';
import '../widgets/player_card.dart';
import '../widgets/selected_club_booking_card.dart';
import '../widgets/view_booking_shimmer.dart';

class ViewBookingScreen extends ConsumerStatefulWidget {
  final BookingModel? booking;
  final int? bookingId;
  final UserRole? role;
  final VoidCallback? onCancelBooking;
  final VoidCallback? onPlayRequest;
  final VoidCallback? onCheckIn;
  final bool isArchived;
  final bool isFromDeepLink;

  const ViewBookingScreen({
    super.key,
    this.booking,
    this.bookingId,
    this.role,
    this.onCancelBooking,
    this.onPlayRequest,
    this.onCheckIn,
    this.isArchived = false,
    this.isFromDeepLink = false,
  }) : assert(
          booking != null || bookingId != null,
          'Either booking or bookingId must be provided',
        );

  @override
  ConsumerState<ViewBookingScreen> createState() => _ViewBookingScreenState();
}

class _ViewBookingScreenState extends ConsumerState<ViewBookingScreen> {
  final Set<int> _selectedPlayerIds = {};
  bool _hasSeededDeepLinkPlayers = false;

  bool get _isDeepLinkFlow => widget.isFromDeepLink || widget.booking == null;

  void _navigateToHome(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const OnboardingScreen(initialCategoryIndex: 0),
      ),
      (route) => false,
    );
  }

  void _handleBackNavigation(BuildContext context) {
    if (_isDeepLinkFlow) {
      _navigateToHome(context);
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      _navigateToHome(context);
    }
  }

  List<PlayerInfo> _displayPlayersFor(BookingModel booking) {
    final requested = booking.requestedPlayers;
    if (requested != null && requested.isNotEmpty) {
      return requested;
    }
    return booking.players;
  }

  @override
  void initState() {
    super.initState();
    final initialBooking = widget.booking;
    if (initialBooking != null) {
      final players = _displayPlayersFor(initialBooking);
      for (int i = 0; i < players.length; i++) {
        _selectedPlayerIds.add(players[i].id ?? i);
      }
      _hasSeededDeepLinkPlayers = true;
    }
  }

  BookingRequestStatus? _parseBookingStatus(String? rawStatus) {
    if (rawStatus == null) return null;
    switch (rawStatus.toLowerCase().trim()) {
      case 'pending':
        return BookingRequestStatus.pending;
      case 'accepted':
        return BookingRequestStatus.accepted;
      case 'rejected':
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

  BookingModel _mapCheckoutDetailsToBookingModel(
    BookingCheckoutDetailsModel details,
    ClubDetailItem? clubDetail,
    UserRole? effectiveRole,
  ) {
    final raw = details.rawJson;
    final int resolvedId = details.bookingId > 0
        ? details.bookingId
        : (widget.bookingId ?? 0);

    // 1. Club info (from GET /api/bookings/{id}?show_more_details=1 + optional enrichment from clubDetail)
    final Map<String, dynamic>? clubMap = raw['club'] is Map
        ? Map<String, dynamic>.from(raw['club'] as Map)
        : null;
    final int clubId = details.club?.id ?? clubDetail?.id ?? 0;
    final String clubName = (details.club?.name ?? '').trim().isNotEmpty
        ? details.club!.name.trim()
        : (clubDetail?.clubName ?? '');
    final ClubAddress resolvedAddress = clubMap?['address'] is Map
        ? ClubAddress.fromJson(
            Map<String, dynamic>.from(clubMap!['address'] as Map),
          )
        : ClubAddress(
            line1: null,
            line2: null,
            city: clubDetail?.address?.city,
            state: clubDetail?.address?.state,
            zip: clubDetail?.address?.zipCode,
          );
    final num resolvedRating = (raw['club_rating'] as num?) ??
        (clubMap?['rating'] as num?) ??
        clubDetail?.rating ??
        0;
    final String? resolvedClubImageUrl =
        (clubMap?['club_branch_image_url'] ?? clubMap?['image_url'])
            ?.toString()
            .trim()
            .isNotEmpty ==
            true
        ? (clubMap!['club_branch_image_url'] ?? clubMap['image_url'])
            .toString()
            .trim()
        : clubDetail?.clubBranchImageUrl;
    final RatingSummary resolvedRatingSummary =
        clubMap?['rating_summary'] is Map
        ? RatingSummary.fromJson(
            Map<String, dynamic>.from(clubMap!['rating_summary'] as Map),
          )
        : (clubDetail != null
            ? RatingSummary(
                averageRating: clubDetail.ratingSummary.averageRating,
                totalReviews: clubDetail.ratingSummary.totalReviews,
              )
            : RatingSummary());

    // 2. Schedules (courts + waiting_slots, or booking_schedule if API sends it)
    final List<BookingSchedule> schedules = [];
    final rawSchedule = raw['booking_schedule'];
    if (rawSchedule is List && rawSchedule.isNotEmpty) {
      for (final item in rawSchedule) {
        if (item is Map) {
          schedules.add(
            BookingSchedule.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    } else {
      final Map<
        String,
        ({
          int courtId,
          String? courtNo,
          String date,
          List<String> booked,
          List<String> waiting,
        })
      > grouped = {};

      void addSlots({
        required int courtId,
        required String? courtNo,
        required String date,
        required List<String> slots,
        required bool isWaiting,
      }) {
        if (date.trim().isEmpty && slots.isEmpty) return;
        final key = '${courtId}_$date';
        final existing = grouped[key];
        final bookedList = List<String>.from(existing?.booked ?? const []);
        final waitingList = List<String>.from(existing?.waiting ?? const []);
        for (final s in slots) {
          final clean = s.trim();
          if (clean.isEmpty) continue;
          if (isWaiting) {
            if (!waitingList.contains(clean)) waitingList.add(clean);
          } else {
            if (!bookedList.contains(clean)) bookedList.add(clean);
          }
        }
        grouped[key] = (
          courtId: courtId,
          courtNo: (courtNo != null && courtNo.trim().isNotEmpty)
              ? courtNo.trim()
              : existing?.courtNo,
          date: date,
          booked: bookedList,
          waiting: waitingList,
        );
      }

      for (final court in details.courts) {
        for (final ds in court.normalizedDateSlots) {
          addSlots(
            courtId: court.courtId,
            courtNo: court.courtNo,
            date: ds.date,
            slots: ds.slots,
            isWaiting: false,
          );
        }
      }
      for (final waitingCourt in details.waitingSlots) {
        for (final ds in waitingCourt.normalizedDateSlots) {
          addSlots(
            courtId: waitingCourt.courtId,
            courtNo: waitingCourt.courtNo,
            date: ds.date,
            slots: ds.slots,
            isWaiting: true,
          );
        }
      }

      for (final g in grouped.values) {
        schedules.add(
          BookingSchedule(
            courtId: g.courtId,
            courtNo: g.courtNo,
            slotDate: g.date,
            booked: SlotInfo(count: g.booked.length, slots: g.booked),
            waiting: SlotInfo(count: g.waiting.length, slots: g.waiting),
          ),
        );
      }
    }

    final int confirmedSlotsCount = schedules.fold<int>(
      0,
      (sum, s) => sum + s.booked.count,
    );
    final int waitingSlotsCount = schedules.fold<int>(
      0,
      (sum, s) => sum + s.waiting.count,
    );
    final rawCancelled = raw['cancelled_slots'];
    final int cancelledCount = details.cancelledSlots.isNotEmpty
        ? details.cancelledSlots.length
        : (rawCancelled is List ? rawCancelled.length : 0);

    // 3. Sport type
    SportTypeInfo sportType;
    if (raw['sport_type'] is Map) {
      sportType = SportTypeInfo.fromJson(
        Map<String, dynamic>.from(raw['sport_type'] as Map),
      );
    } else if (raw['sport_type'] is String &&
        raw['sport_type'].toString().trim().isNotEmpty) {
      sportType = SportTypeInfo(name: raw['sport_type'].toString().trim());
    } else {
      ClubSport? matchedSport;
      if (clubDetail != null && clubDetail.sports.isNotEmpty) {
        final scheduleCourtIds =
            schedules.map((s) => s.courtId).where((id) => id > 0).toSet();
        for (final sp in clubDetail.sports) {
          final spCourtIds = sp.schedules
              .expand((s) => s.courts)
              .map((c) => c.id)
              .toSet();
          if (scheduleCourtIds.any(spCourtIds.contains)) {
            matchedSport = sp;
            break;
          }
        }
        matchedSport ??= clubDetail.sports.first;
      }
      final coachSpec = details.coaches
          .map((c) => c.formattedSpecialization ?? '')
          .firstWhere((s) => s.trim().isNotEmpty, orElse: () => '');
      sportType = matchedSport != null
          ? SportTypeInfo(id: matchedSport.id, name: matchedSport.sportsName)
          : SportTypeInfo(name: coachSpec);
    }

    // 4. Status resolution
    BookingRequestStatus? resolvedStatus = _parseBookingStatus(
      raw['status']?.toString(),
    );
    if (resolvedStatus == null) {
      if (details.hasWaitingSlots || details.waitingSlots.isNotEmpty) {
        resolvedStatus = BookingRequestStatus.waiting;
      } else if (details.courts.isNotEmpty || details.paidAmountValue > 0) {
        resolvedStatus = BookingRequestStatus.confirmed;
      } else if (cancelledCount > 0) {
        resolvedStatus = BookingRequestStatus.rejected;
      } else {
        resolvedStatus = BookingRequestStatus.pending;
      }
    }

    // 5. Coaches, Players, Teams, ReservedBy
    final List<CoachInfo> coaches =
        details.coaches.map(CoachInfo.fromBookingCoach).toList();

    List<PlayerInfo> parsePlayerList(dynamic rawList) {
      if (rawList is! List) return const [];
      return rawList
          .whereType<Map>()
          .map((m) => PlayerInfo.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }

    final players = parsePlayerList(raw['players']);
    final requestedPlayersRaw = raw['requested_players'];
    final List<PlayerInfo>? requestedPlayers = requestedPlayersRaw is List
        ? parsePlayerList(requestedPlayersRaw)
        : null;

    List<BookingTeam>? teams;
    if (raw['teams'] is List) {
      teams = (raw['teams'] as List)
          .whereType<Map>()
          .map((m) => BookingTeam.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }

    final ReservedByInfo reservedBy = raw['reserved_by'] is Map
        ? ReservedByInfo.fromJson(
            Map<String, dynamic>.from(raw['reserved_by'] as Map),
          )
        : ReservedByInfo(name: 'N/A', companyName: null, email: '');

    final String bookingAsStr =
        (raw['booking_as_role'] ??
                raw['booking_as'] ??
                effectiveRole?.name ??
                '')
            .toString();

    final String? shareUrl =
        (raw['share_url']?.toString().trim().isNotEmpty == true)
        ? raw['share_url'].toString().trim()
        : (resolvedId > 0 ? AppConfig.getShareUrl('booking', resolvedId) : null);

    return BookingModel(
      bookingId: resolvedId,
      noGuestInviting: (raw['no_guest_inviting'] as num?)?.toInt() ?? 0,
      maxGuestCapacity: (raw['max_guest_capacity'] as num?)?.toInt() ??
          int.tryParse(raw['guest_seating']?.toString() ?? ''),
      maxTeamsAllowed: (raw['max_teams_allowed'] as num?)?.toInt() ??
          (raw['max_teams'] as num?)?.toInt(),
      maxPlayers: (raw['max_players'] as num?)?.toInt(),
      shareUrl: shareUrl,
      clubRating: resolvedRating,
      bookingAs: bookingAsStr,
      bookingAsRole: raw['booking_as_role']?.toString(),
      requestStatus: resolvedStatus,
      statusLabel:
          raw['status_label']?.toString() ?? details.waitingSlotsMessage,
      bookingType: raw['booking_type']?.toString() ??
          (details.multiSlots.isNotEmpty ? 'multi_slot' : 'single_slot'),
      totalSlots: (raw['total_slots'] as num?)?.toInt() ??
          (confirmedSlotsCount + waitingSlotsCount + cancelledCount),
      confirmedSlots:
          (raw['confirmed_slots'] as num?)?.toInt() ?? confirmedSlotsCount,
      totalWaitlistedSlots:
          (raw['total_waitlisted_slots'] as num?)?.toInt() ?? waitingSlotsCount,
      confirmedWaitlistedSlots:
          (raw['confirmed_waitlisted_slots'] as num?)?.toInt() ?? 0,
      attendanceStatus: raw['attendance_status']?.toString(),
      canCheckIn: raw['can_check_in'] as bool?,
      firstSlotStart: raw['first_slot_start']?.toString(),
      checkInAvailableAt: raw['check_in_available_at']?.toString(),
      cancelledAt: raw['cancelled_at']?.toString(),
      club: ClubInfo(
        id: clubId,
        name: clubName,
        clubBranchImageUrl: resolvedClubImageUrl,
        rating: resolvedRating,
        ratingSummary: resolvedRatingSummary,
        address: resolvedAddress,
      ),
      sportType: sportType,
      coachCount: (raw['coach_count'] as num?)?.toInt() ?? coaches.length,
      coaches: coaches,
      playerCount: (raw['player_count'] as num?)?.toInt() ?? players.length,
      players: players,
      requestedPlayerCount:
          (raw['requested_player_count'] as num?)?.toInt() ??
          requestedPlayers?.length,
      requestedPlayers: requestedPlayers,
      reservedBy: reservedBy,
      bookingSchedule: schedules,
      teams: teams,
    );
  }

  ({
    int numberOfGuests,
    int maxGuestCapacity,
    int maxTeamsAllowed,
    int maxPlayers,
  }) _resolveLimits(BookingModel booking, ClubDetailItem? clubDetail) {
    final int numberOfGuests = booking.noGuestInviting ?? 0;

    ClubSport? matchedSport;
    if (clubDetail != null && clubDetail.sports.isNotEmpty) {
      final sportId = booking.sportType.id;
      final sportName = booking.sportType.name.trim().toLowerCase();
      for (final s in clubDetail.sports) {
        if (sportId > 0 && s.id == sportId) {
          matchedSport = s;
          break;
        }
        if (sportName.isNotEmpty &&
            s.sportsName.trim().toLowerCase() == sportName) {
          matchedSport = s;
          break;
        }
      }
      matchedSport ??= clubDetail.sports.first;
    }

    final firstSchedule =
        (matchedSport != null && matchedSport.schedules.isNotEmpty)
        ? matchedSport.schedules.first
        : null;

    final int maxGuestCapacity =
        booking.maxGuestCapacity ??
        int.tryParse(firstSchedule?.guestSeating ?? '') ??
        int.tryParse(firstSchedule?.capacity ?? '') ??
        0;

    final allCourts =
        matchedSport?.schedules.expand((s) => s.courts).toList() ??
        const <ClubCourt>[];

    final bookedCourtIds = <int>{
      ...booking.bookingSchedule.map((s) => s.courtId),
      ...?booking.teams?.map((t) => t.courtId).whereType<int>(),
    }..removeWhere((id) => id <= 0);

    final bookedCourtNos = booking.bookingSchedule
        .map((s) => (s.courtNo ?? '').trim().toLowerCase())
        .where((n) => n.isNotEmpty)
        .toSet();

    var matchedCourts = allCourts
        .where(
          (c) =>
              bookedCourtIds.contains(c.id) ||
              bookedCourtNos.contains(c.courtNo.trim().toLowerCase()),
        )
        .toList();
    if (matchedCourts.isEmpty && allCourts.isNotEmpty) {
      matchedCourts = [allCourts.first];
    }

    final int maxTeamsAllowed =
        booking.maxTeamsAllowed ??
        (matchedCourts.isNotEmpty
            ? matchedCourts.fold<int>(0, (sum, c) => sum + c.maxTeams)
            : 0);
    final int maxPlayers =
        booking.maxPlayers ??
        (matchedCourts.isNotEmpty
            ? matchedCourts.fold<int>(0, (sum, c) => sum + c.maxPlayers)
            : 0);

    return (
      numberOfGuests: numberOfGuests,
      maxGuestCapacity: maxGuestCapacity,
      maxTeamsAllowed: maxTeamsAllowed,
      maxPlayers: maxPlayers,
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveRole =
        widget.role ?? ref.watch(authStateProvider).user?.role?.toUserRole();
    final canPopNormally = !_isDeepLinkFlow && Navigator.of(context).canPop();

    Widget buildBody() {
      // Only call GET /api/bookings/{id}?show_more_details=1 when navigated via deep link (booking == null)
      if (widget.booking == null) {
        final targetId = (widget.bookingId ?? 0).toString();
        final detailsAsync = ref.watch(bookingCheckoutDetailsProvider(targetId));

        return detailsAsync.when(
          loading: () => _buildLoadingScaffold(effectiveRole),
          error: (err, _) => Scaffold(
            backgroundColor: AppTheme.appBarBackground,
            appBar: CustomAppBar(
              title: AppStrings.viewBooking,
              role: effectiveRole,
              onBackTap: () => _handleBackNavigation(context),
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.redAccent,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      err.toString().replaceAll('Exception: ', ''),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () =>
                          ref.invalidate(bookingCheckoutDetailsProvider(targetId)),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          data: (response) {
            final details = response.data;
            if (details == null) {
              return Scaffold(
                backgroundColor: AppTheme.appBarBackground,
                appBar: CustomAppBar(
                  title: AppStrings.viewBooking,
                  role: effectiveRole,
                  onBackTap: () => _handleBackNavigation(context),
                ),
                body: Center(
                  child: Text(
                    'Booking details not found',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                ),
              );
            }

            final clubId = details.club?.id ?? 0;
            final clubDetailAsync =
                clubId > 0 ? ref.watch(clubDetailProvider(clubId)) : null;
            final clubDetail = clubDetailAsync?.asData?.value.data;
            if (clubDetailAsync != null &&
                clubDetailAsync.isLoading &&
                clubDetail == null) {
              return _buildLoadingScaffold(effectiveRole);
            }
            final mappedBooking = _mapCheckoutDetailsToBookingModel(
              details,
              clubDetail,
              effectiveRole,
            );
            if (!_hasSeededDeepLinkPlayers) {
              _hasSeededDeepLinkPlayers = true;
              final players = _displayPlayersFor(mappedBooking);
              for (int i = 0; i < players.length; i++) {
                _selectedPlayerIds.add(players[i].id ?? i);
              }
            }
            return _buildContentScaffold(
              mappedBooking,
              clubDetail: clubDetail,
              effectiveRole: effectiveRole,
              checkoutDetails: details,
            );
          },
        );
      }

      final directBooking = widget.booking!;
      final clubDetail = directBooking.club.id > 0
          ? ref.watch(clubDetailProvider(directBooking.club.id)).asData?.value.data
          : null;
      return _buildContentScaffold(
        directBooking,
        clubDetail: clubDetail,
        effectiveRole: effectiveRole,
      );
    }

    return PopScope(
      canPop: canPopNormally,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackNavigation(context);
        }
      },
      child: buildBody(),
    );
  }

  Widget _buildLoadingScaffold(UserRole? effectiveRole) {
    return Scaffold(
      backgroundColor: AppTheme.appBarBackground,
      appBar: CustomAppBar(
        title: AppStrings.viewBooking,
        role: effectiveRole,
        onBackTap: () => _handleBackNavigation(context),
      ),
      body: const ViewBookingShimmer(),
    );
  }

  Widget _buildContentScaffold(
    BookingModel booking, {
    required ClubDetailItem? clubDetail,
    required UserRole? effectiveRole,
    BookingCheckoutDetailsModel? checkoutDetails,
  }) {
    final limits = _resolveLimits(booking, clubDetail);

    return Scaffold(
      backgroundColor: AppTheme.appBarBackground,
      appBar: CustomAppBar(
        title: AppStrings.viewBooking,
        role: effectiveRole,
        onBackTap: () => _handleBackNavigation(context),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Main Booking Card
            _buildMainBookingCard(booking, effectiveRole),

            // Booking Schedule Section
            _buildBookingScheduleSection(
              booking,
              checkoutDetails: checkoutDetails,
            ),

            // Coach Section
            _buildCoachSection(booking, effectiveRole),

            // Players Section
            _buildPlayersSection(booking, effectiveRole),

            // Teams Section
            _buildTeamsSection(
              booking,
              maxTeamsAllowed: limits.maxTeamsAllowed,
              maxPlayers: limits.maxPlayers,
              effectiveRole: effectiveRole,
            ),

            // Guest Seating Section
            _buildGuestSeatingSection(
              booking,
              numberOfGuests: limits.numberOfGuests,
              maxGuestCapacity: limits.maxGuestCapacity,
            ),

            if (checkoutDetails != null)
              _buildPaymentSummarySection(checkoutDetails),

            // Sponsorships Section
            // _buildSponsorshipsSection(),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMainBookingCard(BookingModel booking, UserRole? effectiveRole) {
    final clubData = SelectedClubCardData(
      clubName: booking.club.name,
      location:
          '${booking.club.address.city ?? ""}${booking.club.address.city != null ? ", " : ""}${booking.club.address.state ?? ""}',
      isFavorite: false,
      rating: booking.clubRating.toDouble(),
      branches: 1,
      courts: booking.bookingSchedule
          .map((s) => s.courtId)
          .toSet()
          .length,
      discount: '',
      sportsNames: [booking.sportType.name],
      coaches: booking.coaches.length,
      branchId: booking.club.id,
      imageUrl: booking.club.clubBranchImageUrl ?? '',
    );

    return Padding(
      padding: EdgeInsets.only(top: 16.h, left: 16.w, right: 16.w),
      child: BookedClubCard(
        club: clubData,
        booking: booking,
        bookingAs: booking.bookingAs,
        sportType: booking.sportType.name,
        bookingStatus: booking.requestStatus,
        role: effectiveRole,
        isArchived: widget.isArchived,
        onPlayRequest: widget.onPlayRequest,
        onCheckIn: widget.onCheckIn,
      ),
    );
  }

  Widget _buildBookingScheduleSection(
    BookingModel booking, {
    BookingCheckoutDetailsModel? checkoutDetails,
  }) {
    // Group slots by date and court, preserving whether each slot is booked or waiting
    final Map<String, Map<String, List<({String slot, bool isWaiting})>>>
    groupedSchedules = {};
    for (var schedule in booking.bookingSchedule) {
      final date = schedule.slotDate;
      final courtKey =
          (schedule.courtNo != null && schedule.courtNo!.trim().isNotEmpty)
          ? schedule.courtNo!.trim()
          : schedule.courtId.toString();
      groupedSchedules.putIfAbsent(date, () => {});
      final list = groupedSchedules[date]!.putIfAbsent(courtKey, () => []);
      for (var s in schedule.booked.slots) {
        if (!list.any((e) => e.slot == s && !e.isWaiting)) {
          list.add((slot: s, isWaiting: false));
        }
      }
      for (var s in schedule.waiting.slots) {
        if (!list.any((e) => e.slot == s)) {
          list.add((slot: s, isWaiting: true));
        }
      }
      list.sort((a, b) => a.slot.compareTo(b.slot));
    }

    String formatDateHeader(String dateStr) {
      try {
        DateTime? date;
        if (dateStr.contains('-')) {
          final parts = dateStr.split('-');
          if (parts.length == 3) {
            if (parts[0].length == 4) {
              date = DateTime.tryParse(dateStr);
            } else {
              final day = int.parse(parts[0]);
              final month = int.parse(parts[1]);
              final year = int.parse(parts[2]);
              date = DateTime(year, month, day);
            }
          }
        }
        date ??= DateTime.parse(dateStr);
        return DateFormat('EEE, MMMM d, yyyy').format(date);
      } catch (e) {
        return dateStr;
      }
    }

    String formatSlotTime(String slotStr) {
      try {
        final parts = slotStr.split('_');
        if (parts.length == 2) {
          final start = parts[0];
          final end = parts[1];
          String formatTime(String hhmm) {
            if (hhmm.length == 4) {
              return '${hhmm.substring(0, 2)}:${hhmm.substring(2)}';
            }
            return hhmm;
          }

          return '${formatTime(start)} - ${formatTime(end)}';
        }
      } catch (e) {
        // ignore: empty_catches
      }
      return slotStr;
    }

    List<Widget> content = [];
    if (groupedSchedules.isEmpty) {
      content.add(
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Text(
            AppStrings.noScheduleInfo,
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey),
          ),
        ),
      );
    } else {
      groupedSchedules.forEach((dateStr, courtsMap) {
        // Date separator row
        content.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: Divider(color: Colors.grey.shade400, thickness: 1),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    formatDateHeader(dateStr),
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
                Expanded(
                  child: Divider(color: Colors.grey.shade400, thickness: 1),
                ),
              ],
            ),
          ),
        );

        // List of courts for this date
        courtsMap.forEach((courtKey, slots) {
          content.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Vertical Court Label
                  SizedBox(
                    width: 40,
                    child: Center(
                      child: RotatedBox(
                        quarterTurns: 3,
                        child: Text(
                          courtKey.toLowerCase().startsWith('court')
                              ? courtKey
                              : 'Court $courtKey',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Slots List Row
                  Expanded(
                    child: Column(
                      children: List.generate((slots.length / 2).ceil(), (
                        index,
                      ) {
                        final firstIndex = index * 2;
                        final secondIndex = firstIndex + 1;
                        final hasSecond = secondIndex < slots.length;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildScheduleSlotPill(
                                  formatSlotTime(slots[firstIndex].slot),
                                  isWaiting: slots[firstIndex].isWaiting,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: hasSecond
                                    ? _buildScheduleSlotPill(
                                        formatSlotTime(slots[secondIndex].slot),
                                        isWaiting: slots[secondIndex].isWaiting,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
          );
        });
      });
    }

    final cancelledSlots = checkoutDetails?.cancelledSlots ?? const [];
    if (cancelledSlots.isNotEmpty) {
      content.add(
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Divider(color: Colors.grey.shade300, thickness: 1),
              const SizedBox(height: 8),
              Text(
                'Cancelled Slots',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFD32F2F),
                ),
              ),
              const SizedBox(height: 8),
              ...cancelledSlots.map((c) {
                final formattedTimes = c.slots.map(formatSlotTime).join(', ');
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF5F5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFFCDD2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            formatDateHeader(c.date),
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          if (formattedTimes.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE74C3C),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                formattedTimes,
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (c.reason != null && c.reason!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          c.reason!.trim(),
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: const Color(0xFFB71C1C),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.bookingSchedule,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade800,
            ),
          ),
          ...content,
        ],
      ),
    );
  }

  Widget _buildScheduleSlotPill(String label, {required bool isWaiting}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: isWaiting ? const Color(0xFFE65100) : const Color(0xFF25A866),
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          if (isWaiting)
            Text(
              'Waiting',
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPaymentSummarySection(BookingCheckoutDetailsModel details) {
    final currency = (details.club?.currency ?? '').trim().isNotEmpty
        ? details.club!.currency.trim()
        : 'USD';

    String formatMoney(String? rawVal) {
      final parsed = double.tryParse(rawVal ?? '');
      if (parsed == null) return '$currency 0.00';
      return '$currency ${parsed.toStringAsFixed(2)}';
    }

    Widget buildRow(
      String label,
      String value, {
      bool isBold = false,
      Color? valueColor,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: isBold ? 13 : 12,
                  fontWeight: isBold ? FontWeight.w600 : FontWeight.w500,
                  color: isBold ? Colors.black87 : Colors.grey.shade700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: isBold ? 13 : 12,
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
                color: valueColor ?? Colors.black87,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payment Summary',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          buildRow(
            'Booking Total',
            formatMoney(details.bookingTotalAfterReferral),
          ),
          if (details.referralAmountValue > 0)
            buildRow(
              'Referral Discount',
              '- ${formatMoney(details.discountForReferral)}',
              valueColor: const Color(0xFF25A866),
            ),
          if (details.taxAmountValue > 0)
            buildRow(
              'Consumption Tax (${details.japanConsumptionTaxInPercent ?? '0'}%)',
              formatMoney(details.japanConsumptionTax),
            ),
          if (details.totalAmountAfterWaitlistValue > 0)
            buildRow(
              'Total (After Waitlist)',
              formatMoney(details.totalAmountAfterWaitlist),
            ),
          buildRow(
            'Paid Amount',
            formatMoney(details.paidAmount),
            valueColor: const Color(0xFF25A866),
          ),
          Divider(color: Colors.grey.shade200, height: 16),
          buildRow(
            'Balance to Pay',
            formatMoney(details.balanceAmountToPay),
            isBold: true,
            valueColor: details.balanceAmountToPayValue > 0
                ? const Color(0xFFE65100)
                : const Color(0xFF25A866),
          ),
        ],
      ),
    );
  }

  Widget _buildCoachSection(BookingModel booking, UserRole? effectiveRole) {
    final List<CoachCardData> coachesData = [];
    if (booking.coaches.isNotEmpty) {
      for (var c in booking.coaches) {
        coachesData.add(
          CoachCardData(
            id: c.id,
            name: c.name,
            status: CoachStatus.accepted,
            rating: c.rating ?? 0,
            reviewsCount: c.reviewsCount ?? 0,
            genderPreference: _firstNonEmpty([c.genderPreference]),
            specialisation: _firstNonEmpty([
              c.specialization,
              booking.sportType.name,
            ]),
            experience: _firstNonEmpty([c.experience]),
            certification: _firstNonEmpty([c.certification]),
            language: _firstNonEmpty([c.language]),
            availability: _firstNonEmpty([c.availability]),
            distance: _firstNonEmpty([c.distance]),
            hourlyRate: _firstNonEmpty([c.hourlyRate]),
            imageUrl: c.imageUrl,
            email: c.email,
            certificationUrl: c.certificationUrl,
          ),
        );
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.coach,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if (coachesData.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300, width: 1.5),
              ),
              child: Center(
                child: Text(
                  'No coach assigned',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            )
          else
            ...coachesData.map((coach) {
              final hasCertUrl =
                  (coach.certificationUrl ?? '').trim().isNotEmpty;
              return CoachCard(
                coach: coach,
                role: effectiveRole ?? UserRole.corporate,
                isSelected: true,
                canShowRatings: ref.watch(coachRatingsAccessProvider),
                linkifyCertification: hasCertUrl,
                onCertificationTap: hasCertUrl
                    ? () => showCertificatePreviewDialog(
                          context,
                          coachName: coach.name,
                          certificationName: coach.certification,
                          certificationUrl: coach.certificationUrl,
                        )
                    : null,
                onTap: () {},
              );
            }),
        ],
      ),
    );
  }

  PlayerStatus _parsePlayerStatus(String? status) {
    final normalized = status?.trim().toLowerCase() ?? '';
    if (normalized == 'pending') return PlayerStatus.pending;
    if (normalized == 'not available' || normalized == 'not_available') {
      return PlayerStatus.notAvailable;
    }
    return PlayerStatus.joining;
  }

  String _firstNonEmpty(List<String?> values, {String fallback = 'N/A'}) {
    for (final v in values) {
      if (v != null && v.trim().isNotEmpty) return v.trim();
    }
    return fallback;
  }

  Widget _buildPlayersSection(BookingModel booking, UserRole? effectiveRole) {
    final List<PlayerCardData> playersData = [];
    final displayPlayers = _displayPlayersFor(booking);

    final String clubName = booking.club.name;
    final String clubAddress =
        '${booking.club.address.city ?? ""}${booking.club.address.city != null ? ", " : ""}${booking.club.address.state ?? ""}';

    for (int i = 0; i < displayPlayers.length; i++) {
      final p = displayPlayers[i];
      final primarySport = _firstNonEmpty([p.primarySport], fallback: '');
      final resolvedImage = _firstNonEmpty([p.imageUrl], fallback: '');

      playersData.add(
        PlayerCardData(
          id: p.id ?? i,
          name: p.name,
          status: _parsePlayerStatus(p.status),
          age: p.age ?? 0,
          sport: primarySport.isNotEmpty
              ? primarySport
              : booking.sportType.name,
          position: primarySport.isNotEmpty ? primarySport : 'N/A',
          team: _firstNonEmpty([p.clubAffiliation]),
          level: _firstNonEmpty([p.skillLevel]),
          matches: p.matchesPlayed ?? 0,
          goals: p.goals ?? 0,
          assists: p.assists ?? 0,
          distance: _firstNonEmpty([p.distance]),
          venue: clubName,
          address: _firstNonEmpty([p.location, clubAddress]),
          availability: _firstNonEmpty([p.availability]),
          attendance: _firstNonEmpty([p.attendanceParticipation]),
          medical: _firstNonEmpty([p.medicalNotes]),
          language: _firstNonEmpty([p.languageSpoken]),
          imageUrl: resolvedImage.isNotEmpty ? resolvedImage : null,
        ),
      );
    }

    final signInResponse = ref.watch(signInResponseProvider);
    bool showUpgrade = true;
    if (signInResponse != null) {
      final role = signInResponse.user.userRole?.trim().toLowerCase() ?? '';
      if (role == 'superadmin') {
        showUpgrade = false;
      } else {
        final isPaidApproved =
            signInResponse.isPaidSubscriptionApproved('priority_booking');
        if (isPaidApproved) {
          showUpgrade = false;
        }
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.players,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (showUpgrade) ...[
            Padding(
              padding: EdgeInsets.symmetric(vertical: 8.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      "Unlock Players By\nUpgrading Now.",
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 11.sp,
                        color: Colors.grey.shade700,
                        height: 1.3,
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  ElevatedButton(
                    onPressed: () {
                      final currentRole =
                          effectiveRole ??
                          (ref
                                  .read(currentUserProvider)
                                  ?.role
                                  ?.toUserRole() ??
                              UserRole.corporate);
                      final targetTab = currentRole == UserRole.corporate
                          ? 3
                          : 4;
                      RoleNavigationManager.navigateToProfile(
                        context,
                        currentRole,
                        closeDrawer: false,
                        initialTabIndex: targetTab,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1B263B), // Dark Navy
                      foregroundColor: Colors.white,
                      elevation: 1,
                      shadowColor: Colors.black26,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24.r),
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 4.h,
                      ),
                      minimumSize: Size(0, 30.h),
                    ),
                    child: Text(
                      "Upgrade",
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 11.sp,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          if (playersData.isNotEmpty) ...[
            ...playersData.map((player) {
              final isSelected = _selectedPlayerIds.contains(player.id);
              return PlayerCard(
                player: player,
                role: effectiveRole ?? UserRole.corporate,
                isSelected: isSelected,
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedPlayerIds.remove(player.id);
                    } else {
                      _selectedPlayerIds.add(player.id);
                    }
                  });
                },
              );
            }),
          ] else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300, width: 1.5),
              ),
              child: Center(
                child: Text(
                  'No players assigned',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<({String name, List<String> players})> _resolveTeams(
    BookingModel booking,
  ) {
    final apiTeams = booking.teams;
    if (apiTeams != null && apiTeams.isNotEmpty) {
      return apiTeams.asMap().entries.map((entry) {
        final index = entry.key;
        final t = entry.value;
        final rawName = (t.team ?? '').trim();
        final teamName = rawName.isNotEmpty ? rawName : 'Team ${index + 1}';
        final teamPlayers = (t.players ?? const <PlayerInfo>[])
            .map((p) => p.name.trim())
            .where((n) => n.isNotEmpty)
            .toList();
        return (name: teamName, players: teamPlayers);
      }).toList();
    }

    final players = _displayPlayersFor(booking);
    if (players.isEmpty) return const [];

    if (players.length == 1) {
      return [
        (name: 'Team 1', players: [players.first.name]),
      ];
    }

    final team1 = <String>[];
    final team2 = <String>[];
    for (int i = 0; i < players.length; i++) {
      if (i % 2 == 0) {
        team1.add(players[i].name);
      } else {
        team2.add(players[i].name);
      }
    }
    return [
      (name: 'Team 1', players: team1),
      (name: 'Team 2', players: team2),
    ];
  }

  Widget _buildTeamsSection(
    BookingModel booking, {
    required int maxTeamsAllowed,
    required int maxPlayers,
    required UserRole? effectiveRole,
  }) {
    final mediaquery = MediaQuery.of(context).size;
    final theme = RoleSidebarThemes.of(effectiveRole ?? UserRole.corporate);
    final teams = _resolveTeams(booking);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppStrings.teams,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${AppStrings.maxTeamsAllowedLabel}$maxTeamsAllowed • ${AppStrings.maxPlayersLabel}$maxPlayers',
                  textAlign: TextAlign.end,
                  style: GoogleFonts.poppins(
                    fontSize: mediaquery.width * 0.032,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (teams.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'No teams assigned',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            )
          else
            Column(
              children: List.generate((teams.length / 2).ceil(), (rowIndex) {
                final firstIndex = rowIndex * 2;
                final secondIndex = firstIndex + 1;
                final hasSecond = secondIndex < teams.length;
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: secondIndex < teams.length - 1 ? 12 : 0,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildTeamColumn(
                          teams[firstIndex].name,
                          teams[firstIndex].players,
                          theme,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: hasSecond
                            ? _buildTeamColumn(
                                teams[secondIndex].name,
                                teams[secondIndex].players,
                                theme,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  Widget _buildTeamColumn(
    String teamName,
    List<String> players,
    SidebarThemeData theme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(
            gradient: theme.background,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            teamName,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: theme.textColor,
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (players.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Text(
              'No players',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
          )
        else
          ...players.asMap().entries.map((entry) {
            final index = entry.key + 1;
            final playerName = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: Color(0xFF237FFB),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '$index',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      playerName,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildGuestSeatingSection(
    BookingModel booking, {
    required int numberOfGuests,
    required int maxGuestCapacity,
  }) {
    // Calculate percentage, clamp between 0.0 and 1.0
    final double percentage = maxGuestCapacity > 0
        ? (numberOfGuests / maxGuestCapacity).clamp(0.0, 1.0)
        : 0.0;
    final mediaQuery = MediaQuery.of(context).size;



    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  AppStrings.guestSeatingAvailable,
                  style: GoogleFonts.poppins(
                    fontSize: mediaQuery.width * 0.04,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  debugPrint("${booking.shareUrl}");
                  if (booking.shareUrl != null) {
                    ShareLinkDialog.show(
                      context,
                      shareUrl: "${booking.shareUrl}",
                      title: 'Share Link',
                      typeLabel: "Invite Guests",
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Share link is not available.'),
                        backgroundColor: Colors.amber,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }

                },
                child: Container(
                  height: 25.h,
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2C3549),
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    children: [
                      Icon(
                        Icons.person_add_alt_1_outlined,
                        size: mediaQuery.width * 0.04,
                        color: Colors.white,
                      ),
                      SizedBox(width: mediaQuery.width * 0.02,),
                      Text(
                        'Invite Guests',
                        style: GoogleFonts.poppins(
                          fontSize:mediaQuery.width * 0.025,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        AppStrings.noOfGuestsInvited,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$numberOfGuests / $maxGuestCapacity',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF237FFB),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: percentage,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF237FFB),
                    ),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${AppStrings.maxGuestCapacityLabel}$maxGuestCapacity',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildCircleActionButton(dynamic icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 26,
        height: 26,
        decoration: const BoxDecoration(color: Color(0xFF34495E), shape: BoxShape.circle),
        child: Center(
          child: icon is String
              ? Image.asset(icon, width: 13, height: 13, color: Colors.white)
              : icon is IconData
              ? Icon(icon, color: Colors.white, size: 13)
              : const SizedBox.shrink(),
        ),
      ),
    );
  }

  /*
  Widget _buildSponsorshipsSection() {
    final signInResponse = ref.watch(signInResponseProvider);
    bool showUpgrade = true;
    if (signInResponse != null) {
      final role = signInResponse.user.userRole?.trim().toLowerCase() ?? '';
      if (role == 'superadmin') {
        showUpgrade = false;
      } else {
        final isPaidApproved =
            signInResponse.isPaidSubscriptionApproved('priority_booking');
        if (isPaidApproved) {
          showUpgrade = false;
        }
      }
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.sponsorshipsAvailable,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (showUpgrade) ...[
            Padding(
              padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      AppStrings.unlockSponsorshipsByUpgrading,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 11.sp,
                        color: Colors.grey.shade700,
                        height: 1.3,
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  ElevatedButton(
                    onPressed: () {
                      final currentRole =
                          effectiveRole ??
                          (ref
                                  .read(currentUserProvider)
                                  ?.role
                                  ?.toUserRole() ??
                              UserRole.corporate);
                      final targetTab = currentRole == UserRole.corporate
                          ? 3
                          : 4;
                      RoleNavigationManager.navigateToProfile(
                        context,
                        currentRole,
                        closeDrawer: false,
                        initialTabIndex: targetTab,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1B263B),
                      foregroundColor: Colors.white,
                      elevation: 1,
                      shadowColor: Colors.black26,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24.r),
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 4.h,
                      ),
                      minimumSize: Size(0, 30.h),
                    ),
                    child: Text(
                      'Upgrade',
                      style: GoogleFonts.poppins(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          _buildSponsorshipCard(
            'Merchandise Or Product Sponsorship',
            'Providing Water Bottles, T-Shirts, Or kits With Your Branding\nTangible Product Experience + Visibility',
            AppStrings.request,
            Colors.blue,
          ),
          const SizedBox(height: 12),
          _buildSponsorshipCard(
            'Seat Or Section Sponsorship',
            'Great For Creating Memorable Experiences Linked To The Brand\n"BrandX Fan Zone" Or "VIP Zone By XYZ"',
            AppStrings.requested,
            Colors.orange,
          ),
          const SizedBox(height: 12),
          _buildSponsorshipCard(
            'Hospitality Or Experience Zone Sponsorship',
            'Food Lounges, Fan Interaction Zones, VIP Areas\nLifestyle And Luxury Brands',
            AppStrings.approved,
            Colors.green,
          ),
          const SizedBox(height: 12),
          _buildSponsorshipCard(
            'Digital/Media Sponsorship',
            'Sponsored Instagram Stories, Event Live Stream, Or App Sponsor\nEngages Online Viewers, Good For Performance Tracking (Clicks, Views)',
            AppStrings.rejected,
            Colors.red,
          ),
        ],
      ),
    );
  }

  Widget _buildSponsorshipCard(
    String title,
    String description,
    String status,
    Color statusColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                status,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  */
}
