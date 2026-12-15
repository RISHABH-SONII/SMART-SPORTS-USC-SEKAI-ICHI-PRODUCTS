import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/bookings/screens/selected_club_booking_screen.dart';
import 'package:smart_sports/bookings/widgets/map_utils.dart';
import 'package:smart_sports/clubs/models/club_detail_item.dart';
import 'package:smart_sports/clubs/providers/clubs_provider.dart';
import 'package:smart_sports/clubs/screens/coaches_screen.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/common/models/club_item.dart';
import 'package:smart_sports/common/widgets/certificate_preview_dialog.dart';
import 'package:smart_sports/common/widgets/common_coach_card.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/providers/subscription_provider.dart';
import 'package:smart_sports/core/services/map_service.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';
import 'package:smart_sports/courts/providers/branch_sports_provider.dart';
import 'package:smart_sports/courts/providers/court_save_provider.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/club_card.dart';
import 'package:smart_sports/shared/widgets/club_card_shimmer.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/distance_slider_widget.dart';
import 'package:smart_sports/shared/widgets/mobile_sport_selector.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/widgets/slider_map.dart';

import '../../common/models/nearby_club_branch.dart';
import '../../core/config/app_config.dart';
import '../providers/club_detail_provider.dart';

class ClubDetailScreen extends ConsumerStatefulWidget {
  final int clubId;
  final String? shareUrl;
  final String? discountText;
  final bool scrollToCoaches;

  const ClubDetailScreen({
    super.key,
    required this.clubId,
    this.shareUrl,
    this.discountText,
    this.scrollToCoaches = false,
  });

  @override
  ConsumerState<ClubDetailScreen> createState() => _ClubDetailScreenState();
}

class _ClubDetailScreenState extends ConsumerState<ClubDetailScreen> {
  int _selectedSportIndex = 0;
  bool _showMoreDetails = false;
  bool _hasScrolledToCoaches = false;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _coachesSectionKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _showMoreDetails = widget.scrollToCoaches;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _toggleMoreDetails() {
    setState(() {
      _showMoreDetails = !_showMoreDetails;
    });
    if (_showMoreDetails) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_coachesSectionKey.currentContext != null && mounted) {
          Scrollable.ensureVisible(
            _coachesSectionKey.currentContext!,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
            alignment: 0.0,
          );
        }
      });
    }
  }

  void _handleShare(ClubDetailItem club) {
    final query = Uri.encodeComponent('${club.clubName} ${club.location}');
    final mapsUrl = 'https://maps.google.com/?q=$query';
    final clubUrl = (widget.shareUrl != null && widget.shareUrl!.trim().isNotEmpty)
        ? widget.shareUrl!.trim()
        : AppConfig.getClubShareUrl(club.id);
    final encodedClubUrl = Uri.encodeFull(clubUrl);
    final text =
        '🏟 ${club.clubName}\n📍 ${club.location}\n⭐ Rating: ${club.rating.toStringAsFixed(1)}'
        '\n🏅 Sports: ${club.sportsNames.join(', ')}'
        '\n\n🔗 Club Link: $encodedClubUrl'
        '\n📌 Location: $mapsUrl'
        '\n\nCheck out this club on Smart Sports!';
    Share.share(text);
  }

  @override
  Widget build(BuildContext context) {
    final clubDetailAsync = ref.watch(clubDetailProvider(widget.clubId));
    final branchSportsAsync = ref.watch(branchSportsProvider);
    final favouriteState = ref.watch(clubFavouriteProvider(widget.clubId));
    final isFavourite =
        favouriteState.asData?.value ??
        clubDetailAsync.asData?.value.data?.isFavourite ??
        false;

    final authState = ref.watch(authStateProvider);
    final userRole = authState.user?.role?.toUserRole() ?? UserRole.member;

    return Scaffold(
      backgroundColor: AppTheme.courtLightBlueBg,
      appBar: CustomAppBar(
        title: clubDetailAsync.asData?.value.data?.clubName ?? AppStrings.clubDetails,
        uppercaseTitle: false,
        role: userRole,
        backgroundColor: AppTheme.courtLightBlueBg,
      ),
      drawer: Drawer(
        elevation: 0,
        child: SafeArea(
          child: RoleSidebar(
            role: userRole,
            selectedIndex: 1,
            edgeToEdge: true,
            onSelectIndex: (i) =>
                RoleNavigationManager.navigateToScreen(context, userRole, i),
            onProfileTap: () =>
                RoleNavigationManager.navigateToProfile(context, userRole),
          ),
        ),
      ),
      body: clubDetailAsync.when(
        loading: () => SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Padding(
              //   padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              //   child: Container(
              //     height: 38,
              //     decoration: BoxDecoration(
              //       gradient: AppTheme.onboardingCardGradientSoft,
              //       borderRadius: BorderRadius.circular(19),
              //       border: Border.all(color: Colors.white, width: 1.5),
              //       boxShadow: [
              //         BoxShadow(
              //           color: Colors.black.withValues(alpha: 0.04),
              //           blurRadius: 4,
              //           offset: const Offset(0, 2),
              //         ),
              //       ],
              //     ),
              //     child: ClipRRect(
              //       borderRadius: BorderRadius.circular(18),
              //       child: Shimmer.fromColors(
              //         baseColor: Colors.white.withValues(alpha: 0.2),
              //         highlightColor: Colors.white.withValues(alpha: 0.5),
              //         child: Container(color: Colors.white),
              //       ),
              //     ),
              //   ),
              // ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Shimmer.fromColors(
                      baseColor: const Color(0xFFE2E8F0),
                      highlightColor: const Color(0xFFF8FAFF),
                      child: Container(
                        width: 160,
                        height: 14,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 90,
                      decoration: BoxDecoration(
                        gradient: AppTheme.onboardingCardGradientSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: Shimmer.fromColors(
                          baseColor: Colors.white.withValues(alpha: 0.2),
                          highlightColor: Colors.white.withValues(alpha: 0.5),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  width: 14,
                                  height: 14,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Expanded(
                                  child: Container(
                                    height: 4,
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                    color: Colors.white,
                                  ),
                                ),
                                Container(
                                  width: 14,
                                  height: 14,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 240,
                      decoration: BoxDecoration(
                        gradient: AppTheme.onboardingCardGradientSoft,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(23),
                        child: Shimmer.fromColors(
                          baseColor: Colors.white.withValues(alpha: 0.2),
                          highlightColor: Colors.white.withValues(alpha: 0.5),
                          child: const Center(
                            child: Icon(
                              Icons.map_outlined,
                              size: 48,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: 5,
                itemBuilder: (context, index) => const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: ClubCardShimmer(),
                ),
              ),
            ],
          ),
        ),
        error: (e, _) => _ErrorView(message: e.toString()),
        data: (response) {
          final club = response.data;
          if (club == null) {
            return const _EmptyView(
              title: 'No details found',
              message: 'Club details are not available right now.',
            );
          }

          final List<ClubCoachItem> allClubCoachDetails = [];
          final Set<int> seenCoachIds = {};
          final Set<String> seenCoachNames = {};

          void tryAddCoachItem({
            required int id,
            required String name,
            required String sportType,
            required String imageUrl,
          }) {
            final cleanName = name.trim();
            final nameLower = cleanName.toLowerCase();
            if (cleanName.isEmpty || cleanName == '-') return;

            if (seenCoachNames.contains(nameLower)) return;
            if (id != 0 && seenCoachIds.contains(id)) return;

            if (id != 0) seenCoachIds.add(id);
            seenCoachNames.add(nameLower);

            allClubCoachDetails.add(
              ClubCoachItem(
                id: id,
                name: cleanName,
                sportType: sportType,
                imageUrl: imageUrl,
              ),
            );
          }

          for (final sport in club.sports) {
            for (final c in sport.coaches) {
              final id = c.coachId != 0 ? c.coachId : c.coachUserId;
              tryAddCoachItem(
                id: id,
                name: c.coachName,
                sportType: c.sportType.isNotEmpty ? c.sportType : sport.sportsName,
                imageUrl: c.companyImageUrl,
              );
            }
          }

          for (final pac in club.parentAssignedCoaches) {
            final id = pac.coachId != 0 ? pac.coachId : (pac.coach?.id ?? pac.userId);
            tryAddCoachItem(
              id: id,
              name: pac.coach?.fullName ?? '',
              sportType: pac.sportType,
              imageUrl: pac.coach?.companyLogo ?? '',
            );
          }

          final allCoachImageUrls = allClubCoachDetails
              .map((c) => c.imageUrl)
              .where((url) => url.isNotEmpty)
              .toList();

          double maxCourtDiscount = 0.0;
          for (final sport in club.sports) {
            for (final sched in sport.schedules) {
              for (final court in sched.courts) {
                if (court.discountPercent > maxCourtDiscount) {
                  maxCourtDiscount = court.discountPercent;
                }
              }
            }
          }

          String? listDiscount = widget.discountText;
          if (listDiscount == null) {
            final listClubs = ref.watch(clubsProvider).asData?.value;
            if (listClubs != null) {
              for (final item in listClubs) {
                if (item.id == club.id) {
                  listDiscount = item.discountValue;
                  break;
                }
              }
            }
          }

          final String resolvedDiscount;
          if (club.discountValue != null && club.discountValue!.isNotEmpty) {
            resolvedDiscount = club.discountValue!;
          } else if (maxCourtDiscount > 0) {
            resolvedDiscount = parseClubDiscountLabel(maxCourtDiscount) ?? '';
          } else if (club.discountValue == '') {
            // Detail API explicitly returned 0 discount
            resolvedDiscount = '';
          } else if (listDiscount != null && listDiscount.trim().isNotEmpty) {
            resolvedDiscount = listDiscount.trim();
          } else {
            resolvedDiscount = '';
          }

          final clubItem = ClubItem(
            id: club.id,
            userId: club.userId,
            clubName: club.clubName,
            clubParentId: club.clubParentId,
            noOfUsers: club.noOfUsers,
            sportsNames: club.sportsNames,
            branches: club.countOfBranches,
            noOfCoaches: club.coachesCount > 0
                ? club.coachesCount
                : allClubCoachDetails.length,
            noOfCourts: club.courtsCount,
            isDeleted: club.isDeleted,
            isFavouriteRaw: isFavourite ? 1 : 0,
            ratingValue: club.ratingSummary.averageRating > 0
                ? club.ratingSummary.averageRating
                : club.rating,
            totalReviews: club.ratingSummary.totalReviews,
            coachImageUrls: allCoachImageUrls,
            coachDetails: allClubCoachDetails,
            clubBranchImageUrl: club.clubBranchImageUrl,
            address: club.address,
            shareUrl: (widget.shareUrl != null && widget.shareUrl!.trim().isNotEmpty)
                ? widget.shareUrl!.trim()
                : AppConfig.getClubShareUrl(club.id),
            discountValue: resolvedDiscount,
          );

          final sports = club.sports;
          final safeSportIndex = sports.isEmpty
              ? 0
              : _selectedSportIndex.clamp(0, sports.length - 1);
          final selectedSport = sports.isNotEmpty ? sports[safeSportIndex] : null;
          final selectedSchedule =
              selectedSport != null && selectedSport.schedules.isNotEmpty
              ? selectedSport.schedules.first
              : null;

          final courts = selectedSport == null
              ? <CourtData>[]
              : selectedSport.schedules.expand((schedule) {
                  return schedule.courts
                      .where((court) => court.status.toLowerCase() == 'available')
                      .map((court) {
                        final scheduleSetMap = <String, Set<String>>{};
                        for (final slot in court.slots) {
                          final day = slot.day.trim();
                          final start = _formatTime(slot.startTime);
                          final end = _formatTime(slot.endTime);
                          if (day.isEmpty || start.isEmpty || end.isEmpty) continue;
                          scheduleSetMap
                              .putIfAbsent(day, () => <String>{})
                              .add('$start - $end');
                        }
                        final scheduleMap = {
                          for (final e in scheduleSetMap.entries)
                            e.key: e.value.join(', '),
                        };
                        final billingMeter = schedule.billing.billingMeter;
                        final charge = billingMeter.isNotEmpty
                            ? billingMeter.first.charges
                            : 20.0;
                        return CourtData(
                          id: court.id,
                          name: '${selectedSport.sportsName} Court ${court.id}',
                          status: court.status,
                          maxPlayers: court.maxPlayers,
                          maxTeams: court.maxTeams,
                          guestCapacity: int.tryParse(schedule.capacity) ?? 0,
                          coaches: selectedSport.coaches.length,
                          schedule: scheduleMap,
                          cost: charge,
                          coachDetails: selectedSport.coaches,
                        );
                      });
                }).toList();

          final filteredCourts = courts.where((court) {
            if (_searchQuery.trim().isEmpty) return true;
            return court.name.toLowerCase().contains(_searchQuery.toLowerCase().trim());
          }).toList();

          if (widget.scrollToCoaches && !_hasScrolledToCoaches) {
            _hasScrolledToCoaches = true;
            Future.delayed(const Duration(milliseconds: 300), () {
              if (_coachesSectionKey.currentContext != null && mounted) {
                // Scroll to a position that ensures the coaches section is visible
                Scrollable.ensureVisible(
                  _coachesSectionKey.currentContext!,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOut,
                  alignment: 0.0,
                );
              }
            });
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(clubDetailProvider(widget.clubId)),
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Padding(
                  //   padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  //   child: Builder(
                  //     builder: (menuCtx) => SearchMenuBar(
                  //       controller: _searchCtrl,
                  //       showMenuIcon: true,
                  //       showFilter: false,
                  //       hintText: 'Search club...',
                  //       onMenuTap: () {
                  //         Scaffold.of(menuCtx).openDrawer();
                  //       },
                  //       onChanged: (val) {
                  //         setState(() => _searchQuery = val);
                  //       },
                  //       onSearch: () {
                  //         setState(() {});
                  //       },
                  //     ),
                  //   ),
                  // ),
                  const SizedBox(height: 16),
                  SliderMap(searchQuery: _searchQuery),

                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: ClubCard(
                      isDetailScreen: true,
                      clubItem: clubItem,
                      isFavorite: isFavourite,
                      onCoachTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CoachesScreen(
                              clubId: club.id,
                              clubName: club.clubName,
                              clubItem: clubItem,
                            ),
                          ),
                        );
                      },
                      onFavoriteToggle: () async {
                        AppLoader.show(context);
                        try {
                          final response = await ref
                              .read(clubFavouriteProvider(widget.clubId).notifier)
                              .toggleFavouriteWithClubId();
                          if (!mounted) return;
                          if (response != null) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    response.isFavorite == 1
                                        ? AppStrings.favouriteAddedSuccessfully
                                        : AppStrings.favouriteRemovedSuccessfully,
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                          }
                        } finally {
                          if (mounted) {
                            AppLoader.hide(context);
                          }
                        }
                      },
                    ),
                  ),

                  if (sports.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Text(
                        'COURT',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1E293B),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    MobileSportSelector(
                      sports: sports.map((s) => s.sportsName).toList(),
                      selectedSport: sports[safeSportIndex].sportsName,
                      onSportSelected: (sportName) {
                        final idx = sports.indexWhere((s) => s.sportsName == sportName);
                        if (idx != -1) {
                          setState(() => _selectedSportIndex = idx);
                        }
                      },
                    ),
                  ] else
                    const _InfoCard(
                      icon: Icons.sports_outlined,
                      title: 'No sports available',
                      message: 'Sports are not configured for this club yet.',
                    ),

                  if (filteredCourts.isNotEmpty)
                    MobileCourtsList(
                      courts: filteredCourts,
                      onBookSlot: (courtData) async {
                        // Navigate directly to SelectedClubBookingScreen by mapping club and sport data
                        final user = ref.read(currentUserProvider);
                        final clubItemForBooking = clubItem;

                        if (selectedSport == null) return;
                        final sportForBooking = Sport(
                          id: selectedSport.id,
                          sportsName: selectedSport.sportsName,
                          imagePath: selectedSport.imagePath,
                          isApprove: selectedSport.isApprove,
                          isActive: selectedSport.isActive,
                          isDeleted: selectedSport.isDeleted,
                          createdAt: selectedSport.createdAt,
                          updatedAt: selectedSport.updatedAt,
                        );

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SelectedClubBookingScreen(
                              club: clubItemForBooking,
                              selectedSport: sportForBooking,
                              selectedDate: DateTime.now(),
                              distanceRange: const RangeValues(0, 100),
                              bookingRequestData: const <String, dynamic>{},
                              role: user?.role?.toUserRole(),
                            ),
                          ),
                        );

                        /*
                        // Schedule validation API call commented out for now:
                        final today = DateTime.now();
                        final dateStr =
                            '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

                        showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (context) =>
                              const Center(child: CircularProgressIndicator()),
                        );

                        try {
                          final repo = ref.read(clubCourtRepositoryProvider);
                          final result = await repo.validateScheduleDelete(
                            courtId: courtData.id,
                            slotStartDate: dateStr,
                          );

                          if (!mounted) return;
                          Navigator.pop(context); // Dismiss loading dialog

                          if (result.success) {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: Text(AppStrings.bookTitle(courtData.name)),
                                content: const Text(
                                  AppStrings.chooseSlotToBookCourt,
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text(AppStrings.cancel),
                                  ),
                                  ElevatedButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            AppStrings.bookingRequestSent(courtData.name),
                                          ),
                                        ),
                                      );
                                    },
                                    child: const Text(AppStrings.bookNow),
                                  ),
                                ],
                              ),
                            );
                          } else {
                            final lastDate = result.lastBookingDate ?? '—';
                            showDialog(
                              context: context,
                              builder: (_) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                title: const Text(
                                  AppStrings.bookingInfo,
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                                content: Text(
                                  AppStrings.courtBookedUntil(lastDate),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black87,
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text(
                                      AppStrings.ok,
                                      style: TextStyle(color: Color(0xFF1F7047)),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                        } catch (e) {
                          if (!mounted) return;
                          Navigator.pop(context); // Dismiss loading dialog
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: ${e.toString()}'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                        */
                      },
                    )
                  else if (courts.isNotEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: _InfoCard(
                        icon: Icons.search_off_outlined,
                        title: 'No matching courts',
                        message: 'Try adjusting your search query.',
                      ),
                    )
                  else
                    const _InfoCard(
                      icon: Icons.stadium_outlined,
                      title: 'No available courts',
                      message: 'No available courts found for selected sport.',
                    ),

                  // More Details Toggle
                  InkWell(
                    key: _coachesSectionKey,
                    onTap: _toggleMoreDetails,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: const [
                                Expanded(
                                  child: Divider(
                                    color: Color(0xFF94A3B8), // slate-400
                                    thickness: 1.2,
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 12),
                                  child: Text(
                                    'More Details',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Divider(
                                    color: Color(0xFF94A3B8),
                                    thickness: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Expand/Collapse capsule toggle button
                          Container(
                            width: 46,
                            height: 26,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFCFE2FE), Color(0xFFE2EDF8)],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white, width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.06),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              _showMoreDetails
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              color: const Color(0xFF0F172A),
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (_showMoreDetails) ...[
                    Builder(
                      builder: (_) {
                        List<ClubCoach> coachesToDisplay = [];
                        String effectiveSportName = selectedSport?.sportsName ?? '';

                        // 1. First, build the UI list from Club Details ("my club") data
                        // Use coaches directly assigned to the selected sport by backend
                        coachesToDisplay = List<ClubCoach>.from(
                          selectedSport?.coaches ?? [],
                        );

                        // If club has parentAssignedCoaches, include non-duplicate coaches or fallback if empty
                        if (club.parentAssignedCoaches.isNotEmpty) {
                          final existingCoachIds = coachesToDisplay
                              .map((c) => c.coachId)
                              .where((id) => id != 0)
                              .toSet();
                          final existingUserIds = coachesToDisplay
                              .map((c) => c.coachUserId)
                              .where((id) => id != 0)
                              .toSet();

                          // Check if any parent assigned coaches match the sport type
                          final matchingPac = selectedSport != null
                              ? club.parentAssignedCoaches.where((pac) {
                                  return pac.sportType.isEmpty ||
                                      pac.sportType.toLowerCase() ==
                                          selectedSport.sportsName.toLowerCase();
                                }).toList()
                              : club.parentAssignedCoaches;

                          // If coachesToDisplay is empty and no specific sport match, consider all parent assigned coaches
                          final listToConsider =
                              (coachesToDisplay.isNotEmpty || matchingPac.isNotEmpty)
                              ? matchingPac
                              : club.parentAssignedCoaches;

                          for (final pac in listToConsider) {
                            final coachId = pac.coach?.id ?? pac.coachId;
                            final userId = pac.userId;

                            final isDuplicate =
                                (coachId != 0 && existingCoachIds.contains(coachId)) ||
                                (userId != 0 && existingUserIds.contains(userId));

                            if (!isDuplicate) {
                              coachesToDisplay.add(
                                ClubCoach(
                                  coachId: coachId,
                                  coachUserId: userId,
                                  coachName: pac.coach?.fullName.isNotEmpty == true
                                      ? pac.coach!.fullName
                                      : 'Coach',
                                  blocked: pac.blocked,
                                  rating: pac.rating,
                                  totalReviews: pac.totalReviews,
                                  ratingSummary: pac.ratingSummary,
                                  companyImageUrl: pac.coach?.companyLogo ?? '',
                                  experience: pac.experience,
                                  hourlySessionRate: pac.hourlySessionRate,
                                  sessionRate30Mins: pac.sessionRate30Mins,
                                  currency: pac.currency.isNotEmpty
                                      ? pac.currency
                                      : (club.currency ?? '\$'),
                                  genderPreference: pac.genderPreference,
                                  languageSpoken: pac.languageSpoken,
                                  certificateName: pac.certificateName,
                                  certificateUrl: pac.certificateUrl,
                                  distance: pac.distance,
                                  distanceUnit: pac.distanceUnit,
                                  sportType: pac.sportType.isNotEmpty
                                      ? pac.sportType
                                      : effectiveSportName,
                                  availability: pac.availability,
                                  availabilityString: pac.availabilityString,
                                ),
                              );
                              if (coachId != 0) existingCoachIds.add(coachId);
                              if (userId != 0) existingUserIds.add(userId);
                            }
                          }

                          if (effectiveSportName.isEmpty && coachesToDisplay.isNotEmpty) {
                            effectiveSportName = coachesToDisplay.first.sportType;
                          }
                        }

                        // 2. Map correct coach_id from branchSportsProvider for POST API
                        branchSportsAsync.whenData((branchSportsData) {
                          if (branchSportsData.data.isNotEmpty &&
                              coachesToDisplay.isNotEmpty) {
                            try {
                              final branch = branchSportsData.data.firstWhere(
                                (b) => b.branchId == club.id,
                              );
                              final sport = branch.sports.firstWhere(
                                (s) => s.sportId == selectedSport?.id,
                              );

                              coachesToDisplay = coachesToDisplay.map((uiCoach) {
                                try {
                                  // Match using either coachUserId or coachId because My Club API often puts the user_id into the 'id' field (which maps to uiCoach.coachId).
                                  final apiCoach = sport.coaches.firstWhere(
                                    (c) =>
                                        (c.coachId != 0 &&
                                            c.coachId == uiCoach.coachId) ||
                                        (uiCoach.coachUserId != 0 &&
                                            c.userId == uiCoach.coachUserId) ||
                                        c.userId == uiCoach.coachId,
                                  );
                                  return ClubCoach(
                                    coachId: apiCoach.coachId,
                                    // The real coach_id from Sports API for Update Court API
                                    coachUserId: uiCoach.coachUserId,
                                    coachName: uiCoach.coachName,
                                    blocked: uiCoach.blocked,
                                    rating: uiCoach.rating,
                                    totalReviews: uiCoach.totalReviews,
                                    ratingSummary: uiCoach.ratingSummary,
                                    companyImageUrl: uiCoach.companyImageUrl,
                                    experience: uiCoach.experience,
                                    hourlySessionRate: uiCoach.hourlySessionRate,
                                    sessionRate30Mins: uiCoach.sessionRate30Mins,
                                    currency: uiCoach.currency,
                                    genderPreference: uiCoach.genderPreference,
                                    languageSpoken: uiCoach.languageSpoken,
                                    certificateName: uiCoach.certificateName,
                                    certificateUrl: uiCoach.certificateUrl.isNotEmpty
                                        ? uiCoach.certificateUrl
                                        : (apiCoach.certiFilenameUrl ??
                                              apiCoach.certificateUrl ??
                                              ''),
                                    distance: uiCoach.distance,
                                    distanceUnit: uiCoach.distanceUnit,
                                    sportType: uiCoach.sportType,
                                    availability: uiCoach.availability,
                                    availabilityString: uiCoach.availabilityString,
                                  );
                                } catch (e) {
                                  // Coach not found in branch sports API, keep original
                                  return uiCoach;
                                }
                              }).toList();
                            } catch (e) {
                              // If branch or sport not found, keep original
                            }
                          }
                        });

                        final authState = ref.watch(authStateProvider);
                        final currentUserId = authState.user?.id;
                        final isClubOwner =
                            (currentUserId != null && currentUserId == club.userId);

                        return MobileCoachesSection(
                          coaches: coachesToDisplay,
                          sportName: effectiveSportName,
                          branchId: club.id,
                          sportId: selectedSport?.id ?? 0,
                          sport: selectedSport,
                          isClubOwner: isClubOwner,
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    MobileBillingMethodSection(
                      billingMeters: selectedSchedule?.billing.billingMeter ?? [],
                    ),
                    const SizedBox(height: 16),
                    MobileGuestSeatingSection(
                      guestSeating: selectedSchedule?.capacity ?? '0',
                    ),
                    // const SizedBox(height: 16),
                    // MobileSponsorshipsSection(offers: selectedSchedule?.offers ?? []),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatTime(String value) {
    if (value.trim().isEmpty) return '';
    final parts = value.split(':');
    if (parts.length >= 2) {
      return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
    }
    return value;
  }
}

// ─── Courts List ───────────────────────────────────────────────────────────────

class MobileCourtsList extends StatelessWidget {
  final List<CourtData> courts;
  final Function(CourtData) onBookSlot;

  const MobileCourtsList({super.key, required this.courts, required this.onBookSlot});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 16, left: 16, right: 16),
      child: Column(
        children: courts
            .map((c) => MobileCourtCard(court: c, onBookSlot: onBookSlot))
            .toList(),
      ),
    );
  }
}

// ─── Court Card ────────────────────────────────────────────────────────────────

class MobileCourtCard extends StatelessWidget {
  final CourtData court;
  final Function(CourtData) onBookSlot;

  const MobileCourtCard({super.key, required this.court, required this.onBookSlot});

  @override
  Widget build(BuildContext context) {
    final available = court.status.toLowerCase() != 'N/A';
    final guestCapVal = court.guestCapacity > 0 ? '${court.guestCapacity}' : 'N/A';
    // final coachData = court.coaches > 0 ?

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      decoration: BoxDecoration(
        gradient: AppTheme.onboardingCardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(left: 8.w, right: 8.w, top: 8.h, bottom: 4.h),
            child: _titlePart(availabilityStatus: available, guestCapVal: guestCapVal),
          ),
          _buildColumnDivider(),
          Padding(
            padding: EdgeInsets.only(left: 8.w, right: 8.w, top: 4.h, bottom: 4.h),
            child: _schedulePart(),
          ),
          _buildColumnDivider(),
          Padding(
            padding: EdgeInsets.only(left: 8.w, right: 8.w, top: 4.h, bottom: 8.h),
            child: _coachAndBookPart(),
          ),
        ],
      ),
    );
  }

  Widget _buildColumnDivider() {
    return Container(
      width: double.infinity,
      height: 0.75,
      margin: EdgeInsets.symmetric(vertical: 2.h),
      color: Colors.white.withValues(alpha: 0.40),
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      height: 20,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: const Color(0xFFD1D5DB),
    );
  }

  Widget _titlePart({required bool availabilityStatus, required String guestCapVal}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left: Image with Heart Icon Overlay
        SizedBox(
          width: 82.w,
          height: 72.h,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: _clubImagePlaceholder(),
          ),
        ),
        SizedBox(width: 8.w),
        // Right: Content Details
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 4.w, left: 4.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  court.name
                      .split(' ')
                      .map(
                        (w) => w.isNotEmpty
                            ? '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}'
                            : '',
                      )
                      .join(' '),
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E293B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                // SizedBox(height: 2.h),
                Row(
                  children: [
                    Container(
                      width: 6.h,
                      height: 6.h,
                      decoration: BoxDecoration(
                        color: availabilityStatus
                            ? const Color(0xFF22C55E)
                            : const Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      availabilityStatus ? 'Available' : 'Booked',
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w800,
                        color: availabilityStatus
                            ? AppTheme.connectGreen.withValues(alpha: 0.5)
                            : AppTheme.bookedStatus.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildBlueStatPill('Max Players', '${court.maxPlayers}'),
                    SizedBox(width: 8.w),
                    _buildBlueStatPill('Max Team', '${court.maxTeams}'),
                    SizedBox(width: 8.w),
                    _buildBlueStatPill('Guest Cap', guestCapVal),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _schedulePart() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Schedule',
          style: TextStyle(
            fontSize: 10.sp,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
        SizedBox(height: 4.h),
        _buildSchedulePills(),
      ],
    );
  }

  // Widget _coachAndBookPart() {
  //   return Row(
  //     crossAxisAlignment: CrossAxisAlignment.center,
  //     children: [
  //       // Coach Section
  //       Flexible(
  //         child: Column(
  //           crossAxisAlignment: CrossAxisAlignment.start,
  //           mainAxisSize: MainAxisSize.min,
  //           children: [
  //             Text(
  //               'COACH',
  //               style: TextStyle(
  //                 fontSize: 10.sp,
  //                 fontWeight: FontWeight.w800,
  //                 color: const Color(0xFF1E293B),
  //                 letterSpacing: 0.5,
  //               ),
  //             ),
  //             SizedBox(height: 4.h),
  //             _buildOverlappingAvatars(size: 28.h),
  //           ],
  //         ),
  //       ),
  //
  //       SizedBox(width: 10.w),
  //
  //       // Vertical Divider
  //       SizedBox(height: 36.h, child: _buildVerticalDivider()),
  //
  //       SizedBox(width: 10.w),
  //
  //       // Book Now Button
  //       Expanded(
  //         child: ElevatedButton(
  //           onPressed: () => onBookSlot(court),
  //           style: ElevatedButton.styleFrom(
  //             backgroundColor: AppTheme.courtSelectionDark,
  //             foregroundColor: AppTheme.white,
  //             padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
  //             minimumSize: Size(double.infinity, 24.h),
  //             tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  //             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  //             elevation: 0,
  //           ),
  //           child: Text(
  //             'Book Now',
  //             maxLines: 1,
  //             style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700),
  //           ),
  //         ),
  //       ),
  //     ],
  //   );
  // }

  Widget _coachAndBookPart() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Coach Section - Dynamic Width
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.45),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'COACH',
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1E293B),
                      letterSpacing: 0.5,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  _buildOverlappingAvatars(size: 20.h),
                ],
              ),
            ),

            SizedBox(width: 10.w),

            // Vertical Divider
            SizedBox(height: 36.h, child: _buildVerticalDivider()),

            SizedBox(width: 10.w),

            // Book Now Button - Occupies Remaining Width
            Expanded(
              child: ElevatedButton(
                onPressed: () => onBookSlot(court),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.courtSelectionDark,
                  foregroundColor: AppTheme.white,
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                  minimumSize: Size(0, 24.h),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: Text(
                  'Book Now',
                  maxLines: 1,
                  style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBlueStatPill(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
        SizedBox(height: 2.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 4.h),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFCBE4FB), Color(0xFFA1CDF5)],
            ),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFF3B82F6), width: 1),
          ),
          child: Text(
            val,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSchedulePills() {
    List<Map<String, String>> scheduleItems = [];

    if (court.schedule.isNotEmpty) {
      for (final entry in court.schedule.entries) {
        scheduleItems.add({'day': entry.key, 'time': entry.value});
      }
    } else {
      scheduleItems = [
        {'day': 'Weekdays', 'time': '08:30 - 22:00'},
        {'day': 'saturday', 'time': '11:30 - 20:00'},
        {'day': 'Sunday & national holiday', 'time': '08:30 - 22:00'},
      ];
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: scheduleItems.map((item) {
          return Container(
            margin: const EdgeInsets.only(right: 5),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFCBE4FB), Color(0xFFA1CDF5)],
              ),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFF3B82F6), width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item['day']!,
                  style: const TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  item['time']!,
                  style: const TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildOverlappingAvatars({double size = 24}) {
    final coaches = court.coachDetails;

    if (coaches.isEmpty) {
      return Text(
        "No Coaches",
        style: TextStyle(
          fontSize: 10.sp,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF64748B),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final step = size * 0.75;
        final availableWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : size + (3 * step);

        if (availableWidth < size) {
          return const SizedBox.shrink();
        }

        final maxItems = (((availableWidth - size) / step).floor() + 1)
            .clamp(1, 4)
            .toInt();

        final hasMore = coaches.length > maxItems;

        final visibleCount = hasMore ? maxItems - 1 : coaches.length;

        final remainingCount = coaches.length - visibleCount;

        final totalItems = visibleCount + (hasMore ? 1 : 0);

        final totalWidth = size + (totalItems - 1) * step;

        return SizedBox(
          height: size,
          width: totalWidth,
          child: Stack(
            children: [
              ...List.generate(visibleCount, (index) {
                final coach = coaches[index];

                return Positioned(
                  left: index * step,
                  child: Tooltip(
                    message: coach.coachName,
                    child: _buildCoachAvatar(coach: coach, size: size),
                  ),
                );
              }),
              if (hasMore)
                Positioned(
                  left: visibleCount * step,
                  child: Container(
                    width: size,
                    height: size,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFCBE4FB), Color(0xFFA1CDF5)],
                      ),
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                    child: Text(
                      '+$remainingCount',
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCoachAvatar({required ClubCoach coach, required double size}) {
    final imageUrl = coach.companyImageUrl.trim();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 2,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _buildCoachInitials(coach.coachName, size);
                },
              )
            : _buildCoachInitials(coach.coachName, size),
      ),
    );
  }

  Widget _buildCoachInitials(String name, double size) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();

    final initials = words.isEmpty
        ? '?'
        : words.length == 1
        ? words.first[0].toUpperCase()
        : '${words.first[0]}${words.last[0]}'.toUpperCase();

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFCBE4FB), Color(0xFFA1CDF5)],
        ),
      ),
      child: Text(
        initials,
        style: TextStyle(
          fontSize: size * 0.35,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF1E293B),
        ),
      ),
    );
  }

  Widget _clubImagePlaceholder() {
    return Image.asset('assets/images/club_dummy.jpg', fit: BoxFit.cover);
  }
}

// ─── Coaches Section ───────────────────────────────────────────────────────────

// ─── Coaches Section ───────────────────────────────────────────────────────────

class MobileCoachesSection extends ConsumerWidget {
  final List<ClubCoach> coaches;
  final String sportName;
  final int branchId;
  final int sportId;
  final ClubSport? sport;
  final bool isClubOwner;

  const MobileCoachesSection({
    super.key,
    required this.coaches,
    required this.sportName,
    required this.branchId,
    required this.sportId,
    this.sport,
    this.isClubOwner = false,
  });

  Future<void> _updateCoachBlockStatus(
    BuildContext context,
    WidgetRef ref,
    int coachId,
    bool isBlock,
    String note,
  ) async {
    AppLoader.show(context);

    String formatTime(String time) {
      if (time.trim().isEmpty) return '';
      final parts = time.split(':');
      if (parts.length >= 2) {
        return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
      }
      return time;
    }

    final List<Map<String, dynamic>> schedulesPayload = [];
    final Map<String, dynamic> billingPayload = {
      "billing_meter": [
        {"billing_meter": 1, "charges": 0},
        {"billing_meter": 2, "charges": 0},
        {"billing_meter": 3, "charges": 0},
        {"billing_meter": 4, "charges": 0},
        {"billing_meter": 5, "charges": 0},
      ],
      "guest_seating": 0,
      "capacity": 5,
    };
    final List<Map<String, dynamic>> offersPayload = [];

    if (sport != null && sport!.schedules.isNotEmpty) {
      final schedule = sport!.schedules.first;

      // Map billing if present
      if (schedule.billing.billingMeter.isNotEmpty) {
        final List<Map<String, dynamic>> defaultMeters = List.from(
          billingPayload["billing_meter"],
        );
        for (var b in schedule.billing.billingMeter) {
          int billingMeterId = b.billingMeter;
          if (billingMeterId <= 0) {
            final typeStr = b.type.toLowerCase();
            if (typeStr.contains('30 min'))
              billingMeterId = 1;
            else if (typeStr.contains('hour'))
              billingMeterId = 2;
            else if (typeStr.contains('day'))
              billingMeterId = 3;
            else if (typeStr.contains('week'))
              billingMeterId = 4;
            else if (typeStr.contains('month'))
              billingMeterId = 5;
            else if (typeStr.contains('year'))
              billingMeterId = 6;
            else
              billingMeterId = 1;
          }

          final index = defaultMeters.indexWhere(
            (m) => m["billing_meter"] == billingMeterId,
          );
          if (index != -1) {
            defaultMeters[index]["charges"] = b.charges.toInt();
          }
        }
        billingPayload["billing_meter"] = defaultMeters;
        billingPayload["guest_seating"] = int.tryParse(schedule.guestSeating) ?? 0;
        final cap = int.tryParse(schedule.capacity) ?? 0;
        billingPayload["capacity"] = cap < 1 ? 1 : cap;
      }

      // Map offers if present
      if (schedule.offers.isNotEmpty) {
        offersPayload.addAll(
          schedule.offers.map((o) {
            return {
              "type": o.type,
              "applicable_to_role": o.applicableToRole,
              "inclusions": o.inclusions,
              "currency": o.currency ?? "USD",
              "per_booking_amt": o.perBookingAmt.toInt(),
              "per_day_amt": o.perDayAmt.toInt(),
              "per_week_amt": o.perWeekAmt.toInt(),
              "per_month_amt": o.perMonthAmt.toInt(),
              "per_year_amt": o.perYearAmt.toInt(),
            };
          }),
        );
      }

      // Map courts
      for (int i = 0; i < schedule.courts.length; i++) {
        final court = schedule.courts[i];

        schedulesPayload.add({
          if (court.id > 0) "court_id": court.id,
          "court_no": int.tryParse(court.courtNo) ?? (i + 1),
          "sports_type": court.sportsType.isEmpty
              ? "indoor"
              : court.sportsType.toLowerCase(),
          "discount": court.discount,
          "is_schedule_same": 0,
          "court_name": "",
          "is_break_after_each_booking": court.breakAfterEachBooking > 0,
          "break_after_each_booking": court.breakAfterEachBooking,
          "is_player_limit": true,
          "max_players": court.maxPlayers,
          "is_team_limit": true,
          "max_teams": court.maxTeams,
          "status": court.status.toLowerCase(),
          "is_repeat_schedule_for_other_courts": 0,
          "slot_details": [
            {
              "slot_start_date":
                  "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}",
              "slot_end_date": "",
              "slots": court.slots.map((s) {
                final String formattedPreStart = formatTime(s.preStartTime);
                final String formattedPreEnd = formatTime(s.preEndTime);
                final bool hasPrivilegeTimes =
                    formattedPreStart.isNotEmpty && formattedPreEnd.isNotEmpty;
                final bool isPrivilege = s.isPrivilegeSlot == 1 || hasPrivilegeTimes;
                final int privilegeVal = isPrivilege ? 1 : 0;

                // Fallback to slot start/end time if marked as privilege slot but pre times are somehow missing
                final String finalPreStart = formattedPreStart.isNotEmpty
                    ? formattedPreStart
                    : formatTime(s.startTime);
                final String finalPreEnd = formattedPreEnd.isNotEmpty
                    ? formattedPreEnd
                    : formatTime(s.endTime);

                return {
                  // Do not send slot ID as requested by backend
                  "schedule_day": s.scheduleDay,
                  "start_time": formatTime(s.startTime),
                  "end_time": formatTime(s.endTime),
                  "is_privilege": privilegeVal,
                  "is_privilege_slot": privilegeVal,
                  if (isPrivilege) "pre_start_time": finalPreStart,
                  if (isPrivilege) "pre_end_time": finalPreEnd,
                };
              }).toList(),
            },
          ],
        });
      }
    }

    List<Map<String, dynamic>> finalCoachesPayload = [];

    try {
      final branchSports = await ref.read(branchSportsProvider.future);
      if (branchSports.data.isNotEmpty) {
        try {
          final branch = branchSports.data.firstWhere(
            (b) => b.branchId == branchId,
            orElse: () => branchSports.data.first,
          );
          final sport = branch.sports.firstWhere(
            (s) => s.sportId == sportId,
            orElse: () => branch.sports.first,
          );

          finalCoachesPayload = sport.coaches.map((c) {
            if (c.coachId == coachId || c.userId == coachId) {
              return {"coach_id": c.coachId, "is_block": isBlock, "note": note};
            }
            final currentCoachMatch = coaches.where(
              (uiC) => uiC.coachId == c.coachId || uiC.coachUserId == c.userId,
            );
            final bool currentBlockedStatus = currentCoachMatch.isNotEmpty
                ? currentCoachMatch.first.blocked
                : c.isBlock;

            return {"coach_id": c.coachId, "is_block": currentBlockedStatus, "note": ""};
          }).toList();
        } catch (e) {
          debugPrint("Error mapping branchSports coaches: $e");
        }
      }
    } catch (e) {
      debugPrint("Error fetching branchSportsProvider future: $e");
    }

    if (finalCoachesPayload.isEmpty) {
      finalCoachesPayload = coaches.map((c) {
        return {
          "coach_id": c.coachId,
          "is_block": c.coachId == coachId ? isBlock : c.blocked,
          "note": c.coachId == coachId ? note : "",
        };
      }).toList();
    }

    final Map<String, dynamic> requestData = {
      "branch_id": branchId,
      "sport_id": sportId,
      "schedules": schedulesPayload,
      "coaches": finalCoachesPayload,
      "billing": billingPayload,
      "my_offer": offersPayload.isEmpty
          ? [
              {
                "type": "Sport Kit",
                "applicable_to_role": ["Member", "Coach"],
                "inclusions":
                    "Lorem Ipsum is simply dummy text of the printing and typesetting industry",
                "currency": "USD",
                "per_booking_amt": 0,
                "per_day_amt": 0,
                "per_week_amt": 0,
                "per_month_amt": 0,
                "per_year_amt": 0,
              },
            ]
          : offersPayload,
    };

    try {
      // Print for debugging
      debugPrint("CLUB DETAILS UPDATE PAYLOAD: ${jsonEncode(requestData)}");

      // Save the updated payload using the exact same provider Add/Edit Court uses
      final response = await ref.read(courtSaveProvider.notifier).save(requestData);

      // Wait for the new data to be fetched so UI updates immediately when loader hides
      await ref.refresh(clubDetailProvider(branchId).future);
      ref.invalidate(branchSportsProvider);

      if (context.mounted) {
        AppLoader.hide(context);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response.message ?? 'Successfully updated'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        AppLoader.hide(context);

        // Print detailed backend validation error if available
        if (e is DioException && e.response != null) {
          debugPrint("BACKEND ERROR RESPONSE: ${e.response?.data}");
        } else {
          debugPrint("ERROR: $e");
        }

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  ({bool canShow, bool showUpgrade}) _getCoachRatingsGating(WidgetRef ref) {
    final hasAccess = ref.watch(coachRatingsAccessProvider);
    return (canShow: hasAccess, showUpgrade: !hasAccess);
  }

  Widget _buildInfoBlock(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 10,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 9,
            color: Colors.grey.shade700,
            height: 1.3,
          ),
        ),
      ],
    );
  }

  Widget _buildRatingBlock(double rating, int reviews, bool canShow) {
    if (!canShow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.lock_outline, size: 12, color: Color(0xFF64748B)),
              SizedBox(width: 4),
              Text(
                'Ratings Locked',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Text(
            'Reviews Locked',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w500,
              color: Color(0xFF64748B),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              rating.toStringAsFixed(1),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 10,
                color: Colors.black87,
              ),
            ),
            const SizedBox(width: 4),
            Row(
              children: List.generate(5, (index) {
                if (rating >= index + 1) {
                  return const Icon(Icons.star, color: Color(0xFFFFD700), size: 12);
                } else if (rating > index) {
                  return const Icon(Icons.star_half, color: Color(0xFFFFD700), size: 12);
                } else {
                  return const Icon(
                    Icons.star_border,
                    color: Color(0xFFFFD700),
                    size: 12,
                  );
                }
              }),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '$reviews Reviews',
          style: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 9,
            color: Colors.grey.shade700,
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar(String name, String? imageUrl) {
    final initials = name
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join('')
        .toUpperCase();
    final bool hasImage =
        imageUrl != null &&
        (imageUrl.startsWith('http://') || imageUrl.startsWith('https://'));
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: Colors.grey.shade400,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24, width: 2),
        image: hasImage
            ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover)
            : null,
      ),
      child: !hasImage
          ? Center(
              child: Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                ),
              ),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gating = _getCoachRatingsGating(ref);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              const Text(
                'COACHES',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E293B),
                  letterSpacing: 0.5,
                ),
              ),
              if (gating.showUpgrade) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      onTap: () {
                        final authState = ref.read(authStateProvider);
                        final currentRole =
                            authState.user?.role?.toUserRole() ?? UserRole.member;
                        final int targetTab = currentRole == UserRole.corporate ? 3 : 4;
                        RoleNavigationManager.navigateToProfile(
                          context,
                          currentRole,
                          closeDrawer: false,
                          initialTabIndex: targetTab,
                        );
                      },
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.white, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Upgrade To Unlock Coach Ratings & Reviews',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (coaches.isEmpty)
          const _InfoCard(
            icon: Icons.people_outline,
            title: 'No coaches',
            message: 'Coaches are not available for this sport.',
          )
        else
          ...coaches.map((coach) {
            final double rating = coach.ratingSummary.averageRating > 0
                ? coach.ratingSummary.averageRating
                : coach.rating;

            final String formattedCoachUrl = formatImageUrl(coach.companyImageUrl);

            // Price/Rate string
            final cur = coach.currency.isNotEmpty ? coach.currency : '\$';
            final curDisplay = cur.length > 1 ? '$cur ' : cur;
            String _fmtRate(String rate) {
              if (rate.endsWith('.00')) {
                return rate.substring(0, rate.length - 3);
              }
              return rate;
            }

            String priceText = '-';
            if (coach.hourlySessionRate.isNotEmpty &&
                coach.hourlySessionRate != '0.00' &&
                coach.hourlySessionRate != '0') {
              priceText = '$curDisplay${_fmtRate(coach.hourlySessionRate)}';
            } else if (coach.sessionRate30Mins.isNotEmpty &&
                coach.sessionRate30Mins != '0.00' &&
                coach.sessionRate30Mins != '0') {
              priceText = '$curDisplay${_fmtRate(coach.sessionRate30Mins)}';
            }

            return CommonCoachCard(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              coachName: coach.coachName,
              avatarUrl: formattedCoachUrl,
              isBlocked: coach.blocked,
              onBlockToggled: isClubOwner
                  ? () async {
                      String note = '';
                      if (!coach.blocked) {
                        // Action is to block
                        final result = await _showBlockNoteDialog(context);
                        if (result == null) return;
                        note = result;
                      } else {
                        final result = await _showUnblockNoteDialog(context);
                        if (result == null) return;
                        note = result;
                      }
                      _updateCoachBlockStatus(
                        context,
                        ref,
                        coach.coachId,
                        !coach.blocked,
                        note,
                      );
                    }
                  : null,
              genderPrefer: coach.genderPreference.isNotEmpty
                  ? coach.genderPreference
                  : '-',
              specialization: coach.sportType.isNotEmpty ? coach.sportType : sportName,
              experience: coach.experience.isNotEmpty ? coach.experience : '-',
              certification: coach.certificateName.isNotEmpty
                  ? coach.certificateName
                  : '-',
              linkifyCertification: true,
              onCertificationTap: () => showCertificatePreviewDialog(
                context,
                coachName: coach.coachName,
                certificationName: coach.certificateName,
                certificationUrl: coach.certificateUrl,
              ),
              language: coach.languageSpoken.isNotEmpty ? coach.languageSpoken : '-',
              availability: coach.availabilityString.isNotEmpty
                  ? coach.availabilityString
                  : '-',
              onAvailabilityTap: coach.availability.isNotEmpty
                  ? () => _showCoachAvailabilityDialog(
                      context,
                      coach.coachName,
                      coach.availability,
                    )
                  : null,
              rating: rating,
              reviews: coach.ratingSummary.totalReviews,
              canShowRating: gating.canShow,
              distance: coach.distance.isNotEmpty
                  ? "${coach.distance} ${coach.distanceUnit.isNotEmpty ? coach.distanceUnit : 'Miles'}"
                  : '-',
              hourlyRate: priceText,
            );
          }),
      ],
    );
  }

  void _showCoachAvailabilityDialog(
    BuildContext context,
    String coachName,
    List<CoachAvailabilityItem> availabilityList,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            decoration: BoxDecoration(
              gradient: AppTheme.onboardingCardGradient,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withAlpha(150), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(40),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Coach Availability',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            coachName,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.blueGrey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Color(0xFF1E293B)),
                      onPressed: () => Navigator.of(context).pop(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, color: Colors.black12),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: availabilityList.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = availabilityList[index];
                      String timeStr;
                      if (item.summary.isNotEmpty) {
                        timeStr = item.summary
                            .replaceAll(
                              RegExp(
                                '^${RegExp.escape(item.serviceDays)}[:\\s-]*',
                                caseSensitive: false,
                              ),
                              '',
                            )
                            .trim();
                        if (timeStr.isEmpty) timeStr = item.summary;
                      } else {
                        final start = item.serviceStartTime.isNotEmpty
                            ? item.serviceStartTime
                            : '-';
                        final end = item.serviceEndTime.isNotEmpty
                            ? item.serviceEndTime
                            : '-';
                        timeStr = (start != '-' && end != '-')
                            ? '$start - $end'
                            : (start != '-' ? start : end);
                      }

                      final dayDisplay = item.serviceDays.isNotEmpty
                          ? item.serviceDays[0].toUpperCase() +
                                item.serviceDays.substring(1).toLowerCase()
                          : '';

                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(180),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.black.withAlpha(15), width: 1),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 14,
                                  color: Color(0xFF22284F),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  dayDisplay,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF22284F).withAlpha(20),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                timeStr,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                  color: Color(0xFF22284F),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<String?> _showBlockNoteDialog(BuildContext context) async {
    final TextEditingController noteController = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            decoration: BoxDecoration(
              gradient: AppTheme.onboardingCardGradient,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withAlpha(150), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(40),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Block Coach',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(150),
                    border: Border.all(color: Colors.black.withAlpha(20), width: 1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: TextField(
                    controller: noteController,
                    decoration: InputDecoration(
                      hintText: 'Kindly provide the reason for blocking this coach',
                      hintStyle: TextStyle(
                        fontSize: 14,
                        color: const Color(0xFF1E293B).withOpacity(0.5),
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                    ),
                    maxLines: 3,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF1E293B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 44,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF475569),
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context, noteController.text),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.error,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          elevation: 4,
                          shadowColor: AppTheme.error.withOpacity(0.4),
                        ),
                        child: const Text(
                          'Block',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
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
  }

  Future<String?> _showUnblockNoteDialog(BuildContext context) async {
    final TextEditingController noteController = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            decoration: BoxDecoration(
              gradient: AppTheme.onboardingCardGradient,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withAlpha(150), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(40),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Unblock Coach',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(150),
                    border: Border.all(color: Colors.black.withAlpha(20), width: 1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: TextField(
                    controller: noteController,
                    decoration: InputDecoration(
                      hintText: 'Kindly provide the reason for unblocking this coach',
                      hintStyle: TextStyle(
                        fontSize: 14,
                        color: const Color(0xFF1E293B).withOpacity(0.5),
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                    ),
                    maxLines: 3,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF1E293B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 44,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF475569),
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context, noteController.text),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          elevation: 4,
                          shadowColor: Colors.black.withOpacity(0.4),
                        ),
                        child: const Text(
                          'Unblock',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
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
  }
}

// ─── Billing Method Section ────────────────────────────────────────────────────

class MobileBillingMethodSection extends StatelessWidget {
  final List<BillingMeterItem> billingMeters;

  const MobileBillingMethodSection({super.key, required this.billingMeters});

  String _fmtType(String type) {
    final lower = type.toLowerCase();
    if (lower == 'hourly') return 'Per Hour';
    if (lower == 'daily') return 'Per Day';
    if (lower == 'weekly') return 'Per Week';
    if (lower == 'monthly') return 'Per Month';
    if (lower.startsWith('per')) {
      return type
          .split(' ')
          .map((word) {
            if (word.isEmpty) return '';
            return word[0].toUpperCase() + word.substring(1);
          })
          .join(' ');
    }
    return 'Per $type';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Text(
            'BILLING METHOD',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1E293B),
              letterSpacing: 0.5,
            ),
          ),
        ),
        if (billingMeters.isEmpty)
          const _InfoCard(
            icon: Icons.receipt_long_outlined,
            title: 'No billing data',
            message: 'Billing methods are not configured for this club.',
          )
        else
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              gradient: AppTheme.onboardingCardGradient,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(23),
              child: Table(
                border: TableBorder(
                  horizontalInside: BorderSide(
                    color: Colors.white.withOpacity(0.5),
                    width: 1.2,
                  ),
                  verticalInside: BorderSide(
                    color: Colors.white.withOpacity(0.5),
                    width: 1.2,
                  ),
                ),
                columnWidths: const {0: FlexColumnWidth(1), 1: FlexColumnWidth(1)},
                children: [
                  TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: const Text(
                          AppStrings.billingMeter,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: const Text(
                          AppStrings.charges,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                  ...billingMeters.map((item) {
                    final typeStr = item.billingType.isEmpty
                        ? item.type
                        : item.billingType;
                    return TableRow(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Text(
                            _fmtType(typeStr),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              const Text(
                                'USD',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF475569),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${item.charges.toInt()}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ─── Guest Seating Section ────────────────────────────────────────────────────

class MobileGuestSeatingSection extends StatelessWidget {
  final String guestSeating;

  const MobileGuestSeatingSection({super.key, required this.guestSeating});

  @override
  Widget build(BuildContext context) {
    final text = guestSeating.trim().isEmpty ? '0' : guestSeating;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.onboardingCardGradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'GUEST SITTING AVAILABLE',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E293B),
                  letterSpacing: 0.5,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Maximum Guest Capacity',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
          Text(
            text,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Sponsorships Section ──────────────────────────────────────────────────────

class MobileSponsorshipsSection extends StatelessWidget {
  final List<MyOffer> offers;

  const MobileSponsorshipsSection({super.key, required this.offers});

  String _fmtMeter(MyOffer o) {
    if (o.perYearAmt > 0) return 'Per Year';
    if (o.perMonthAmt > 0) return 'Per Month';
    if (o.perWeekAmt > 0) return 'Per Week';
    if (o.perDayAmt > 0) return 'Per Day';
    if (o.perBookingAmt > 0) return 'Per Booking';
    return '-';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Text(
            'SPONSORSHIPS AVAILABLE FOR THIS CLUB',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1E293B),
              letterSpacing: 0.5,
            ),
          ),
        ),
        if (offers.isEmpty)
          const _InfoCard(
            icon: Icons.card_giftcard_outlined,
            title: 'No sponsorships',
            message: 'No active sponsorships available for this club.',
          )
        else
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              gradient: AppTheme.onboardingCardGradient,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(23),
              child: Table(
                border: TableBorder(
                  horizontalInside: BorderSide(
                    color: Colors.white.withOpacity(0.5),
                    width: 1.2,
                  ),
                  verticalInside: BorderSide(
                    color: Colors.white.withOpacity(0.5),
                    width: 1.2,
                  ),
                ),
                columnWidths: const {0: FlexColumnWidth(1), 1: FlexColumnWidth(1)},
                children: [
                  TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: const Text(
                          AppStrings.type,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: const Text(
                          AppStrings.meter,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                  ...offers.map((o) {
                    return TableRow(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Text(
                            o.type.isEmpty ? AppStrings.offer : o.type,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Text(
                            _fmtMeter(o),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1E293B),
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ─── Shared helpers ────────────────────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _InfoCard({required this.icon, required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.onboardingCardGradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF475569), size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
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
}

class _EmptyView extends StatelessWidget {
  final String title;
  final String message;

  const _EmptyView({required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: _InfoCard(icon: Icons.info_outline_rounded, title: title, message: message),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;

  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: _InfoCard(
        icon: Icons.error_outline_rounded,
        title: 'Something went wrong',
        message: message,
      ),
    );
  }
}

// ─── Club Details Map Section ──────────────────────────────────────────────────

class _ClubDetailsMapSection extends ConsumerStatefulWidget {
  const _ClubDetailsMapSection();

  @override
  ConsumerState<_ClubDetailsMapSection> createState() => _ClubDetailsMapSectionState();
}

class _ClubDetailsMapSectionState extends ConsumerState<_ClubDetailsMapSection> {
  static const _defaultLocation = LatLng(19.0760, 72.8777);

  RangeValues _distanceRange = const RangeValues(1, 50);
  List<NearbyClubBranch> _branches = [];
  NearbyClubBranch? _selectedBranch;
  GoogleMapController? _mapController;
  LatLng? _userLocation;
  bool _isLoading = false;
  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final pos = await MapService().getCurrentPosition();
      if (pos != null) {
        _userLocation = LatLng(pos.latitude, pos.longitude);
      }
    } catch (_) {
      // No fallback
    }
    _fetchBranches();
  }

  Future<void> _fetchBranches() async {
    setState(() => _isLoading = true);
    try {
      final repo = ref.read(clubsRepositoryProvider);
      final branches = await repo.getNearbyBranches(
        distanceFrom: 0.0,
        distanceTo: 500.0,
        type: 'all_clubs',
        userLatitude: _userLocation?.latitude,
        userLongitude: _userLocation?.longitude,
      );
      if (!mounted) return;
      setState(() {
        _branches = branches;
        _buildMarkers();
      });
      _adjustZoom();
    } catch (_) {
      // silently fail — map still shows
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _buildMarkers() {
    _markers = _branches
        .where(
          (branch) =>
              branch.distanceMiles >= _distanceRange.start &&
              branch.distanceMiles <= _distanceRange.end,
        )
        .map((branch) {
          final hue = branch.slotsStatus == 'available'
              ? BitmapDescriptor.hueGreen
              : branch.slotsStatus == 'rushing'
              ? BitmapDescriptor.hueYellow
              : BitmapDescriptor.hueRed;
          return Marker(
            markerId: MarkerId('b_${branch.branchId}'),
            position: branch.coordinates,
            icon: BitmapDescriptor.defaultMarkerWithHue(hue),
            onTap: () => setState(() => _selectedBranch = branch),
          );
        })
        .toSet();
  }

  double _getZoomLevelForDistance(double miles) {
    if (miles <= 5) return 12.0;
    if (miles <= 10) return 11.0;
    if (miles <= 25) return 10.0;
    if (miles <= 50) return 9.0;
    if (miles <= 100) return 8.0;
    if (miles <= 250) return 7.0;
    return 6.0;
  }

  void _adjustZoom() {
    if (_mapController == null) return;
    final zoom = _getZoomLevelForDistance(_distanceRange.end);
    if (_userLocation != null) {
      _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: _userLocation!, zoom: zoom),
        ),
      );
    }
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  AppStrings.nearbyClubs,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 4),
                DistanceSliderWidget(
                  distanceRange: _distanceRange,
                  onChanged: (values) {
                    setState(() {
                      _distanceRange = values;
                      _buildMarkers();
                    });
                    _adjustZoom();
                  },
                ),
              ],
            ),
          ),

          SizedBox(
            height: 240,
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _userLocation ?? _defaultLocation,
                    zoom: 11,
                  ),
                  markers: _markers,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: true,
                  onMapCreated: (ctrl) {
                    _mapController = ctrl;
                    if (_branches.isNotEmpty) {
                      MapUtils.updateCameraToFitMarkers(_branches, _userLocation, ctrl);
                    }
                  },
                  onTap: (_) => setState(() => _selectedBranch = null),
                ),
                if (_isLoading)
                  Container(
                    color: Colors.black12,
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                if (_selectedBranch != null)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: _MapPopup(
                      branch: _selectedBranch!,
                      onClose: () => setState(() => _selectedBranch = null),
                      onSelect: () {
                        final branch = _selectedBranch!;
                        setState(() => _selectedBranch = null);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ClubDetailScreen(clubId: branch.branchId),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _MapLegendDot(color: Colors.green.shade600, label: 'Slots Available'),
                    const SizedBox(width: 14),
                    const _MapLegendDot(color: Colors.red, label: 'Slots Rushing'),
                    const SizedBox(width: 14),
                    const _MapLegendDot(color: Colors.black54, label: 'Not Available'),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  AppStrings.changeClubSelection,
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFFE53935),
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
}

class _MapPopup extends StatelessWidget {
  const _MapPopup({required this.branch, required this.onClose, required this.onSelect});

  final NearbyClubBranch branch;
  final VoidCallback onClose;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  branch.branchName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Colors.black87,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              GestureDetector(
                onTap: onClose,
                child: const Icon(Icons.close, size: 16, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: branch.slotsStatus == 'available'
                  ? const Color(0xFF22C55E)
                  : branch.slotsStatus == 'rushing'
                  ? Colors.amber
                  : Colors.red,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              branch.slotsStatus.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 4),
          if (branch.fullAddress.isNotEmpty)
            Text(
              branch.fullAddress,
              style: const TextStyle(fontSize: 9, color: Colors.grey),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                branch.rating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: List.generate(5, (i) {
                      return Icon(
                        i < branch.rating.floor() ? Icons.star : Icons.star_border,
                        size: 12,
                        color: i < branch.rating.floor()
                            ? Colors.amber
                            : Colors.grey.shade400,
                      );
                    }),
                  ),
                  const Text(
                    AppStrings.rating,
                    style: TextStyle(fontSize: 9, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onSelect,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF374151),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 0,
              ),
              child: const Text(
                AppStrings.selectClub,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapLegendDot extends StatelessWidget {
  const _MapLegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.black87)),
      ],
    );
  }
}

// ─── CourtData model ───────────────────────────────────────────────────────────

class CourtData {
  final int id;
  final String name;
  final String status;
  final int maxPlayers;
  final int maxTeams;
  final int guestCapacity;
  final int coaches;
  final Map<String, String> schedule;
  final double cost;
  // Newly Added
  final List<ClubCoach> coachDetails;

  CourtData({
    required this.id,
    required this.name,
    required this.status,
    required this.maxPlayers,
    required this.maxTeams,
    required this.guestCapacity,
    required this.coaches,
    required this.schedule,
    required this.cost,
    this.coachDetails = const [],
  });
}

// ── Upgrade Bottom Sheet ──────────────────────────────────────────────────────

class _UpgradeSheet extends StatelessWidget {
  const _UpgradeSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 24),
            // Icon
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFBFDBFE), width: 2),
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                color: Color(0xFF2563EB),
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            // Title
            const Text(
              'Upgrade Your Plan',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            // Description
            const Text(
              'Unlock full Coach Ratings & Reviews to make better decisions when choosing coaches for your club.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.black54, height: 1.5),
            ),
            const SizedBox(height: 20),
            // Feature list
            _featureRow(Icons.star_rounded, 'View coach ratings & detailed reviews'),
            _featureRow(Icons.bar_chart_rounded, 'Performance analytics per coach'),
            _featureRow(Icons.verified_rounded, 'Verified player feedback'),
            const SizedBox(height: 24),
            // Upgrade CTA
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.rocket_launch_rounded, size: 18),
                label: const Text(
                  'Upgrade Now',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Maybe later',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _featureRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: const Color(0xFF2563EB), size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
