import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import '../../auth/providers/auth_provider.dart';
import '../../auth/screens/auth_shell/auth_shell.dart';
import '../../bookings/providers/sports_provider.dart';
import '../../bookings/screens/selected_club_booking_screen.dart';
import '../../clubs/models/club_address.dart';
import '../../common/models/club_item.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/auth_utils.dart';
import '../../dashboard/widgets/dashboard_main_widget.dart';
import '../../role_specific/common/role_router.dart';
import '../../shared/navigation/role_navigation_manager.dart';
import '../../shared/screens/notification_page.dart';
import '../../shared/widgets/club_card_shimmer.dart';
import '../../shared/widgets/location_banner_widget.dart';
import '../../shared/widgets/mobile_sport_selector.dart';
import '../../shared/widgets/nearest_clubs_map_widget.dart';
import '../../shared/widgets/role_sidebar.dart';
import '../models/landing_data_model.dart';
import '../providers/landing_provider.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/coaches_widgets.dart';
import '../widgets/equipments_categories_widget.dart';
import '../widgets/equipments_widgets.dart';
import '../widgets/nearest_club_widgets.dart';
import '../widgets/tournaments_widgets.dart';
import '../../core/widgets/loading_widget.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  final int initialCategoryIndex;

  const OnboardingScreen({super.key, this.initialCategoryIndex = 1});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with WidgetsBindingObserver {
  late final ScrollController _dateScrollController;
  late final ScrollController _timeScrollController;

  static final List<Map<String, dynamic>> _categories = [
    {'label': 'Home', 'icon': 'assets/images/home_icon.png'},
    {'label': 'Dashboard', 'icon': 'assets/images/dashboard_icon.png'},
    {'label': 'Clubs', 'icon': 'assets/images/clubs_img.png'},
    {'label': 'Coaches', 'icon': 'assets/images/coaches_img.png'},
    {'label': 'Tournaments', 'icon': 'assets/images/tournaments_img.png'},
    {'label': 'Equipment', 'icon': 'assets/images/equipments_img.png'},
  ];

  static final List<String> _times = [
    '17:00',
    '18:00',
    '19:00',
    '20:00',
    '21:00',
  ];

  void _scrollToSelectedDate(int index) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_dateScrollController.hasClients) {
        final double screenWidth = MediaQuery.of(context).size.width;
        final double targetOffset = (index * 70.0) - (screenWidth / 2) + 35.0;
        final double maxScroll = _dateScrollController.position.maxScrollExtent;
        final double minScroll = _dateScrollController.position.minScrollExtent;
        _dateScrollController.animateTo(
          targetOffset.clamp(minScroll, maxScroll),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  void _scrollToSelectedTime(int index) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_timeScrollController.hasClients) {
        final double screenWidth = MediaQuery.of(context).size.width;
        final double targetOffset = (index * 90.0) - (screenWidth / 2) + 45.0;
        final double maxScroll = _timeScrollController.position.maxScrollExtent;
        final double minScroll = _timeScrollController.position.minScrollExtent;
        _timeScrollController.animateTo(
          targetOffset.clamp(minScroll, maxScroll),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _dateScrollController = ScrollController();
    _timeScrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialCategoryIndex != 0) {
        ref.read(landingCategoryIndexProvider.notifier).state =
            widget.initialCategoryIndex;
      } else {
        ref.read(landingCategoryIndexProvider.notifier).state = null;
      }

      final initialIndex = ref.read(landingDateIndexProvider);
      if (initialIndex != null && _dateScrollController.hasClients) {
        final double screenWidth = MediaQuery.of(context).size.width;
        final double targetOffset =
            (initialIndex * 70.0) - (screenWidth / 2) + 35.0;
        final double maxScroll = _dateScrollController.position.maxScrollExtent;
        final double minScroll = _dateScrollController.position.minScrollExtent;
        _dateScrollController.jumpTo(targetOffset.clamp(minScroll, maxScroll));
      }

      final initialTime = ref.read(landingTimeProvider);
      if (initialTime != null) {
        final data = ref.read(landingDataProvider).value;
        final timeSlotsList = data?.timeSlots != null
            ? data!.timeSlots!.map((t) => t.startTime ?? '').toList()
            : _times;
        final index = timeSlotsList.indexOf(initialTime);
        if (index != -1 && _timeScrollController.hasClients) {
          final double screenWidth = MediaQuery.of(context).size.width;
          final double targetOffset = (index * 90.0) - (screenWidth / 2) + 45.0;
          final double maxScroll =
              _timeScrollController.position.maxScrollExtent;
          final double minScroll =
              _timeScrollController.position.minScrollExtent;
          _timeScrollController.jumpTo(
            targetOffset.clamp(minScroll, maxScroll),
          );
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant OnboardingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCategoryIndex != widget.initialCategoryIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(landingCategoryIndexProvider.notifier)
            .state = widget.initialCategoryIndex == 0
            ? null
            : widget.initialCategoryIndex;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dateScrollController.dispose();
    _timeScrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(locationStateProvider.notifier).checkAndRequestLocation();
    }
  }

  Widget _buildCategorySelection(int? selectedCategoryIndex) {
    return SizedBox(
      height: 90,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final isSelected =
              selectedCategoryIndex == index ||
              (selectedCategoryIndex == null && index == 0);
          return SizedBox(
            width: 120,
            child: GestureDetector(
              onTap: () {
                if (index == 0) {
                  ref.read(landingCategoryIndexProvider.notifier).state = null;
                } else if (index == 1) {
                  ref.read(landingCategoryIndexProvider.notifier).state = 1;
                } else {
                  if (selectedCategoryIndex == index) {
                    ref.read(landingCategoryIndexProvider.notifier).state =
                        null;
                  } else {
                    ref.read(landingCategoryIndexProvider.notifier).state =
                        index;
                  }
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.only(right: 12, top: 4, bottom: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.onboardingActiveNavy
                      : AppTheme.onboardingInactiveBlue,
                  borderRadius: BorderRadius.circular(10),
                  border: isSelected
                      ? null
                      : Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isSelected ? 0.12 : 0.03,
                      ),
                      blurRadius: isSelected ? 8 : 4,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      cat['icon'],
                      height: cat['label'] == 'Dashboard' ? 26 : 38,
                      fit: BoxFit.contain,
                    ),
                    cat['label'] == 'Dashboard'
                        ? const SizedBox(height: 10)
                        : const SizedBox(height: 4),
                    Text(
                      cat['label'] as String,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w600,
                        color: isSelected ? Colors.white : Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int?>(landingDateIndexProvider, (previous, next) {
      if (next != null) {
        _scrollToSelectedDate(next);
      }
    });

    ref.listen<DateTime>(landingBaseDateProvider, (previous, next) {
      final index = ref.read(landingDateIndexProvider);
      if (index != null) {
        _scrollToSelectedDate(index);
      }
    });

    ref.listen<String?>(landingTimeProvider, (previous, next) {
      if (next != null) {
        final data = ref.read(landingDataProvider).value;
        final timeSlotsList = data?.timeSlots != null
            ? data!.timeSlots!.map((t) => t.startTime ?? '').toList()
            : _times;
        final index = timeSlotsList.indexOf(next);
        if (index != -1) {
          _scrollToSelectedTime(index);
        }
      }
    });

    ref.listen<AsyncValue<LandingDataModel?>>(landingDataProvider, (
      previous,
      next,
    ) {
      if (next.hasValue && !next.isLoading) {
        final index = ref.read(landingDateIndexProvider);
        if (index != null) {
          _scrollToSelectedDate(index);
        }

        final selectedTimeVal = ref.read(landingTimeProvider);
        if (selectedTimeVal != null) {
          final timeSlotsList = next.value?.timeSlots != null
              ? next.value!.timeSlots!.map((t) => t.startTime ?? '').toList()
              : _times;
          final index = timeSlotsList.indexOf(selectedTimeVal);
          if (index != -1) {
            _scrollToSelectedTime(index);
          }
        }
      }
    });

    // 1. Handle Authentication
    final auth = ref.watch(authStateProvider);
    final bool isAuthenticated = auth.isAuthenticated;
    final userRole = auth.user?.role?.toUserRole() ?? UserRole.member;

    void goToLogin() {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const AuthShell()));
    }

    void goToLoginWithBack() {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const AuthShell()));
    }

    final screenHeight = MediaQuery.of(context).size.height;

    // 2. Read UI States
    final isClubsExpanded = ref.watch(isClubsExpandedProvider);
    final isRecommendedCoachesExpanded = ref.watch(
      isRecommendedCoachesExpandedProvider,
    );
    final isTrendingCoachesExpanded = ref.watch(
      isTrendingCoachesExpandedProvider,
    );
    final isTournamentsExpanded = ref.watch(isTournamentsExpandedProvider);
    final isEquipmentsExpanded = ref.watch(isEquipmentsExpandedProvider);
    final likedItems = ref.watch(likedItemsProvider);

    // 3. Read Filter States
    final selectedCategoryIndex = ref.watch(landingCategoryIndexProvider);
    final selectedSportIndex = ref.watch(landingSportIndexProvider);
    final selectedDateIndex = ref.watch(landingDateIndexProvider);
    final baseDate = ref.watch(landingBaseDateProvider);
    final selectedTime = ref.watch(landingTimeProvider);

    // 4. Read Async Data
    final locationAsync = ref.watch(landingLocationProvider);
    final locationState = ref.watch(locationStateProvider);
    final landingDataAsync = ref.watch(landingDataProvider);
    final sportsAsync = ref.watch(sportsProvider);

    ref.listen<AsyncValue<LandingDataModel?>>(landingDataProvider, (
      previous,
      next,
    ) {
      final data = next.value?.data;
      if (data != null && data.clubs != null) {
        final likedClubs = data.clubs!
            .where((c) => c.isFavourite == 1)
            .map((c) => 'club_${c.branchId}')
            .toList();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ref.read(likedItemsProvider.notifier).syncClubs(likedClubs);
        });
      }
    });

    final userLocation = locationAsync.value;
    final landingData = landingDataAsync.value;
    final isLoading = landingDataAsync.isLoading;

    Future<void> selectDateFromCalendar() async {
      final DateTime? picked = await showDatePicker(
        context: context,
        initialDate: baseDate,
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 365)),
      );
      if (picked != null) {
        ref.read(landingBaseDateProvider.notifier).state = picked;
        ref.read(landingDateIndexProvider.notifier).state = 0;
      }
    }

    void adjustBaseDate(int days) {
      final currentSelectedIndex = ref.read(landingDateIndexProvider) ?? 0;
      final currentSelectedDate = baseDate.add(
        Duration(days: currentSelectedIndex),
      );

      final nextDate = currentSelectedDate.add(Duration(days: days));
      final today = DateTime.now();
      final floorDate = DateTime(today.year, today.month, today.day);

      if (nextDate.isBefore(floorDate)) return;

      ref.read(landingBaseDateProvider.notifier).state = nextDate;
      ref.read(landingDateIndexProvider.notifier).state = 0;
    }

    void toggleLike(String key) async {
      if (key.startsWith('club_')) {
        final branchId = int.tryParse(key.replaceFirst('club_', ''));
        if (branchId != null) {
          AppLoader.show(context);
          try {
            await ref
                .read(favouriteClubControllerProvider)
                .toggleFavouriteClub(branchId);
          } finally {
            if (context.mounted) {
              AppLoader.hide(context);
            }
          }
          return;
        }
      }
      ref.read(likedItemsProvider.notifier).toggleLike(key);
    }

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(fontFamily: 'Poppins'),
      ),
      child: Scaffold(
        extendBody: true,
        drawer: isAuthenticated
            ? Drawer(
                elevation: 0,
                child: SafeArea(
                  child: RoleSidebar(
                    role: userRole,
                    selectedIndex: -1,
                    edgeToEdge: true,
                    onSelectIndex: (i) =>
                        RoleNavigationManager.navigateToScreen(
                          context,
                          userRole,
                          i,
                        ),
                    onProfileTap: () => RoleNavigationManager.navigateToProfile(
                      context,
                      userRole,
                    ),
                    onSignOut: () => AuthUtils.handleLogoutFromContext(context),
                  ),
                ),
              )
            : null,
        body: Stack(
          children: [
            // 1. Stadium background image on top
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: screenHeight * 0.28,
              child: Image.asset(
                'assets/images/landing_badminton_bg.jpg',
                fit: BoxFit.fitHeight,
              ),
            ),

            // Translucent dark overlay
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: screenHeight * 0.28,
              child: Container(color: Colors.black.withValues(alpha: 0.15)),
            ),

            Positioned(
              top: MediaQuery.of(context).padding.top,
              left: 45,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    'assets/images/logo_round.png',
                    height: 50,
                    width: 50,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 8),
                  Image.asset(
                    'assets/images/book_game_text.png',
                    height: 50,
                    fit: BoxFit.contain,
                  ),
                ],
              ),
            ),

            Positioned(
              top: MediaQuery.of(context).padding.top,
              right: 10,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () {
                      if (isAuthenticated) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                const NotificationPage(),
                          ),
                        );
                      } else {
                        goToLoginWithBack();
                      }
                    },
                    child: Image.asset(
                      'assets/images/notification_logo.png',
                      height: 30,
                      width: 30,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {},
                    child: Image.asset(
                      'assets/images/translation_logo.png',
                      height: 30,
                      width: 30,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      if (isAuthenticated) {
                        RoleNavigationManager.navigateToProfile(
                          context,
                          userRole,
                          closeDrawer: false,
                        );
                      } else {
                        goToLoginWithBack();
                      }
                    },
                    child: Image.asset(
                      'assets/images/profile_logo.png',
                      height: 30,
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
            ),

            // Floating Drawer Trigger (upper left, auth only)
            if (isAuthenticated)
              Positioned(
                top: MediaQuery.of(context).padding.top,
                left: 4,
                child: Builder(
                  builder: (ctx) => GestureDetector(
                    onTap: () => Scaffold.of(ctx).openDrawer(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.menu,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ),

            // Main Body Container
            Positioned(
              top: screenHeight * 0.22,
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                decoration: const BoxDecoration(
                  color: AppTheme.onboardingBackground,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(32),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 10,
                      offset: Offset(0, -5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(32),
                  ),
                  child: selectedCategoryIndex == 1
                      ? DashboardMainWidget(
                          categorySelection: _buildCategorySelection(
                            selectedCategoryIndex,
                          ),
                        )
                      : ListView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 24, 16, 120),
                          children: [
                            _buildCategorySelection(selectedCategoryIndex),
                            const SizedBox(height: 12),
                            if (selectedCategoryIndex != 1) ...[
                              if (selectedCategoryIndex == 2 ||
                                  selectedCategoryIndex == null) ...[
                                if (isLoading) ...[
                                  Container(
                                    height: 180,
                                    decoration: BoxDecoration(
                                      gradient:
                                          AppTheme.onboardingCardGradientSoft,
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.04,
                                          ),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(23),
                                      child: Shimmer.fromColors(
                                        baseColor: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                        highlightColor: Colors.white.withValues(
                                          alpha: 0.5,
                                        ),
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
                                  const SizedBox(height: 16),
                                ] else ...[
                                  if (locationState.status !=
                                          LocationStatus.granted &&
                                      locationState.status !=
                                          LocationStatus.loading) ...[
                                    const LocationBannerWidget(),
                                    const SizedBox(height: 16),
                                  ] else if (landingData?.data?.mapData !=
                                          null &&
                                      landingData!
                                          .data!
                                          .mapData!
                                          .isNotEmpty) ...[
                                    NearestClubsMapWidget(
                                      mapData: landingData.data!.mapData,
                                      userLatitude: userLocation?.latitude,
                                      userLongitude: userLocation?.longitude,
                                      onSelectClub: (club) {
                                        if (!isAuthenticated) {
                                          goToLogin();
                                        }
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                  ],
                                ],
                              ],

                              if (selectedCategoryIndex != 3 &&
                                  selectedCategoryIndex != 5) ...[
                                // Sport Selector
                                MobileSportSelector(
                                  key: const ValueKey(
                                    'sport_selector_container',
                                  ),
                                  sports:
                                      sportsAsync.value
                                          ?.map((s) => s.sportsName)
                                          .toList() ??
                                      const [],
                                  selectedSport:
                                      (selectedSportIndex != null &&
                                          sportsAsync.value != null &&
                                          selectedSportIndex <
                                              sportsAsync.value!.length)
                                      ? sportsAsync
                                            .value![selectedSportIndex]
                                            .sportsName
                                      : '',
                                  horizontalPadding: 0,
                                  verticalPadding: 0,
                                  onSportSelected: (sportName) {
                                    final list = sportsAsync.value ?? [];
                                    final index = list.indexWhere(
                                      (s) => s.sportsName == sportName,
                                    );
                                    if (index != -1) {
                                      if (selectedSportIndex == index) {
                                        ref
                                                .read(
                                                  landingSportIndexProvider
                                                      .notifier,
                                                )
                                                .state =
                                            null;
                                      } else {
                                        ref
                                                .read(
                                                  landingSportIndexProvider
                                                      .notifier,
                                                )
                                                .state =
                                            index;
                                      }
                                    }
                                  },
                                ),
                                const SizedBox(height: 28),

                                // Picker Header
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    const Text(
                                      'PICK A DATE',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          GestureDetector(
                                            onTap: () => adjustBaseDate(-1),
                                            child: Container(
                                              padding: const EdgeInsets.all(2),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE2E8F0),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: const Icon(
                                                Icons.chevron_left_rounded,
                                                size: 18,
                                                color: Colors.black,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.center,
                                              child: Text(
                                                DateFormat(
                                                  'MMMM yyyy',
                                                ).format(baseDate),
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.black87,
                                                ),
                                                maxLines: 1,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          GestureDetector(
                                            onTap: () => adjustBaseDate(1),
                                            child: Container(
                                              padding: const EdgeInsets.all(2),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE2E8F0),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: const Icon(
                                                Icons.chevron_right_rounded,
                                                size: 18,
                                                color: Colors.black,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          GestureDetector(
                                            onTap: selectDateFromCalendar,
                                            child: Image.asset(
                                              'assets/images/calendar_logo.png',
                                              height: 24,
                                              width: 24,
                                              fit: BoxFit.contain,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),

                                // Date Selection Cards
                                SizedBox(
                                  key: const ValueKey(
                                    'date_selection_cards_container',
                                  ),
                                  height: 70,
                                  child: ListView.builder(
                                    key: const PageStorageKey(
                                      'date_selection_cards_list',
                                    ),
                                    controller: _dateScrollController,
                                    scrollDirection: Axis.horizontal,
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: 7,
                                    itemBuilder: (context, index) {
                                      final itemDate = baseDate.add(
                                        Duration(days: index),
                                      );
                                      final isSelected =
                                          selectedDateIndex == index;
                                      final isToday = DateUtils.isSameDay(
                                        itemDate,
                                        DateTime.now(),
                                      );
                                      final String dayLabel = isToday
                                          ? 'TODAY'
                                          : DateFormat(
                                              'EEE',
                                            ).format(itemDate).toUpperCase();
                                      final String dayNum = DateFormat(
                                        'd',
                                      ).format(itemDate);

                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          right: 10.0,
                                        ),
                                        child: GestureDetector(
                                          onTap: () {
                                            if (selectedDateIndex == index) {
                                              ref
                                                      .read(
                                                        landingDateIndexProvider
                                                            .notifier,
                                                      )
                                                      .state =
                                                  null;
                                            } else {
                                              ref
                                                      .read(
                                                        landingDateIndexProvider
                                                            .notifier,
                                                      )
                                                      .state =
                                                  index;
                                            }
                                          },
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 150,
                                            ),
                                            width: 60,
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? AppTheme
                                                        .onboardingActiveNavy
                                                  : AppTheme
                                                        .onboardingInactiveBlue,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: isSelected
                                                  ? null
                                                  : Border.all(
                                                      color: Colors.white,
                                                      width: 1.5,
                                                    ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(
                                                        alpha: isSelected
                                                            ? 0.15
                                                            : 0.02,
                                                      ),
                                                  blurRadius: isSelected
                                                      ? 8
                                                      : 4,
                                                  offset: const Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  dayLabel,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: isSelected
                                                        ? Colors.white
                                                        : AppTheme
                                                              .onboardingTextPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  dayNum,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w500,
                                                    color: isSelected
                                                        ? Colors.white
                                                        : AppTheme
                                                              .onboardingTextPrimary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 15),

                                // Time Slots
                                SizedBox(
                                  height: 30,
                                  child: ListView.builder(
                                    key: const PageStorageKey(
                                      'time_slots_list',
                                    ),
                                    controller: _timeScrollController,
                                    scrollDirection: Axis.horizontal,
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: landingData?.timeSlots != null
                                        ? landingData!.timeSlots!.length
                                        : _times.length,
                                    itemBuilder: (context, index) {
                                      final String timeStr =
                                          landingData?.timeSlots != null
                                          ? (landingData!
                                                    .timeSlots![index]
                                                    .startTime ??
                                                '')
                                          : _times[index];
                                      final isSelected =
                                          selectedTime == timeStr;
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          right: 12.0,
                                        ),
                                        child: GestureDetector(
                                          onTap: () {
                                            if (selectedTime == timeStr) {
                                              ref
                                                      .read(
                                                        landingTimeProvider
                                                            .notifier,
                                                      )
                                                      .state =
                                                  null;
                                            } else {
                                              ref
                                                      .read(
                                                        landingTimeProvider
                                                            .notifier,
                                                      )
                                                      .state =
                                                  timeStr;
                                              _scrollToSelectedTime(index);
                                            }
                                          },
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 150,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? AppTheme
                                                        .onboardingActiveNavy
                                                  : AppTheme
                                                        .onboardingInactiveBlue,
                                              borderRadius:
                                                  BorderRadius.circular(22),
                                              border: isSelected
                                                  ? null
                                                  : Border.all(
                                                      color: Colors.white,
                                                      width: 1.5,
                                                    ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(
                                                        alpha: isSelected
                                                            ? 0.12
                                                            : 0.02,
                                                      ),
                                                  blurRadius: 4,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  timeStr,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: isSelected
                                                        ? FontWeight.bold
                                                        : FontWeight.w600,
                                                    color: isSelected
                                                        ? Colors.white
                                                        : Colors.black87,
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Icon(
                                                  Icons
                                                      .notifications_none_rounded,
                                                  size: 18,
                                                  color: isSelected
                                                      ? Colors.white
                                                      : Colors.black87,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 20),
                              ],

                              if (selectedCategoryIndex != 1) ...[
                                // Render Sections Dynamically
                                if (selectedCategoryIndex == 2 ||
                                    selectedCategoryIndex == null) ...[
                                  _buildSectionHeader(
                                    isAuthenticated ? 'CLUBS' : 'NEAREST',
                                    showSeeAll:
                                        !isLoading &&
                                        landingData?.data?.clubs != null &&
                                        landingData!.data!.clubs!.isNotEmpty,
                                    isExpanded: isClubsExpanded,
                                    onTapSeeAll: () =>
                                        ref
                                                .read(
                                                  isClubsExpandedProvider
                                                      .notifier,
                                                )
                                                .state =
                                            !isClubsExpanded,
                                  ),
                                  const SizedBox(height: 12),
                                  if (isLoading)
                                    const Column(
                                      children: [
                                        ClubCardShimmer(),
                                        SizedBox(height: 12),
                                        ClubCardShimmer(),
                                        SizedBox(height: 12),
                                        ClubCardShimmer(),
                                      ],
                                    )
                                  else if (landingData?.data?.clubs == null ||
                                      landingData!.data!.clubs!.isEmpty)
                                    _buildEmptyState(
                                      'No nearest clubs found for this selection.',
                                      icon: Icons.location_off_rounded,
                                    )
                                  else
                                    NearestClubWidgets(
                                      clubs: isClubsExpanded
                                          ? landingData.data!.clubs
                                          : landingData.data!.clubs!
                                                .take(3)
                                                .toList(),
                                      mapData: landingData.data!.mapData,
                                      likedItems: likedItems,
                                      onLikeToggle: toggleLike,
                                      isAuthenticated: isAuthenticated,
                                      onBookNowTap: (club) {
                                        if (!isAuthenticated) {
                                          goToLogin();
                                          return;
                                        }

                                        if (selectedSportIndex == null) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: const Row(
                                                children: [
                                                  Icon(
                                                    Icons.info_outline,
                                                    color: Colors.white,
                                                  ),
                                                  SizedBox(width: 8),
                                                  Text(
                                                    'Please select the sport type first',
                                                    style: TextStyle(
                                                      fontFamily: 'Poppins',
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              backgroundColor: const Color(
                                                0xFF2C8052,
                                              ),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                            ),
                                          );
                                          return;
                                        }

                                        final sportsList =
                                            sportsAsync.value ?? [];
                                        if (selectedSportIndex! >=
                                            sportsList.length)
                                          return;
                                        final sportObj =
                                            sportsList[selectedSportIndex!];

                                        final clubItem = ClubItem(
                                          id: club.branchId ?? 0,
                                          userId: club.address?.userId ?? 0,
                                          clubName: club.clubName ?? '',
                                          clubParentId: 0,
                                          noOfUsers: 0,
                                          sportsNames: club.sportsNames ?? [],
                                          branches: 1,
                                          noOfCoaches: 0,
                                          noOfCourts: 0,
                                          isDeleted: 0,
                                          isFavouriteRaw: club.isFavourite ?? 0,
                                          ratingValue: (club.rating ?? 0)
                                              .toDouble(),
                                          totalReviews: 0,
                                          coachImageUrls: [],
                                          coachDetails: [],
                                          clubBranchImageUrl:
                                              club.clubBranchImageUrl,
                                          address: club.address != null
                                              ? ClubAddress(
                                                  city:
                                                      club.address!.city ?? '',
                                                  state:
                                                      club.address!.state ?? '',
                                                  country:
                                                      club.address!.country ??
                                                      '',
                                                  zipCode:
                                                      club.address!.zipCode ??
                                                      '',
                                                )
                                              : null,
                                        );

                                        final selectedDate = baseDate.add(
                                          Duration(
                                            days: selectedDateIndex ?? 0,
                                          ),
                                        );

                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                SelectedClubBookingScreen(
                                                  club: clubItem,
                                                  selectedSport: sportObj,
                                                  selectedDate: selectedDate,
                                                  distanceRange:
                                                      const RangeValues(0, 50),
                                                  bookingRequestData: {
                                                    'user_id':
                                                        auth.user?.id ?? 0,
                                                    'sport_id': sportObj.id,
                                                    'branch_id': clubItem.id,
                                                  },
                                                  role: userRole,
                                                ),
                                          ),
                                        );
                                      },
                                    ),
                                ],

                                if (selectedCategoryIndex == null) ...[
                                  const SizedBox(height: 20),
                                  _buildSectionHeader(
                                    'COACHES',
                                    showSeeAll:
                                        !isLoading &&
                                        landingData?.data?.coaches != null &&
                                        landingData!.data!.coaches!.isNotEmpty,
                                    isExpanded: isRecommendedCoachesExpanded,
                                    onTapSeeAll: () =>
                                        ref
                                                .read(
                                                  isRecommendedCoachesExpandedProvider
                                                      .notifier,
                                                )
                                                .state =
                                            !isRecommendedCoachesExpanded,
                                  ),
                                  const SizedBox(height: 12),
                                  if (isLoading)
                                    SizedBox(
                                      height: 280,
                                      child: ListView.builder(
                                        scrollDirection: Axis.horizontal,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount: 3,
                                        itemBuilder: (context, index) =>
                                            const Padding(
                                              padding: EdgeInsets.all(8),
                                              child: CoachCardShimmer(),
                                            ),
                                      ),
                                    )
                                  else if (landingData?.data?.coaches == null ||
                                      landingData!.data!.coaches!.isEmpty)
                                    _buildEmptyState(
                                      'No coaches found.',
                                      icon: Icons.people_outline_rounded,
                                    )
                                  else
                                    CoachesWidgets(
                                      coaches: isRecommendedCoachesExpanded
                                          ? landingData!.data!.coaches
                                          : landingData!.data!.coaches!
                                                .take(3)
                                                .toList(),
                                      isAuthenticated: isAuthenticated,
                                      onGoToLogin: goToLogin,
                                    ),
                                ],

                                if (selectedCategoryIndex == 3) ...[
                                  const SizedBox(height: 20),
                                  _buildSectionHeader(
                                    'TRENDING COACHES',
                                    showSeeAll:
                                        !isLoading &&
                                        landingData?.data?.trendingCoaches !=
                                            null &&
                                        landingData!
                                            .data!
                                            .trendingCoaches!
                                            .isNotEmpty,
                                    isExpanded: isTrendingCoachesExpanded,
                                    onTapSeeAll: () =>
                                        ref
                                                .read(
                                                  isTrendingCoachesExpandedProvider
                                                      .notifier,
                                                )
                                                .state =
                                            !isTrendingCoachesExpanded,
                                  ),
                                  const SizedBox(height: 12),
                                  if (isLoading)
                                    SizedBox(
                                      height: 280,
                                      child: ListView.builder(
                                        scrollDirection: Axis.horizontal,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount: 3,
                                        itemBuilder: (context, index) =>
                                            const Padding(
                                              padding: EdgeInsets.all(8),
                                              child: CoachCardShimmer(),
                                            ),
                                      ),
                                    )
                                  else if (landingData?.data?.trendingCoaches ==
                                          null ||
                                      landingData!
                                          .data!
                                          .trendingCoaches!
                                          .isEmpty)
                                    _buildEmptyState(
                                      'No trending coaches found.',
                                      icon: Icons.people_outline_rounded,
                                    )
                                  else
                                    CoachesWidgets(
                                      coaches: isTrendingCoachesExpanded
                                          ? landingData!.data!.trendingCoaches
                                          : landingData!.data!.trendingCoaches!
                                                .take(3)
                                                .toList(),
                                      isAuthenticated: isAuthenticated,
                                      onGoToLogin: goToLogin,
                                    ),
                                  const SizedBox(height: 20),
                                  _buildSectionHeader(
                                    'RECOMMENDED COACHES',
                                    showSeeAll:
                                        !isLoading &&
                                        landingData?.data?.recommendedCoaches !=
                                            null &&
                                        landingData!
                                            .data!
                                            .recommendedCoaches!
                                            .isNotEmpty,
                                    isExpanded: isRecommendedCoachesExpanded,
                                    onTapSeeAll: () =>
                                        ref
                                                .read(
                                                  isRecommendedCoachesExpandedProvider
                                                      .notifier,
                                                )
                                                .state =
                                            !isRecommendedCoachesExpanded,
                                  ),
                                  const SizedBox(height: 12),
                                  if (isLoading)
                                    SizedBox(
                                      height: 280,
                                      child: ListView.builder(
                                        scrollDirection: Axis.horizontal,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount: 3,
                                        itemBuilder: (context, index) =>
                                            const Padding(
                                              padding: EdgeInsets.all(8),
                                              child: CoachCardShimmer(),
                                            ),
                                      ),
                                    )
                                  else if (landingData
                                              ?.data
                                              ?.recommendedCoaches ==
                                          null ||
                                      landingData!
                                          .data!
                                          .recommendedCoaches!
                                          .isEmpty)
                                    _buildEmptyState(
                                      'No recommended coaches found.',
                                      icon: Icons.people_outline_rounded,
                                    )
                                  else
                                    CoachesWidgets(
                                      coaches: isRecommendedCoachesExpanded
                                          ? landingData!
                                                .data!
                                                .recommendedCoaches
                                          : landingData!
                                                .data!
                                                .recommendedCoaches!
                                                .take(3)
                                                .toList(),
                                      isAuthenticated: isAuthenticated,
                                      onGoToLogin: goToLogin,
                                    ),
                                ],

                                if (selectedCategoryIndex == 4 ||
                                    selectedCategoryIndex == null) ...[
                                  const SizedBox(height: 20),
                                  _buildSectionHeader(
                                    'EVENTS & TOURNAMENTS',
                                    showSeeAll:
                                        !isLoading &&
                                        landingData?.data?.events != null &&
                                        landingData!.data!.events!.isNotEmpty,
                                    isExpanded: isTournamentsExpanded,
                                    onTapSeeAll: () =>
                                        ref
                                                .read(
                                                  isTournamentsExpandedProvider
                                                      .notifier,
                                                )
                                                .state =
                                            !isTournamentsExpanded,
                                  ),
                                  const SizedBox(height: 12),
                                  if (isLoading)
                                    const Column(
                                      children: [
                                        TournamentCardShimmer(),
                                        SizedBox(height: 12),
                                        TournamentCardShimmer(),
                                        SizedBox(height: 12),
                                        TournamentCardShimmer(),
                                      ],
                                    )
                                  else if (landingData?.data?.events == null ||
                                      landingData!.data!.events!.isEmpty)
                                    _buildEmptyState(
                                      'No events found for this selection.',
                                      icon: Icons.event_busy_rounded,
                                    )
                                  else
                                    TournamentsWidgets(
                                      events: isTournamentsExpanded
                                          ? landingData.data!.events
                                          : landingData.data!.events!
                                                .take(3)
                                                .toList(),
                                      onSubscribeTap: () {
                                        if (!isAuthenticated) {
                                          goToLogin();
                                        }
                                      },
                                    ),
                                ],

                                if (selectedCategoryIndex == 5 ||
                                    selectedCategoryIndex == null) ...[
                                  const SizedBox(height: 20),
                                  _buildSectionHeader(
                                    'FLASH SALE',
                                    showSeeAll: true,
                                    isExpanded: isEquipmentsExpanded,
                                    onTapSeeAll: () =>
                                        ref
                                                .read(
                                                  isEquipmentsExpandedProvider
                                                      .notifier,
                                                )
                                                .state =
                                            !isEquipmentsExpanded,
                                  ),
                                  const SizedBox(height: 12),
                                  EquipmentsWidgets(
                                    likedItems: likedItems,
                                    isExpanded: isEquipmentsExpanded,
                                  ),
                                  const SizedBox(height: 20),
                                  _buildSectionHeader(
                                    'CATEGORIES',
                                    showSeeAll: false,
                                  ),
                                  const SizedBox(height: 12),
                                  EquipmentsCategoriesWidget(
                                    likedItems: likedItems,
                                  ),
                                ],
                              ],
                            ],
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF30BE4C)),
            ),
            const SizedBox(height: 12),
            Text(
              'Loading latest schedules...',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    String message, {
    IconData icon = Icons.inbox_rounded,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36.0, horizontal: 24.0),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF30BE4C).withValues(alpha: 0.15),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF30BE4C).withValues(alpha: 0.15),
                  const Color(0xFF2C8052).withValues(alpha: 0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: const Color(0xFF2C8052), size: 36),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF475569),
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    String title, {
    bool showSeeAll = true,
    bool isExpanded = false,
    VoidCallback? onTapSeeAll,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w500,
            color: Colors.black,
            letterSpacing: -0.2,
          ),
        ),
        if (showSeeAll)
          GestureDetector(
            onTap: onTapSeeAll,
            child: Text(
              isExpanded ? 'See Less' : 'See All',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
      ],
    );
  }
}

class CoachCardShimmer extends StatelessWidget {
  const CoachCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 156,
      decoration: BoxDecoration(
        gradient: AppTheme.onboardingCardGradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Shimmer.fromColors(
            baseColor: const Color(0xFFE2E8F0),
            highlightColor: const Color(0xFFF8FAFF),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Image Placeholder
                Container(
                  height: 110,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                const SizedBox(height: 8),
                // Texts Placeholders
                Container(
                  width: 80,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 50,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 120,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 90,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TournamentCardShimmer extends StatelessWidget {
  const TournamentCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.onboardingCardGradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Shimmer.fromColors(
            baseColor: const Color(0xFFE2E8F0),
            highlightColor: const Color(0xFFF8FAFF),
            child: Row(
              children: [
                // Image Left Placeholder
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                const SizedBox(width: 14),
                // Details Right Placeholder
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 110,
                            height: 14,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          Container(
                            width: 65,
                            height: 20,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 80,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            width: 60,
                            height: 12,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 90,
                            height: 12,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 80,
                            height: 10,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          Container(
                            width: 50,
                            height: 16,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
