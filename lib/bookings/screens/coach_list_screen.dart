import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/auth/models/sign_in_response.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/bookings/repository/booking_repository.dart';
import 'package:smart_sports/bookings/screens/player_list_screen.dart';
import 'package:smart_sports/shared/widgets/booking_step_bar.dart';
import 'package:smart_sports/bookings/widgets/coach_card.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/role_sidebar_theme.dart';
import 'package:smart_sports/bookings/services/reservation_timer_manager.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/common/widgets/certificate_preview_dialog.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/providers/subscription_provider.dart';

class CoachListScreen extends ConsumerStatefulWidget {
  final String selectedClub;
  final int branchId;
  final int sportId;
  final String date;
  final List<String> slots;
  final UserRole role;
  final Map<String, dynamic>? bookingRequestData;
  final String sportName;
  final List<int>? selectedCoachIds;
  final List<CoachCardData>? initialCoaches;

  const CoachListScreen({
    super.key,
    required this.selectedClub,
    required this.branchId,
    required this.sportId,
    required this.date,
    required this.slots,
    required this.role,
    required this.sportName,
    this.selectedCoachIds,
    this.bookingRequestData,
    this.initialCoaches,
  });

  @override
  ConsumerState<CoachListScreen> createState() => _CoachListScreenState();
}

class _CoachListScreenState extends ConsumerState<CoachListScreen> {
  bool _allowCoaches = false;
  late List<CoachCardData> _coaches;
  final Set<int> _selectedCoachIds = {};
  late final TextEditingController _coachRequiredController;
  late final TextEditingController _coachRequestedController;
  bool _isLoading = true;
  String? _errorMessage;
  late final BookingRepository _bookingRepository;

  @override
  void initState() {
    super.initState();
    _coachRequiredController = TextEditingController();
    _coachRequestedController = TextEditingController();
    _coaches = [];
    _bookingRepository = BookingRepository();

    if (widget.initialCoaches != null && widget.initialCoaches!.isNotEmpty) {
      if (widget.selectedCoachIds != null &&
          widget.selectedCoachIds!.isNotEmpty) {
        _coaches = widget.initialCoaches!
            .where((c) => widget.selectedCoachIds!.contains(c.id))
            .toList();
        _selectedCoachIds.addAll(widget.selectedCoachIds!);
      } else {
        _coaches = widget.initialCoaches!;
        _selectedCoachIds.addAll(_coaches.map((c) => c.id));
      }
    } else {
      if (widget.selectedCoachIds != null) {
        _selectedCoachIds.addAll(widget.selectedCoachIds!);
      }
    }

    _loadCoaches();
  }

  String _formatSlotTimeToHHmmss(String slot) {
    if (slot.contains('-')) {
      final parts = slot.split('-');
      final start = parts[0].trim();
      final end = parts[1].trim();
      return '${_formatSingleTimeToHHmmss(start)}-${_formatSingleTimeToHHmmss(end)}';
    } else {
      return _formatSingleTimeToHHmmss(slot.trim());
    }
  }

  String _formatSingleTimeToHHmmss(String time) {
    final cleanTime = time.trim();
    if (cleanTime.contains(':')) {
      final parts = cleanTime.split(':');
      if (parts.isEmpty) return '00:00:00';
      final hour = parts[0].padLeft(2, '0');
      final minute = parts.length > 1 ? parts[1].padLeft(2, '0') : '00';
      final second = parts.length > 2 ? parts[2].padLeft(2, '0') : '00';
      return '$hour:$minute:$second';
    } else {
      final digits = cleanTime.replaceAll(RegExp(r'\D'), '');
      if (digits.length == 3 || digits.length == 4) {
        final padded = digits.padLeft(4, '0');
        final hour = padded.substring(0, 2);
        final minute = padded.substring(2, 4);
        return '$hour:$minute:00';
      }
      final hour = cleanTime.padLeft(2, '0');
      return '$hour:00:00';
    }
  }

  List<MapEntry<String, List<String>>> _getDatesAndSlots() {
    final bookingData = widget.bookingRequestData;
    if (bookingData != null) {
      final extracted =
          _bookingRepository.extractDatesAndSlotsFromBookingData(
        bookingData,
        defaultSlots: widget.slots,
      );
      if (extracted.isNotEmpty) {
        return extracted;
      }
    }

    return [
      MapEntry(
        widget.date,
        widget.slots.map(_formatSlotTimeToHHmmss).toList(),
      )
    ];
  }

  Future<void> _loadCoaches() async {
    print('DEBUG: _loadCoaches called');
    if (!mounted) {
      print('DEBUG: _loadCoaches not mounted');
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final datesAndSlots = _getDatesAndSlots();
      print('DEBUG: datesAndSlots = $datesAndSlots');

      // If we have selectedCoachIds, we want the details of these specific coaches.
      // Since the slots are already reserved/blocked, passing the slots will cause the backend
      // to return an empty list because the coach is "unavailable" for those blocked slots.
      // To get the coach details, we pass the dates but with empty slots.
      final List<MapEntry<String, List<String>>> apiDatesAndSlots =
          datesAndSlots;

      print('DEBUG: Calling getBookingCoaches API...');
      var fetchedCoaches = await _bookingRepository.getBookingCoaches(
        branchId: widget.branchId,
        sport: widget.sportName,
        coachIds: widget.selectedCoachIds ?? [],
        datesAndSlots: apiDatesAndSlots,
        bookingRequestData: widget.bookingRequestData,
      );
      print(
        'DEBUG: getBookingCoaches API returned ${fetchedCoaches.length} coaches',
      );

      if (!mounted) return;
      setState(() {
        if (widget.selectedCoachIds != null &&
            widget.selectedCoachIds!.isNotEmpty) {
          _coaches = fetchedCoaches
              .where((c) => widget.selectedCoachIds!.contains(c.id))
              .toList();
          _selectedCoachIds.addAll(widget.selectedCoachIds!);
        } else {
          _coaches = fetchedCoaches;
          _selectedCoachIds.addAll(fetchedCoaches.map((c) => c.id));
        }
        _isLoading = false;
      });
    } catch (e, stacktrace) {
      print('DEBUG: _loadCoaches Exception: $e\n$stacktrace');
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openCertificateDialog(CoachCardData coach) async {
    await showCertificatePreviewDialog(
      context,
      coachName: coach.name,
      certificationName: coach.certification,
      certificationUrl: coach.certificationUrl,
    );
  }

  Widget _buildCoachShimmerCard() {
    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: EdgeInsets.only(right: 12.w, top: 4.h),
            width: 15.w,
            height: 15.w,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(4.r),
            ),
          ),
          Expanded(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(16.r),
                  bottomRight: Radius.circular(16.r),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Shimmer.fromColors(
                baseColor: const Color(0xFFE2E8F0),
                highlightColor: const Color(0xFFF8FAFF),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header shimmer
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 8.h,
                      ),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.white, width: 1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 26.w,
                            height: 26.w,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Container(
                            width: 110.w,
                            height: 13.h,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4.r),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 3-column body shimmer
                    Padding(
                      padding: EdgeInsets.all(12.w),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: List.generate(3, (colIdx) {
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: colIdx < 2 ? 8.w : 0,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: List.generate(3, (rowIdx) {
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      bottom: rowIdx < 2 ? 10.h : 0,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 65.w,
                                          height: 9.h,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              3.r,
                                            ),
                                          ),
                                        ),
                                        SizedBox(height: 4.h),
                                        Container(
                                          width: 50.w,
                                          height: 8.h,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              3.r,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToNextScreen() {
    final updatedPayload = Map<String, dynamic>.from(
      widget.bookingRequestData ?? {},
    );
    updatedPayload['no_coach'] =
        int.tryParse(_coachRequiredController.text) ?? 0;
    updatedPayload['no_coach_request'] =
        int.tryParse(_coachRequestedController.text) ?? 0;
    updatedPayload['is_local_coaches_allowed'] = _allowCoaches ? 1 : 0;

    final selectedCoachesList = _coaches
        .where((c) => _selectedCoachIds.contains(c.id))
        .map((c) {
          final cleaned = c.hourlyRate.replaceAll(RegExp(r'[^0-9.]'), '');
          final priceVal = double.tryParse(cleaned)?.toInt() ?? 0;
          return {
            'coach_id': c.id,
            'name': c.name,
            'email':
                c.email ??
                '${c.name.toLowerCase().replaceAll(' ', '')}@gmail.com',
            'price': priceVal,
          };
        })
        .toList();
    updatedPayload['selected_coaches'] = selectedCoachesList;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) {
          return PlayerListScreen(
            selectedClub: widget.selectedClub,
            branchId: widget.branchId,
            sportId: widget.sportId,
            date: widget.date,
            slots: widget.slots,
            role: widget.role,
            bookingRequestData: updatedPayload,
            hasCoachSelected: true,
          );
        },
      ),
    );
  }

  Widget _buildErrorView() {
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
                'Couldn\'t load coaches',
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
                onPressed: _loadCoaches,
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
                'Error code: validation_failed',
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

  Widget _buildEmptyView() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      child: Center(
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 28.h),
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
                  Icons.person_off_outlined,
                  color: Colors.blue.shade500,
                  size: 30.sp,
                ),
              ),
              SizedBox(height: 14.h),
              Text(
                'No coaches available',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'There are no coaches available for this booking slot right now.',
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
    );
  }

  @override
  void dispose() {
    _coachRequiredController.dispose();
    _coachRequestedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RoleSidebarThemes.of(widget.role);
    final hasCoachRatings = ref.watch(coachRatingsAccessProvider);

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          final payload = widget.bookingRequestData;
          if (payload != null) {
            ReservationTimerManager().releaseReservation(payload, id: 0);
          }
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.appBarBackground,
        appBar: CustomAppBar(
          title: 'Selected Coach',
          role: widget.role,
          uppercaseTitle: false,
        ),
        body: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  // Header upgrade banner and allow checkbox
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        if (!hasCoachRatings) ...[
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
                                    "Unlock Coach Ratings And Profile By Upgrade.",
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
                                    backgroundColor: const Color(
                                      0xFF1B263B,
                                    ), // Dark Navy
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
                                      "No Of Coach Required",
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
                                        controller: _coachRequiredController,
                                        decoration: InputDecoration(
                                          hintText: "e.g., 4",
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
                                      "No Of Coach Requested",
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
                                        controller: _coachRequestedController,
                                        decoration: InputDecoration(
                                          hintText: "e.g., 2",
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
                              _allowCoaches = !_allowCoaches;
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
                                    color: _allowCoaches
                                        ? const Color(0xFF1B263B) // Dark Navy
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(4.r),
                                    border: Border.all(
                                      color: _allowCoaches
                                          ? const Color(0xFF1B263B)
                                          : Colors.grey.shade400,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: _allowCoaches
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
                                    "Allow Local Coaches To Apply For The Coaching Role For This Booking.",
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

                  // Coach List items
                  if (_isLoading)
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: 14.w),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _buildCoachShimmerCard(),
                          childCount: 3,
                        ),
                      ),
                    )
                  else if (_errorMessage != null)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildErrorView(),
                    )
                  else if (_coaches.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildEmptyView(),
                    )
                  else ...[
                    SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final coach = _coaches[index];
                        final isSelected = _selectedCoachIds.contains(coach.id);
                        return Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14.w),
                          child: CoachCard(
                            role: widget.role,
                            coach: coach,
                            isSelected: isSelected,
                            canShowRatings: hasCoachRatings,
                            linkifyCertification: true,
                            onCertificationTap: () =>
                                _openCertificateDialog(coach),
                            onTap: () {
                              setState(() {
                                if (isSelected) {
                                  _selectedCoachIds.remove(coach.id);
                                } else {
                                  _selectedCoachIds.add(coach.id);
                                }
                              });
                            },
                          ),
                        );
                      }, childCount: _coaches.length),
                    ),
                    SliverPadding(padding: EdgeInsets.only(bottom: 16.h)),
                  ],
                ],
              ),
            ),
            Container(
              color: AppTheme.appBarBackground,
              child: _buildBookingStepBar(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingStepBar(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 8.h, bottom: 16.h),
      child: BookingStepBar(
        role: widget.role,
        isNextActive: true,
        onCancel: () => Navigator.of(context).pop(),
        onPrevious: () => Navigator.of(context).pop(),
        onNext: () {
          _navigateToNextScreen();
        },
        showPrevious: false,
      ),
    );
  }
}
