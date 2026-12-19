import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/clubs/models/club_list_response.dart';
import 'package:smart_sports/clubs/providers/clubs_provider.dart';
import 'package:smart_sports/clubs/screens/club_detail_screen.dart';
import 'package:smart_sports/clubs/screens/coaches_screen.dart';
import 'package:smart_sports/clubs/providers/all_coaches_provider.dart';
import 'package:smart_sports/core/providers/subscription_provider.dart';
import 'package:smart_sports/common/models/api_models.dart' hide ClubListResponse;
import 'package:smart_sports/common/models/club_item.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/services/map_service.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/onboarding/models/landing_data_model.dart';
import 'package:smart_sports/onboarding/providers/landing_provider.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/club_card.dart';
import 'package:smart_sports/shared/widgets/club_card_shimmer.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/form/time_picker_helper.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/widgets/search_menu_bar.dart';
import 'package:smart_sports/shared/widgets/slider_map.dart';
import 'package:smart_sports/shared/widgets/sliding_segment_tabs.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

import '../../../../bookings/providers/sports_provider.dart';
import '../../role_specific/club/utils/filter_format_helper.dart';
import 'package:smart_sports/core/exceptions/api_exception.dart';

class ClubsListScreen extends ConsumerStatefulWidget {
  final UserRole role;
  final int navSelectedIndex;
  final bool canAddClub;
  final List<Color>? appBarGradient;

  const ClubsListScreen({
    super.key,
    required this.role,
    required this.navSelectedIndex,
    this.canAddClub = false,
    this.appBarGradient,
  });

  @override
  ConsumerState<ClubsListScreen> createState() => _ClubsListScreenState();
}

class _ClubsListScreenState extends ConsumerState<ClubsListScreen> {
  static const _entryOptions = [0, 10, 50, 100];
  static const _filterOptions = [
    'Sport',
    'Club Name',
    'Coach',
    'Rating',
    'Location City',
  ];
  static const _daysOptions = [
    'all days',
    'sunday',
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
  ];
  static const _statusOptions = [
    'all',
    'active',
    'inactive',
  ];

  int _selectedTabIndex = 0;
  String _searchQuery = '';

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _topSectionKey = GlobalKey();
  final GlobalKey _listingsHeaderKey = GlobalKey();
  double _cachedTopSectionHeight = 0;
  bool _pendingPageScroll = false;

  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  String _filterType = 'Sport';
  final TextEditingController _filterInputController = TextEditingController();
  Timer? _filterInputDebounce;

  String _selectedDays = 'all days';
  String _selectedStatus = 'all';

  DateTime? _fromDate;
  DateTime? _toDate;
  TimeOfDay? _fromTime;
  TimeOfDay? _toTime;

  static const _defaultLocation = LatLng(19.0760, 72.8777);
  RangeValues _distanceRange = const RangeValues(1, 50);
  double? _userLat;
  double? _userLon;

  final ScrollController _filterScrollController = ScrollController();
  bool _canScrollLeft = false;
  bool _canScrollRight = true;

  @override
  void initState() {
    super.initState();
    _initLocation();
    _filterScrollController.addListener(_onFilterScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkScroll();
        ref.read(allCoachesProvider); // Pre-warm all coaches cache in background
        ref.read(subscriptionsProvider); // Pre-warm subscriptions cache in background
      }
    });
  }

  void _onFilterScroll() {
    if (!_filterScrollController.hasClients) return;
    final maxScroll = _filterScrollController.position.maxScrollExtent;
    final currentScroll = _filterScrollController.offset;
    final canLeft = currentScroll > 5;
    final canRight = currentScroll < maxScroll - 5;
    if (canLeft != _canScrollLeft || canRight != _canScrollRight) {
      setState(() {
        _canScrollLeft = canLeft;
        _canScrollRight = canRight;
      });
    }
  }

  void _checkScroll() {
    if (!_filterScrollController.hasClients) return;
    final maxScroll = _filterScrollController.position.maxScrollExtent;
    final canRight = maxScroll > 5;
    if (canRight != _canScrollRight) {
      setState(() => _canScrollRight = canRight);
    }
  }

  void _scrollFilter(bool forward) {
    if (!_filterScrollController.hasClients) return;
    final offset = forward
        ? (_filterScrollController.offset + 160).clamp(0.0, _filterScrollController.position.maxScrollExtent)
        : (_filterScrollController.offset - 160).clamp(0.0, _filterScrollController.position.maxScrollExtent);
    _filterScrollController.animateTo(
      offset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _initLocation() async {
    try {
      final pos = await MapService().getCurrentPosition();
      if (pos != null) {
        if (mounted) {
          setState(() {
            _userLat = pos.latitude;
            _userLon = pos.longitude;
          });
        }
      }
    } catch (_) {
      // Fallback removed
    }
  }

  void _onSelectClub(MapData club) {
    final id = club.clubId ?? club.branchId;
    if (id == null) return;

    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => ClubDetailScreen(clubId: id)));
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchDebounce?.cancel();
    _searchController.dispose();
    _filterInputDebounce?.cancel();
    _filterInputController.dispose();
    _filterScrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      setState(() => _searchQuery = value.trim().toLowerCase());
    });
  }

  void _captureTopSectionHeight() {
    final ctx = _topSectionKey.currentContext;
    if (ctx == null) return;
    final renderBox = ctx.findRenderObject();
    if (renderBox is RenderBox && renderBox.hasSize) {
      _cachedTopSectionHeight = renderBox.size.height;
    }
  }

  void _scrollToListingsHeader() {
    _captureTopSectionHeight();
    final headerContext = _listingsHeaderKey.currentContext;
    if (headerContext != null) {
      Scrollable.ensureVisible(
        headerContext,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
        alignment: 0.0,
      );
      return;
    }
    if (_scrollController.hasClients) {
      final maxExtent = _scrollController.position.maxScrollExtent;
      final target = _cachedTopSectionHeight.clamp(0.0, maxExtent);
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _captureTopSectionHeight();
    });

    ref.listen<AsyncValue<ClubListResponse>>(paginatedClubsProvider, (previous, next) {
      if (next.isLoading) return;
      next.whenOrNull(
        data: (_) {
          if (_pendingPageScroll) {
            _pendingPageScroll = false;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _scrollToListingsHeader();
            });
          }
        },
        error: (error, _) {
          _pendingPageScroll = false;
          String msg = error is ApiException
              ? error.message
              : error.toString().replaceFirst('Exception: ', '');
          _showMessage(msg);
        },
      );
    });

    final clubsAsync = ref.watch(paginatedClubsProvider);
    final sportsAsync = ref.watch(sportsProvider);

    final locationState = ref.watch(locationStateProvider);
    final isLocationUnavailable =
        locationState.status != LocationStatus.granted &&
        locationState.status != LocationStatus.loading;

    final landingDataAsync = ref.watch(landingDataProvider);
    final locationAsync = ref.watch(landingLocationProvider);

    final rawMapData = landingDataAsync.value?.data?.mapData;
    final locationData = locationAsync.value;

    final effectiveLat = locationData?.latitude ?? _userLat;
    final effectiveLon = locationData?.longitude ?? _userLon;

    final filteredMapData =
        rawMapData == null || effectiveLat == null || effectiveLon == null
        ? rawMapData
        : rawMapData.where((md) {
            final lat = md.coordinates?.latitude;
            final lon = md.coordinates?.longitude;
            if (lat == null || lon == null) return true;
            final dist = Geolocator.distanceBetween(effectiveLat, effectiveLon, lat, lon);
            final minMeters = _distanceRange.start * 1609.34;
            final maxMeters = _distanceRange.end * 1609.34;
            return dist >= minMeters && dist <= maxMeters;
          }).toList();

    return Scaffold(
      backgroundColor: AppTheme.courtLightBlueBg,
      appBar: CustomAppBar(
        title: '',
        role: widget.role,
        backgroundColor: AppTheme.courtLightBlueBg,
        actions: [],
      ),
      drawer: Drawer(
        elevation: 0,
        child: SafeArea(
          child: RoleSidebar(
            role: widget.role,
            selectedIndex: widget.navSelectedIndex,
            edgeToEdge: true,
            onSelectIndex: (index) =>
                RoleNavigationManager.navigateToScreen(context, widget.role, index),
            onProfileTap: () =>
                RoleNavigationManager.navigateToProfile(context, widget.role),
            onSignOut: () => AuthUtils.handleLogoutFromContext(context),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(paginatedClubsProvider),
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                key: _topSectionKey,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SlidingSegmentTabs(
                    selectedIndex: _selectedTabIndex,
                    onTabChanged: _onTabChanged,
                    labels: const [AppStrings.allClubs, AppStrings.myClubs],
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      MediaQuery.of(context).size.width < 360 ? 12 : 16,
                      12,
                      MediaQuery.of(context).size.width < 360 ? 12 : 16,
                      4,
                    ),
                    child: Column(
                      children: [
                        SearchMenuBar(
                          controller: _searchController,
                          onChanged: _onSearchChanged,
                          showMenuIcon: true,
                          showFilter: false,
                          middleWidget: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth:
                                  ((MediaQuery.of(context).size.width - 86) *
                                          0.46)
                                      .clamp(72.0, 180.0),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    AppStrings.show,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  _buildThemedEntriesDropdown(),
                                  const SizedBox(width: 4),
                                  const Text(
                                    AppStrings.entries,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildFilterCard(sportsAsync),
                      ],
                    ),
                  ),
                  SliderMap(searchQuery: _searchQuery),
                ],
              ),
            ),
            clubsAsync.when(
              skipLoadingOnReload: true,
              skipLoadingOnRefresh: true,
              data: (response) {
                final isReloading = clubsAsync.isLoading;
                final filteredClubs = _filterClubs(response.data);
                final pagination = response.pagination;
                final totalFound = _searchQuery.isNotEmpty
                    ? filteredClubs.length
                    : (pagination?.total ?? filteredClubs.length);

                if (filteredClubs.isEmpty) {
                  return const SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyClubState(),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  sliver: SliverList.separated(
                    itemCount:
                        filteredClubs.length + (pagination != null ? 2 : 1),
                    separatorBuilder: (_, index) => index == 0
                        ? const SizedBox(height: 12)
                        : const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return SectionTitle(
                          key: _listingsHeaderKey,
                          title: 'Club Listings',
                          subtitle: '$totalFound clubs found',
                        );
                      }

                      if (pagination != null &&
                          index == filteredClubs.length + 1) {
                        return _buildPaginationBar(
                          pagination,
                          isLoading: isReloading,
                        );
                      }

                      if (isReloading) {
                        return const ClubCardShimmer();
                      }

                      final club = filteredClubs[index - 1];

                      final favState = ref.watch(clubFavouriteProvider(club.id));
                      final isFavorite = favState.value ?? club.isFavorite;

                      return ClubCard(
                        clubItem: club,
                        onTap: () => _navigateToClubDetails(context, club),
                        onCoachTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CoachesScreen(
                              clubId: club.id,
                              clubName: club.clubName,
                              clubItem: club,
                            ),
                          ),
                        ),
                        onFavoriteToggle: () => _toggleFavourite(club),
                        isFavorite: isFavorite,
                      );
                    },
                  ),
                );
              },
              loading: () => SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                sliver: SliverList.separated(
                  itemCount: 4,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return const SectionTitle(
                        title: 'Club Listings',
                        subtitle: 'Loading clubs...',
                      );
                    }
                    return const ClubCardShimmer();
                  },
                ),
              ),
              error: (error, _) {
                String errorMsg = error is ApiException
                    ? error.message
                    : error.toString().replaceFirst('Exception: ', '');

                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.error_outline_rounded,
                            size: 40,
                            color: Colors.red.shade600,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          errorMsg,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_hasActiveFilters) ...[
                              OutlinedButton.icon(
                                onPressed: _clearAllFilters,
                                icon: const Icon(Icons.refresh_rounded, size: 16),
                                label: const Text('Reset Filters'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF22284F),
                                  side: const BorderSide(color: Color(0xFF22284F)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                            ElevatedButton.icon(
                              onPressed: () =>
                                  ref.invalidate(paginatedClubsProvider),
                              icon: const Icon(Icons.replay_rounded, size: 16),
                              label: const Text('Retry'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF22284F),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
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
            ),
          ],
        ),
      ),
    );
  }

  void _onTabChanged(int index) {
    setState(() => _selectedTabIndex = index);

    ref.read(selectedClubPageProvider.notifier).state = 1;
    ref.read(clubTypeProvider.notifier).setType(index == 0 ? 'all_clubs' : 'my_clubs');
  }

  List<ClubItem> _filterClubs(List<ClubItem> clubs) {
    final result = clubs.where((club) {
      if (_searchQuery.isEmpty) return true;
      final name = club.clubName.toLowerCase();
      final location = club.location.toLowerCase();
      final sports = club.sportsNames.join(' ').toLowerCase();
      return name.contains(_searchQuery) ||
          location.contains(_searchQuery) ||
          sports.contains(_searchQuery);
    }).toList();

    return result;
  }

  Future<void> _toggleFavourite(ClubItem club) async {
    AppLoader.show(context);
    try {
      final response = await ref
          .read(clubFavouriteProvider(club.id).notifier)
          .toggleFavouriteWithClubId();

      if (!mounted) return;

      if (response != null) {
        _showMessage(
          response.isFavorite == 1
              ? 'Favourite added successfully'
              : 'Favourite removed successfully',
        );
      }
    } finally {
      if (mounted) {
        AppLoader.hide(context);
      }
    }
  }

  void _onFilterInputChanged(String value) {
    _filterInputDebounce?.cancel();
    _filterInputDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      _applyActiveFilter(value.trim());
    });
  }

  void _applyActiveFilter([String? textValue]) {
    final rawVal = textValue ?? _filterInputController.text.trim();
    final val = _capitalize(rawVal);
    final isEmpty = val.isEmpty;

    // Validate times if both are selected
    if (_fromTime != null && _toTime != null) {
      final fromMinutes = _fromTime!.hour * 60 + _fromTime!.minute;
      final toMinutes = _toTime!.hour * 60 + _toTime!.minute;
      if (toMinutes < fromMinutes) {
        _showMessage('End time must be after start time');
        return;
      }
    }

    // Validate dates if both are selected
    if (_fromDate != null && _toDate != null && _toDate!.isBefore(_fromDate!)) {
      _showMessage('End date must be after start date');
      return;
    }

    // Reset all text filters first
    ref.read(customSportNameProvider.notifier).state = null;
    ref.read(selectedClubNameProvider.notifier).state = null;
    ref.read(selectedCoachProvider.notifier).state = null;
    ref.read(selectedLocationCityProvider.notifier).state = null;
    ref.read(selectedRatingProvider.notifier).state = null;
    ref.read(selectedCommonSearchProvider.notifier).state = null;

    if (!isEmpty) {
      switch (_filterType) {
        case 'Club Name':
          ref.read(selectedClubNameProvider.notifier).state = val;
          break;
        case 'Sport':
          ref.read(customSportNameProvider.notifier).state = val;
          break;
        case 'Coach':
          ref.read(selectedCoachProvider.notifier).state = val;
          break;
        case 'Rating':
          final r = double.tryParse(rawVal);
          if (r != null && (r < 0 || r > 5)) {
            _showMessage('Rating must be between 0 and 5');
            return;
          }
          ref.read(selectedRatingProvider.notifier).state = rawVal;
          break;
        case 'Location City':
        case 'City':
          ref.read(selectedLocationCityProvider.notifier).state = val;
          break;
      }
    }

    final dayVal = _selectedDays.toLowerCase();
    ref.read(selectedDayProvider.notifier).setDay(
      (dayVal == 'all days' || dayVal == 'all' || dayVal == 'select') ? null : dayVal,
    );

    final statusVal = _selectedStatus.toLowerCase();
    ref.read(selectedStatusProvider.notifier).setStatus(
      (statusVal == 'all' || statusVal == 'select') ? null : statusVal,
    );

    ref.read(selectedStartDateProvider.notifier).setStartDate(
      FilterFormatHelper.nullableApiDate(_fromDate),
    );

    ref.read(selectedEndDateProvider.notifier).setEndDate(
      FilterFormatHelper.nullableApiDate(_toDate),
    );

    ref.read(selectedStartTimeProvider.notifier).setStartTime(
      FilterFormatHelper.nullableApiTime(_fromTime),
    );

    ref.read(selectedEndTimeProvider.notifier).setEndTime(
      FilterFormatHelper.nullableApiTime(_toTime),
    );

    ref.read(selectedClubPageProvider.notifier).state = 1;
    ref.invalidate(paginatedClubsProvider);
  }

  void _clearAllFilters() {
    setState(() {
      _filterInputController.clear();
      _filterType = 'Sport';
      _selectedDays = 'all days';
      _selectedStatus = 'all';
      _fromDate = null;
      _toDate = null;
      _fromTime = null;
      _toTime = null;
    });

    ref.read(customSportNameProvider.notifier).state = null;
    ref.read(selectedClubNameProvider.notifier).state = null;
    ref.read(selectedCoachProvider.notifier).state = null;
    ref.read(selectedLocationCityProvider.notifier).state = null;
    ref.read(selectedRatingProvider.notifier).state = null;
    ref.read(selectedCommonSearchProvider.notifier).state = null;
    ref.read(selectedSportProvider.notifier).state = null;
    ref.read(selectedDayProvider.notifier).setDay(null);
    ref.read(selectedStatusProvider.notifier).setStatus(null);
    ref.read(selectedStartDateProvider.notifier).setStartDate(null);
    ref.read(selectedEndDateProvider.notifier).setEndDate(null);
    ref.read(selectedStartTimeProvider.notifier).setStartTime(null);
    ref.read(selectedEndTimeProvider.notifier).setEndTime(null);

    ref.read(selectedClubPageProvider.notifier).state = 1;
    ref.invalidate(paginatedClubsProvider);
  }

  bool get _hasActiveFilters =>
      _filterInputController.text.isNotEmpty ||
      (_selectedDays.toLowerCase() != 'all days' &&
          _selectedDays.toLowerCase() != 'all' &&
          _selectedDays.toLowerCase() != 'select') ||
      (_selectedStatus.toLowerCase() != 'all' &&
          _selectedStatus.toLowerCase() != 'select') ||
      _fromDate != null ||
      _toDate != null ||
      _fromTime != null ||
      _toTime != null;

  Future<void> _pickDate(bool isFrom) async {
    final initial = isFrom
        ? (_fromDate ?? DateTime.now())
        : (_toDate ?? _fromDate ?? DateTime.now());

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2023),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF22284F),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Color(0xFF1B263B),
              secondary: Color(0xFF2C3F52),
              onSecondary: Colors.white,
            ),
            dialogTheme: DialogThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              backgroundColor: Colors.white,
              elevation: 8,
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: Colors.white,
              headerBackgroundColor: const Color(0xFF22284F),
              headerForegroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              dayStyle: const TextStyle(
                fontFamily: 'Montserrat',
                fontWeight: FontWeight.w600,
              ),
              yearStyle: const TextStyle(
                fontFamily: 'Montserrat',
                fontWeight: FontWeight.w600,
              ),
              dayForegroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }
                if (states.contains(WidgetState.disabled)) {
                  return const Color(0xFFCBD5E1);
                }
                return const Color(0xFF1B263B);
              }),
              dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return const Color(0xFF22284F);
                }
                return Colors.transparent;
              }),
              todayForegroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }
                return const Color(0xFF22284F);
              }),
              todayBackgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return const Color(0xFF22284F);
                }
                return Colors.transparent;
              }),
              todayBorder: const BorderSide(color: Color(0xFF22284F), width: 1.5),
              yearForegroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }
                return const Color(0xFF1B263B);
              }),
              yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return const Color(0xFF22284F);
                }
                return Colors.transparent;
              }),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF22284F),
                textStyle: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      if (isFrom && _toDate != null && picked.isAfter(_toDate!)) {
        _showMessage('Start date must be before end date');
        return;
      }
      if (!isFrom && _fromDate != null && picked.isBefore(_fromDate!)) {
        _showMessage('End date must be after start date');
        return;
      }
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
      _applyActiveFilter();
    }
  }

  Future<void> _pickTime(bool isFrom) async {
    final initial = isFrom ? (_fromTime ?? TimeOfDay.now()) : (_toTime ?? TimeOfDay.now());
    final picked = await showAppTimePicker(
      context: context,
      initialTime: initial,
      primaryColor: const Color(0xFF22284F),
    );

    if (picked != null) {
      if (isFrom && _toTime != null) {
        final fromMinutes = picked.hour * 60 + picked.minute;
        final toMinutes = _toTime!.hour * 60 + _toTime!.minute;
        if (toMinutes < fromMinutes) {
          _showMessage('Start time must be before end time');
          return;
        }
      } else if (!isFrom && _fromTime != null) {
        final fromMinutes = _fromTime!.hour * 60 + _fromTime!.minute;
        final toMinutes = picked.hour * 60 + picked.minute;
        if (toMinutes < fromMinutes) {
          _showMessage('End time must be after start time');
          return;
        }
      }
      setState(() {
        if (isFrom) {
          _fromTime = picked;
        } else {
          _toTime = picked;
        }
      });
      _applyActiveFilter();
    }
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  String _getFilterInputHint() {
    switch (_filterType) {
      case 'Club Name':
        return 'Enter Club Name';
      case 'Sport':
        return 'Enter Sport Name';
      case 'Coach':
        return 'Enter Coach Name';
      case 'Rating':
        return 'Enter Rating (0-5)';
      case 'Location City':
      case 'City':
        return 'Enter Location City';
      default:
        return 'Enter Club Name';
    }
  }

  Widget _buildThemedDropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
    String Function(String item)? labelBuilder,
  }) {
    final displayLabel = labelBuilder != null ? labelBuilder(value) : value;

    return PopupMenuButton<String>(
      tooltip: '',
      offset: const Offset(0, 32),
      elevation: 6,
      shadowColor: Colors.black.withOpacity(0.25),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFCBD5E1), width: 0.8),
      ),
      onSelected: onChanged,
      itemBuilder: (BuildContext context) {
        return items.map((item) {
          final isSelected = item.toLowerCase() == value.toLowerCase();
          final itemLabel = labelBuilder != null ? labelBuilder(item) : item;

          return PopupMenuItem<String>(
            value: item,
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFEAF1F8) : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    itemLabel,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? const Color(0xFF1B263B)
                          : const Color(0xFF334155),
                    ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: Color(0xFF1B263B),
                    ),
                  ],
                ],
              ),
            ),
          );
        }).toList();
      },
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFCBD5E1), width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              displayLabel,
              style: const TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: Color(0xFF475569),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateTriggerBox({
    required DateTime? date,
    required String placeholder,
    required VoidCallback onTap,
  }) {
    final hasValue = date != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: hasValue ? const Color(0xFF22284F) : const Color(0xFFCBD5E1),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              hasValue ? DateFormat('EEE, MMMM d, yyyy').format(date) : placeholder,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 10,
                color: hasValue ? const Color(0xFF1E293B) : const Color(0xFF888888),
                fontWeight: hasValue ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.calendar_month_outlined,
              size: 14,
              color: hasValue ? const Color(0xFF22284F) : const Color(0xFF475569),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeTriggerBox({
    required TimeOfDay? time,
    required String placeholder,
    required VoidCallback onTap,
  }) {
    final hasValue = time != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: hasValue ? const Color(0xFF22284F) : const Color(0xFFCBD5E1),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              hasValue ? _formatTime(time) : placeholder,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 10,
                color: hasValue ? const Color(0xFF1E293B) : const Color(0xFF888888),
                fontWeight: hasValue ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.access_time_rounded,
              size: 14,
              color: hasValue ? const Color(0xFF22284F) : const Color(0xFF475569),
            ),
          ],
        ),
      ),
    );
  }

  void _goToPage(int page) {
    final currentPage = ref.read(selectedClubPageProvider);
    if (page == currentPage) return;
    _pendingPageScroll = true;
    ref.read(selectedClubPageProvider.notifier).state = page;
  }

  Widget _buildPaginationBar(
    ClubPagination pagination, {
    bool isLoading = false,
  }) {
    if (pagination.total <= 0) return const SizedBox.shrink();

    final currentPage = pagination.currentPage;
    final totalPages = pagination.lastPage;
    final canGoPrev = !isLoading && currentPage > 1;
    final canGoNext = !isLoading && currentPage < totalPages;

    int startPage = (currentPage - 1).clamp(1, totalPages);
    int endPage = (startPage + 3).clamp(1, totalPages);
    if (endPage - startPage < 3) {
      startPage = (endPage - 3).clamp(1, totalPages);
    }

    final showingWidget = Text(
      'Showing ${pagination.from} To ${pagination.to} Of ${pagination.total} Entries',
      maxLines: 1,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: Color(0xFF1E293B),
      ),
    );

    Widget buildNavButton(String label, bool enabled, int targetPage) {
      final color = enabled ? const Color(0xFF007AFF) : Colors.grey.shade500;
      return GestureDetector(
        onTap: enabled ? () => _goToPage(targetPage) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: color,
              decoration: TextDecoration.underline,
              decorationColor: color,
            ),
          ),
        ),
      );
    }

    final controlsRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        buildNavButton('Previous', canGoPrev, currentPage - 1),
        const SizedBox(width: 4),
        for (int p = startPage; p <= endPage; p++) ...[
          GestureDetector(
            onTap: (isLoading || p == currentPage) ? null : () => _goToPage(p),
            child: Container(
              constraints: BoxConstraints(
                minWidth: p == currentPage ? 38 : 22,
                minHeight: 28,
              ),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: EdgeInsets.symmetric(
                horizontal: p == currentPage ? 8 : 4,
                vertical: 4,
              ),
              alignment: Alignment.center,
              decoration: p == currentPage
                  ? BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFFFFFFF),
                          Color(0xFFBED4E3),
                          Color(0xFF97BAD6),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white,
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    )
                  : null,
              child: Text(
                '$p',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(width: 4),
        buildNavButton('Next', canGoNext, currentPage + 1),
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  showingWidget,
                  const SizedBox(width: 8),
                  controlsRow,
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildThemedEntriesDropdown() {
    final currentPerPage = ref.watch(selectedClubPerPageProvider);
    final displayPerPage =
        _entryOptions.contains(currentPerPage) ? currentPerPage : 10;
    return PopupMenuButton<int>(
      tooltip: '',
      offset: const Offset(0, 30),
      elevation: 6,
      shadowColor: Colors.black.withOpacity(0.25),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: Color(0xFFCBD5E1), width: 0.8),
      ),
      onSelected: (val) {
        ref.read(selectedClubPageProvider.notifier).state = 1;
        ref.read(selectedClubPerPageProvider.notifier).state = val;
      },
      itemBuilder: (context) {
        return _entryOptions.map((n) {
          final isSelected = n == displayPerPage;
          final label = n == 0 ? AppStrings.all : '$n';
          return PopupMenuItem<int>(
            value: n,
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFEAF1F8) : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? const Color(0xFF1B263B)
                          : const Color(0xFF334155),
                    ),
                  ),
                  if (isSelected)
                    const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: Color(0xFF1B263B),
                    ),
                ],
              ),
            ),
          );
        }).toList();
      },
      child: Container(
        height: 26,
        constraints: const BoxConstraints(minWidth: 32),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFF22284F), width: 1.0),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          displayPerPage == 0 ? AppStrings.all : '$displayPerPage',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 10.5,
            color: Color(0xFF1B263B),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterCard(AsyncValue<List<Sport>> sportsAsync) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withOpacity(0.18),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(10, 5, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top 5 horizontal columns with clean side navigation
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_canScrollLeft)
                Padding(
                  padding: const EdgeInsets.only(right: 1),
                  child: _buildScrollArrowButton(
                    isRight: false,
                    onTap: () => _scrollFilter(false),
                  ),
                ),

              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    _onFilterScroll();
                    return false;
                  },
                  child: SingleChildScrollView(
                    controller: _filterScrollController,
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // 1. Filter Section
                          _buildFilterHeaderColumn(
                            title: 'Filter',
                            child: _buildThemedDropdown(
                              value: _filterOptions.contains(_filterType) ? _filterType : 'Sport',
                              items: _filterOptions,
                              onChanged: (val) {
                                setState(() {
                                  _filterType = val;
                                  _filterInputController.clear();
                                });
                                _applyActiveFilter('');
                              },
                            ),
                          ),

                          _buildColumnDivider(),

                          // 2. Date Range Section
                          _buildFilterHeaderColumn(
                            title: 'Date Range',
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildDateTriggerBox(
                                  date: _fromDate,
                                  placeholder: 'Start Date',
                                  onTap: () => _pickDate(true),
                                ),
                                const SizedBox(width: 5),
                                _buildDateTriggerBox(
                                  date: _toDate,
                                  placeholder: 'End Date',
                                  onTap: () => _pickDate(false),
                                ),
                              ],
                            ),
                          ),

                          _buildColumnDivider(),

                          // 3. Time Section
                          _buildFilterHeaderColumn(
                            title: 'Time',
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildTimeTriggerBox(
                                  time: _fromTime,
                                  placeholder: 'HH:MM',
                                  onTap: () => _pickTime(true),
                                ),
                                const SizedBox(width: 5),
                                _buildTimeTriggerBox(
                                  time: _toTime,
                                  placeholder: 'HH:MM',
                                  onTap: () => _pickTime(false),
                                ),
                              ],
                            ),
                          ),

                          _buildColumnDivider(),

                          // 4. Days Section
                          _buildFilterHeaderColumn(
                            title: 'Days',
                            child: _buildThemedDropdown(
                              value: _selectedDays,
                              items: _daysOptions,
                              labelBuilder: _capitalize,
                              onChanged: (val) {
                                setState(() => _selectedDays = val);
                                _applyActiveFilter();
                              },
                            ),
                          ),

                          _buildColumnDivider(),

                          // 5. Status Section
                          _buildFilterHeaderColumn(
                            title: 'Status',
                            child: _buildThemedDropdown(
                              value: _selectedStatus,
                              items: _statusOptions,
                              labelBuilder: _capitalize,
                              onChanged: (val) {
                                setState(() => _selectedStatus = val);
                                _applyActiveFilter();
                              },
                            ),
                          ),

                          if (_hasActiveFilters) ...[
                            _buildColumnDivider(),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const Visibility(
                                  visible: false,
                                  maintainSize: true,
                                  maintainAnimation: true,
                                  maintainState: true,
                                  child: Text(
                                    'Filter',
                                    style: TextStyle(
                                      fontFamily: 'Montserrat',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Tooltip(
                                  message: 'Clear Filters',
                                  child: InkWell(
                                    onTap: _clearAllFilters,
                                    borderRadius: BorderRadius.circular(6),
                                    child: Container(
                                      height: 28,
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: Colors.white.withOpacity(0.4),
                                          width: 0.8,
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.refresh_rounded, size: 15, color: Colors.white),
                                          SizedBox(width: 4),
                                          Text(
                                            'Reset',
                                            style: TextStyle(
                                              fontFamily: 'Montserrat',
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              if (_canScrollRight)
                Padding(
                  padding: const EdgeInsets.only(left: 1),
                  child: _buildScrollArrowButton(
                    isRight: true,
                    onTap: () => _scrollFilter(true),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 10),

          // Bottom input row: Enter Sport Name / Filter Value
          Container(
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFCBD5E1), width: 0.8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  size: 16,
                  color: Color(0xFF64748B),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      inputDecorationTheme: const InputDecorationTheme(
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                      ),
                    ),
                    child: TextField(
                      controller: _filterInputController,
                      onChanged: _onFilterInputChanged,
                      textCapitalization: TextCapitalization.words,
                      onSubmitted: (value) {
                        final capitalized = _capitalize(value.trim());
                        if (_filterInputController.text != capitalized) {
                          _filterInputController.value = TextEditingValue(
                            text: capitalized,
                            selection: TextSelection.collapsed(offset: capitalized.length),
                          );
                        }
                        _applyActiveFilter(capitalized);
                      },
                      textAlignVertical: TextAlignVertical.center,
                      cursorColor: const Color(0xFF22284F),
                      cursorHeight: 14,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 11,
                        color: Color(0xFF1E293B),
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 6),
                        hintText: _getFilterInputHint(),
                        hintStyle: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 11,
                          color: Color(0xFF94A3B8),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ),
                if (_filterInputController.text.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _filterInputController.clear();
                      _applyActiveFilter('');
                    },
                    child: const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Icon(Icons.close_rounded, size: 15, color: Color(0xFF64748B)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterHeaderColumn({required String title, required Widget child}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 4),
        child,
      ],
    );
  }

  Widget _buildColumnDivider() {
    return Container(
      width: 1,
      height: 38,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: Colors.white.withOpacity(0.2),
    );
  }

  Widget _buildScrollArrowButton({
    required bool isRight,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 14,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Invisible title spacer matching exact column title height & font metrics
          const SizedBox(
            width: 14,
            child: Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Text(
                'Filter',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              width: 14,
              height: 28,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.center,
              child: Icon(
                isRight ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
                size: 14,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToClubDetails(
    BuildContext context,
    ClubItem club, {
    bool scrollToCoaches = false,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ClubDetailScreen(
          clubId: club.id,
          shareUrl: club.shareUrl,
          discountText: club.discountValue,
          scrollToCoaches: scrollToCoaches,
        ),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontWeight: FontWeight.w500,
              fontSize: 13,
              color: Colors.white,
            ),
          ),
          backgroundColor: const Color(0xFF1E2843),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1F2937),
            ),
          ),
        ),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF6B7280),
          ),
        ),
      ],
    );
  }
}

class FilterBottomSheetContainer extends StatelessWidget {
  const FilterBottomSheetContainer({
    super.key,
    required this.child,
    required this.scrollController,
  });

  final Widget child;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        child: Column(
          children: [
            Container(
              width: 46,
              height: 5,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class EmptyClubState extends StatelessWidget {
  const EmptyClubState({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.sports_soccer, size: 54, color: Color(0xFF9CA3AF)),
          SizedBox(height: 12),
          Text(
            AppStrings.noClubsFoundSimple,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
          SizedBox(height: 6),
          Text(
            AppStrings.tryChangingSearchOrFilter,
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF6B7280)),
          ),
        ],
      ),
    );
  }
}

class MobileClubFilterSection extends StatelessWidget {
  final List<String> sports;
  final String? selectedSport;
  final String? selectedDays;
  final String? selectedStatus;

  final DateTime? fromDate;
  final DateTime? toDate;
  final TimeOfDay? fromTime;
  final TimeOfDay? toTime;

  final ValueChanged<String?> onSportChanged;
  final ValueChanged<String?> onDaysChanged;
  final ValueChanged<String?> onStatusChanged;

  final Function(bool isFrom, DateTime date) onDateSelected;
  final Function(bool isFrom, TimeOfDay time) onTimeSelected;

  final VoidCallback onApplyFilter;
  final VoidCallback onClearFilter;

  const MobileClubFilterSection({
    super.key,
    required this.sports,
    required this.selectedSport,
    required this.selectedDays,
    required this.selectedStatus,
    required this.fromDate,
    required this.toDate,
    required this.fromTime,
    required this.toTime,
    required this.onSportChanged,
    required this.onDaysChanged,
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
            label: 'Sport',
            value: selectedSport,
            hintText: 'Sport',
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
            value: selectedDays,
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
            onChanged: onDaysChanged,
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
