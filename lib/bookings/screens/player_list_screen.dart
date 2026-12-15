import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/bookings/models/player_list_response_model.dart';
import 'package:smart_sports/bookings/providers/booking_provider.dart';
import 'package:smart_sports/bookings/screens/un_used_screens/team_definition_screen.dart';
import 'package:smart_sports/bookings/services/reservation_timer_manager.dart';
import 'package:smart_sports/bookings/widgets/player_card.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/booking_step_bar.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/role_sidebar_theme.dart';

class PlayerListScreen extends ConsumerStatefulWidget {
  final String selectedClub;
  final int branchId;
  final int sportId;
  final String date;
  final List<String> slots;
  final UserRole role;
  final Map<String, dynamic>? bookingRequestData;
  final bool isFirstCheckoutScreen;
  final bool hasCoachSelected;

  const PlayerListScreen({
    super.key,
    required this.selectedClub,
    required this.branchId,
    required this.sportId,
    required this.date,
    required this.slots,
    required this.role,
    this.bookingRequestData,
    this.isFirstCheckoutScreen = false,
    this.hasCoachSelected = false,
  });

  @override
  ConsumerState<PlayerListScreen> createState() => _PlayerListScreenState();
}

class _PlayerListScreenState extends ConsumerState<PlayerListScreen> {
  bool _allowPlayers = false;
  final Set<int> _selectedPlayerIds = {};
  late final TextEditingController _playersRequiredController;
  late final TextEditingController _playersRequestedController;

  bool get _hasCoachSelected {
    if (widget.hasCoachSelected) return true;
    if (!widget.isFirstCheckoutScreen) return true;
    final coaches = widget.bookingRequestData?['selected_coaches'];
    if (coaches is List && coaches.isNotEmpty) return true;
    return false;
  }

  @override
  void initState() {
    super.initState();
    _playersRequiredController = TextEditingController(text: '0');
    _playersRequestedController = TextEditingController(text: '0');
  }

  @override
  void dispose() {
    _playersRequiredController.dispose();
    _playersRequestedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RoleSidebarThemes.of(widget.role);

    final provider = bookingPlayersProvider((
      branchId: widget.branchId,
      sportId: widget.sportId,
      date: widget.date,
      slotsKey: widget.slots.join(','),
    ));

    ref.listen(provider, (previous, next) {
      final players = next.asData?.value.data?.players;
      if (players != null) {
        _playersRequiredController.text = players.length.toString();
      }
    });

    final playersAsync = ref.watch(provider);
    final hasData = playersAsync.asData?.value != null;
    final hasError = playersAsync.hasError;
    final playersList = playersAsync.asData?.value.data?.players ?? <Player>[];

    final hasPriorityBooking = ref.watch(
      isServiceAccessibleProvider('priority_booking'),
    );

    if (_playersRequiredController.text == '0') {
      _playersRequiredController.text = playersList.length.toString();
    }

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          // If the user selected any coach from the selected slots screen,
          // do not call the delete reserve slot API on back navigation.
          // If the coach was not selected by the user, call the delete reserve slot API.
          if (!_hasCoachSelected) {
            final payload = widget.bookingRequestData;
            if (payload != null) {
              ReservationTimerManager().releaseReservation(payload, id: 0);
            }
          }
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.appBarBackground,
        appBar: CustomAppBar(
          title: 'Players Using This Club',
          role: widget.role,
          uppercaseTitle: false,
        ),
        body: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        if (!hasPriorityBooking) ...[
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16.w,
                              vertical: 12.h,
                            ),
                            color: Colors.transparent,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    "Unlock Players By Upgrading Now.",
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
                                    final targetTab =
                                        widget.role == UserRole.corporate
                                        ? 3
                                        : 4;
                                    RoleNavigationManager.navigateToProfile(
                                      context,
                                      widget.role,
                                      closeDrawer: false,
                                      initialTabIndex: targetTab,
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF1B263B),
                                    // Dark Navy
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
                          Divider(
                            height: 1.h,
                            thickness: 1.h,
                            color: Colors.grey.shade200,
                          ),
                        ],
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 12.h,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "No Of Players Required",
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 10.sp,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    SizedBox(height: 8.h),
                                    SizedBox(
                                      height: 40.h,
                                      child: TextField(
                                        controller: _playersRequiredController,
                                        decoration: InputDecoration(
                                          hintText: "32",
                                          hintStyle: GoogleFonts.poppins(
                                            color: Colors.black38,
                                            fontWeight: FontWeight.w500,
                                            fontSize: 13.sp,
                                          ),
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: 12.w,
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              6.r,
                                            ),
                                            borderSide: BorderSide(
                                              color: Colors.grey.shade400,
                                              width: 1.w,
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              6.r,
                                            ),
                                            borderSide: BorderSide(
                                              color: Colors.grey.shade400,
                                              width: 1.w,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              6.r,
                                            ),
                                            borderSide: BorderSide(
                                              color: Colors.blue.shade400,
                                              width: 1.5.w,
                                            ),
                                          ),
                                        ),
                                        keyboardType: TextInputType.number,
                                        style: GoogleFonts.poppins(
                                          fontSize: 13.sp,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 16.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "No Of Players Requested",
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 10.sp,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    SizedBox(height: 8.h),
                                    SizedBox(
                                      height: 40.h,
                                      child: TextField(
                                        controller: _playersRequestedController,
                                        decoration: InputDecoration(
                                          hintText: "50",
                                          hintStyle: GoogleFonts.poppins(
                                            color: Colors.black38,
                                            fontWeight: FontWeight.w500,
                                            fontSize: 13.sp,
                                          ),
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: 12.w,
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              6.r,
                                            ),
                                            borderSide: BorderSide(
                                              color: Colors.grey.shade400,
                                              width: 1.w,
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              6.r,
                                            ),
                                            borderSide: BorderSide(
                                              color: Colors.grey.shade400,
                                              width: 1.w,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              6.r,
                                            ),
                                            borderSide: BorderSide(
                                              color: Colors.blue.shade400,
                                              width: 1.5.w,
                                            ),
                                          ),
                                        ),
                                        keyboardType: TextInputType.number,
                                        style: GoogleFonts.poppins(
                                          fontSize: 13.sp,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _allowPlayers = !_allowPlayers;
                            });
                          },
                          child: Container(
                            margin: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 8.h,
                            ),
                            decoration: BoxDecoration(
                              gradient: AppTheme.collapseArrowGradient,
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 18.r,
                                  height: 18.r,
                                  decoration: BoxDecoration(
                                    color: _allowPlayers
                                        ? const Color(0xFF1B263B) // Dark Navy
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(4.r),
                                    border: Border.all(
                                      color: _allowPlayers
                                          ? const Color(0xFF1B263B)
                                          : Colors.grey.shade400,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: _allowPlayers
                                      ? Icon(
                                          Icons.check,
                                          size: 14.r,
                                          color: Colors.white,
                                        )
                                      : null,
                                ),
                                SizedBox(width: 12.w),
                                Expanded(
                                  child: Text(
                                    "Allow Players To Express Interest And Request Participation For This Booking.",
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 10.sp,
                                      color: const Color(0xFF1A1D1E),
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasError)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildPlayersErrorView(),
                    )
                  else if (!hasData)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (playersList.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 20.w,
                          vertical: 24.h,
                        ),
                        child: Center(
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              horizontal: 18.w,
                              vertical: 28.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 56.w,
                                  height: 56.w,
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade50,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.group_off_outlined,
                                    color: Colors.blue.shade500,
                                    size: 30.sp,
                                  ),
                                ),
                                SizedBox(height: 14.h),
                                Text(
                                  'No players available',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                                SizedBox(height: 6.h),
                                Text(
                                  'There are no players available for this booking slot right now.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.grey.shade600,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  else ...[
                    SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final player = playersList[index];
                        final playerId = player.userId ?? 0;
                        return Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14.w),
                          child: PlayerCard(
                            role: widget.role,
                            isSelected: _selectedPlayerIds.contains(playerId),
                            onTap: () {
                              setState(() {
                                if (_selectedPlayerIds.contains(playerId)) {
                                  _selectedPlayerIds.remove(playerId);
                                } else {
                                  _selectedPlayerIds.add(playerId);
                                }
                              });
                            },
                            player: PlayerCardData(
                              id: playerId,
                              name:
                                  '${player.firstname ?? ''} ${player.lastname ?? ''}'
                                      .trim(),
                              status: player.status?.toLowerCase() == 'pending'
                                  ? PlayerStatus.pending
                                  : (player.status?.toLowerCase() ==
                                            'not available'
                                        ? PlayerStatus.notAvailable
                                        : PlayerStatus.joining),
                              position: player.primarySport ?? 'N/A',
                              age: player.age ?? 0,
                              team: player.clubAffiliation ?? 'N/A',
                              level: player.skillLevel ?? 'N/A',
                              matches: player.playerStats?.matchesPlayed ?? 0,
                              goals: player.playerStats?.goals ?? 0,
                              assists: player.playerStats?.assists ?? 0,
                              distance:
                                  player.locationDistance?.distance ?? 'N/A',
                              venue: player.locationDistance?.location ?? 'N/A',
                              address:
                                  player.locationDistance?.location ?? 'N/A',
                              availability: player.availability ?? 'N/A',
                              attendance:
                                  player.attendanceParticipation ?? 'N/A',
                              medical: player.medicalNotes ?? 'N/A',
                              language: player.languageSpoken ?? 'N/A',
                              sport: player.primarySport ?? 'Unknown',
                              imageUrl: player.avatarUrl,
                            ),
                          ),
                        );
                      }, childCount: playersList.length),
                    ),
                    SliverPadding(padding: EdgeInsets.only(bottom: 16.h)),
                  ],
                ],
              ),
            ),
            Container(
              color: AppTheme.appBarBackground,
              child: _buildBookingStepBar(context, playersList),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingStepBar(BuildContext context, List<Player> playersList) {
    return Padding(
      padding: EdgeInsets.only(top: 8.h, bottom: 16.h),
      child: BookingStepBar(
        role: widget.role,
        isNextActive: true,
        onCancel: () => Navigator.of(context).pop(),
        onPrevious: () => Navigator.of(context).pop(),
        onNext: () {
          final updatedPayload = Map<String, dynamic>.from(
            widget.bookingRequestData ?? {},
          );
          updatedPayload['no_players'] = playersList.length;
          updatedPayload['no_players_request'] =
              int.tryParse(_playersRequestedController.text) ?? 0;
          updatedPayload['is_local_players_allowed'] = _allowPlayers ? 1 : 0;

          final selectedPlayersList = playersList
              .where((p) => _selectedPlayerIds.contains(p.userId ?? 0))
              .map(
                (p) => {
                  'player_id': p.userId ?? 0,
                  'name': '${p.firstname ?? ""} ${p.lastname ?? ""}'.trim(),
                  'email': p.email ?? '',
                },
              )
              .toList();
          updatedPayload['selected_players'] = selectedPlayersList;

          print('Booking Request Payload: $updatedPayload');

          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) {
                return TeamDefinitionScreen(
                  selectedClub: widget.selectedClub,
                  selectedSport: 'Sport ${widget.sportId}',
                  selectedArea: 'Unknown Area',
                  selectedDate: DateTime.now(),
                  distanceRange: const RangeValues(0, 50),
                  role: widget.role,
                  bookingRequestData: updatedPayload,
                );
              },
            ),
          );
        },
        showPrevious: false,
      ),
    );
  }

  Widget _buildPlayersErrorView() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      child: Center(
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 24.h),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F7F9),
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: Colors.grey.shade300, width: 1.w),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 56.w,
                height: 56.w,
                decoration: const BoxDecoration(
                  color: Color(0xFFE2E8F0), // Outer circle light slate
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    width: 36.w,
                    height: 36.w,
                    decoration: BoxDecoration(
                      color: Colors.white, // Inner circle white
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF1B263B).withOpacity(0.4),
                        width: 1.w,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.info_outline,
                        color: const Color(0xFF1B263B), // Dark Navy
                        size: 20.sp,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                'Couldn\'t load players',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1B263B),
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'Something went wrong on our end. Try again in a moment.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 11.sp,
                  color: Colors.grey.shade600,
                ),
              ),
              SizedBox(height: 16.h),
              ElevatedButton.icon(
                onPressed: () {},
                icon: Icon(Icons.refresh, size: 14.sp, color: Colors.white),
                label: Text(
                  'Retry',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    fontSize: 11.sp,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1B263B),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24.r),
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: 20.w,
                    vertical: 8.h,
                  ),
                  minimumSize: Size(0, 32.h),
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                'Error code: booking_not_found',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 10.sp,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
