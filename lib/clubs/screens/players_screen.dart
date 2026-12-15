import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/core/images/images.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/circular_back_button.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';

import '../models/club_players_response.dart';
import '../providers/club_players_provider.dart';

class PlayersScreen extends ConsumerStatefulWidget {
  final int clubId;
  final String? clubName;
  final String type;

  const PlayersScreen({
    super.key,
    required this.clubId,
    this.clubName,
    this.type = 'branch',
  });

  @override
  ConsumerState<PlayersScreen> createState() => _PlayersScreenState();
}

class _PlayersScreenState extends ConsumerState<PlayersScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameFilterController = TextEditingController();
  final TextEditingController _ageFilterController = TextEditingController();
  final TextEditingController _skillFilterController = TextEditingController();
  final ScrollController _filterScrollController = ScrollController();

  String _selectedPreferredTime = '';
  TimeOfDay? selectedTime;

  bool? _nameSortAsc;
  bool? _ageSortAsc;
  bool? _skillSortAsc;

  bool _canScrollLeft = false;
  bool _canScrollRight = true;

  int _currentPage = 1;
  static const int _pageSize = 10;
  Timer? _debounceTimer;

  int get _effectiveClubId => widget.clubId;

  @override
  void initState() {
    super.initState();
    _filterScrollController.addListener(_onFilterScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkScroll();
        ref.read(clubPlayersParamsProvider.notifier).state = {
          'page': 1,
          'perPage': _pageSize,
          'playerName': '',
          'age': '',
          'skillLevel': '',
          'preferredName': '',
          'preferredTime': '',
          'sortBy': null,
          'sortOrder': null,
          'type': widget.type,
        };
      }
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _filterScrollController.removeListener(_onFilterScroll);
    _filterScrollController.dispose();
    _searchController.dispose();
    _nameFilterController.dispose();
    _ageFilterController.dispose();
    _skillFilterController.dispose();
    super.dispose();
  }

  void _onFilterScroll() {
    if (!_filterScrollController.hasClients) return;
    final maxScroll = _filterScrollController.position.maxScrollExtent;
    final currentScroll = _filterScrollController.offset;
    final canLeft = currentScroll > 5;
    final canRight = currentScroll < (maxScroll - 5);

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
    final target = forward
        ? (_filterScrollController.offset + 140)
        : (_filterScrollController.offset - 140);
    _filterScrollController.animateTo(
      target.clamp(0.0, _filterScrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  void _onSearchOrFilterChanged() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        setState(() {
          _currentPage = 1;
        });
        _applyApiFilters();
      }
    });
  }

  void _applyApiFilters() {
    final search = _searchController.text.trim();
    final nameSearch = _nameFilterController.text.trim();
    final finalName = nameSearch.isNotEmpty ? nameSearch : search;

    String? sortBy;
    String? sortOrder;

    if (_ageSortAsc != null) {
      sortBy = 'age';
      sortOrder = _ageSortAsc! ? 'asc' : 'desc';
    } else if (_nameSortAsc != null) {
      sortBy = 'player_name';
      sortOrder = _nameSortAsc! ? 'asc' : 'desc';
    } else if (_skillSortAsc != null) {
      sortBy = 'skill_level';
      sortOrder = _skillSortAsc! ? 'asc' : 'desc';
    }

    ref.read(clubPlayersParamsProvider.notifier).state = {
      'page': _currentPage,
      'perPage': _pageSize,
      'playerName': finalName,
      'age': _ageFilterController.text.trim(),
      'skillLevel': _skillFilterController.text.trim(),
      'preferredName': _selectedPreferredTime,
      'preferredTime': ref.read(preferredTimeProvider.notifier).state ?? '',
      'sortBy': sortBy,
      'sortOrder': sortOrder,
      'type': widget.type,
    };
    print(ref.read(clubPlayersParamsProvider.notifier).state);
  }

  void _resetAllFilters() {
    ref.read(preferredTimeProvider.notifier).state = null;
    setState(() {
      _searchController.clear();
      _nameFilterController.clear();
      _ageFilterController.clear();
      _skillFilterController.clear();
      _selectedPreferredTime = '';
      _nameSortAsc = null;
      _ageSortAsc = null;
      _skillSortAsc = null;
      _currentPage = 1;
    });
    _applyApiFilters();
  }

  bool get _hasActiveFilters =>
      _searchController.text.trim().isNotEmpty ||
      _nameFilterController.text.trim().isNotEmpty ||
      _ageFilterController.text.trim().isNotEmpty ||
      _skillFilterController.text.trim().isNotEmpty ||
      (ref.read(preferredTimeProvider) != null &&
          ref.read(preferredTimeProvider)!.isNotEmpty) ||
      _nameSortAsc != null ||
      _ageSortAsc != null ||
      _skillSortAsc != null;

  List<ClubPlayerModel> _filterPlayersByPreferredTime(List<ClubPlayerModel> list) {
    if (_selectedPreferredTime.isEmpty ||
        _selectedPreferredTime == 'select' ||
        _selectedPreferredTime == 'All') {
      return list;
    }
    final target = _selectedPreferredTime.toLowerCase().trim();
    return list;
    //     .where((p) {
    //   final avail = (p.availability ?? '').toLowerCase();
    //   if (avail.isEmpty) return false;
    //   if (target == 'weekdays') {
    //     return avail.contains('monday') ||
    //         avail.contains('tuesday') ||
    //         avail.contains('wednesday') ||
    //         avail.contains('thursday') ||
    //         avail.contains('friday') ||
    //         avail.contains('weekday');
    //   } else if (target == 'weekends') {
    //     return avail.contains('saturday') ||
    //         avail.contains('sunday') ||
    //         avail.contains('weekend');
    //   } else if (target == 'all days') {
    //     return true;
    //   }
    //   return avail.contains(target);
    // }).toList();
  }

  void _showCollaborationInstructionsDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      animationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 800),
        reverseDuration: Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),

      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Dialog Header
                    Row(
                      children: [
                        Transform.rotate(
                          angle: -0.5,
                          child: const Icon(
                            Icons.push_pin,
                            color: Color(0xFF22284F),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 8),

                        const Expanded(
                          child: Text(
                            'Instructions For Collaboration',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ),

                        // Close Dialog
                        IconButton(
                          onPressed: () {
                            Navigator.pop(dialogContext);
                          },
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minHeight: 32, minWidth: 32),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Collaboration Instructions
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF4A4A4A),
                          height: 1.5,
                        ),
                        children: [
                          TextSpan(text: 'You can '),
                          TextSpan(
                            text: 'Invite Or Collaborate',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          TextSpan(text: ' with other players only '),
                          TextSpan(
                            text: 'Through Your Booking Page.',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF007DFE),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 8),

                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF4A4A4A),
                          height: 1.5,
                        ),
                        children: [
                          TextSpan(text: 'Visit your '),
                          TextSpan(
                            text: 'Booking Page',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          TextSpan(
                            text: ' to manage invitations and check availability.',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Booking Page Navigation
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () {
                        final authState = ref.read(authStateProvider);

                        final currentRole =
                            authState.user?.role?.toUserRole() ?? UserRole.member;

                        // Close the dialog.
                        Navigator.of(dialogContext).pop();

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                RoleNavigationManager.getBookingsScreen(currentRole),
                          ),
                        );
                      },
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Go to Booking Page',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF007DFE),
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: Color(0xFF007DFE),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final currentRole = authState.user?.role?.toUserRole() ?? UserRole.member;
    final asyncPlayers = ref.watch(clubPlayersProvider(_effectiveClubId));

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFEFF6FF), // Light blue background
      drawer: Drawer(
        elevation: 0,
        child: SafeArea(
          child: RoleSidebar(
            role: currentRole,
            selectedIndex: -1,
            edgeToEdge: true,
            onSelectIndex: (index) =>
                RoleNavigationManager.navigateToScreen(context, currentRole, index),
            onProfileTap: () =>
                RoleNavigationManager.navigateToProfile(context, currentRole),
            onSignOut: () => AuthUtils.handleLogoutFromContext(context),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Header matching ReviewsScreen exactly
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Row(
                children: [
                  CircularBackButton(onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'PLAYERS',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.black,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Main Content Area
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Column(
                  children: [
                    // Top Common Search Bar with Menu Icon
                    Row(
                      children: [
                        InkWell(
                          onTap: () => _scaffoldKey.currentState?.openDrawer(),
                          borderRadius: BorderRadius.circular(20),
                          child: const Padding(
                            padding: EdgeInsets.all(4.0),
                            child: Icon(Icons.menu, size: 28, color: Colors.black87),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            height: 42,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: const Color(0xFF22284F),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(
                                      left: 16.0,
                                      right: 4.0,
                                    ),
                                    child: Theme(
                                      data: Theme.of(context).copyWith(
                                        inputDecorationTheme: const InputDecorationTheme(
                                          filled: false,
                                          fillColor: Colors.transparent,
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                          disabledBorder: InputBorder.none,
                                          errorBorder: InputBorder.none,
                                          focusedErrorBorder: InputBorder.none,
                                        ),
                                      ),
                                      child: TextField(
                                        controller: _searchController,
                                        onChanged: (_) => _onSearchOrFilterChanged(),
                                        textAlignVertical: TextAlignVertical.center,
                                        cursorColor: const Color(0xFF22284F),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF1E293B),
                                        ),
                                        decoration: const InputDecoration(
                                          hintText: 'Search Here',
                                          hintStyle: TextStyle(
                                            color: Color(0xFF94A3B8),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w400,
                                          ),
                                          filled: false,
                                          fillColor: Colors.transparent,
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                          disabledBorder: InputBorder.none,
                                          isDense: true,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (_searchController.text.isNotEmpty)
                                  GestureDetector(
                                    onTap: () {
                                      _searchController.clear();
                                      _onSearchOrFilterChanged();
                                    },
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 6),
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ),
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF22284F),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.search,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Filter Section with Solid Navy Bar & Scroll Arrows
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E284A),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.12),
                          width: 0.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.12),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (_canScrollLeft)
                            Padding(
                              padding: const EdgeInsets.only(right: 3),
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
                                      // 1. Player Name Column
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        child: _buildFilterHeaderColumn(
                                          title: 'Player Name',
                                          child: _buildInputBox(
                                            controller: _nameFilterController,
                                            hintText: 'search',
                                            width: 105,
                                            onChanged: (_) => _onSearchOrFilterChanged(),
                                            onSortTap: () {
                                              setState(() {
                                                _nameSortAsc = _nameSortAsc == null
                                                    ? true
                                                    : (_nameSortAsc! ? false : null);
                                                _ageSortAsc = null;
                                                _skillSortAsc = null;
                                                _currentPage = 1;
                                              });
                                              _applyApiFilters();
                                            },
                                            sortAsc: _nameSortAsc,
                                          ),
                                        ),
                                      ),

                                      _buildColumnDivider(),

                                      // 2. Age Column
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        child: _buildFilterHeaderColumn(
                                          title: 'Age',
                                          child: _buildInputBox(
                                            controller: _ageFilterController,
                                            hintText: 'search',
                                            width: 95,
                                            keyboardType: TextInputType.number,
                                            onChanged: (_) => _onSearchOrFilterChanged(),
                                            onSortTap: () {
                                              setState(() {
                                                _ageSortAsc = _ageSortAsc == null
                                                    ? true
                                                    : (_ageSortAsc! ? false : null);
                                                _nameSortAsc = null;
                                                _skillSortAsc = null;
                                                _currentPage = 1;
                                              });
                                              _applyApiFilters();
                                            },
                                            sortAsc: _ageSortAsc,
                                          ),
                                        ),
                                      ),

                                      _buildColumnDivider(),

                                      // 3. Skill Level Column
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        child: _buildFilterHeaderColumn(
                                          title: 'Skill Level',
                                          child: _buildInputBox(
                                            controller: _skillFilterController,
                                            hintText: 'search',
                                            width: 105,
                                            onChanged: (_) => _onSearchOrFilterChanged(),
                                            onSortTap: () {
                                              setState(() {
                                                _skillSortAsc = _skillSortAsc == null
                                                    ? true
                                                    : (_skillSortAsc! ? false : null);
                                                _nameSortAsc = null;
                                                _ageSortAsc = null;
                                                _currentPage = 1;
                                              });
                                              _applyApiFilters();
                                            },
                                            sortAsc: _skillSortAsc,
                                          ),
                                        ),
                                      ),

                                      _buildColumnDivider(),

                                      // 4. Preferred Time Column
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        child: _buildFilterHeaderColumn(
                                          title: '       Preferred Time',
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              _buildPreferredTimeDropdown(
                                                value: _selectedPreferredTime,
                                                availablePlayers:
                                                    asyncPlayers.value?.data?.players ??
                                                    [],
                                                onChanged: (val) {
                                                  setState(() {
                                                    _selectedPreferredTime = val;
                                                    _currentPage = 1;
                                                  });
                                                  if (ref
                                                          .read(
                                                            preferredTimeProvider
                                                                .notifier,
                                                          )
                                                          .state !=
                                                      null) {
                                                    _applyApiFilters();
                                                  }
                                                },
                                                width: 125,
                                              ),
                                              SizedBox(width: 7),
                                              //HH:MM  format
                                              _preferredTime(),
                                            ],
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 5),
                                      if (_hasActiveFilters) ...[
                                        _buildColumnDivider(),
                                        _buildResetColumn(),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                          if (_canScrollRight)
                            Padding(
                              padding: const EdgeInsets.only(left: 3),
                              child: _buildScrollArrowButton(
                                isRight: true,
                                onTap: () => _scrollFilter(true),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Quick Active Filter Strip
                    if (_hasActiveFilters)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Filters Applied',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF22284F),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            InkWell(
                              onTap: _resetAllFilters,
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.red.shade200),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.clear_all,
                                      size: 14,
                                      color: Colors.red.shade700,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Reset Filters',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),

                    // Player List / Empty State / Loading / Error
                    asyncPlayers.when(
                      data: (response) {
                        final paginated = response.data;
                        final allPlayers = paginated?.players ?? [];
                        final players = _filterPlayersByPreferredTime(allPlayers);

                        if (players.isEmpty) {
                          return _buildEmptyPlayersState(_hasActiveFilters);
                        }

                        return Column(
                          children: [
                            ...players.map((p) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: _buildPlayerCard(p),
                              );
                            }),
                            const SizedBox(height: 16),

                            // Pagination
                            _buildPagination(
                              totalEntries: paginated?.total ?? players.length,
                              currentPage: paginated?.currentPage ?? _currentPage,
                              totalPages: paginated?.lastPage ?? 1,
                              start: paginated?.from ?? 1,
                              end: paginated?.to ?? players.length,
                              onPageChanged: (p) {
                                setState(() => _currentPage = p);
                                _applyApiFilters();
                              },
                            ),
                          ],
                        );
                      },
                      loading: () => Column(
                        children: List.generate(
                          4,
                          (_) => const Padding(
                            padding: EdgeInsets.only(bottom: 12.0),
                            child: _PlayerCardShimmer(),
                          ),
                        ),
                      ),
                      error: (err, stack) => _buildErrorState(err),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Filter Helper Widgets ---
  Widget _buildFilterHeaderColumn({required String title, required Widget child}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }

  Widget _buildInputBox({
    required TextEditingController controller,
    required String hintText,
    required ValueChanged<String> onChanged,
    VoidCallback? onSortTap,
    bool? sortAsc,
    double width = 120,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: width,
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: controller.text.isNotEmpty
                  ? const Color(0xFF00A3FF)
                  : const Color(0xFFCBD5E1),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.search, size: 13, color: Color(0xFF64748B)),
              const SizedBox(width: 5),
              Expanded(
                child: Theme(
                  data: Theme.of(context).copyWith(
                    inputDecorationTheme: const InputDecorationTheme(
                      filled: false,
                      fillColor: Colors.transparent,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                    ),
                  ),
                  child: TextField(
                    controller: controller,
                    onChanged: onChanged,
                    keyboardType: keyboardType,
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1E293B),
                    ),
                    decoration: InputDecoration(
                      hintText: hintText,
                      hintStyle: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF94A3B8),
                      ),
                      isDense: true,
                      filled: false,
                      fillColor: Colors.transparent,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                    ),
                  ),
                ),
              ),
              if (controller.text.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    controller.clear();
                    onChanged('');
                  },
                  child: const Padding(
                    padding: EdgeInsets.only(left: 2),
                    child: Icon(Icons.close_rounded, size: 13, color: Color(0xFF64748B)),
                  ),
                ),
            ],
          ),
        ),
        if (onSortTap != null) ...[
          const SizedBox(width: 4),
          Tooltip(
            message: sortAsc == null ? 'Sort' : (sortAsc ? 'Ascending' : 'Descending'),
            child: InkWell(
              onTap: onSortTap,
              borderRadius: BorderRadius.circular(6),
              child: Container(
                width: 26,
                height: 30,
                decoration: BoxDecoration(
                  color: sortAsc != null
                      ? const Color(0xFFFFB800).withOpacity(0.25)
                      : Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: sortAsc != null
                        ? const Color(0xFFFFB800).withOpacity(0.6)
                        : Colors.white.withOpacity(0.2),
                    width: 0.8,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  sortAsc == null
                      ? Icons.filter_list_rounded
                      : (sortAsc
                            ? Icons.arrow_upward_rounded
                            : Icons.arrow_downward_rounded),
                  size: 15,
                  color: sortAsc == null ? Colors.white : const Color(0xFFFFB800),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  static const List<String> _preferredDaysOptions = [
    'select',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
    'Weekdays',
    'Weekends',
    'Full Day',
  ];

  // --- Preferred Time Dropdown Box ---
  Widget _buildPreferredTimeDropdown({
    String value = '',
    List<ClubPlayerModel> availablePlayers = const [],
    ValueChanged<String>? onChanged,
    double width = 125,
  }) {
    final times = List<String>.from(_preferredDaysOptions);

    final isSelected = value.isNotEmpty && value != 'select' && value != 'All';
    final displayText = isSelected ? value : 'select';

    return PopupMenuButton<String>(
      tooltip: '',
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shadowColor: Colors.black.withOpacity(0.2),
      offset: const Offset(0, 34),
      constraints: const BoxConstraints(maxHeight: 280, minWidth: 140),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFCBD5E1), width: 0.8),
      ),
      onSelected: (val) {
        if (val == 'select' || val == 'All') {
          onChanged?.call('');
        } else {
          onChanged?.call(val);
        }
      },
      itemBuilder: (context) => times.map((item) {
        final isItemActive =
            (value == item) || (value.isEmpty && (item == 'select' || item == 'All'));
        return PopupMenuItem<String>(
          value: item,
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isItemActive ? const Color(0xFFEAF1F8) : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  item,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 11,
                    fontWeight: isItemActive ? FontWeight.w700 : FontWeight.w500,
                    color: isItemActive
                        ? const Color(0xFF1B263B)
                        : const Color(0xFF334155),
                  ),
                ),
                if (isItemActive)
                  const Icon(Icons.check_rounded, size: 14, color: Color(0xFF1B263B)),
              ],
            ),
          ),
        );
      }).toList(),
      child: Container(
        width: width,
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? const Color(0xFF00A3FF) : const Color(0xFFCBD5E1),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                displayText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? const Color(0xFF1E293B) : const Color(0xFF94A3B8),
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: Color(0xFF64748B),
            ),
          ],
        ),
      ),
    );
  }

  Widget _preferredTime() {
    final selectedTime = ref.watch(preferredTimeProvider);
    final Color _navyColor = const Color(0xFF232534);
    return InkWell(
      onTap: () async {
        final TimeOfDay? pickedTime = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.now(),
          builder: (context, child) {
            return Theme(
              data: ThemeData.light(useMaterial3: true).copyWith(
                colorScheme: ColorScheme.light(
                  primary: _navyColor,
                  onPrimary: Colors.white,
                  surface: Colors.white,
                  onSurface: _navyColor,
                ),
                timePickerTheme: TimePickerThemeData(
                  backgroundColor: Colors.white,
                  hourMinuteTextColor: _navyColor,
                  hourMinuteColor: _navyColor.withOpacity(0.12),
                  dayPeriodTextColor: _navyColor,
                  dayPeriodColor: _navyColor.withOpacity(0.12),
                  dayPeriodBorderSide: BorderSide(color: _navyColor.withOpacity(0.1)),
                  dialHandColor: _navyColor,
                  dialTextColor: WidgetStateColor.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) return Colors.white;
                    return _navyColor;
                  }),
                  dialBackgroundColor: Colors.grey.shade100,
                  helpTextStyle: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    color: _navyColor,
                  ),
                  entryModeIconColor: _navyColor,
                ),
                textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme),
              ),
              child: child!,
            );
          },
        );

        if (pickedTime != null) {
          ref.read(preferredTimeProvider.notifier).state =
              '${pickedTime.hour.toString().padLeft(2, '0')}:'
              '${pickedTime.minute.toString().padLeft(2, '0')}';
        }
        if (_selectedPreferredTime == 'select' && _selectedPreferredTime == 'All') {
          return;
        }
        if (_selectedPreferredTime.isNotEmpty) {
          _applyApiFilters();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              selectedTime ?? "HH:MM",
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 11,
                fontWeight: selectedTime != null ? FontWeight.w700 : FontWeight.w500,
                color: selectedTime != null
                    ? const Color(0xFF334155)
                    : const Color(0xFFAAAAAA),
              ),
            ),
            SizedBox(width: 5),
            Icon(
              Icons.access_time_rounded,
              size: 14,
              color: selectedTime != null
                  ? const Color(0xFF22284F)
                  : const Color(0xFF475569),
            ),
          ],
        ),
      ),
    );
  }

  void preferredTimeOnChanged(String val) {
    setState(() {
      _selectedPreferredTime = val;
      _currentPage = 1;
    });
    _applyApiFilters();
  }

  Widget _buildColumnDivider() {
    return Container(
      width: 1,
      height: 48,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: Colors.white.withOpacity(0.2),
    );
  }

  Widget _buildScrollArrowButton({required bool isRight, required VoidCallback onTap}) {
    return SizedBox(
      width: 16,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(
            width: 16,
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
          const SizedBox(height: 5),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              width: 16,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.center,
              child: Icon(
                isRight ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
                size: 15,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResetColumn() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Visibility(
          visible: false,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: Text(
            'Reset',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Tooltip(
          message: 'Clear All Filters',
          child: InkWell(
            onTap: _resetAllFilters,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white.withOpacity(0.35), width: 0.8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.refresh_rounded, size: 14, color: Colors.white),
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
    );
  }

  // --- Empty State ---
  Widget _buildEmptyPlayersState(bool hasActiveFilters) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 24.0),
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFBFDBFE), width: 1.5),
            ),
            child: const Center(
              child: Icon(
                Icons.person_search_rounded,
                size: 30,
                color: Color(0xFF22284F),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            hasActiveFilters ? 'No Matching Players Found' : 'No Players Available',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
              letterSpacing: 0.2,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            hasActiveFilters
                ? 'No players match your active search or filters. Try adjusting or clearing your filters to see more results.'
                : 'There are currently no registered players available to display for this club.',
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), height: 1.4),
            textAlign: TextAlign.center,
          ),
          if (hasActiveFilters) ...[
            const SizedBox(height: 16),
            InkWell(
              onTap: _resetAllFilters,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF22284F),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF22284F).withOpacity(0.25),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.clear_all_rounded, size: 16, color: Colors.white),
                    SizedBox(width: 6),
                    Text(
                      'Clear All Filters',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --- Error State ---
  Widget _buildErrorState(Object error) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 24.0),
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCA5A5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline_rounded, size: 40, color: Colors.red),
          const SizedBox(height: 12),
          const Text(
            'Failed to Load Players',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            error.toString(),
            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              ref.invalidate(clubPlayersProvider(_effectiveClubId));
            },
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text(
              'Try Again',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF22284F),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  // --- Player Card ---
  Widget _buildPlayerCard(ClubPlayerModel player) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.onboardingCardGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppTheme.black.withValues(alpha: 0.25),
            blurRadius: 8,
            spreadRadius: 0,
            offset: const Offset(0, 0),
          ),
          BoxShadow(
            color: AppTheme.black.withValues(alpha: 0.25),
            blurRadius: 8,
            spreadRadius: 0,
            offset: const Offset(0, 0),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.amber.shade300,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 32.w,
                    height: 30.h,
                    color: AppTheme.avatarBackground,
                    alignment: Alignment.center,
                    child: (player.imageUrl != null && player.imageUrl!.isNotEmpty)
                        ? Image.network(
                            player.imageUrl!,
                            width: 32.w,
                            height: 30.h,
                            fit: BoxFit.cover,
                          )
                        : Text(
                            player.firstname.isNotEmpty
                                ? player.firstname[0].toUpperCase()
                                : 'P',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF22284F),
                            ),
                          ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),

              // Left Info Column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.fullName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF007DFE),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      player.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),

              // Middle Divider
              Container(
                width: 1,
                height: 52,
                color: AppTheme.playerCardDivider,
                margin: const EdgeInsets.symmetric(horizontal: 8),
              ),

              // Right Details Column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(fontSize: 10.5, color: Colors.black87),
                        children: [
                          const TextSpan(
                            text: 'Age  ',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(text: player.age != null ? '${player.age}' : '-'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(fontSize: 10.5, color: Colors.black87),
                        children: [
                          const TextSpan(
                            text: 'Skill Level  ',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(
                            text: player.skillLevel ?? '-',
                            style: TextStyle(
                              color: player.skillLevel == 'Advanced'
                                  ? const Color(0xFFB45309)
                                  : player.skillLevel == 'Intermediate'
                                  ? const Color(0xFF0369A1)
                                  : const Color(0xFF047857),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(fontSize: 10.5, color: Colors.black87),
                        children: [
                          const TextSpan(
                            text: 'Prefer Time  ',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(text: player.availability ?? '-'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          InkWell(
            onTap: _showCollaborationInstructionsDialog,
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Action',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.black,
                    ),
                  ),
                  SizedBox(width: 6.w),
                  Image.asset(Images.pinIcon2, height: 12, width: 12),
                  SizedBox(width: 4.w),
                  Text(
                    'Collaborate',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.viewUserFieldHint,
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Icon(
                    Icons.arrow_outward,
                    size: 12.h,
                    color: AppTheme.viewUserFieldHint,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Pagination ---
  Widget _buildPagination({
    required int totalEntries,
    required int currentPage,
    required int totalPages,
    required int start,
    required int end,
    required ValueChanged<int> onPageChanged,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            'Showing $start To $end Of $totalEntries Entries',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: currentPage > 1 ? () => onPageChanged(currentPage - 1) : null,
              child: Text(
                'Previous',
                style: TextStyle(
                  fontSize: 10,
                  color: currentPage > 1 ? const Color(0xFF007DFE) : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            for (int p = 1; p <= totalPages; p++) ...[
              GestureDetector(
                onTap: () => onPageChanged(p),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: p == currentPage
                        ? const Color(0xFF22284F)
                        : const Color(0xFFB9CBE0),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$p',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: p == currentPage ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(width: 8),
            GestureDetector(
              onTap: currentPage < totalPages
                  ? () => onPageChanged(currentPage + 1)
                  : null,
              child: Text(
                'Next',
                style: TextStyle(
                  fontSize: 10,
                  color: currentPage < totalPages ? const Color(0xFF007DFE) : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// --- Shimmer Loader for Player Card ---
class _PlayerCardShimmer extends StatelessWidget {
  const _PlayerCardShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFDCEAF6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 2),
      ),
      padding: const EdgeInsets.all(12),
      child: Shimmer.fromColors(
        baseColor: const Color(0xFFB8D3E8),
        highlightColor: const Color(0xFFF1F7FD),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 110, height: 14, color: Colors.white),
                  const SizedBox(height: 6),
                  Container(width: 130, height: 10, color: Colors.white),
                  const SizedBox(height: 12),
                  Container(width: 85, height: 22, color: Colors.white),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 70, height: 12, color: Colors.white),
                  const SizedBox(height: 6),
                  Container(width: 85, height: 12, color: Colors.white),
                  const SizedBox(height: 6),
                  Container(width: 95, height: 12, color: Colors.white),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
