import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/bookings/providers/booking_provider.dart';
import 'package:smart_sports/bookings/providers/sports_provider.dart';
import 'package:smart_sports/bookings/screens/add_booking_screen.dart';
import 'package:smart_sports/bookings/screens/view_booking_screen.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/search_menu_bar.dart';
import 'package:smart_sports/shared/widgets/sliding_segment_tabs.dart';

import '../../auth/providers/auth_provider.dart';
import '../../core/constants/app_error_strings.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/auth_utils.dart';
import '../../role_specific/common/role_router.dart';
import '../../shared/navigation/role_navigation_manager.dart';
import '../../shared/widgets/role_sidebar.dart';
import '../../shared/widgets/role_sidebar_theme.dart';
import '../models/booking_model.dart';
import '../repository/booking_repository.dart';
import '../../shared/widgets/common_filter_card.dart';
import '../widgets/booked_club_card.dart';
import '../widgets/coach_request_club_card.dart';
import '../widgets/request_club_card.dart';
import '../widgets/selected_club_booking_card.dart';
import 'purchase_screen.dart';
import 'repair_screen.dart';
import 'un_used_screens/payment_details_screen.dart';

class BookingManagementScreen extends ConsumerStatefulWidget {
  final UserRole? role;
  final int? selectedIndex;

  const BookingManagementScreen({super.key, this.role, this.selectedIndex});

  @override
  ConsumerState<BookingManagementScreen> createState() =>
      _BookingManagementScreenState();
}

class _BookingManagementScreenState
    extends ConsumerState<BookingManagementScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  List<BookingModel> _bookings = [];
  List<BookingModel> _filteredBookings = [];
  bool _isLoading = true;
  String? _errorMessage;
  int _selectedParentTabIndex = 0; // 0: My Booking, 1: Collaboration
  int _selectedChildTabIndex = 0; // 0: Upcoming, 1: Archived
  bool _isInitialLoad = true;
  String _searchQuery = '';

  // Filter state
  String _filterType = 'Sports';
  String _filterValue = '';
  DateTimeRange? _filterDateRange;
  TimeOfDay? _filterStartTime;
  TimeOfDay? _filterEndTime;
  String? _filterDays;
  String? _filterStatus;

  // Pagination state
  final ScrollController _scrollController = ScrollController();
  int _currentPage = 1;
  int _lastPage = 1;
  int _perPage = 10;
  int _totalEntries = 0;
  int? _fromEntry;
  int? _toEntry;
  bool _isFetchingMore = false;

  final TextEditingController _searchController = TextEditingController();
  // Debounce timer for filter changes
  Timer? _filterDebounce;
  bool isCoachOrMember = false;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _scrollController.addListener(_onScroll);
    _fadeController
        .forward(); // Start animation immediately so skeleton/loader is visible
    _loadBookings();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Only refresh on first load, not on every return
    if (_isInitialLoad) {
      _isInitialLoad = false;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _fadeController.dispose();
    _scrollController.dispose();
    _filterDebounce?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isFetchingMore && _currentPage < _lastPage) {
        _fetchNextPage();
      }
    }
  }

  Color _getRoleColor(UserRole? role) {
    if (role == null) return const Color(0xFF007BFF);
    final theme = RoleSidebarThemes.of(role);
    if (theme.background is LinearGradient) {
      return (theme.background as LinearGradient).colors.last;
    }
    return const Color(0xFF007BFF);
  }

  Future<void> _loadBookings({
    bool refresh = false,
    bool resetPage = true,
  }) async {
    if (!mounted) return;

    setState(() {
      if (refresh) {
        _isLoading = true;
        if (resetPage) _currentPage = 1;
        _bookings = [];
      } else {
        _isLoading = _currentPage == 1;
      }
    });

    try {
      final bookingRepository = BookingRepository();

      // Determine booking_type based on role + parent tab selection
      isCoachOrMember =
          widget.role == UserRole.coach || widget.role == UserRole.member;
      final String bookingType;
      if (!isCoachOrMember) {
        // For all other roles always use my_booking
        bookingType = 'my_bookings';
      } else {
        if (_selectedParentTabIndex == 0) {
          bookingType = 'my_bookings';
        } else {
          // If parent tab is 1 (Collaboration / Coach Request):
          // - For member: player_requests
          // - For coach: coach_requests
          bookingType = widget.role == UserRole.member
              ? 'player_requests'
              : 'coach_requests';
        }
      }

      // event_time: child tab 0 = upcoming, child tab 1 = past (archived)
      final String eventTime =
          (_selectedParentTabIndex == 0 && _selectedChildTabIndex == 1)
          ? 'past'
          : 'upcoming';

      String? _formatApiDate(DateTime? d) => d == null
          ? null
          : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      String? _formatApiTime(TimeOfDay? t) => t == null
          ? null
          : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

      final trimmedFilterVal = _filterValue.trim();
      final response = await bookingRepository.fetchPaginatedBookings(
        page: _currentPage,
        perPage: _perPage,
        eventTime: eventTime,
        bookingType: bookingType,
        commonSearch: _searchQuery,
        searchBySports: _filterType == 'Sports' ? trimmedFilterVal : null,
        searchByClubName: _filterType == 'Club' ? trimmedFilterVal : null,
        searchByCoach: _filterType == 'Coach' ? trimmedFilterVal : null,
        searchByRating: _filterType == 'Rating' ? trimmedFilterVal : null,
        searchByLocationCity:
            _filterType == 'Location' ? trimmedFilterVal : null,
        bookingDateFrom: _formatApiDate(_filterDateRange?.start),
        bookingDateTo: _formatApiDate(_filterDateRange?.end),
        bookingTimeFrom: _formatApiTime(_filterStartTime),
        bookingTimeTo: _formatApiTime(_filterEndTime),
        bookingDay: _filterDays,
        bookingStatus: _filterStatus,
        isCancelled: _filterStatus == 'cancelled' ? true : null,
      );

      if (!mounted) return;

      setState(() {
        if (_currentPage == 1 || _bookings.isEmpty) {
          _bookings = response.data;
        } else {
          _bookings.addAll(response.data);
        }

        _lastPage = response.meta?.lastPage ?? 1;
        _totalEntries = response.meta?.total ?? response.data.length;
        _fromEntry = response.meta?.from;
        _toEntry = response.meta?.to;
        _performFiltering();
        _isLoading = false;
        _isFetchingMore = false;
        _errorMessage = null;
      });

      if (mounted && _currentPage == 1) {
        _fadeController.forward();
      }
    } catch (e, stackTrace) {
      debugPrint('🚨 ERROR LOADING BOOKINGS: $e');
      debugPrint('$stackTrace');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isFetchingMore = false;
          _errorMessage = e.toString();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppErrorStrings.errorLoadingBookings(e.toString())),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _fetchNextPage() async {
    if (_isFetchingMore) return;

    setState(() {
      _isFetchingMore = true;
      _currentPage++;
    });

    await _loadBookings();
  }

  Future<void> _refreshBookings() async {
    await _loadBookings(refresh: true);
  }

  List<String> _statusOptionsForCurrentTab() {
    final hasSecondTab =
        widget.role == UserRole.coach || widget.role == UserRole.member;
    if (hasSecondTab && _selectedParentTabIndex == 1) {
      if (widget.role == UserRole.coach) {
        return const ['select', 'accepted', 'rejected'];
      }
      return const [
        'select',
        'accepted',
        'rejected',
        'joining',
        'request_to_play',
        'requested',
      ];
    }
    if (_selectedChildTabIndex == 1) {
      return const [];
    }
    return const [
      'select',
      'confirmed',
      'waiting',
      'waiting_list_confirmed',
      'cancelled',
    ];
  }

  void _triggerApiFilter({bool debounce = false}) {
    _filterDebounce?.cancel();
    if (debounce) {
      _filterDebounce = Timer(const Duration(milliseconds: 400), () {
        if (mounted) _loadBookings(refresh: true);
      });
    } else {
      _loadBookings(refresh: true);
    }
  }

  void _performFiltering() {
    setState(() {
      _filteredBookings = List.from(_bookings);
    });
  }

  void _showCancelBookingDialog(
    BookingModel booking, {
    bool isCancelCoaching = false,
    bool isCancelCollaboration = false,
  }) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Header: role sidebar gradient ──────────────────────────
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                decoration: BoxDecoration(
                  gradient: widget.role != null
                      ? LinearGradient(
                          colors:
                              (RoleSidebarThemes.of(widget.role!).background
                                      as LinearGradient)
                                  .colors,
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : const LinearGradient(
                          colors: [Color(0xFF232534), Color(0xFF1A4A2E)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                ),
                child: Row(
                  children: [
                    Text(
                      AppStrings.cancelBooking,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Icon(Icons.close, color: Colors.white, size: 22.r),
                    ),
                  ],
                ),
              ),

              // ── Body ──────────────────────────────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 8.h),
                child: Column(
                  children: [
                    Text(
                      AppStrings.cancelBookingConfirmation,
                      style: GoogleFonts.poppins(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      AppStrings.cancellationPolicy,
                      style: GoogleFonts.poppins(
                        fontSize: 13.5.sp,
                        color: Colors.black54,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              // ── Cancel Button ─────────────────────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(40.w, 20.h, 40.w, 28.h),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      if (isCancelCoaching || isCancelCollaboration) {
                        _cancelCoaching(
                          booking,
                          isCollaboration: isCancelCollaboration,
                        );
                      } else {
                        _cancelBooking(booking);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE8412A),
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                      padding: EdgeInsets.symmetric(vertical: 15.h),
                      elevation: 0,
                    ),
                    child: Text(
                      AppStrings.cancel,
                      style: GoogleFonts.poppins(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                      ),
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

  void _cancelCoaching(
    BookingModel booking, {
    bool isCollaboration = false,
  }) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Center(child: CircularProgressIndicator());
      },
    );

    try {
      final repository = ref.read(bookingRepositoryProvider);
      await repository.cancelCollaboration(booking.bookingId);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isCollaboration
                  ? 'Collaboration cancelled successfully!'
                  : 'Coaching cancelled successfully!',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
        );
        _loadBookings(refresh: true);
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${e.toString().replaceAll('ApiException: ', '')}',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
        );
      }
    }
  }

  void _cancelBooking(BookingModel booking) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Center(child: CircularProgressIndicator());
      },
    );

    try {
      final repository = ref.read(bookingRepositoryProvider);
      await repository.cancelBooking(booking.bookingId.toString());

      // Close loading dialog
      if (mounted) {
        Navigator.of(context).pop();
      }

      setState(() {
        final index = _bookings.indexWhere(
          (b) => b.bookingId == booking.bookingId,
        );
        if (index != -1) {
          _bookings[index] = BookingModel(
            bookingId: booking.bookingId,
            clubRating: booking.clubRating,
            bookingAs: booking.bookingAs,
            requestStatus: BookingRequestStatus.rejected,
            cancelledAt: DateTime.now().toString(),
            club: booking.club,
            sportType: booking.sportType,
            coachCount: booking.coachCount,
            coaches: booking.coaches,
            playerCount: booking.playerCount,
            players: booking.players,
            reservedBy: booking.reservedBy,
            bookingSchedule: booking.bookingSchedule,
          );
          _filteredBookings = List.from(_bookings);
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppStrings.bookingCancelledSuccessfully,
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
        );
      }
    } catch (e) {
      // Close loading dialog
      if (mounted) {
        Navigator.of(context).pop();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${e.toString().replaceAll('ApiException: ', '')}',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
        );
      }
    }
  }

  void _requestCollaboration(BookingModel booking) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Center(child: CircularProgressIndicator());
      },
    );

    try {
      final repository = ref.read(bookingRepositoryProvider);
      final response = await repository.requestCollaboration(booking.bookingId);

      // Close loading dialog
      if (mounted) {
        Navigator.of(context).pop();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              response['message'] ?? 'Collaboration request sent successfully!',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
        );
      }

      // Reload bookings to reflect the new state from backend
      _loadBookings(refresh: true);
    } catch (e) {
      // Close loading dialog
      if (mounted) {
        Navigator.of(context).pop();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${e.toString().replaceAll('ApiException: ', '')}',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
        );
      }
    }
  }

  void _acceptCollaboration(BookingModel booking) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Center(child: CircularProgressIndicator());
      },
    );

    try {
      final repository = ref.read(bookingRepositoryProvider);

      int? requesterUserId;
      if (widget.role != UserRole.coach) {
        if (booking.requestedPlayers != null &&
            booking.requestedPlayers!.isNotEmpty) {
          requesterUserId = booking.requestedPlayers!.first.id;
        }
      }

      await repository.acceptRejectBooking(
        bookingId: booking.bookingId,
        status: 'accepted',
        userId: requesterUserId,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Collaboration request accepted successfully!',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
        );
        _loadBookings(refresh: true);
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${e.toString().replaceAll('ApiException: ', '')}',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
        );
      }
    }
  }

  void _rejectCollaboration(BookingModel booking) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Center(child: CircularProgressIndicator());
      },
    );

    try {
      final repository = ref.read(bookingRepositoryProvider);

      int? requesterUserId;
      if (widget.role != UserRole.coach) {
        if (booking.requestedPlayers != null &&
            booking.requestedPlayers!.isNotEmpty) {
          requesterUserId = booking.requestedPlayers!.first.id;
        }
      }

      await repository.acceptRejectBooking(
        bookingId: booking.bookingId,
        status: 'rejected',
        userId: requesterUserId,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Collaboration request rejected successfully!',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
        );
        _loadBookings(refresh: true);
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${e.toString().replaceAll('ApiException: ', '')}',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
        );
      }
    }
  }

  void _checkInBooking(BookingModel booking) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Center(child: CircularProgressIndicator());
      },
    );

    try {
      final repository = ref.read(bookingRepositoryProvider);
      await repository.checkInBooking(booking.bookingId);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Checked in successfully!',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
        );
        setState(() {
          final index =
              _bookings.indexWhere((b) => b.bookingId == booking.bookingId);
          if (index != -1) {
            _bookings[index] = _bookings[index].copyWith(
              attendanceStatus: 'checked_in',
              canCheckIn: false,
            );
          }
          final fIndex = _filteredBookings
              .indexWhere((b) => b.bookingId == booking.bookingId);
          if (fIndex != -1) {
            _filteredBookings[fIndex] = _filteredBookings[fIndex].copyWith(
              attendanceStatus: 'checked_in',
              canCheckIn: false,
            );
          }
        });
        _loadBookings(refresh: true);
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${e.toString().replaceAll('ApiException: ', '')}',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
        );
      }
    }
  }

  void _showPurchaseBottomSheet() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PurchaseScreen(
          selectedClub: 'Selected Club',
          selectedSport: 'Basketball',
          selectedArea: 'Los Angeles, CA',
          selectedDate: DateTime.now(),
          distanceRange: const RangeValues(0, 50),
          role: widget.role,
        ),
      ),
    );
    // State is preserved when returning, no need to refresh
  }

  void _showRepairBottomSheet() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => RepairScreen(
          selectedClub: 'Selected Club',
          selectedSport: 'Basketball',
          selectedArea: 'Los Angeles, CA',
          selectedDate: DateTime.now(),
          distanceRange: const RangeValues(0, 50),
          role: widget.role,
        ),
      ),
    );
    // State is preserved when returning, no need to refresh
  }

  void addNewBooking() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddBookingScreen(role: widget.role),
      ),
    );
    if (mounted) {
      _loadBookings();
    }
  }

  Widget _buildBookingTabs() {
    final bool isCoach = widget.role == UserRole.coach;
    final bool isMember = widget.role == UserRole.member;
    final bool hasSecondTab = isCoach || isMember;

    if (!hasSecondTab) return const SizedBox.shrink();

    final String secondTabLabel = isCoach
        ? AppStrings.coachRequest
        : AppStrings.collaborationRequest;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 0.w),
      child: SlidingSegmentTabs(
        selectedIndex: _selectedParentTabIndex,
        onTabChanged: (idx) {
          setState(() {
            _selectedParentTabIndex = idx;
            _filterStatus = null;
          });
          _loadBookings(refresh: true);
        },
        labels: [AppStrings.myBookings, secondTabLabel],
      ),
    );
  }

  Widget _buildBookingTypeTabs({bool useRoleColor = false}) {
    if (_selectedParentTabIndex != 0) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 0.w),
      child: SlidingSegmentTabs(
        selectedIndex: _selectedChildTabIndex,
        onTabChanged: (idx) {
          setState(() {
            _selectedChildTabIndex = idx;
            _filterStatus = null;
          });
          _loadBookings(refresh: true);
        },
        labels: const [AppStrings.upcomingBooking, AppStrings.archivedBooking],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final signInResponse = ref.watch(signInResponseProvider);
    final sportsAsync = ref.watch(sportsProvider);
    final dynamicSports = sportsAsync.maybeWhen(
      data: (list) => list.map((s) => s.sportsName).toList(),
      orElse: () => <String>[],
    );
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: CustomAppBar(
        title: AppStrings.myBookings.toUpperCase(),
        role: widget.role,
        actionText: AppStrings.addBooking,
        actionIcon: Icons.add,
        onActionTap: () {
          addNewBooking();
        },
      ),
      drawer: widget.role != null
          ? Drawer(
              elevation: 0,
              child: SafeArea(
                child: RoleSidebar(
                  role: widget.role!,
                  selectedIndex: widget.selectedIndex ?? 4,
                  edgeToEdge: true,
                  onSelectIndex: (i) => RoleNavigationManager.navigateToScreen(
                    context,
                    widget.role!,
                    i,
                  ),
                  onProfileTap: () => RoleNavigationManager.navigateToProfile(
                    context,
                    widget.role!,
                  ),
                  onSignOut: () => AuthUtils.handleLogoutFromContext(context),
                ),
              ),
            )
          : null,
      body: AnimatedBuilder(
        animation: _fadeAnimation,
        builder: (context, child) {
          return Opacity(
            opacity: _fadeAnimation.value,
            child: SafeArea(
              child: Column(
                children: [
                  if (signInResponse != null) ...[
                    // FreeTrialPlansWidget(
                    //   signInResponse: signInResponse,
                    //   role: widget.role,
                    // ),
                    // ApprovedPlansWidget(
                    //   signInResponse: signInResponse,
                    //   role: widget.role,
                    // ),
                    // UnapprovedPlansWidget(
                    //   signInResponse: signInResponse,
                    //   role: widget.role,
                    // ),
                  ],
                  _buildBookingTabs(),
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final bool isCoach = widget.role == UserRole.coach;
                        final bool isMember = widget.role == UserRole.member;
                        final bool hasParentTabs = isCoach || isMember;

                        return Column(
                          children: [
                            _buildBookingTypeTabs(
                              useRoleColor: !hasParentTabs,
                            ),
                            SizedBox(height: 4.h),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16.w,
                                vertical: 8.h,
                              ),
                              child: SearchMenuBar(
                                controller: _searchController,
                                middleWidget: _buildShowEntriesInline(),
                                onChanged: (value) {
                                  _searchQuery = value;
                                  _triggerApiFilter(debounce: true);
                                },
                                onSearch: () {
                                  _searchQuery = _searchController.text;
                                  _triggerApiFilter();
                                },
                                showMenuIcon: true,
                              ),
                            ),
                            CommonFilterCard(
                              daysOptions: const [
                                'select',
                                'monday',
                                'tuesday',
                                'wednesday',
                                'thursday',
                                'friday',
                                'saturday',
                                'sunday',
                              ],
                              statusOptions: _statusOptionsForCurrentTab(),
                              onFilterTypeChanged: (type) {
                                _filterType = type;
                                _filterValue = '';
                              },
                              onFilterValueChanged: (value) {
                                _filterValue = value;
                                _triggerApiFilter(debounce: true);
                              },
                              onDateRangeChanged: (range) {
                                _filterDateRange = range;
                                _triggerApiFilter();
                              },
                              onTimeRangeChanged: (start, end) {
                                _filterStartTime = start;
                                _filterEndTime = end;
                                _triggerApiFilter();
                              },
                              onDaysChanged: (days) {
                                _filterDays = days.isEmpty ? null : days;
                                _triggerApiFilter();
                              },
                              onStatusChanged: (status) {
                                _filterStatus = status.isEmpty ? null : status;
                                _triggerApiFilter();
                              },
                              onReset: () {
                                _filterType = 'Sports';
                                _filterValue = '';
                                _filterDateRange = null;
                                _filterStartTime = null;
                                _filterEndTime = null;
                                _filterDays = null;
                                _filterStatus = null;
                                _triggerApiFilter();
                              },
                            ),
                            SizedBox(height: 8.h),
                              Expanded(
                                child: RefreshIndicator(
                                onRefresh: _refreshBookings,
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    if (_isLoading) {
                                      return SingleChildScrollView(
                                        physics: const AlwaysScrollableScrollPhysics(),
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            minHeight: constraints.maxHeight,
                                          ),
                                          child: Center(
                                            child: Padding(
                                              padding: EdgeInsets.symmetric(
                                                vertical: 24.h,
                                              ),
                                              child: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const CircularProgressIndicator(
                                                    valueColor: AlwaysStoppedAnimation<Color>(
                                                      Color(0xFF22284F),
                                                    ),
                                                  ),
                                                  SizedBox(height: 16.h),
                                                  Text(
                                                    AppStrings.loadingBookings,
                                                    style: GoogleFonts.poppins(
                                                      color: Colors.grey.shade600,
                                                      fontSize: 14.sp,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }

                                    if (_errorMessage != null) {
                                      return SingleChildScrollView(
                                        physics: const AlwaysScrollableScrollPhysics(),
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            minHeight: constraints.maxHeight,
                                          ),
                                          child: Center(
                                            child: Padding(
                                              padding: EdgeInsets.symmetric(
                                                vertical: 24.h,
                                                horizontal: 24.w,
                                              ),
                                              child: Container(
                                                padding: EdgeInsets.symmetric(
                                                  vertical: 36.h,
                                                  horizontal: 24.w,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius: BorderRadius.circular(
                                                    24.r,
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black.withOpacity(
                                                        0.04,
                                                      ),
                                                      blurRadius: 16,
                                                      offset: const Offset(0, 8),
                                                    ),
                                                  ],
                                                  border: Border.all(
                                                    color: Colors.red.shade100,
                                                    width: 1.5,
                                                  ),
                                                ),
                                                child: Column(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Container(
                                                      width: 72.r,
                                                      height: 72.r,
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: Colors.red.shade50,
                                                      ),
                                                      child: Center(
                                                        child: Icon(
                                                          Icons.error_outline_rounded,
                                                          size: 40.r,
                                                          color: Colors.red.shade400,
                                                        ),
                                                      ),
                                                    ),
                                                    SizedBox(height: 24.h),
                                                    Text(
                                                      AppErrorStrings
                                                          .somethingWentWrong,
                                                      style: GoogleFonts.poppins(
                                                        fontSize: 18.sp,
                                                        color: const Color(
                                                          0xFF22284F,
                                                        ),
                                                        fontWeight: FontWeight.w700,
                                                      ),
                                                    ),
                                                    SizedBox(height: 8.h),
                                                    Text(
                                                      _errorMessage!,
                                                      textAlign: TextAlign.center,
                                                      style: GoogleFonts.poppins(
                                                        fontSize: 13.sp,
                                                        color: Colors.grey.shade500,
                                                        fontWeight: FontWeight.w500,
                                                        height: 1.4,
                                                      ),
                                                    ),
                                                    SizedBox(height: 24.h),
                                                    ElevatedButton.icon(
                                                      onPressed: _refreshBookings,
                                                      icon: const Icon(Icons.refresh),
                                                      label: const Text(
                                                        AppStrings.tryAgain,
                                                      ),
                                                      style: ElevatedButton.styleFrom(
                                                        backgroundColor: const Color(
                                                          0xFF22284F,
                                                        ),
                                                        foregroundColor: Colors.white,
                                                        padding: EdgeInsets.symmetric(
                                                          horizontal: 24.w,
                                                          vertical: 12.h,
                                                        ),
                                                        shape: RoundedRectangleBorder(
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                12.r,
                                                              ),
                                                        ),
                                                        textStyle:
                                                            GoogleFonts.poppins(
                                                              fontSize: 13.sp,
                                                              fontWeight:
                                                                  FontWeight.w600,
                                                            ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }

                                    if (_filteredBookings.isEmpty) {
                                      return SingleChildScrollView(
                                        physics: const AlwaysScrollableScrollPhysics(),
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            minHeight: constraints.maxHeight,
                                          ),
                                          child: Padding(
                                            padding: EdgeInsets.fromLTRB(
                                              16.w,
                                              16.h,
                                              16.w,
                                              24.h,
                                            ),
                                            child: Container(
                                              width: double.infinity,
                                              padding: EdgeInsets.symmetric(
                                                vertical: 36.h,
                                                horizontal: 24.w,
                                              ),
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(
                                                  colors: [
                                                    Color(0xFFFFFFFF),
                                                    Color(0xFFF3F8FC),
                                                    Color(0xFFE3EFF9),
                                                  ],
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                ),
                                                borderRadius: BorderRadius.circular(
                                                  24.r,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: const Color(
                                                      0xFF22284F,
                                                    ).withOpacity(0.06),
                                                    blurRadius: 20,
                                                    offset: const Offset(0, 10),
                                                  ),
                                                ],
                                                border: Border.all(
                                                  color: const Color(
                                                    0xFFBED4E3,
                                                  ).withOpacity(0.6),
                                                  width: 1.5.w,
                                                ),
                                              ),
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Container(
                                                    width: 80.r,
                                                    height: 80.r,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      gradient:
                                                          const LinearGradient(
                                                            colors: [
                                                              Color(0xFF22284F),
                                                              Color(0xFF2C3F52),
                                                            ],
                                                            begin:
                                                                Alignment.topCenter,
                                                            end: Alignment
                                                                .bottomCenter,
                                                          ),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: const Color(
                                                            0xFF22284F,
                                                          ).withOpacity(0.3),
                                                          blurRadius: 12,
                                                          offset: const Offset(
                                                            0,
                                                            6,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    child: Center(
                                                      child: Icon(
                                                        Icons.event_busy_rounded,
                                                        size: 40.r,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                  SizedBox(height: 24.h),
                                                  Text(
                                                    _searchQuery.isNotEmpty
                                                        ? AppStrings.noMatchesFound
                                                        : AppStrings
                                                              .noBookingsFound,
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 18.sp,
                                                      color: const Color(
                                                        0xFF22284F,
                                                      ),
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                                  SizedBox(height: 8.h),
                                                  Text(
                                                    _searchQuery.isNotEmpty
                                                        ? AppStrings.noBookingsMatch(
                                                            _searchQuery,
                                                          )
                                                        : (_selectedChildTabIndex ==
                                                                  0
                                                              ? AppStrings
                                                                    .noUpcomingBookings
                                                              : AppStrings
                                                                    .noArchivedBookings),
                                                    textAlign: TextAlign.center,
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 13.sp,
                                                      color: const Color(
                                                        0xFF5A667A,
                                                      ),
                                                      fontWeight: FontWeight.w500,
                                                      height: 1.4,
                                                    ),
                                                  ),
                                                  if (_searchQuery.isNotEmpty) ...[
                                                    SizedBox(height: 24.h),
                                                    ElevatedButton(
                                                      onPressed: () {
                                                        _searchController.clear();
                                                        _searchQuery = '';
                                                        _triggerApiFilter();
                                                      },
                                                      style: ElevatedButton.styleFrom(
                                                        backgroundColor:
                                                            const Color(0xFF22284F),
                                                        foregroundColor:
                                                            Colors.white,
                                                        shape: RoundedRectangleBorder(
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                22.r,
                                                              ),
                                                        ),
                                                        padding:
                                                            EdgeInsets.symmetric(
                                                              horizontal: 28.w,
                                                              vertical: 12.h,
                                                            ),
                                                        elevation: 4,
                                                        shadowColor: const Color(
                                                          0xFF22284F,
                                                        ).withOpacity(0.3),
                                                      ),
                                                      child: Text(
                                                        AppStrings.clearSearch,
                                                        style: GoogleFonts.poppins(
                                                          fontSize: 13.sp,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }

                                    return SingleChildScrollView(
                                      controller: _scrollController,
                                      physics: const AlwaysScrollableScrollPhysics(),
                                      child: Column(
                                        children: [
                                          ListView.separated(
                                            padding: EdgeInsets.symmetric(
                                              vertical: 16.h,
                                            ),
                                            separatorBuilder: (context, index) {
                                              return const SizedBox.shrink();
                                            },
                                            shrinkWrap: true,
                                            physics: const NeverScrollableScrollPhysics(),
                                            itemCount:
                                                _filteredBookings.length +
                                                (_isFetchingMore ? 1 : 0),
                                            itemBuilder: (context, index) {
                                        if (index == _filteredBookings.length) {
                                          return Padding(
                                            padding: EdgeInsets.symmetric(
                                              vertical: 20.h,
                                            ),
                                            child: const Center(
                                              child: CircularProgressIndicator(
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                      Color
                                                    >(Color(0xFF007BFF)),
                                              ),
                                            ),
                                          );
                                        }

                                        final booking =
                                            _filteredBookings[index];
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
                                          imageUrl:
                                              booking.club.clubBranchImageUrl ??
                                              '',
                                        );
                                        return AnimatedContainer(
                                          margin: EdgeInsets.only(
                                            left: 12.w,
                                            right: 12.w,
                                          ),
                                          duration: Duration(
                                            milliseconds: 300 + (index * 100),
                                          ),
                                          child: _selectedParentTabIndex == 1
                                              ? ((widget.role == UserRole.coach ||
                                                        booking.bookingAs
                                                                .toLowerCase()
                                                                .trim() ==
                                                            'coach')
                                                    ? CoachRequestClubCard(
                                                        club: clubData,
                                                        booking: booking,
                                                        bookingAs:
                                                            booking.bookingAs,
                                                        sportType: booking
                                                            .sportType
                                                            .name,
                                                        bookingStatus: booking
                                                            .requestStatus,
                                                        onCancelBooking: () =>
                                                            _showCancelBookingDialog(
                                                              booking,
                                                              isCancelCoaching:
                                                                  true,
                                                            ),
                                                        onAcceptCollaboration:
                                                            () =>
                                                                _acceptCollaboration(
                                                                  booking,
                                                                ),
                                                        onRejectCollaboration:
                                                            () =>
                                                                _rejectCollaboration(
                                                                  booking,
                                                                ),
                                                        onPlayRequest: () =>
                                                            _requestCollaboration(
                                                              booking,
                                                            ),
                                                        onCheckIn: () =>
                                                            _checkInBooking(
                                                              booking,
                                                            ),
                                                        onTap: () {
                                                          Navigator.of(
                                                            context,
                                                          ).push(
                                                            MaterialPageRoute(
                                                              builder: (context) => ViewBookingScreen(
                                                                booking:
                                                                    booking,
                                                                role:
                                                                    widget.role,
                                                                onCancelBooking: () {
                                                                  _cancelBooking(
                                                                    booking,
                                                                  );
                                                                },
                                                                onPlayRequest: () {
                                                                  _requestCollaboration(
                                                                    booking,
                                                                  );
                                                                },
                                                                onCheckIn: () {
                                                                  _checkInBooking(
                                                                    booking,
                                                                  );
                                                                },
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      )
                                                    : RequestClubCard(
                                                        club: clubData,
                                                        booking: booking,
                                                        bookingAs:
                                                            booking.bookingAs,
                                                        sportType: booking
                                                            .sportType
                                                            .name,
                                                        bookingStatus: booking
                                                            .requestStatus,
                                                        onCancelBooking: () =>
                                                            _showCancelBookingDialog(
                                                              booking,
                                                              isCancelCollaboration:
                                                                  booking.requestStatus ==
                                                                  BookingRequestStatus
                                                                      .accepted,
                                                            ),
                                                        onAcceptCollaboration:
                                                            () =>
                                                                _acceptCollaboration(
                                                                  booking,
                                                                ),
                                                        onRejectCollaboration:
                                                            () =>
                                                                _rejectCollaboration(
                                                                  booking,
                                                                ),
                                                        onPlayRequest: () =>
                                                            _requestCollaboration(
                                                              booking,
                                                            ),
                                                        onCheckIn: () =>
                                                            _checkInBooking(
                                                              booking,
                                                            ),
                                                        onTap: () {
                                                          Navigator.of(
                                                            context,
                                                          ).push(
                                                            MaterialPageRoute(
                                                              builder: (context) => ViewBookingScreen(
                                                                booking:
                                                                    booking,
                                                                role:
                                                                    widget.role,
                                                                onCancelBooking: () {
                                                                  _cancelBooking(
                                                                    booking,
                                                                  );
                                                                },
                                                                onPlayRequest: () {
                                                                  _requestCollaboration(
                                                                    booking,
                                                                  );
                                                                },
                                                                onCheckIn: () {
                                                                  _checkInBooking(
                                                                    booking,
                                                                  );
                                                                },
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      ))
                                              : BookedClubCard(
                                                  club: clubData,
                                                  booking: booking,
                                                  bookingAs: booking.bookingAs,
                                                  sportType:
                                                      booking.sportType.name,
                                                  bookingStatus:
                                                      booking.requestStatus,
                                                  role: widget.role,
                                                  onPay: () {
                                                    DateTime selectedDate = DateTime.now();
                                                    if (booking.bookingSchedule.isNotEmpty) {
                                                      try {
                                                        selectedDate = DateTime.parse(
                                                          booking.bookingSchedule.first.slotDate,
                                                        );
                                                      } catch (_) {}
                                                    }
                                                    Navigator.of(context).push(
                                                      MaterialPageRoute(
                                                        builder: (context) => PaymentDetailsScreen(
                                                          selectedClub: booking.club.name,
                                                          selectedSport: booking.sportType.name,
                                                          selectedArea: booking.club.address.city ?? '',
                                                          selectedDate: selectedDate,
                                                          distanceRange: const RangeValues(0, 100),
                                                          role: widget.role,
                                                          bookingId: booking.bookingId,
                                                          isFromBookingManagement: true,
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                  isArchived:
                                                      _selectedChildTabIndex ==
                                                      1,
                                                  onCancelBooking: () =>
                                                      _showCancelBookingDialog(
                                                        booking,
                                                      ),
                                                  onPlayRequest: () =>
                                                      _requestCollaboration(
                                                        booking,
                                                      ),
                                                  onCheckIn: () =>
                                                      _checkInBooking(
                                                        booking,
                                                      ),
                                                  onTap: () {
                                                    Navigator.of(context).push(
                                                      MaterialPageRoute(
                                                        builder: (context) =>
                                                            ViewBookingScreen(
                                                              booking: booking,
                                                              role: widget.role,
                                                              isArchived:
                                                                  _selectedChildTabIndex ==
                                                                  1,
                                                              onCancelBooking: () {
                                                                _cancelBooking(
                                                                  booking,
                                                                );
                                                              },
                                                              onPlayRequest: () {
                                                                _requestCollaboration(
                                                                  booking,
                                                                );
                                                              },
                                                              onCheckIn: () {
                                                                _checkInBooking(
                                                                  booking,
                                                                );
                                                              },
                                                            ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                        );
                                      },
                                          ),
                                          if (!_isLoading && _totalEntries > 0)
                                            _buildPaginationFooter(),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPaginationFooter() {
    final start = _totalEntries == 0
        ? 0
        : (_fromEntry ?? ((_currentPage - 1) * _perPage + 1));
    final end = _totalEntries == 0
        ? 0
        : (_toEntry ?? (_fromEntry != null ? _fromEntry! + _bookings.length - 1 : _bookings.length));
    final totalPages = _lastPage < 1 ? 1 : _lastPage;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              'Showing $start To $end Of $_totalEntries Entries',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 10.sp,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E293B),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: _currentPage > 1
                      ? () {
                          setState(() => _currentPage--);
                          _loadBookings(refresh: true, resetPage: false);
                        }
                      : null,
                  child: Text(
                    'Previous',
                    style: GoogleFonts.poppins(
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w700,
                      color: _currentPage > 1
                          ? const Color(0xFF007DFE)
                          : Colors.grey,
                      decoration: _currentPage > 1
                          ? TextDecoration.underline
                          : TextDecoration.none,
                      decorationColor: const Color(0xFF007DFE),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                for (int p = 1; p <= totalPages; p++) ...[
                  GestureDetector(
                    onTap: () {
                      if (p == _currentPage) return;
                      setState(() => _currentPage = p);
                      _loadBookings(refresh: true, resetPage: false);
                    },
                    child: Container(
                      margin: EdgeInsets.symmetric(horizontal: 3.w),
                      padding: EdgeInsets.symmetric(
                        horizontal: p == _currentPage ? 12.w : 6.w,
                        vertical: 4.h,
                      ),
                      decoration: p == _currentPage
                          ? BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFFEBF3FA), Color(0xFFA7C4DC)],
                              ),
                              borderRadius: BorderRadius.circular(14.r),
                              border: Border.all(
                                color: Colors.white,
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            )
                          : null,
                      child: Text(
                        '$p',
                        style: GoogleFonts.poppins(
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ),
                ],
                SizedBox(width: 8.w),
                GestureDetector(
                  onTap: _currentPage < totalPages
                      ? () {
                          setState(() => _currentPage++);
                          _loadBookings(refresh: true, resetPage: false);
                        }
                      : null,
                  child: Text(
                    'Next',
                    style: GoogleFonts.poppins(
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w700,
                      color: _currentPage < totalPages
                          ? const Color(0xFF007DFE)
                          : Colors.grey,
                      decoration: _currentPage < totalPages
                          ? TextDecoration.underline
                          : TextDecoration.none,
                      decorationColor: const Color(0xFF007DFE),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShowEntriesInline() {
    const options = [10, 25, 50, 100];
    final current = options.contains(_perPage) ? _perPage : 10;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Show',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Color(0xFF232534),
          ),
        ),
        const SizedBox(width: 4),
        PopupMenuButton<int>(
          tooltip: '',
          offset: const Offset(0, 30),
          elevation: 6,
          shadowColor: Colors.black.withValues(alpha: 0.25),
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFFCBD5E1), width: 0.8),
          ),
          onSelected: (newValue) {
            if (newValue != _perPage) {
              setState(() {
                _perPage = newValue;
                _currentPage = 1;
              });
              _loadBookings(refresh: true);
            }
          },
          itemBuilder: (context) {
            return options.map((n) {
              final isSelected = n == current;
              return PopupMenuItem<int>(
                value: n,
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFFEAF1F8)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$n',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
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
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$current',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 15),
              ],
            ),
          ),
        ),
        const SizedBox(width: 4),
        const Text(
          'Entries',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Color(0xFF232534),
          ),
        ),
      ],
    );
  }

  Widget _buildEntriesDropdown() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFF232534).withOpacity(0.5)),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _perPage,
          items: [10, 25, 50, 100]
              .where((value) {
                // If total entries is <= 10, only show 10
                if (_totalEntries <= 10) return value <= 10;
                // Otherwise, only show options that make sense for the total count
                // e.g. if total is 15, show 10 and 25
                if (value == 10) return true;
                if (value == 25) return _totalEntries > 10;
                if (value == 50) return _totalEntries > 25;
                if (value == 100) return _totalEntries > 50;
                return true;
              })
              .map((int value) {
                return DropdownMenuItem<int>(
                  value: value,
                  child: Text(
                    value.toString(),
                    style: GoogleFonts.poppins(fontSize: 13.sp),
                  ),
                );
              })
              .toList(),
          onChanged: (newValue) {
            if (newValue != null) {
              setState(() => _perPage = newValue);
              _loadBookings(refresh: true);
            }
          },
        ),
      ),
    );
  }

  Widget _buildPageButton(String label, bool enabled, VoidCallback onTap) {
    return ElevatedButton(
      onPressed: enabled ? onTap : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: enabled
            ? const Color(0xFF232534)
            : Colors.grey.shade300,
        foregroundColor: Colors.white,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
      ),
      child: Text(label, style: GoogleFonts.poppins(fontSize: 13.sp)),
    );
  }
}

class TabNubPainter extends CustomPainter {
  final Color? color;
  final Gradient? gradient;

  TabNubPainter({this.color, this.gradient});

  @override
  void paint(Canvas canvas, Size size) {}

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
