import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/common/models/club_item.dart';
import 'package:smart_sports/core/providers/subscription_provider.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/courts/models/rating_review_response.dart';
import 'package:smart_sports/courts/providers/rating_reviews_provider.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/circular_back_button.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';

class ReviewsScreen extends ConsumerStatefulWidget {
  final int clubId;
  final String? clubName;
  final List<dynamic>? reviews;

  const ReviewsScreen({
    super.key,
    required this.clubId,
    this.clubName,
    this.reviews,
  });

  @override
  ConsumerState<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends ConsumerState<ReviewsScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _userFilterController = TextEditingController();
  final TextEditingController _ratingFilterController = TextEditingController();
  final TextEditingController _reviewFilterController = TextEditingController();

  DateTime? _fromDate;
  DateTime? _toDate;

  bool? _userSortAsc;
  bool? _ratingSortAsc;
  bool? _reviewSortAsc;
  bool? _dateSortAsc;

  String _sortBy = 'rating';
  String _sortOrder = 'desc';

  int _currentPage = 1;
  static const int _pageSize = 10;

  Timer? _debounceTimer;

  final ScrollController _filterScrollController = ScrollController();
  bool _canScrollLeft = false;
  bool _canScrollRight = true;

  int get _effectiveRoleId => widget.clubId;

  @override
  void initState() {
    super.initState();
    _filterScrollController.addListener(_onFilterScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkScroll();
        ref.read(ratingReviewsParamsProvider.notifier).state = {
          'page': 1,
          'perPage': _pageSize,
          'search': '',
          'commonSearch': '',
          'userSearch': '',
          'ratingSearch': '',
          'reviewSearch': '',
          'dateFrom': null,
          'dateTo': null,
          'sortBy': 'rating',
          'sortOrder': 'desc',
        };
      }
    });
  }

  @override
  void dispose() {
    _filterScrollController.dispose();
    _debounceTimer?.cancel();
    _searchController.dispose();
    _userFilterController.dispose();
    _ratingFilterController.dispose();
    _reviewFilterController.dispose();
    super.dispose();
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
        ? (_filterScrollController.offset + 140)
            .clamp(0.0, _filterScrollController.position.maxScrollExtent)
        : (_filterScrollController.offset - 140)
            .clamp(0.0, _filterScrollController.position.maxScrollExtent);
    _filterScrollController.animateTo(
      offset,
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
    ref.read(ratingReviewsParamsProvider.notifier).state = {
      'page': _currentPage,
      'perPage': _pageSize,
      'search': _searchController.text.trim(),
      'commonSearch': _searchController.text.trim(),
      'userSearch': _userFilterController.text.trim(),
      'ratingSearch': _ratingFilterController.text.trim(),
      'reviewSearch': _reviewFilterController.text.trim(),
      'dateFrom': _fromDate != null ? DateFormat('yyyy-MM-dd').format(_fromDate!) : null,
      'dateTo': _toDate != null ? DateFormat('yyyy-MM-dd').format(_toDate!) : null,
      'sortBy': _sortBy,
      'sortOrder': _sortOrder,
    };
  }

  Future<void> _selectDate({required bool isFrom}) async {
    final initial = isFrom
        ? (_fromDate ?? DateTime.now())
        : (_toDate ?? _fromDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF22284F),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
          if (_toDate != null && _toDate!.isBefore(_fromDate!)) {
            _toDate = _fromDate;
          }
        } else {
          _toDate = picked;
          if (_fromDate != null && _fromDate!.isAfter(_toDate!)) {
            _fromDate = _toDate;
          }
        }
        _currentPage = 1;
      });
      _applyApiFilters();
    }
  }

  void _resetAllFilters() {
    setState(() {
      _searchController.clear();
      _userFilterController.clear();
      _ratingFilterController.clear();
      _reviewFilterController.clear();
      _fromDate = null;
      _toDate = null;
      _userSortAsc = null;
      _ratingSortAsc = null;
      _reviewSortAsc = null;
      _dateSortAsc = null;
      _sortBy = 'rating';
      _sortOrder = 'desc';
      _currentPage = 1;
    });
    _applyApiFilters();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final currentRole = authState.user?.role?.toUserRole() ?? UserRole.member;
    final hasRatingAccess = ref.watch(coachRatingsAccessProvider);

    final asyncReviews = ref.watch(ratingReviewsProvider(_effectiveRoleId));

    final bool hasActiveFilters = _searchController.text.isNotEmpty ||
        _userFilterController.text.isNotEmpty ||
        _ratingFilterController.text.isNotEmpty ||
        _reviewFilterController.text.isNotEmpty ||
        _fromDate != null ||
        _toDate != null ||
        _userSortAsc != null ||
        _ratingSortAsc != null ||
        _reviewSortAsc != null ||
        _dateSortAsc != null;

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
            onSelectIndex: (index) => RoleNavigationManager.navigateToScreen(
              context,
              currentRole,
              index,
            ),
            onProfileTap: () =>
                RoleNavigationManager.navigateToProfile(context, currentRole),
            onSignOut: () => AuthUtils.handleLogoutFromContext(context),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Header matching screenshot exactly
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Row(
                children: [
                  CircularBackButton(onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'REVIEWS',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.black,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  if (!hasRatingAccess)
                    InkWell(
                      onTap: () {
                        final authState = ref.read(authStateProvider);
                        final currentRole =
                            authState.user?.role?.toUserRole() ?? UserRole.member;
                        final int targetTab = currentRole == UserRole.corporate
                            ? 3
                            : 4;
                        RoleNavigationManager.navigateToProfile(
                          context,
                          currentRole,
                          closeDrawer: false,
                          initialTabIndex: targetTab,
                        );
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF22284F),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Unlock Ratings & Review',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Search Bar & Filter Row
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Column(
                  children: [
                    // Main Search Bar with Menu Icon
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
                                    padding: const EdgeInsets.only(left: 16.0, right: 4.0),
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
                                      child: Icon(Icons.close_rounded, size: 18, color: Color(0xFF64748B)),
                                    ),
                                  ),
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF22284F),
                                  ),
                                  child: const Center(
                                    child: Icon(Icons.search,
                                        color: Colors.white, size: 20),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Filter Section matching clubs_list_screen.dart gradient and side scroll arrows
                    Container(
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
                      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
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
                                      // 1. Users Column
                                      _buildFilterHeaderColumn(
                                        title: 'Users',
                                        child: _buildInputBox(
                                          controller: _userFilterController,
                                          hintText: 'Search user',
                                          width: 125,
                                          onChanged: (_) => _onSearchOrFilterChanged(),
                                          onSortTap: () {
                                            setState(() {
                                              _userSortAsc = _userSortAsc == null
                                                  ? true
                                                  : (_userSortAsc! ? false : null);
                                              _sortBy = 'reviewer_name';
                                              _sortOrder = _userSortAsc == null
                                                  ? 'desc'
                                                  : (_userSortAsc! ? 'asc' : 'desc');
                                              _currentPage = 1;
                                            });
                                            _applyApiFilters();
                                          },
                                          sortAsc: _userSortAsc,
                                        ),
                                      ),

                                      _buildColumnDivider(),

                                      // 2. Rating Column
                                      _buildFilterHeaderColumn(
                                        title: 'Rating',
                                        child: _buildInputBox(
                                          controller: _ratingFilterController,
                                          hintText: 'Rating (1-5)',
                                          width: 110,
                                          keyboardType: TextInputType.number,
                                          onChanged: (_) => _onSearchOrFilterChanged(),
                                          onSortTap: () {
                                            setState(() {
                                              _ratingSortAsc = _ratingSortAsc == null
                                                  ? false
                                                  : (_ratingSortAsc! ? null : true);
                                              _sortBy = 'rating';
                                              _sortOrder = _ratingSortAsc == null
                                                  ? 'desc'
                                                  : (_ratingSortAsc! ? 'asc' : 'desc');
                                              _currentPage = 1;
                                            });
                                            _applyApiFilters();
                                          },
                                          sortAsc: _ratingSortAsc,
                                        ),
                                      ),

                                      _buildColumnDivider(),

                                      // 3. Reviews Column
                                      _buildFilterHeaderColumn(
                                        title: 'Reviews',
                                        child: _buildInputBox(
                                          controller: _reviewFilterController,
                                          hintText: 'Search text',
                                          width: 125,
                                          onChanged: (_) => _onSearchOrFilterChanged(),
                                          onSortTap: () {
                                            setState(() {
                                              _reviewSortAsc = _reviewSortAsc == null
                                                  ? false
                                                  : (_reviewSortAsc! ? null : true);
                                              _sortBy = 'review';
                                              _sortOrder = _reviewSortAsc == null
                                                  ? 'desc'
                                                  : (_reviewSortAsc! ? 'asc' : 'desc');
                                              _currentPage = 1;
                                            });
                                            _applyApiFilters();
                                          },
                                          sortAsc: _reviewSortAsc,
                                        ),
                                      ),

                                      _buildColumnDivider(),

                                      // 4. Date Column
                                      _buildFilterHeaderColumn(
                                        title: 'Date',
                                        child: _buildDateFilterRow(),
                                      ),

                                      if (hasActiveFilters) ...[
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

                    // Active Filters Reset Bar
                    if (hasActiveFilters)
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
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.red.shade200),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.clear_all,
                                        size: 14, color: Colors.red.shade700),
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

                    // Review List & Pagination (Data strictly from API)
                    asyncReviews.when(
                      data: (response) {
                        final apiReviews = response.data.reviews ?? [];
                        final pagination = response.data.pagination;

                        if (apiReviews.isEmpty) {
                          return _buildEmptyReviewsState(hasActiveFilters);
                        }

                        return Column(
                          children: [
                            ...apiReviews.map((r) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: _buildReviewCard(
                                  review: r,
                                  hasRatingAccess: hasRatingAccess,
                                ),
                              );
                            }),
                            const SizedBox(height: 12),
                            _buildApiPagination(pagination),
                          ],
                        );
                      },
                      loading: () => Column(
                        children: List.generate(
                          4,
                          (index) => const Padding(
                            padding: EdgeInsets.only(bottom: 12.0),
                            child: _ReviewCardShimmer(),
                          ),
                        ),
                      ),
                      error: (error, _) {
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 8, bottom: 24),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFFEE2E2), width: 1.2),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF0F172A).withOpacity(0.04),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFEF2F2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.error_outline_rounded,
                                  size: 28,
                                  color: Color(0xFFDC2626),
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Unable to Load Reviews',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                                child: Text(
                                  error.toString().contains('DioException')
                                      ? 'A network issue occurred while connecting to the server.'
                                      : 'Something went wrong while retrieving reviews. Please try again.',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFF64748B),
                                    height: 1.4,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: () {
                                  ref.invalidate(ratingReviewsProvider(_effectiveRoleId));
                                },
                                icon: const Icon(Icons.refresh_rounded, size: 16),
                                label: const Text('Try Again', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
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
                      },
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

  Widget _buildEmptyReviewsState(bool hasActiveFilters) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8, bottom: 24),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFBFDBFE), width: 1.5),
            ),
            child: const Icon(
              Icons.rate_review_outlined,
              size: 30,
              color: Color(0xFF22284F),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasActiveFilters ? 'No Matching Reviews' : 'No Reviews Yet',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
              letterSpacing: -0.2,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              hasActiveFilters
                  ? 'We couldn\'t find any reviews matching your current filters. Try adjusting your search or clearing filters.'
                  : 'There are currently no reviews or ratings recorded for this club.',
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          if (hasActiveFilters) ...[
            const SizedBox(height: 20),
            InkWell(
              onTap: _resetAllFilters,
              borderRadius: BorderRadius.circular(24),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.12),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.filter_alt_off_rounded, size: 15, color: Colors.white),
                    SizedBox(width: 6),
                    Text(
                      'Clear All Filters',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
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
        const SizedBox(height: 5),
        child,
      ],
    );
  }

  Widget _buildColumnDivider() {
    return Container(
      width: 1,
      height: 36,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: Colors.white.withOpacity(0.2),
    );
  }

  Widget _buildScrollArrowButton({
    required bool isRight,
    required VoidCallback onTap,
  }) {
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

  Widget _buildInputBox({
    required TextEditingController controller,
    required String hintText,
    required double width,
    required ValueChanged<String> onChanged,
    required VoidCallback onSortTap,
    bool? sortAsc,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: width,
          height: 30,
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
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              const Icon(
                Icons.search_rounded,
                size: 14,
                color: Color(0xFF64748B),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: keyboardType,
                  onChanged: onChanged,
                  cursorColor: const Color(0xFF22284F),
                  cursorHeight: 13,
                  textAlignVertical: TextAlignVertical.center,
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    hintText: hintText,
                    hintStyle: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF94A3B8),
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 6),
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
                    child: Icon(
                      Icons.close_rounded,
                      size: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Tooltip(
          message: sortAsc == null
              ? 'Sort'
              : (sortAsc ? 'Ascending' : 'Descending'),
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
    );
  }

  Widget _buildDateFilterRow() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildDateTriggerBox(
          date: _fromDate,
          placeholder: 'Start Date',
          onTap: () => _selectDate(isFrom: true),
        ),
        const SizedBox(width: 4),
        _buildDateTriggerBox(
          date: _toDate,
          placeholder: 'End Date',
          onTap: () => _selectDate(isFrom: false),
        ),
        const SizedBox(width: 4),
        Tooltip(
          message: _dateSortAsc == null
              ? 'Sort by Date'
              : (_dateSortAsc! ? 'Oldest first' : 'Newest first'),
          child: InkWell(
            onTap: () {
              setState(() {
                _dateSortAsc = _dateSortAsc == null
                    ? true
                    : (_dateSortAsc! ? false : null);
                _sortBy = 'created_at';
                _sortOrder = _dateSortAsc == null
                    ? 'desc'
                    : (_dateSortAsc! ? 'asc' : 'desc');
                _currentPage = 1;
              });
              _applyApiFilters();
            },
            borderRadius: BorderRadius.circular(6),
            child: Container(
              width: 26,
              height: 30,
              decoration: BoxDecoration(
                color: _dateSortAsc != null
                    ? const Color(0xFFFFB800).withOpacity(0.25)
                    : Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: _dateSortAsc != null
                      ? const Color(0xFFFFB800).withOpacity(0.6)
                      : Colors.white.withOpacity(0.2),
                  width: 0.8,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(
                _dateSortAsc == null
                    ? Icons.filter_list_rounded
                    : (_dateSortAsc!
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded),
                size: 15,
                color: _dateSortAsc == null ? Colors.white : const Color(0xFFFFB800),
              ),
            ),
          ),
        ),
        if (_fromDate != null || _toDate != null) ...[
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () {
              setState(() {
                _fromDate = null;
                _toDate = null;
                _currentPage = 1;
              });
              _applyApiFilters();
            },
            child: Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.2),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.red.withOpacity(0.4), width: 0.8),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
            ),
          ),
        ],
      ],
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
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: hasValue ? const Color(0xFF00A3FF) : const Color(0xFFCBD5E1),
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
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              hasValue ? AppDateUtils.formatGlobalDate(ref, date) : placeholder,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 10,
                color: hasValue ? const Color(0xFF1E293B) : const Color(0xFF94A3B8),
                fontWeight: hasValue ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.calendar_month_outlined,
              size: 13,
              color: hasValue ? const Color(0xFF22284F) : const Color(0xFF64748B),
            ),
          ],
        ),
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
              letterSpacing: 0.2,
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
                border: Border.all(
                  color: Colors.white.withOpacity(0.35),
                  width: 0.8,
                ),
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


  Widget _buildApiPagination(PaginationInfo? pagination) {
    if (pagination == null || pagination.total == 0) return const SizedBox.shrink();

    final totalEntries = pagination.total;
    final totalPages = pagination.lastPage;
    final currentPage = pagination.currentPage;
    final start = pagination.from ?? ((currentPage - 1) * pagination.perPage + 1);
    final end = pagination.to ?? (currentPage * pagination.perPage).clamp(0, totalEntries);

    int startPage = (currentPage - 2).clamp(1, totalPages);
    int endPage = (startPage + 4).clamp(1, totalPages);
    if (endPage - startPage < 4) {
      startPage = (endPage - 4).clamp(1, totalPages);
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Showing $start To $end Of $totalEntries Entries',
          style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        Row(
          children: [
            GestureDetector(
              onTap: currentPage > 1
                  ? () {
                      setState(() => _currentPage = currentPage - 1);
                      _applyApiFilters();
                    }
                  : null,
              child: Text(
                'Previous',
                style: TextStyle(
                  fontSize: 10,
                  color: currentPage > 1 ? Colors.blue : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            for (int p = startPage; p <= endPage; p++) ...[
              GestureDetector(
                onTap: () {
                  setState(() => _currentPage = p);
                  _applyApiFilters();
                },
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
            const SizedBox(width: 6),
            GestureDetector(
              onTap: currentPage < totalPages
                  ? () {
                      setState(() => _currentPage = currentPage + 1);
                      _applyApiFilters();
                    }
                  : null,
              child: Text(
                'Next',
                style: TextStyle(
                  fontSize: 10,
                  color: currentPage < totalPages ? Colors.blue : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildReviewCard({
    required ReviewItem review,
    required bool hasRatingAccess,
  }) {
    final String name = review.reviewerName ?? 'Anonymous';
    final String email = review.reviewerEmail ?? '';
    final String rating = (review.rating ?? 0.0).toStringAsFixed(1);
    final String text = review.displayComment.isNotEmpty
        ? review.displayComment
        : 'No review comments provided.';
    final String imageUrl = formatImageUrl(review.displayAvatar);

    String datePart = 'Recently';
    String timePart = '';
    if (review.createdAt != null && review.createdAt!.isNotEmpty) {
      try {
        final parsed = AppDateUtils.parseDate(review.createdAt!)?.toLocal() ??
            DateTime.tryParse(review.createdAt!)?.toLocal();
        if (parsed != null) {
          datePart = AppDateUtils.formatGlobalDate(ref, parsed);
          timePart = DateFormat('HH:mm:ss').format(parsed);
        } else {
          datePart = review.createdAt!;
        }
      } catch (_) {
        datePart = review.createdAt!;
      }
    } else if (review.date != null && review.date!.isNotEmpty) {
      try {
        final parsed = AppDateUtils.parseDate(review.date!) ??
            DateTime.tryParse(review.date!);
        if (parsed != null) {
          datePart = AppDateUtils.formatGlobalDate(ref, parsed);
        } else {
          datePart = review.date!;
        }
      } catch (_) {
        datePart = review.date!;
      }
      timePart = review.time ?? '';
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFDCEAF6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.16),
            blurRadius: 8,
            spreadRadius: 2.5,
            offset: Offset.zero, // All-around 360 degree shadow
          ),
          BoxShadow(
            color: const Color(0xFF1E293B).withOpacity(0.10),
            blurRadius: 4,
            spreadRadius: 1,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Avatar + User Info
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.12),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFFFBBF24),
                  backgroundImage: imageUrl.isNotEmpty
                      ? NetworkImage(imageUrl)
                      : const NetworkImage(
                          'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=100',
                        ),
                  onBackgroundImageError: (_, __) {},
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF00A3FF),
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      email,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Thin Divider
          const SizedBox(height: 12),
          const Divider(
            height: 1,
            thickness: 0.8,
            color: Color(0xFFCBD5E1),
          ),
          const SizedBox(height: 10),

          // Rating Row + Date & Time
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (!hasRatingAccess)
                Row(
                  children: const [
                    Icon(Icons.lock_outline, size: 14, color: Color(0xFF64748B)),
                    SizedBox(width: 4),
                    Text(
                      'Ratings Locked',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      rating,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(5, (index) {
                        final starRating = double.tryParse(rating) ?? 0.0;
                        final filled = index < starRating.floor();
                        final half = !filled && (index < starRating);
                        return Padding(
                          padding: const EdgeInsets.only(right: 2.0),
                          child: Icon(
                            filled
                                ? Icons.star
                                : (half ? Icons.star_half : Icons.star_border),
                            color: const Color(0xFFFFB800),
                            size: 15,
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(
                        datePart,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (timePart.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      Text(
                        timePart,
                        style: const TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          // Review Text
          const SizedBox(height: 8),
          if (!hasRatingAccess)
          Row(
            children: const [
              Icon(Icons.lock_outline, size: 14, color: Color(0xFF64748B)),
              SizedBox(width: 4),
              Text(
                'Reviews Locked',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          )
          else
          Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              color: hasRatingAccess ? const Color(0xFF334155) : const Color(0xFF64748B),
              fontStyle: hasRatingAccess ? FontStyle.normal : FontStyle.italic,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewCardShimmer extends StatelessWidget {
  const _ReviewCardShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFDCEAF6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.16),
            blurRadius: 8,
            spreadRadius: 2.5,
            offset: Offset.zero, // All-around 360 degree shadow
          ),
          BoxShadow(
            color: const Color(0xFF1E293B).withOpacity(0.10),
            blurRadius: 4,
            spreadRadius: 1,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Shimmer.fromColors(
        baseColor: const Color(0xFFB8D3E8),
        highlightColor: const Color(0xFFF1F7FD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Avatar + User Info
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 110,
                        height: 13,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 140,
                        height: 9.5,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Thin Divider
            const SizedBox(height: 9),
            Container(
              height: 0.8,
              width: double.infinity,
              color: Colors.white,
            ),
            const SizedBox(height: 8),

            // Rating Row + Date & Time
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 20,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        5,
                        (index) => Container(
                          margin: const EdgeInsets.only(right: 2),
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  width: 75,
                  height: 9.5,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),

            // Review Text
            const SizedBox(height: 7),
            Container(
              width: double.infinity,
              height: 9.5,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 160,
              height: 9.5,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
