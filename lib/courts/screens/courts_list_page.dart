import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/bookings/providers/sports_provider.dart';
import 'package:smart_sports/clubs/screens/coaches_screen.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/providers/subscription_provider.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/courts/models/club_courts_response.dart';
import 'package:smart_sports/courts/models/embedded_review.dart';
import 'package:smart_sports/courts/models/main_club.dart';
import 'package:smart_sports/onboarding/models/landing_data_model.dart';
import 'package:smart_sports/onboarding/providers/landing_provider.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/club_card.dart';
import 'package:smart_sports/shared/widgets/club_card_shimmer.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/distance_slider_widget.dart';
import 'package:smart_sports/shared/widgets/form/time_picker_helper.dart';
import 'package:smart_sports/shared/widgets/location_banner_widget.dart';
import 'package:smart_sports/shared/widgets/mobile_sport_selector.dart';
import 'package:smart_sports/shared/widgets/nearest_clubs_map_widget.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/widgets/search_menu_bar.dart';
import 'package:smart_sports/shared/widgets/tab_selector.dart';

import '../add_court_schedule/screens/add_court_schedule_screen.dart';
import '../models/branch.dart';
import '../models/court.dart';
import '../models/courts_filter.dart';
import '../models/schedule.dart';
import '../models/slot.dart';
import '../models/sport.dart';
import '../providers/club_court_repository_provider.dart';
import '../providers/club_courts_provider.dart';
import 'court_booking_page.dart';

class CourtsListPage extends ConsumerStatefulWidget {
  final String? initialBranchName;

  const CourtsListPage({super.key, this.initialBranchName});

  @override
  ConsumerState<CourtsListPage> createState() => _CourtsListPageState();
}

class _CourtsListPageState extends ConsumerState<CourtsListPage>
    with WidgetsBindingObserver {
  bool _showFilters = false;
  bool _isReviewsExpanded = true;
  final Map<int, String> _updatingReviewStatus = {};

  String? _selectedBranch;
  String? _selectedSport;
  String? _selectedWeekday;
  String? _selectedStatus;

  DateTime? _fromDate;
  DateTime? _toDate;
  TimeOfDay? _fromTime;
  TimeOfDay? _toTime;

  final _searchCtrl = TextEditingController();
  final FocusNode _topSearchFocusNode = FocusNode();
  final _reviewSearchCtrl = TextEditingController();
  final FocusNode _reviewSearchFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _reviewsSearchKey = GlobalKey();
  bool _isReviewSearchFocused = false;
  bool _wasKeyboardOpen = false;
  String _searchQuery = '';
  String _reviewSearchQuery = '';
  int _entriesPerPage = 10;
  int _reviewEntriesPerPage = 10;
  RangeValues _distanceRange = const RangeValues(0, 500);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedBranch = widget.initialBranchName;
    _reviewSearchFocusNode.addListener(_onReviewSearchFocusChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scrollController.hasClients) {
        _scrollController.jumpTo(0.0);
      }
    });
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    final bottomInset =
        WidgetsBinding.instance.platformDispatcher.views.first.viewInsets.bottom;
    final isKeyboardOpen = bottomInset > 0;
    if (_wasKeyboardOpen && !isKeyboardOpen) {
      if (_reviewSearchFocusNode.hasFocus) {
        _reviewSearchFocusNode.unfocus();
      }
      if (mounted && _isReviewSearchFocused) {
        setState(() {
          _isReviewSearchFocused = false;
        });
      }
    }
    _wasKeyboardOpen = isKeyboardOpen;
  }

  void _onReviewSearchFocusChange() {
    final hasFocus = _reviewSearchFocusNode.hasFocus;
    if (hasFocus != _isReviewSearchFocused) {
      setState(() {
        _isReviewSearchFocused = hasFocus;
      });
      if (hasFocus) {
        _scrollToReviews();
      }
    }
  }

  void _scrollToReviews() {
    Future.delayed(const Duration(milliseconds: 250), () {
      if (!mounted || !_reviewSearchFocusNode.hasFocus) return;
      final ctx = _reviewsSearchKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.1,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
        );
      } else if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _handleUpdateReviewStatus({
    required int reviewId,
    required String status,
    String statusReason = '',
  }) async {
    if (_updatingReviewStatus.containsKey(reviewId)) return;

    setState(() {
      _updatingReviewStatus[reviewId] = status;
    });

    try {
      final repo = ref.read(clubCourtRepositoryProvider);
      await repo.updateRatingReviewStatus(
        reviewId: reviewId,
        reviewStatus: status,
        statusReason: statusReason,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == 'approved'
                  ? 'Review approved successfully'
                  : 'Review rejected successfully',
            ),
            backgroundColor: status == 'approved' ? Colors.green : Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
        ref.invalidate(clubCourtsProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update review status: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _updatingReviewStatus.remove(reviewId);
        });
      }
    }
  }

  Future<void> _showRejectReasonDialog(int reviewId) async {
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => const _RejectReasonDialog(),
    );

    if (result != null && mounted) {
      _handleUpdateReviewStatus(
        reviewId: reviewId,
        status: 'rejected',
        statusReason: result,
      );
    }
  }

  String _capitalizeSportName(String sportName) {
    if (sportName.isEmpty) return '';
    return sportName
        .split(' ')
        .map((word) {
          if (word.isEmpty) return '';
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  String? _resolveNextSport(Branch branchObj, String? currentSport) {
    if (branchObj.sports.isEmpty) return null;
    if (currentSport == null) return branchObj.sports.first.sportName;

    final hasCurrent = branchObj.sports.any(
      (s) => s.sportName.toLowerCase() == currentSport.toLowerCase(),
    );
    if (hasCurrent) return currentSport;
    return branchObj.sports.first.sportName;
  }

  void _updateSelectedSport(String? sportName) {
    _selectedSport = sportName;
  }

  void _initializeDefaults(ClubCourtsResponse response) {
    if (response.data.isEmpty) return;

    if (_selectedBranch != null) {
      final match = response.data.firstWhere(
        (b) => b.branchName == _selectedBranch,
        orElse: () {
          // If exact match fails, try partial match (starts with) due to URL truncation
          return response.data.firstWhere(
            (b) => b.branchName.toLowerCase().startsWith(_selectedBranch!.toLowerCase()),
            orElse: () => response.data.first,
          );
        },
      );
      // Ensure _selectedBranch uses the exact matched name from the API
      _selectedBranch = match.branchName;
    } else {
      _selectedBranch = response.data.first.branchName;
    }

    final selectedBranchObj = response.data.firstWhere(
      (b) => b.branchName == _selectedBranch,
      orElse: () => response.data.first,
    );

    if (_selectedSport == null) {
      if (selectedBranchObj.sports.isNotEmpty) {
        _selectedSport = selectedBranchObj.sports.first.sportName;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final courtsAsync = ref.watch(clubCourtsProvider);
    final sportsAsync = ref.watch(sportsProvider);

    final user = ref.watch(currentUserProvider);
    final userSports = user?.sportsNames?.map((s) => s.toLowerCase()).toList() ?? [];

    final dynamicSports = sportsAsync.maybeWhen(
      data: (list) {
        final allSports = list.map((s) => s.sportsName).toList();
        if (userSports.isNotEmpty) {
          allSports.sort((a, b) {
            final aSelected = userSports.contains(a.toLowerCase());
            final bSelected = userSports.contains(b.toLowerCase());
            if (aSelected && !bSelected) return -1;
            if (!aSelected && bSelected) return 1;
            return 0;
          });
        }
        return allSports;
      },
      orElse: () => <String>[],
    );

    return Scaffold(
      backgroundColor: AppTheme.courtLightBlueBg,
      appBar: CustomAppBar(
        title: AppStrings.court,
        role: UserRole.club,
        backgroundColor: AppTheme.courtLightBlueBg,
        actionText: AppStrings.addEditCourt,
        onActionTap: _handleAddCourt,
      ),
      drawer: Drawer(
        elevation: 0,
        child: SafeArea(
          child: RoleSidebar(
            role: UserRole.club,
            selectedIndex: 2,
            edgeToEdge: true,
            onSelectIndex: (i) =>
                RoleNavigationManager.navigateToScreen(context, UserRole.club, i),
            onProfileTap: () =>
                RoleNavigationManager.navigateToProfile(context, UserRole.club),
            onSignOut: () => AuthUtils.handleLogoutFromContext(context),
          ),
        ),
      ),
      body: courtsAsync.when(
        loading: () => SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSearchRow(context),
              const SizedBox(height: 12),
              _buildDistanceRangeSlider(),
              const SizedBox(height: 12),
              Container(
                height: 180,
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
                      child: Icon(Icons.map_outlined, size: 48, color: Colors.white),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ...List.generate(
                3,
                (index) => const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: ClubCardShimmer(),
                ),
              ),
            ],
          ),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              e.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ),
        data: (courtsResponse) {
          return _buildContent(context, courtsResponse, dynamicSports);
        },
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ClubCourtsResponse response,
    List<String> dynamicSports,
  ) {
    if (response.data.isEmpty) {
      return GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SingleChildScrollView(
          controller: _scrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSearchRow(context),
              const SizedBox(height: 12),

              if (_showFilters)
                MobileFilterSection1(
                  branches: [],
                  sports: dynamicSports,
                  selectedBranch: _selectedBranch,
                  selectedSport: _selectedSport,
                  selectedWeekday: _selectedWeekday,
                  selectedStatus: _selectedStatus,
                  fromDate: _fromDate,
                  toDate: _toDate,
                  fromTime: _fromTime,
                  toTime: _toTime,
                  onBranchChanged: (v) {
                    setState(() => _selectedBranch = v);
                  },
                  onSportChanged: (v) {
                    setState(() => _updateSelectedSport(v));
                  },
                  onWeekdayChanged: (v) {
                    setState(() => _selectedWeekday = v);
                  },
                  onStatusChanged: (v) {
                    setState(() => _selectedStatus = v);
                  },
                  onDateSelected: (isFrom, date) {
                    setState(() {
                      if (isFrom) {
                        _fromDate = date;
                      } else {
                        _toDate = date;
                      }
                    });
                  },
                  onTimeSelected: (isFrom, time) {
                    setState(() {
                      if (isFrom) {
                        _fromTime = time;
                      } else {
                        _toTime = time;
                      }
                    });
                  },
                  onApplyFilter: () {
                    setState(() => _showFilters = false);
                    _applyFilter();
                  },
                  onClearFilter: () {
                    setState(() {
                      _selectedWeekday = null;
                      _selectedStatus = null;
                      _fromDate = null;
                      _toDate = null;
                      _fromTime = null;
                      _toTime = null;
                    });
                    _applyFilter();
                  },
                ),

              if (_showFilters) const SizedBox(height: 12),

              _buildDistanceRangeSlider(),
              const SizedBox(height: 12),
              Builder(
                builder: (context) {
                  final mainClubItem = response.mainClub.toClubItem(
                    branches: response.data,
                  );
                  return ClubCard(
                    club: response.mainClub,
                    clubItem: mainClubItem,
                    isCourtScreen: true,
                    onCoachTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CoachesScreen(
                            clubId: response.mainClub.clubId,
                            clubName: response.mainClub.clubName,
                            clubItem: mainClubItem,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 16),
              _buildEmptyState(),
              const SizedBox(height: 20),
              _buildRatingAndReviewsSection(response, dynamicSports),
              SizedBox(height: _isReviewSearchFocused ? 320 : 20),
            ],
          ),
        ),
      );
    }

    _initializeDefaults(response);

    final allBranches = response.data.map((b) => b.branchName).toList();

    final sportsForSelectedBranch = dynamicSports;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(clubCourtsProvider);
      },
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSearchRow(context),
              const SizedBox(height: 12),

              if (_showFilters)
                MobileFilterSection1(
                  branches: allBranches,
                  sports: sportsForSelectedBranch,
                  selectedBranch: _selectedBranch,
                  selectedSport: _selectedSport,
                  selectedWeekday: _selectedWeekday,
                  selectedStatus: _selectedStatus,
                  fromDate: _fromDate,
                  toDate: _toDate,
                  fromTime: _fromTime,
                  toTime: _toTime,
                  onBranchChanged: (v) {
                    final branchObj = response.data.firstWhere(
                      (b) => b.branchName == v,
                      orElse: () => response.data.first,
                    );

                    final nextSport = _resolveNextSport(branchObj, _selectedSport);

                    setState(() {
                      _selectedBranch = v;
                      _updateSelectedSport(nextSport);
                    });
                  },
                  onSportChanged: (v) {
                    setState(() => _updateSelectedSport(v));
                  },
                  onWeekdayChanged: (v) {
                    setState(() => _selectedWeekday = v);
                  },
                  onStatusChanged: (v) {
                    setState(() => _selectedStatus = v);
                  },
                  onDateSelected: (isFrom, date) {
                    setState(() {
                      if (isFrom) {
                        _fromDate = date;
                      } else {
                        _toDate = date;
                      }
                    });
                  },
                  onTimeSelected: (isFrom, time) {
                    setState(() {
                      if (isFrom) {
                        _fromTime = time;
                      } else {
                        _toTime = time;
                      }
                    });
                  },
                  onApplyFilter: () {
                    setState(() => _showFilters = false);
                    _applyFilter();
                  },
                  onClearFilter: () {
                    setState(() {
                      _selectedWeekday = null;
                      _selectedStatus = null;
                      _fromDate = null;
                      _toDate = null;
                      _fromTime = null;
                      _toTime = null;
                    });

                    _applyFilter();
                  },
                ),

              if (_showFilters) const SizedBox(height: 12),

              _buildDistanceRangeSlider(),
              const SizedBox(height: 12),

              Builder(
                builder: (context) {
                  final mainClubItem = response.mainClub.toClubItem(
                    branches: response.data,
                  );
                  return ClubCard(
                    club: response.mainClub,
                    clubItem: mainClubItem,
                    isCourtScreen: true,
                    onCoachTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CoachesScreen(
                            clubId: response.mainClub.clubId,
                            clubName: response.mainClub.clubName,
                            clubItem: mainClubItem,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 16),

              _buildBranchSelection(response),
              const SizedBox(height: 16),

              _buildSportSelection(response, dynamicSports),
              const SizedBox(height: 16),

              _buildLocationMap(response),
              const SizedBox(height: 16),

              _buildUtilizationSection(response),
              const SizedBox(height: 16),

              // Row(
              //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //   children: [
              //     Expanded(
              //       child: FittedBox(
              //         fit: BoxFit.scaleDown,
              //         alignment: Alignment.centerLeft,
              //         child: Text(
              //           AppStrings.availableCourtsSport(
              //             _selectedSport != null
              //                 ? _capitalizeSportName(_selectedSport!)
              //                 : '',
              //           ),
              //           style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              //         ),
              //       ),
              //     ),
              //     const SizedBox(width: 16),
              //     Text(
              //       '${_filteredCourtCount(response)} ${AppStrings.entries}',
              //       style: const TextStyle(fontSize: 13, color: Colors.grey),
              //     ),
              //   ],
              // ),
              // const SizedBox(height: 12),
              ..._buildCourtsList(context, response),
              const SizedBox(height: 20),
              _buildRatingAndReviewsSection(response, sportsForSelectedBranch),
              SizedBox(height: _isReviewSearchFocused ? 320 : 20),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reviewSearchFocusNode.removeListener(_onReviewSearchFocusChange);
    _reviewSearchFocusNode.dispose();
    _topSearchFocusNode.dispose();
    _searchCtrl.dispose();
    _reviewSearchCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleAddCourt() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const AddCourtScheduleScreen()));
  }

  Widget _buildSearchRow(BuildContext context) {
    return SearchMenuBar(
      controller: _searchCtrl,
      focusNode: _topSearchFocusNode,
      scrollPadding: EdgeInsets.zero,
      onChanged: (v) => setState(() => _searchQuery = v),
      showFilter: true,
      isFilterActive: _showFilters,
      onFilterTap: () {
        setState(() {
          _showFilters = !_showFilters;
        });
      },
    );
  }

  Widget _buildRatingAndReviewsSection(
    ClubCourtsResponse response,
    List<String> sportsForSelectedBranch,
  ) {
    final subsAsync = ref.watch(subscriptionsProvider);
    final hasRatingAccess = ref.watch(coachRatingsAccessProvider);
    final isSubscriptionLoading = subsAsync.isLoading;
    print("///////////////////////////////$hasRatingAccess");
    final selectedBranchId = _selectedBranch;
    List<EmbeddedReview> reviews = [];
    if (selectedBranchId == 'All Branches' || selectedBranchId == null) {
      for (final b in response.data) {
        reviews.addAll(b.reviews);
      }
    } else {
      final branchObj = response.data.firstWhere(
        (b) => b.branchName == selectedBranchId,
        orElse: () => response.data.first,
      );
      reviews.addAll(branchObj.reviews);
    }

    if (_reviewSearchQuery.isNotEmpty) {
      final q = _reviewSearchQuery.toLowerCase();
      reviews = reviews.where((r) {
        final matchName = (r.reviewerName ?? '').toLowerCase().contains(q);
        final matchEmail = (r.reviewerEmail ?? '').toLowerCase().contains(q);
        final matchComment = (r.review ?? '').toLowerCase().contains(q);
        return matchName || matchEmail || matchComment;
      }).toList();
    }

    reviews = reviews.take(_reviewEntriesPerPage).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Divider(color: AppTheme.reviewsBorderDark, thickness: 1.5),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                AppStrings.clubRatingAndReviews,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.reviewsTextDark,
                ),
              ),
            ),
            const Expanded(
              child: Divider(color: AppTheme.reviewsBorderDark, thickness: 1.5),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                setState(() {
                  _isReviewsExpanded = !_isReviewsExpanded;
                });
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scrollController.hasClients) {
                    _scrollController.animateTo(
                      _scrollController.position.maxScrollExtent,
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.easeInOut,
                    );
                  }
                });
              },
              child: Container(
                width: 50,
                height: 28,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: AppTheme.collapseArrowGradient,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  _isReviewsExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: Colors.black,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
        if (_isReviewsExpanded) ...[
          const SizedBox(height: 16),
          if (isSubscriptionLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24.0),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
            )
          else if (!hasRatingAccess)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20.0),
              child: Center(
                child: ElevatedButton.icon(
                  onPressed: () {
                    final currentRole =
                        ref.read(currentUserProvider)?.role?.toUserRole() ??
                        UserRole.club;
                    final int targetTab = currentRole == UserRole.corporate ? 3 : 4;
                    RoleNavigationManager.navigateToProfile(
                      context,
                      currentRole,
                      closeDrawer: false,
                      initialTabIndex: targetTab,
                    );
                  },
                  icon: const Icon(Icons.lock_open_rounded, size: 16),
                  label: const Text(
                    'Upgrade To Unlock Ratings & Review',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF22284F),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ),
            )
          else ...[
            KeyedSubtree(key: _reviewsSearchKey, child: _buildSearchAndEntriesRow()),
            const SizedBox(height: 20),
            if (reviews.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(
                  child: Text('No reviews found.', style: TextStyle(color: Colors.grey)),
                ),
              )
            else
              Column(
                children: reviews.map((review) {
                  final logo = review.reviewerCompanyLogoUrl;
                  final avatar = (logo != null && logo.trim().isNotEmpty) ? logo : '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: _buildStaticReviewCard(
                      id: review.id,
                      name: review.reviewerName ?? 'Anonymous',
                      email: review.reviewerEmail ?? '',
                      avatarUrl: avatar,
                      rating: review.rating,
                      date: review.reviewedAt ?? '',
                      time: '',
                      comment: review.review ?? '',
                      reviewStatus: review.reviewStatus,
                      hasRatingAccess: hasRatingAccess,
                    ),
                  );
                }).toList(),
              ),
          ],
        ],
      ],
    );
  }

  bool _isValidHttpUrl(String? url) {
    if (url == null || url.trim().isEmpty) return false;
    final uri = Uri.tryParse(url.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.hasAuthority;
  }

  Widget _buildDefaultAvatar() {
    return Container(
      width: 36,
      height: 36,
      color: Colors.grey.shade300,
      child: Icon(Icons.person, color: Colors.grey.shade600, size: 20),
    );
  }

  Widget _buildStaticReviewCard({
    required int id,
    required String name,
    required String email,
    required String avatarUrl,
    required double rating,
    required String date,
    required String time,
    required String comment,
    String? reviewStatus,
    required bool hasRatingAccess,
  }) {
    String formattedDate = date;
    String formattedTime = time;
    if (date.trim().isNotEmpty) {
      try {
        final parsed =
            AppDateUtils.parseDate(date.trim())?.toLocal() ??
            DateTime.tryParse(date.trim())?.toLocal();
        if (parsed != null) {
          formattedDate = AppDateUtils.formatGlobalDate(ref, parsed);
          if (formattedTime.isEmpty) {
            formattedTime = DateFormat('HH:mm:ss').format(parsed);
          }
        }
      } catch (_) {}
    }

    final updatingStatus = _updatingReviewStatus[id];
    final isApproving = updatingStatus == 'approved';
    final isRejecting = updatingStatus == 'rejected';
    final isUpdating = updatingStatus != null;
    final isApproved = reviewStatus == 'approved';
    final isRejected = reviewStatus == 'rejected';

    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.collapseArrowGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: _isValidHttpUrl(avatarUrl)
                      ? Image.network(
                          avatarUrl,
                          width: 36,
                          height: 36,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return _buildDefaultAvatar();
                          },
                        )
                      : _buildDefaultAvatar(),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.reviewsAuthorBlue,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      email,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: (isUpdating || !hasRatingAccess)
                    ? null
                    : () => _showRejectReasonDialog(id),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: !hasRatingAccess
                        ? LinearGradient(
                            colors: [Colors.grey.shade400, Colors.grey.shade500],
                          )
                        : (isRejected || isRejecting)
                        ? LinearGradient(
                            colors: [Colors.red.shade300, Colors.red.shade500],
                          )
                        : AppTheme.collapseArrowGradient,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: isRejecting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          Icons.close,
                          color: (isRejected || isRejecting)
                              ? Colors.white
                              : Colors.black,
                          size: 14,
                        ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: (isUpdating || !hasRatingAccess)
                    ? null
                    : () => _handleUpdateReviewStatus(reviewId: id, status: 'approved'),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 28,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: !hasRatingAccess
                        ? Colors.grey.shade400
                        : isApproved
                        ? Colors.green.shade700
                        : AppTheme.reviewsBorderDark,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: isApproving
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isApproved ? 'Approved' : 'Approve',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(color: AppTheme.reviewsCardDivider, thickness: 1),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    rating.toString(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.reviewsRatingText,
                    ),
                  ),
                  const SizedBox(width: 4),
                  _buildStars(rating),
                ],
              ),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$formattedDate  ',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.reviewsRatingText,
                        ),
                      ),
                      if (formattedTime.isNotEmpty)
                        TextSpan(
                          text: formattedTime,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w400,
                            color: Colors.black54,
                          ),
                        ),
                    ],
                  ),
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            comment,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black87,
              height: 1.4,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStars(double rating) {
    List<Widget> stars = [];
    int solidStars = rating.floor();
    for (int i = 0; i < solidStars; i++) {
      stars.add(const Icon(Icons.star, color: Colors.amber, size: 14));
    }
    if (rating - solidStars >= 0.5) {
      stars.add(const Icon(Icons.star_half, color: Colors.amber, size: 14));
    } else if (rating > solidStars) {
      stars.add(const Icon(Icons.star_border, color: Colors.amber, size: 14));
    }
    while (stars.length < 5) {
      stars.add(const Icon(Icons.star_border, color: Colors.amber, size: 14));
    }
    return Row(children: stars);
  }

  void _applyFilter() {
    ref
        .read(clubCourtsProvider.notifier)
        .updateFilter(
          CourtsFilter(
            page: 1,
            perPage: 10,
            branchName: _selectedBranch,
            sport: _selectedSport,
            startDate: _fromDate != null ? _formatDate(_fromDate!) : null,
            endDate: _toDate != null ? _formatDate(_toDate!) : null,
            startTime: _fromTime != null ? _formatTime(_fromTime!) : null,
            endTime: _toTime != null ? _formatTime(_toTime!) : null,
            weekday: _selectedWeekday,
            status: _selectedStatus,
          ),
        );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${_two(date.month)}-${_two(date.day)}';
  }

  String _formatTime(TimeOfDay time) {
    return '${_two(time.hour)}:${_two(time.minute)}:00';
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Widget _buildDistanceRangeSlider() {
    return DistanceSliderWidget(
      distanceRange: _distanceRange,
      onChanged: (values) {
        setState(() {
          _distanceRange = values;
        });
      },
    );
  }

  Widget _buildOverlappingAvatars(
    Branch branch, {
    required String sportName,
    double size = 24,
  }) {
    final selectedSport = sportName.trim().toLowerCase();
    // final List<String> defaultAvatars = [
    //   'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=100',
    //   'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=100',
    //   'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=100',
    //   'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=100',
    // ];

    // final List<String> imageUrls = [];
    // for (final coach in mainClub.coachesBySport) {
    //   if (coach is Map) {
    //     final imgUrl = coach['image_url'] ?? coach['imageUrl'] ?? coach['image'];
    //     if (imgUrl is String && imgUrl.isNotEmpty) {
    //       imageUrls.add(imgUrl);
    //     }
    //   }
    // }

    // Get actual coaches from the current branch and sport.
    final coaches = branch.coaches.whereType<Map>().where((coach) {
      final coachSport = coach['sport']?.toString().trim().toLowerCase() ?? '';

      return selectedSport.isNotEmpty && coachSport == selectedSport;
    }).toList();

    if (coaches.isEmpty) {
      return const Text(
        'No Coaches',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: Color(0xFF64748B),
        ),
      );
    }

    // Show a maximum of four coaches.
    final displayCoaches = coaches.take(4).toList();

    final count = displayCoaches.length;
    final step = size * 0.55;
    final totalWidth = size + (count - 1) * step;

    return SizedBox(
      height: size,
      width: totalWidth,
      child: Stack(
        children: List.generate(count, (index) {
          final coach = displayCoaches[index];

          final name = coach['coach_name']?.toString().trim() ?? '';

          final imageUrl = coach['company_image_url']?.toString().trim() ?? '';

          return Positioned(
            left: index * step,
            child: Tooltip(
              message: name,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFDBEAFE),
                  border: Border.all(color: Colors.white, width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 3,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: _buildCoachAvatar(name: name, imageUrl: imageUrl, size: size),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCoachAvatar({
    required String name,
    required String? imageUrl,
    required double size,
  }) {
    final url = imageUrl?.trim() ?? '';

    Widget initialsAvatar() {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        color: const Color(0xFFDBEAFE),
        child: Text(
          _getCoachInitials(name),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: size * 0.36,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1E40AF),
          ),
        ),
      );
    }

    if (!_isValidHttpUrl(url)) {
      return initialsAvatar();
    }

    return Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return initialsAvatar();
      },
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) {
          return child;
        }

        return initialsAvatar();
      },
    );
  }

  String _getCoachInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return '?';

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Widget _buildModernStatBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E40AF),
            ),
          ),
        ],
      ),
    );
  }

  void _showArenaSheet(String title, IconData icon, String body) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _ArenaInfoSheet(title: title, icon: icon, body: body),
    );
  }

  Widget _buildBranchSelection(ClubCourtsResponse response) {
    if (response.data.isEmpty) return const SizedBox.shrink();

    final branchNames = response.data.map((b) => b.branchName).toList();

    return PremiumFolderSelector(
      items: branchNames,
      selectedItem: _selectedBranch ?? '',
      minTabs: 3,
      onChanged: (branchName) {
        final responseVal = ref.read(clubCourtsProvider).value;
        if (responseVal == null || responseVal.data.isEmpty) return;

        final branchObj = responseVal.data.firstWhere(
          (b) => b.branchName == branchName,
          orElse: () => responseVal.data.first,
        );

        final nextSport = _resolveNextSport(branchObj, _selectedSport);

        setState(() {
          _selectedBranch = branchName;
          _updateSelectedSport(nextSport);
        });
      },
    );
  }

  // Widget _buildBranchSelection(ClubCourtsResponse response) {
  //   if (response.data.isEmpty) return const SizedBox.shrink();
  //
  //   final branches = response.data;
  //   final useExpanded = branches.length <= 3;
  //
  //   final List<Widget> tabWidgets = [];
  //
  //   for (int i = 0; i < branches.length; i++) {
  //     final branch = branches[i];
  //     final isSelected = _selectedBranch == branch.branchName;
  //
  //     // Alternating tab design:
  //     // Even tabs (0, 2): Rounded top-left/top-right, flat bottom ("opened from bottom")
  //     // Odd tabs (1): Rounded bottom-left/bottom-right, flat top ("opened from top")
  //     final tabRadius = (i % 2 == 0)
  //         ? const BorderRadius.only(
  //             topLeft: Radius.circular(12),
  //             topRight: Radius.circular(12),
  //           )
  //         : const BorderRadius.only(
  //             bottomLeft: Radius.circular(12),
  //             bottomRight: Radius.circular(12),
  //           );
  //
  //     // ONLY the selected tab gets the white background
  //     final Color tabBgColor = isSelected ? Colors.white : Colors.transparent;
  //     final List<BoxShadow>? tabShadows = null;
  //
  //     final tabContent = GestureDetector(
  //       onTap: () {
  //         final responseVal = ref.read(clubCourtsProvider).value;
  //         if (responseVal == null || responseVal.data.isEmpty) return;
  //
  //         final branchObj = responseVal.data.firstWhere(
  //           (b) => b.branchName == branch.branchName,
  //           orElse: () => responseVal.data.first,
  //         );
  //
  //         final firstSport = branchObj.sports.isNotEmpty
  //             ? branchObj.sports.first.sportName
  //             : null;
  //
  //         setState(() {
  //           _selectedBranch = branch.branchName;
  //           _selectedSport = firstSport;
  //         });
  //       },
  //       child: AnimatedContainer(
  //         duration: const Duration(milliseconds: 200),
  //         width: double.infinity, // Force full width of the Expanded cell
  //         alignment: Alignment.center,
  //         padding: const EdgeInsets.symmetric(
  //           vertical: 16, // Premium vertical padding
  //         ),
  //         decoration: BoxDecoration(
  //           color: tabBgColor,
  //           borderRadius: tabRadius,
  //           boxShadow: tabShadows,
  //         ),
  //         child: Text(
  //           branch.branchName,
  //           textAlign: TextAlign.center,
  //           maxLines: 1,
  //           overflow: TextOverflow.ellipsis,
  //           style: TextStyle(
  //             fontSize: 14,
  //             fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
  //             color: isSelected ? const Color(0xFF1E293B) : const Color(0xFF475569),
  //           ),
  //         ),
  //       ),
  //     );
  //
  //     tabWidgets.add(useExpanded ? Expanded(child: tabContent) : tabContent);
  //   }
  //
  //   return Container(
  //     width: double.infinity,
  //     decoration: BoxDecoration(
  //       color: const Color(0xFFE2EAF1), // Light premium blue-gray background
  //       borderRadius: const BorderRadius.only(
  //         topLeft: Radius.circular(12),
  //         topRight: Radius.circular(12),
  //       ),
  //       boxShadow: [
  //         BoxShadow(
  //           color: Colors.black.withOpacity(0.04),
  //           blurRadius: 8,
  //           offset: const Offset(0, 3),
  //         ),
  //       ],
  //     ),
  //     child: useExpanded
  //         ? Row(
  //             children: tabWidgets,
  //           )
  //         : SingleChildScrollView(
  //             scrollDirection: Axis.horizontal,
  //             child: Row(
  //               children: tabWidgets,
  //             ),
  //           ),
  //   );
  // }

  Widget _buildSportSelection(ClubCourtsResponse response, List<String> dynamicSports) {
    if (_selectedBranch == null || response.data.isEmpty) {
      return const SizedBox.shrink();
    }

    return MobileSportSelector(
      sports: dynamicSports,
      selectedSport: _selectedSport ?? '',
      horizontalPadding: 0,
      verticalPadding: 0,
      onSportSelected: (sportName) {
        setState(() {
          _updateSelectedSport(sportName);
        });
      },
    );
  }

  Widget _buildLocationMap(ClubCourtsResponse response) {
    if (_selectedBranch == null || response.data.isEmpty) {
      return const SizedBox.shrink();
    }

    final locationState = ref.watch(locationStateProvider);
    if (locationState.status != LocationStatus.granted &&
        locationState.status != LocationStatus.loading) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 16.0),
        child: LocationBannerWidget(),
      );
    }

    final landingData = ref.watch(landingDataProvider).value;
    final allMapData = landingData?.data?.mapData ?? [];
    final branchIds = response.data.map((b) => b.branchId).toSet();

    // Find matching MapData objects from the landing data to get real coordinates and distance
    final matchedMapData = allMapData
        .where((m) => branchIds.contains(m.branchId))
        .toList();

    final userCoords = ref.watch(locationStateProvider).coordinates;

    // If there are no matching MapData in the landing data (e.g. not loaded yet or offline),
    // we can construct MapData objects with fallback coordinates so that it displays.
    if (matchedMapData.isEmpty) {
      for (final branch in response.data) {
        matchedMapData.add(
          MapData(
            clubId: response.mainClub.clubId,
            branchId: branch.branchId,
            branchName: branch.branchName,
            rating: branch.avgRating.round(),
            coordinates: Coordinates(
              latitude: userCoords?.latitude ?? 0.0,
              longitude: userCoords?.longitude ?? 0.0,
            ),
            address: MapAddress(
              addressLine1: branch.branchAddress?.addressLine1 ?? '',
              city: branch.branchAddress?.city ?? '',
              state: branch.branchAddress?.state ?? '',
              fullAddress: branch.branchAddress?.addressLine1 ?? '',
            ),
          ),
        );
      }
    }

    final minMeters = _distanceRange.start * 1609.34;
    final maxMeters = _distanceRange.end * 1609.34;

    final filteredMapData = matchedMapData.where((m) {
      final lat = m.coordinates?.latitude;
      final lon = m.coordinates?.longitude;
      if (lat == null || lon == null || userCoords == null) return true;
      final dist = Geolocator.distanceBetween(
        userCoords.latitude,
        userCoords.longitude,
        lat,
        lon,
      );
      if (dist < 10.0) return true; // Keep fallback coordinates or exact matches visible
      return dist >= minMeters && dist <= maxMeters;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NearestClubsMapWidget(
          showLocation: true,
          location: _selectedBranch,
          mapData: filteredMapData,
          userLatitude: userCoords?.latitude,
          userLongitude: userCoords?.longitude,
          pushToDetails: false,
          distanceRange: _distanceRange,
          onSelectClub: (mapData) {
            final branchName = mapData.branchName;
            final branchObj = response.data.firstWhere(
              (b) => b.branchName == branchName,
              orElse: () => response.data.first,
            );
            final nextSport = _resolveNextSport(branchObj, _selectedSport);
            setState(() {
              _selectedBranch = branchName;
              _updateSelectedSport(nextSport);
            });
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!_scrollController.hasClients) return;
              _scrollController.animateTo(
                _scrollController.position.maxScrollExtent,
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeInOut,
              );
            });
          },
        ),
      ],
    );
  }

  Widget _buildUtilizationSection(ClubCourtsResponse response) {
    if (response.data.isEmpty || _selectedBranch == null) {
      return const SizedBox.shrink();
    }

    final branch = response.data.firstWhere(
      (b) => b.branchName == _selectedBranch,
      orElse: () => response.data.first,
    );

    if (branch.sports.isEmpty) return const SizedBox.shrink();

    final sportIndex = branch.sports.indexWhere(
      (s) => s.sportName.toLowerCase() == _selectedSport?.toLowerCase(),
    );
    if (sportIndex == -1) return const SizedBox.shrink();

    final sport = branch.sports[sportIndex];

    final utilizationList = sport.utilization;

    if (utilizationList.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.onboardingCardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  '${_selectedSport != null ? _capitalizeSportName(_selectedSport!) : ''} Utilization',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 6,
                child: Row(
                  children: [
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Per Day',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Per Week',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Per Month',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Content Row (Left Labels + Right White Box)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left side court names / labels
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: utilizationList.map((u) {
                      final isOverall = u.courtName.toLowerCase() == 'overall';
                      return Container(
                        height: 44,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          isOverall ? 'Overall Utilization' : u.courtName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isOverall ? FontWeight.w800 : FontWeight.w700,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Right side white grid container
              Expanded(
                flex: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: utilizationList.map((u) {
                      final isOverall = u.courtName.toLowerCase() == 'overall';
                      return Container(
                        height: 44,
                        alignment: Alignment.center,
                        child: Row(
                          children: [
                            Expanded(
                              child: Center(
                                child: _buildUtilizationCell(
                                  u.perDay,
                                  isOverall: isOverall,
                                  colorCode: u.colorCode,
                                  textColor: u.textColor,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Center(
                                child: _buildUtilizationCell(
                                  u.perWeek,
                                  isOverall: isOverall,
                                  colorCode: u.colorCode,
                                  textColor: u.textColor,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Center(
                                child: _buildUtilizationCell(
                                  u.perMonth,
                                  isOverall: isOverall,
                                  colorCode: u.colorCode,
                                  textColor: u.textColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color? _parseColor(String? hexString) {
    if (hexString == null || hexString.trim().isEmpty) return null;
    var hex = hexString.trim().replaceAll('#', '');
    if (hex.length == 6) {
      hex = 'FF$hex';
    } else if (hex.length == 3) {
      hex = 'FF${hex[0]}${hex[0]}${hex[1]}${hex[1]}${hex[2]}${hex[2]}';
    } else if (hex.length != 8) {
      return null;
    }
    final val = int.tryParse(hex, radix: 16);
    if (val != null) {
      return Color(val);
    }
    return null;
  }

  Widget _buildUtilizationCell(
    num val, {
    required bool isOverall,
    String? colorCode,
    String? textColor,
  }) {
    final parsedBg = _parseColor(colorCode);
    final parsedTextColor = _parseColor(textColor);

    final formattedVal = val is double
        ? (val % 1 == 0 ? val.toInt().toString() : val.toStringAsFixed(2))
        : val.toString();

    if (isOverall) {
      Color finalTextColor;
      if (parsedBg != null) {
        finalTextColor = parsedBg;
      } else {
        if (val >= 70) {
          finalTextColor = const Color(0xFF16A34A); // Green
        } else if (val >= 50) {
          finalTextColor = const Color(0xFF1E293B); // Dark slate
        } else {
          finalTextColor = const Color(0xFFEF4444); // Red
        }
      }

      return Text(
        '$formattedVal%',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: finalTextColor,
        ),
      );
    }

    Color bg;
    Color cellTextColor;
    if (parsedBg != null) {
      bg = parsedBg;
      cellTextColor =
          parsedTextColor ??
          (bg.computeLuminance() > 0.55 ? const Color(0xFF1E293B) : Colors.white);
    } else {
      if (val >= 75) {
        bg = const Color(0xFF22C55E); // Green
        cellTextColor = Colors.white;
      } else if (val >= 50) {
        bg = const Color(0xFFFFD600); // Yellow
        cellTextColor = const Color(0xFF1E293B);
      } else {
        bg = const Color(0xFFEF4444); // Red
        cellTextColor = Colors.white;
      }
      if (parsedTextColor != null) {
        cellTextColor = parsedTextColor;
      }
    }

    return Container(
      width: 54,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: bg.withValues(alpha: 0.35),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        '$formattedVal%',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: cellTextColor),
      ),
    );
  }

  int _filteredCourtCount(ClubCourtsResponse response) {
    if (response.data.isEmpty || _selectedBranch == null) return 0;
    final branch = response.data.firstWhere(
      (b) => b.branchName == _selectedBranch,
      orElse: () => response.data.first,
    );
    if (branch.sports.isEmpty) return 0;
    final sportIndex = branch.sports.indexWhere(
      (s) => s.sportName.toLowerCase() == _selectedSport?.toLowerCase(),
    );
    if (sportIndex == -1) return 0;

    final sport = branch.sports[sportIndex];
    final q = _searchQuery.toLowerCase();
    int count = 0;
    for (final schedule in sport.courts) {
      for (final court in schedule.courts) {
        final displayName = _resolveCourtDisplayName(court);
        if (q.isEmpty ||
            displayName.toLowerCase().contains(q) ||
            '${court.courtNo}'.contains(q) ||
            court.sportsType.toLowerCase().contains(q) ||
            branch.branchName.toLowerCase().contains(q)) {
          count++;
        }
      }
    }
    return count;
  }

  /// Resolves the display name shown on a court card.
  /// Mirrors the inline logic in [_buildCourtCard] so search always matches
  /// what the user actually sees.
  String _resolveCourtDisplayName(Court court) {
    final raw = court.courtName.trim();
    if (raw.isEmpty || double.tryParse(raw) != null) {
      return '${court.courtNo}';
    }
    return raw;
  }

  Widget _buildSearchAndEntriesRow() {
    return Row(
      children: [
        GestureDetector(
          onTap: () {
            showModalBottomSheet(
              context: context,
              builder: (_) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [10, 25, 50, 100].map((n) {
                  return ListTile(
                    title: Text('Show $n entries'),
                    trailing: _reviewEntriesPerPage == n
                        ? const Icon(Icons.check, color: Color(0xFF1E40AF))
                        : null,
                    onTap: () {
                      setState(() => _reviewEntriesPerPage = n);
                      Navigator.pop(context);
                    },
                  );
                }).toList(),
              ),
            );
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Show',
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF333333),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFF1E2E43), width: 1.2),
                ),
                child: Text(
                  '$_reviewEntriesPerPage',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF1E2E43),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Text(
                'Entries',
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF333333),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SearchMenuBar(
            controller: _reviewSearchCtrl,
            focusNode: _reviewSearchFocusNode,
            onChanged: (v) => setState(() => _reviewSearchQuery = v),
            hintText: 'Search Here',
            showMenuIcon: false,
            showFilter: false,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildCourtsList(BuildContext context, ClubCourtsResponse response) {
    if (response.data.isEmpty || _selectedBranch == null) {
      return [_buildEmptyState()];
    }

    final branch = response.data.firstWhere(
      (b) => b.branchName == _selectedBranch,
      orElse: () => response.data.first,
    );

    if (branch.sports.isEmpty) {
      return [_buildEmptyState()];
    }

    final sportIndex = branch.sports.indexWhere(
      (s) => s.sportName.toLowerCase() == _selectedSport?.toLowerCase(),
    );
    if (sportIndex == -1) {
      return [_buildEmptyState()];
    }

    final sport = branch.sports[sportIndex];

    final schedules = sport.courts;

    if (schedules.isEmpty) {
      return [_buildEmptyState()];
    }

    final q = _searchQuery.toLowerCase();
    final courtCards = <Widget>[];

    for (final schedule in schedules) {
      for (final court in schedule.courts) {
        if (q.isNotEmpty) {
          final displayName = _resolveCourtDisplayName(court);
          final matchesName = displayName.toLowerCase().contains(q);
          final matchesNo = '${court.courtNo}'.contains(q);
          final matchesSport = court.sportsType.toLowerCase().contains(q);
          final matchesBranch = branch.branchName.toLowerCase().contains(q);
          if (!matchesName && !matchesNo && !matchesSport && !matchesBranch) {
            continue;
          }
        }
        if (courtCards.length >= _entriesPerPage) break;
        courtCards.add(
          _buildCourtCard(
            context,
            branch: branch,
            sport: sport,
            schedule: schedule,
            court: court,
            club: response.mainClub,
          ),
        );
      }
      if (courtCards.length >= _entriesPerPage) break;
    }

    if (courtCards.isEmpty) {
      return [_buildEmptyState()];
    }

    return courtCards;
  }

  Widget _buildCourtCard(
    BuildContext context, {
    required Branch branch,
    required SportCourtResponse sport,
    required Schedule schedule,
    required Court court,
    required MainClub club,
  }) {
    final available = court.scheduleStatus == 'available';
    final allSlots = court.slotsDetails.expand((e) => e.slots).toList();
    final displayName = () {
      final raw = court.courtName.trim();
      if (raw.isEmpty) return 'court ${court.courtNo}';
      if (double.tryParse(raw) != null) {
        return 'court ${court.courtNo}';
      }
      return raw;
    }();

    final guestCapVal = schedule.capacity.trim().isNotEmpty
        ? schedule.capacity.trim()
        : '30';

    return GestureDetector(
      onTap: () => _navigateToBooking(
        context,
        branch: branch,
        sport: sport,
        schedule: schedule,
        court: court,
        club: club,
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          gradient: AppTheme.onboardingCardGradient,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Left: Image with Heart Icon Overlay
                  SizedBox(
                    width: 85,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          () {
                            final courtImgUrl = court.courtImgUrl.trim().isNotEmpty
                                ? court.courtImgUrl.trim()
                                : (club.hasLogo ? club.displayLogoUrl.trim() : '');

                            return courtImgUrl.isNotEmpty
                                ? Image.network(
                                    courtImgUrl,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => _clubImagePlaceholder(),
                                  )
                                : _clubImagePlaceholder();
                          }(),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Right: Content Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        // Top Header Row: Name + Available
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              displayName.toLowerCase(),
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: available
                                    ? const Color(0xFF22C55E)
                                    : const Color(0xFFEF4444),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              available ? 'Available' : 'Booked',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        // Player Stats Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            _buildBlueStatPill('Max Players', '${court.maxPlayers}'),
                            const SizedBox(width: 8),
                            _buildBlueStatPill('Max Team', '${court.maxTeams}'),
                            const SizedBox(width: 8),
                            _buildBlueStatPill('Guest Cap', guestCapVal),
                          ],
                        ),
                        const SizedBox(height: 2),
                        // Schedule Row
                        const Text(
                          'Schedule',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 1),
                        _buildSchedulePills(allSlots),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Positioned COACH Stack Overlay
            Positioned(
              top: 0,
              right: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'COACH',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E293B),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 1),
                  _buildOverlappingAvatars(branch, sportName: sport.sportName, size: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlueStatPill(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 1),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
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

  Widget _buildSchedulePills(List<Slot> allSlots) {
    List<Map<String, String>> scheduleItems = [];

    if (allSlots.isNotEmpty) {
      final weekdaySlots = <Slot>[];
      final saturdaySlots = <Slot>[];
      final sundaySlots = <Slot>[];

      for (final s in allSlots) {
        final d = s.scheduleDay.toLowerCase().trim();
        if (d.contains('sat')) {
          saturdaySlots.add(s);
        } else if (d.contains('sun') || d.contains('holid')) {
          sundaySlots.add(s);
        } else {
          weekdaySlots.add(s);
        }
      }

      String? formatMinMax(List<Slot> slots) {
        if (slots.isEmpty) return null;
        String minStart = slots.first.slotStartTime;
        String maxEnd = slots.first.slotEndTime;
        for (final s in slots) {
          if (s.slotStartTime.compareTo(minStart) < 0) {
            minStart = s.slotStartTime;
          }
          if (s.slotEndTime.compareTo(maxEnd) > 0) {
            maxEnd = s.slotEndTime;
          }
        }
        return '$minStart - $maxEnd';
      }

      final weekdayRange = formatMinMax(weekdaySlots);
      final saturdayRange = formatMinMax(saturdaySlots);
      final sundayRange = formatMinMax(sundaySlots);

      scheduleItems.add({'day': 'Weekdays', 'time': weekdayRange ?? '08:30 - 22:00'});
      scheduleItems.add({'day': 'saturday', 'time': saturdayRange ?? '11:30 - 20:00'});
      scheduleItems.add({
        'day': 'Sunday & national holiday',
        'time': sundayRange ?? '08:30 - 22:00',
      });
    }

    if (scheduleItems.isEmpty) {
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

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: const Center(
        child: Text(
          AppStrings.noCourtsAvailableFilters,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
        ),
      ),
    );
  }

  Widget _courtPlaceholder() {
    return _clubImagePlaceholder();
  }

  Widget _clubImagePlaceholder() {
    return Image.asset('assets/images/club_dummy.jpg', fit: BoxFit.cover);
  }

  void _navigateToBooking(
    BuildContext context, {
    required Branch branch,
    required SportCourtResponse sport,
    required Schedule schedule,
    required Court court,
    required MainClub club,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CourtBookingPage(
          branch: branch,
          sport: sport,
          schedule: schedule,
          court: court,
          club: club,
          selectedDate: _fromDate ?? DateTime.now(),
        ),
      ),
    );
  }
}

class MobileFilterSection1 extends StatelessWidget {
  final List<String> branches;
  final List<String> sports;

  final String? selectedBranch;
  final String? selectedSport;
  final String? selectedWeekday;
  final String? selectedStatus;

  final DateTime? fromDate;
  final DateTime? toDate;
  final TimeOfDay? fromTime;
  final TimeOfDay? toTime;

  final ValueChanged<String?> onBranchChanged;
  final ValueChanged<String?> onSportChanged;
  final ValueChanged<String?> onWeekdayChanged;
  final ValueChanged<String?> onStatusChanged;

  final Function(bool isFrom, DateTime date) onDateSelected;
  final Function(bool isFrom, TimeOfDay time) onTimeSelected;

  final VoidCallback onApplyFilter;
  final VoidCallback onClearFilter;

  const MobileFilterSection1({
    super.key,
    required this.branches,
    required this.sports,
    required this.selectedBranch,
    required this.selectedSport,
    required this.selectedWeekday,
    required this.selectedStatus,
    required this.fromDate,
    required this.toDate,
    required this.fromTime,
    required this.toTime,
    required this.onBranchChanged,
    required this.onSportChanged,
    required this.onWeekdayChanged,
    required this.onStatusChanged,
    required this.onDateSelected,
    required this.onTimeSelected,
    required this.onApplyFilter,
    required this.onClearFilter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.darkNavyGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.transparent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Filters',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          _buildDropdown(
            label: 'Branch',
            value: selectedBranch,
            items: branches,
            onChanged: onBranchChanged,
          ),
          const SizedBox(height: 12),
          _buildDropdown(
            label: 'Sport',
            value: selectedSport,
            items: sports,
            onChanged: onSportChanged,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildDateButton(
                  fromDate == null ? 'Start Date' : _formatDate(fromDate!),
                  () => _selectDate(context, true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildDateButton(
                  toDate == null ? 'End Date' : _formatDate(toDate!),
                  () => _selectDate(context, false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildTimeButton(
                  fromTime == null ? 'Start Time' : _formatTime(fromTime!),
                  () => _selectTime(context, true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildTimeButton(
                  toTime == null ? 'End Time' : _formatTime(toTime!),
                  () => _selectTime(context, false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildDropdown(
            label: 'Days',
            value: selectedWeekday,
            hintText: 'Select',
            items: const [
              'Monday',
              'Tuesday',
              'Wednesday',
              'Thursday',
              'Friday',
              'Saturday',
              'Sunday',
            ],
            onChanged: onWeekdayChanged,
          ),
          const SizedBox(height: 12),
          _buildDropdown(
            label: 'Status',
            value: selectedStatus,
            hintText: 'Select',
            items: const ['available', 'maintenance', 'unavailable'],
            onChanged: onStatusChanged,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onClearFilter,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Clear'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onApplyFilter,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF22284F),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.search),
                  label: const Text('Apply'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    String? hintText,
  }) {
    final uniqueItems = items.where((e) => e.trim().isNotEmpty).toSet().toList();

    final safeValue = uniqueItems.contains(value) ? value : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: safeValue,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
            filled: true,
            fillColor: Colors.white,
            border: const OutlineInputBorder(),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          items: uniqueItems
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: uniqueItems.isEmpty ? null : onChanged,
        ),
      ],
    );
  }

  Widget _buildDateButton(String text, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade400),
          borderRadius: BorderRadius.circular(8),
          color: Colors.white,
        ),
        child: Text(text),
      ),
    );
  }

  Widget _buildTimeButton(String text, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade400),
          borderRadius: BorderRadius.circular(8),
          color: Colors.white,
        ),
        child: Text(text),
      ),
    );
  }

  Future<void> _selectDate(BuildContext context, bool isFrom) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
      builder: (context, child) {
        final primaryNavy = AppTheme.onboardingActiveNavy;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryNavy,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: primaryNavy,
              secondaryContainer: const Color(0xFFE2E8F0),
              onSecondaryContainer: primaryNavy,
              tertiaryContainer: const Color(0xFFE2E8F0),
              onTertiaryContainer: primaryNavy,
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: Colors.white,
              headerBackgroundColor: primaryNavy,
              headerForegroundColor: Colors.white,
              dayStyle: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          child: child!,
        );
      },
    );

    if (date != null) {
      onDateSelected(isFrom, date);
    }
  }

  Future<void> _selectTime(BuildContext context, bool isFrom) async {
    final time = await showAppTimePicker(context: context, initialTime: TimeOfDay.now());

    if (time != null) {
      onTimeSelected(isFrom, time);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${_two(date.month)}-${_two(date.day)}';
  }

  String _formatTime(TimeOfDay time) {
    return '${_two(time.hour)}:${_two(time.minute)}:00';
  }

  String _two(int n) => n.toString().padLeft(2, '0');
}

class _ArenaInfoSheet extends StatelessWidget {
  const _ArenaInfoSheet({required this.title, required this.icon, required this.body});

  final String title;
  final IconData icon;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(icon, color: const Color(0xFF374151)),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            body,
            style: const TextStyle(fontSize: 14, height: 1.6, color: Color(0xFF374151)),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1F2937),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Close', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog();

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 8,
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.block_rounded,
                      color: Colors.red.shade600,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Reject Review',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(16),
                    child: const Padding(
                      padding: EdgeInsets.all(4.0),
                      child: Icon(Icons.close, size: 18, color: Colors.grey),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Enter the reason for rejecting this review:',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                minLines: 3,
                maxLines: 5,
                autofocus: true,
                style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B)),
                decoration: InputDecoration(
                  hintText: 'Type rejection reason here...',
                  hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
                  contentPadding: const EdgeInsets.all(12),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.red.shade400, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final reason = _controller.text.trim();
                        Navigator.of(context).pop(reason);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE11D48),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Reject',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
