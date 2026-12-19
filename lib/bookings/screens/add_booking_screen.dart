import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/bookings/screens/selected_club_booking_screen.dart';
import 'package:smart_sports/bookings/widgets/city_picker_sheet.dart';
import 'package:smart_sports/clubs/providers/clubs_provider.dart';
import 'package:smart_sports/common/models/club_item.dart';
import 'package:smart_sports/core/constants/app_error_strings.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/onboarding/providers/landing_provider.dart';
import 'package:smart_sports/shared/widgets/booking_step_bar.dart';
import 'package:smart_sports/shared/widgets/club_card.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/distance_slider_widget.dart';
import 'package:smart_sports/shared/widgets/location_banner_widget.dart';
import 'package:smart_sports/shared/widgets/nearest_clubs_map_widget.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

import '../../auth/providers/auth_provider.dart';
import '../../common/models/nearby_club_branch.dart';
import '../../core/services/map_service.dart';
import '../../role_specific/common/role_router.dart';
import '../../shared/widgets/role_sidebar_theme.dart';
import '../providers/city_search_provider.dart';
import '../providers/nearby_clubs_provider.dart';
import '../providers/sports_provider.dart';
import '../widgets/build_search_field.dart';

class AddBookingScreen extends ConsumerStatefulWidget {
  final UserRole? role;

  const AddBookingScreen({super.key, this.role});

  @override
  ConsumerState<AddBookingScreen> createState() => _AddBookingScreenState();
}

class _AddBookingScreenState extends ConsumerState<AddBookingScreen> {
  final ScrollController _scrollController = ScrollController();

  String? selectedArea;
  String? _userActualCity;
  String? _userGeoCity;
  DateTime selectedDate = DateTime.now();
  RangeValues distanceRange = const RangeValues(1, 50);
  String? selectedClub;
  bool isClubSelected = false;
  int? selectedClubIndex;
  ClubItem? selectedClubData;
  LatLng? _userLocation;
  final Map<String, BitmapDescriptor> _markerIcons = {};
  bool _isLoadingLocation = true;
  bool _locationError = false;

  bool _hasSearched = false;
  List<NearbyClubBranch> _cachedNearbyClubs = [];

  @override
  void initState() {
    super.initState();
    _initMarkerIcons();

    // Reset selected sport to null upon initializing the screen after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(selectedSportProvider.notifier).state = null;
      }
    });

    // Initialize selectedArea with user's city if available
    // and request location permissions after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final user = ref.read(currentUserProvider);
      final signIn = ref.read(signInResponseProvider);
      final profileCity = user?.city?.trim();
      if (profileCity != null && profileCity.isNotEmpty && mounted) {
        setState(() {
          _userActualCity = profileCity;
          selectedArea = profileCity;
        });
      }

      // Check if user lat/lng is already available from profile or sign in
      final latStr = user?.latitude ?? signIn?.user.latitude;
      final lngStr = user?.longitude ?? signIn?.user.longitude;
      if (latStr != null && lngStr != null) {
        final lat = double.tryParse(latStr);
        final lng = double.tryParse(lngStr);
        if (lat != null && lng != null && mounted) {
          setState(() {
            _userLocation = LatLng(lat, lng);
            _isLoadingLocation = false;
          });
          ref.read(locationStateProvider.notifier).updateCoordinates(lat, lng);
        }
      }

      // Explicitly request permissions before getting location
      await _requestPermissionsAndSetLocation();
    });
  }

  void _mapLog(String message) {
    debugPrint('🗺️ [ADD_BOOKING_MAP] $message');
  }

  Future<void> _requestPermissionsAndSetLocation() async {
    try {
      _mapLog('_requestPermissionsAndSetLocation started');

      // 1. Check if location services are enabled
      final isServiceEnabled = await MapService().isLocationServiceEnabled();
      if (!isServiceEnabled) {
        _mapLog('Location services are disabled');
        if (mounted) {
          setState(() {
            _isLoadingLocation = false;
            _locationError = true;
          });
        }
        return;
      }

      // 2. Check and request permission
      LocationPermission permission = await MapService()
          .checkLocationPermission();
      _mapLog('Current location permission: $permission');

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        _mapLog(
          'Permission is denied/unableToDetermine, requesting permission...',
        );
        permission = await MapService().requestLocationPermission();
        _mapLog('Permission after request: $permission');

        if (permission == LocationPermission.denied ||
            permission == LocationPermission.unableToDetermine) {
          if (mounted) {
            setState(() {
              _isLoadingLocation = false;
              _locationError = true;
            });
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _isLoadingLocation = false;
            _locationError = true;
          });
        }
        return;
      }

      _mapLog('Calling _setInitialLocation...');
      await _setInitialLocation();
    } catch (e, stackTrace) {
      _mapLog('ERROR in _requestPermissionsAndSetLocation: $e');
      _mapLog('STACK: $stackTrace');
      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
          _locationError = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initMarkerIcons() async {
    _markerIcons['A'] = await _createCustomMarker(Colors.green, 'A');
    _markerIcons['R'] = await _createCustomMarker(Colors.amber, 'R');
    _markerIcons['X'] = await _createCustomMarker(Colors.red, 'X');
    if (mounted) setState(() {});
  }

  Future<BitmapDescriptor> _createCustomMarker(Color color, String text) async {
    final ui.PictureRecorder pictureRecorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(pictureRecorder);
    const double size = 80.0;
    const double radius = size / 2;

    // Draw background circle with shadow
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(
      const Offset(radius, radius + 2),
      radius - 2,
      shadowPaint,
    );

    final Paint paint = Paint()..color = color;
    canvas.drawCircle(const Offset(radius, radius), radius - 4, paint);

    // Draw white border
    final Paint borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(const Offset(radius, radius), radius - 4, borderPaint);

    // Draw text
    final TextPainter textPainter = TextPainter(
      textDirection: ui.TextDirection.ltr,
    );
    textPainter.text = TextSpan(
      text: text,
      style: GoogleFonts.poppins(
        fontSize: 36.0,
        color: Colors.white,
        fontWeight: FontWeight.bold,
      ),
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(radius - textPainter.width / 2, radius - textPainter.height / 2),
    );

    final image = await pictureRecorder.endRecording().toImage(
      size.toInt(),
      size.toInt(),
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(data!.buffer.asUint8List());
  }

  Future<void> _setInitialLocation() async {
    _mapLog('_setInitialLocation called');
    setState(() {
      _isLoadingLocation = true;
      _locationError = false;
    });

    _mapLog(
      'Before getCurrentPosition | '
      'mounted=$mounted | '
      '_isLoadingLocation=$_isLoadingLocation | '
      '_locationError=$_locationError | '
      '_userLocation=$_userLocation',
    );

    try {
      final position = await MapService().getCurrentPosition();
      _mapLog('Position result: $position');
      if (position != null) {
        _mapLog(
          'Position received | '
          'lat=${position.latitude}, lng=${position.longitude}',
        );
        if (mounted) {
          // Check if it's the default emulator location (0.0, 0.0)
          if (position.latitude == 0.0 && position.longitude == 0.0) {
            _mapLog(
              'ERROR: Received 0.0,0.0 location. Map will show location error.',
            );
            setState(() {
              _isLoadingLocation = false;
              _locationError = true;
            });
            return;
          }

          setState(() {
            _userLocation = LatLng(position.latitude, position.longitude);
            _isLoadingLocation = false;
          });
          ref
              .read(locationStateProvider.notifier)
              .updateCoordinates(position.latitude, position.longitude);

          _mapLog(
            'Location state updated | '
            '_userLocation=$_userLocation | '
            '_isLoadingLocation=$_isLoadingLocation | '
            '_locationError=$_locationError',
          );

          // Get and print current lat/lng address whenever screen opens
          final address = await MapService().coordinatesToAddress(
            position.latitude,
            position.longitude,
          );
          _mapLog(
            'AddBookingScreen Opened -> Address: ${address ?? "Address not found"}',
          );
          debugPrint('==================================================');
          debugPrint('📍 [AddBookingScreen Open] Current Location:');
          debugPrint(
            '🌐 Lat: ${position.latitude}, Lng: ${position.longitude}',
          );
          debugPrint('🏠 Address: ${address ?? "Address not found"}');
          debugPrint('==================================================');

          // If actual city wasn't available from user profile, resolve it from coordinates
          try {
            final placemark = await MapService().getPlacemark(
              position.latitude,
              position.longitude,
            );
            final geoCity =
                (placemark?.locality != null &&
                    placemark!.locality!.trim().isNotEmpty)
                ? placemark.locality!.trim()
                : placemark?.subAdministrativeArea?.trim();
            if (geoCity != null && geoCity.isNotEmpty && mounted) {
              setState(() {
                _userGeoCity = geoCity;
                _userActualCity ??= geoCity;
                selectedArea ??= geoCity;
              });
            }
          } catch (e) {
            _mapLog('Could not resolve actual city from coordinates: $e');
          }
        } else {
          _mapLog(
            'Widget not mounted after position result. Skipping setState.',
          );
        }
      } else {
        _mapLog('ERROR: Position is NULL. Location error will be shown.');
        if (mounted) {
          setState(() {
            _isLoadingLocation = false;
            _locationError = true;
          });
        }
      }
    } catch (e, stackTrace) {
      _mapLog('ERROR in _setInitialLocation: $e');
      _mapLog('STACK: $stackTrace');

      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
          _locationError = true;
        });
      }
    }
  }

  // void _onMapTypeButtonPressed() {
  //   setState(() {
  //     if (_currentMapType == MapType.normal) {
  //       _currentMapType = MapType.satellite;
  //     } else if (_currentMapType == MapType.satellite) {
  //       _currentMapType = MapType.hybrid;
  //     } else {
  //       _currentMapType = MapType.normal;
  //     }
  //   });
  // }

  // final List<String> sports = [
  //   'Cricket',
  //   'Basketball',
  //   'Football',
  //   'Tennis',
  //   'Badminton',
  //   'Volleyball',
  // ];

  // final List<String> areas = [
  //   'Jamtha Stadium, Nagpur',
  //   'Wankhede Stadium, Mumbai',
  //   'Eden Gardens, Kolkata',
  //   'Chinnaswamy Stadium, Bangalore',
  // ];

  @override
  Widget build(BuildContext context) {
    final nearbyClubsAsync = ref.watch(nearbyClubsProvider);
    if (nearbyClubsAsync.hasValue && nearbyClubsAsync.value != null) {
      _cachedNearbyClubs = nearbyClubsAsync.value!;
    }

    // Listen for nearby clubs changes to update map camera and show empty state.
    // Only react after the user has explicitly triggered a search (_hasSearched).
    ref.listen<AsyncValue<List<NearbyClubBranch>>>(nearbyClubsProvider, (
      previous,
      next,
    ) {
      if (!_hasSearched) return; // ignore idle initial state
      if (next.hasError) {
        // Handled by map overlay
      } else if (!next.isLoading && next.hasValue) {
        final clubs = next.value!;

        // // Auto-select first club if none selected
        // if (clubs.isNotEmpty && !isClubSelected) {
        //   _onSelectClub(clubs.first);
        // }

        // If clubs list is empty, show a snackbar (only if we just finished loading or transitioned to empty)
        if (clubs.isEmpty &&
            (previous == null ||
                previous.isLoading ||
                (previous.hasValue && previous.value!.isNotEmpty))) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppStrings.noClubsFound,
                style: GoogleFonts.poppins(),
              ),
              backgroundColor: Colors.orange,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
          );
        }
      }
    });

    return Scaffold(
      backgroundColor: AppTheme.appBarBackground,
      appBar: CustomAppBar(
        title: AppStrings.addBooking,
        role: widget.role,
        backgroundColor: Color(0xFFEFF6FF),
      ),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      SizedBox(height: 12.h),
                      // Sports Type Section
                      _buildSportsTypeSection(),
                      SizedBox(height: 8.h),

                      // Select Club Section
                      _buildSelectClubSection(),
                      SizedBox(height: 16.h),

                      // Nearby Branches Section
                      _buildNearbyBranchesSection(),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: AppTheme.appBarBackground,
            child: _buildBookingStepBar(context),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingStepBar(BuildContext context) {
    final bool isNextEnabled = selectedClubData != null;

    return BookingStepBar(
      role: widget.role,
      isNextActive: isNextEnabled,
      showNextIcon: false,
      onCancel: () => Navigator.of(context).pop(),
      onPrevious: () => Navigator.of(context).pop(),
      onNext: () {
        if (isNextEnabled) {
          _handleNext();
        }
      },
      showPrevious: false,
    );
  }

  Widget _buildSportsTypeSection() {
    final sportsAsync = ref.watch(sportsProvider);
    final selectedSportId = ref.watch(selectedSportProvider);

    return Padding(
      padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 8.h),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.userCardGradient,
          border: Border.all(color: Colors.white, width: 1.w),
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              spreadRadius: 0,
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(14.0.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.sportsType,
                style: GoogleFonts.poppins(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1B263B),
                ),
              ),
              SizedBox(height: 10.h),
              sportsAsync.when(
                loading: () => _buildSportsShimmer(),
                error: (e, _) => Text(AppErrorStrings.failedToLoadSports),
                data: (sportsList) {
                  if (sportsList.isEmpty) {
                    return Text(AppStrings.noSportsAvailable);
                  }

                  // When no sport is selected yet, show the placeholder hint
                  final String displayValue = selectedSportId == null
                      ? AppStrings.selectSport
                      : (sportsList
                            .firstWhere(
                              (s) => s.id == selectedSportId,
                              orElse: () => sportsList.first,
                            )
                            .sportsName);

                  return BuildSearchField(
                    label: AppStrings.sportsType,
                    value: displayValue,
                    onTap: () => _showSportsPicker(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSportsShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Container(width: 20, height: 20, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Container(height: 16, color: Colors.white)),
            const Icon(Icons.arrow_drop_down, color: Colors.white),
          ],
        ),
      ),
    );
  }

  void _showSportsPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Consumer(
          builder: (context, ref, child) {
            final sportsAsync = ref.watch(sportsProvider);

            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
              ),
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle bar
                  Container(
                    width: 40.w,
                    height: 4.h,
                    margin: EdgeInsets.only(bottom: 20.h),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                  Text(
                    AppStrings.sportsType,
                    style: GoogleFonts.poppins(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1B263B),
                    ),
                  ),
                  SizedBox(height: 20.h),

                  sportsAsync.when(
                    loading: () => _buildPickerShimmer(),
                    error: (error, stackTrace) => Padding(
                      padding: EdgeInsets.all(40.r),
                      child: Center(
                        child: Text(
                          AppErrorStrings.failedToLoadSports,
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF1B263B),
                          ),
                        ),
                      ),
                    ),
                    data: (sports) {
                      if (sports.isEmpty) {
                        return Padding(
                          padding: EdgeInsets.all(40.r),
                          child: Center(
                            child: Text(
                              AppStrings.noSportsAvailable,
                              style: GoogleFonts.poppins(
                                color: const Color(0xFF1B263B),
                              ),
                            ),
                          ),
                        );
                      }

                      return Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: sports.length,
                          separatorBuilder: (_, __) => const Divider(
                            color: Color(0xFFE2E8F0),
                            height: 1,
                          ),
                          itemBuilder: (context, index) {
                            final sport = sports[index];
                            final currentSelectedId = ref.watch(
                              selectedSportProvider,
                            );
                            // No auto-selection: highlight only the explicitly chosen sport
                            final isSelected =
                                currentSelectedId != null &&
                                currentSelectedId == sport.id;

                            return ListTile(
                              onTap: () {
                                ref.read(selectedSportProvider.notifier).state =
                                    sport.id;
                                Navigator.pop(context);
                                _handleApplyFilters();
                              },
                              leading: Icon(
                                isSelected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_unchecked,
                                color: isSelected
                                    ? const Color(0xFF1B263B)
                                    : Colors.grey[400],
                              ),
                              title: Text(
                                sport.sportsName,
                                style: GoogleFonts.poppins(
                                  fontSize: 16.sp,
                                  color: const Color(0xFF1B263B),
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                              trailing: isSelected
                                  ? const Icon(
                                      Icons.check_circle,
                                      color: Color(0xFF1B263B),
                                    )
                                  : null,
                            );
                          },
                        ),
                      );
                    },
                  ),
                  SizedBox(height: 20.h),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPickerShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Column(
        children: List.generate(
          5,
          (index) => Padding(
            padding: EdgeInsets.symmetric(vertical: 8.h),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: 16.w),
                Container(height: 20, width: 150.w, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectClubSection() {
    return Padding(
      padding: EdgeInsets.fromLTRB(12.w, 0.h, 12.w, 0.h),
      child: Container(
        padding: EdgeInsets.fromLTRB(8.w, 8.h, 8.w, 8.h),
        decoration: BoxDecoration(
          gradient: AppTheme.userCardGradient,
          border: Border.all(color: Colors.white, width: 1.w),
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              spreadRadius: 0,
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            _buildSelectClubHeader(),
            ClipRRect(
              borderRadius: BorderRadius.circular(10.r),
              child: _buildMapSection(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectClubHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              AppStrings.selectClub,
              style: GoogleFonts.poppins(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1B263B),
              ),
            ),
            SizedBox(width: 8.w),
            // Flexible(
            //   child: InkWell(
            //     onTap: () => _showDatePicker(),
            //     borderRadius: BorderRadius.circular(20.r),
            //     child: Container(
            //       padding: EdgeInsets.symmetric(
            //         horizontal: 10.w,
            //         vertical: 6.h,
            //       ),
            //       decoration: BoxDecoration(
            //         gradient: AppTheme.collapseArrowGradient,
            //         // border: Border.all(color: Colors.white, width: 2.w),
            //         borderRadius: BorderRadius.circular(6.r),
            //         boxShadow: [
            //           BoxShadow(
            //             color: Colors.black.withValues(alpha: 0.08),
            //             spreadRadius: 0,
            //             blurRadius: 6,
            //             offset: const Offset(0, 3),
            //           ),
            //         ],
            //       ),
            //       child: Row(
            //         mainAxisSize: MainAxisSize.min,
            //         children: [
            //           Flexible(
            //             child: Text.rich(
            //               TextSpan(
            //                 style: GoogleFonts.poppins(
            //                   fontSize: 8.sp,
            //                   color: const Color(0xFF1B263B),
            //                 ),
            //                 children: [
            //                   TextSpan(
            //                     text: '${AppStrings.searchClubAvailability}: ',
            //                     style: const TextStyle(
            //                       fontWeight: FontWeight.w800,
            //                     ),
            //                   ),
            //                   TextSpan(
            //                     text: _formatPillDate(selectedDate),
            //                     style: const TextStyle(
            //                       fontWeight: FontWeight.w700,
            //                     ),
            //                   ),
            //                 ],
            //               ),
            //               overflow: TextOverflow.ellipsis,
            //               maxLines: 1,
            //             ),
            //           ),
            //           SizedBox(width: 4.w),
            //           Image.asset(
            //             'assets/icons/calendar_icon2.png',
            //             width: 10.w,
            //             height: 10.h,
            //           ),
            //         ],
            //       ),
            //     ),
            //   ),
            // ),
          ],
        ),
        SizedBox(height: 12.h),

        // Search By Area & City
        Text(
          AppStrings.searchByCityAndArea,
          style: GoogleFonts.poppins(
            fontSize: 10.sp,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 8.h),

        BuildSearchField(
          label: AppStrings.searchByCityAndArea,
          value: selectedArea ?? AppStrings.selectCity,
          icon: Icons.location_on,
          onTap: () => _showAreaPicker(),
        ),

        SizedBox(height: 16.h),

        // Distance Range Slider
        DistanceSliderWidget(
          distanceRange: distanceRange,
          onChanged: (values) {
            setState(() {
              distanceRange = values;
            });
          },
          onChangeEnd: (values) {
            _handleApplyFilters();
          },
        ),
        SizedBox(height: 16.h),
      ],
    );
  }

  Widget _buildMapSection() {
    final nearbyClubsAsync = ref.watch(nearbyClubsProvider);
    final locationState = ref.watch(locationStateProvider);

    _mapLog(
      '_buildMapSection called | '
      '_hasSearched=$_hasSearched | '
      '_isLoadingLocation=$_isLoadingLocation | '
      '_locationError=$_locationError | '
      '_userLocation=$_userLocation | '
      'locationStateStatus=${locationState.status} | '
      'nearbyLoading=${nearbyClubsAsync.isLoading} | '
      'nearbyHasError=${nearbyClubsAsync.hasError} | '
      'nearbyHasValue=${nearbyClubsAsync.hasValue}',
    );

    final currentUser = ref.watch(currentUserProvider);
    final signIn = ref.watch(signInResponseProvider);
    final hasUserCoords =
        _userLocation != null ||
        (locationState.status == LocationStatus.granted &&
            locationState.coordinates != null) ||
        (currentUser?.latitude != null && currentUser?.longitude != null) ||
        (signIn?.user.latitude != null && signIn?.user.longitude != null);

    if (!hasUserCoords &&
        locationState.status != LocationStatus.granted &&
        locationState.status != LocationStatus.loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: LocationBannerWidget(),
      );
    }

    final rawClubs = _cachedNearbyClubs;

    if (_isLoadingLocation) {
      return Container(
        height: _hasSearched ? 300.h : 280.h,
        width: double.infinity,
        margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: _buildLocationOverlay(
          isLoading: true,
          message: AppStrings.findingLocation,
        ),
      );
    } else if (_hasSearched && nearbyClubsAsync.isLoading && rawClubs.isEmpty) {
      return Container(
        height: _hasSearched ? 300.h : 280.h,
        width: double.infinity,
        margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: _buildLocationOverlay(
          isLoading: true,
          message: AppStrings.searchingForClubs,
        ),
      );
    } else if (_locationError) {
      return Container(
        height: _hasSearched ? 300.h : 280.h,
        width: double.infinity,
        margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: _buildLocationOverlay(
          isLoading: false,
          message: AppErrorStrings.couldNotGetLocation,
          onRetry: _requestPermissionsAndSetLocation,
        ),
      );
    } else if (nearbyClubsAsync.hasError && rawClubs.isEmpty) {
      return Container(
        height: _hasSearched ? 300.h : 280.h,
        width: double.infinity,
        margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: _buildLocationOverlay(
          isLoading: false,
          message: AppErrorStrings.clubSearchUnavailable,
          onRetry: _handleApplyFilters,
        ),
      );
    }

    final isActualCity = _isActualCityPassing;
    final effectiveLat = isActualCity
        ? (_userLocation?.latitude ??
              locationState.coordinates?.latitude ??
              double.tryParse(
                currentUser?.latitude ?? signIn?.user.latitude ?? '',
              ))
        : null;
    final effectiveLon = isActualCity
        ? (_userLocation?.longitude ??
              locationState.coordinates?.longitude ??
              double.tryParse(
                currentUser?.longitude ?? signIn?.user.longitude ?? '',
              ))
        : null;

    // Filter raw clubs locally by distance Range on the fly
    final filteredClubs = rawClubs.where((club) {
      if (!isActualCity || club.distanceMiles == 0) {
        return true;
      }
      return club.distanceMiles >= distanceRange.start &&
          club.distanceMiles <= distanceRange.end;
    }).toList();

    return NearestClubsMapWidget(
      isFromAddBooking: true,
      mapData: filteredClubs.map((b) => b.toMapData()).toList(),
      userLatitude: effectiveLat,
      userLongitude: effectiveLon,
      pushToDetails: false,
      onSelectClub: (mapData) {
        final branch = rawClubs.firstWhere(
          (b) => b.branchId == mapData.branchId,
        );
        _onSelectClub(branch);
      },
    );
  }

  void _onSelectClub(NearbyClubBranch branch) {
    setState(() {
      selectedClub = branch.branchName;
      selectedClubData = branch.toClubItem();
      isClubSelected = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    });
  }

  Widget _buildLocationOverlay({
    required bool isLoading,
    String? message,
    VoidCallback? onRetry,
  }) {
    if (isLoading) {
      return Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.map_outlined, size: 48.w, color: Colors.white),
                SizedBox(height: 16.h),
                Container(
                  height: 20.h,
                  width: 150.w,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.location_off_rounded,
                  size: 32.w,
                  color: Colors.red.shade300,
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                message ?? AppErrorStrings.locationNotFound,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 14.sp,
                  color: Colors.grey.shade800,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                AppStrings.pleaseCheckConnection,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 12.sp,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w400,
                ),
              ),
              SizedBox(height: 20.h),
              ElevatedButton.icon(
                onPressed: onRetry ?? _setInitialLocation,
                icon: Icon(Icons.refresh_rounded, size: 18.w),
                label: Text(
                  AppStrings.retry,
                  style: GoogleFonts.poppins(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.blue.shade600,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(
                    horizontal: 20.w,
                    vertical: 10.h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.r),
                    side: BorderSide(color: Colors.blue.shade100),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNearbyBranchesSection() {
    final nearbyClubsAsync = ref.watch(nearbyClubsProvider);

    if (nearbyClubsAsync.isLoading && _cachedNearbyClubs.isEmpty) {
      return _buildBranchesShimmer();
    }
    if (nearbyClubsAsync.hasError && _cachedNearbyClubs.isEmpty) {
      return const SizedBox.shrink();
    }

    final nearbyClubs = _cachedNearbyClubs;
    if (nearbyClubs.isEmpty && !isClubSelected) {
      return const SizedBox.shrink();
    }

    final filteredNearbyClubs = selectedClubData == null
        ? nearbyClubs
        : nearbyClubs
              .where((branch) => branch.branchId != selectedClubData!.id)
              .toList();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Clubs',
            style: GoogleFonts.poppins(
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 12.h),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filteredNearbyClubs.length + (isClubSelected ? 1 : 0),
            separatorBuilder: (context, index) => SizedBox(height: 14.h),
            itemBuilder: (context, index) {
              if (index == filteredNearbyClubs.length && isClubSelected) {
                return _buildSelectedClubSection();
              }

              final branch = filteredNearbyClubs[index];
              final clubItem = branch.toClubItem();

              final favState = ref.watch(
                clubFavouriteProvider(branch.branchId),
              );
              final isFavorite = favState.value ?? branch.isFavorite;

              return ClubCard(
                clubItem: clubItem,
                branches: branch.branches,
                courts: branch.courtsCount,
                statusText: branch.displayStatus,
                isSelected: false,
                isFavorite: isFavorite,
                onFavoriteToggle: () async {
                  AppLoader.show(context);
                  try {
                    final messenger = ScaffoldMessenger.of(context);
                    final response = await ref
                        .read(clubFavouriteProvider(branch.branchId).notifier)
                        .toggleFavouriteWithClubId();
                    if (!mounted || response == null) return;
                    messenger
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            response.isFavorite == 1
                                ? 'Favourite added successfully'
                                : 'Favourite removed successfully',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                  } finally {
                    if (mounted) {
                      AppLoader.hide(context);
                    }
                  }
                },
                onTap: () => _onSelectClub(branch),
              );
            },
          ),
          SizedBox(height: 8.h),
        ],
      ),
    );
  }

  Widget _buildBranchesShimmer() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              height: 24.h,
              width: 150.w,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
          ),
          SizedBox(height: 12.h),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 3,
            separatorBuilder: (context, index) => SizedBox(height: 16.h),
            itemBuilder: (context, index) => Shimmer.fromColors(
              baseColor: Colors.grey[300]!,
              highlightColor: Colors.grey[100]!,
              child: Container(
                height: 140.h,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool get _isActualCityPassing {
    if (selectedArea == null || selectedArea!.trim().isEmpty) {
      return true;
    }
    final sel = selectedArea!.trim().toLowerCase();
    final profileCity = ref.read(currentUserProvider)?.city?.trim();

    bool matches(String? city) {
      if (city == null || city.trim().isEmpty) return false;
      final c = city.trim().toLowerCase();
      if (sel == c) return true;
      if (c.split(',').first.trim() == sel.split(',').first.trim()) return true;
      if (c.contains(sel) || sel.contains(c)) return true;
      return false;
    }

    if (matches(profileCity) ||
        matches(_userActualCity) ||
        matches(_userGeoCity)) {
      return true;
    }

    return false;
  }

  Future<void> _handleApplyFilters() async {
    _mapLog('_handleApplyFilters called');
    if (!_hasSearched) {
      _mapLog('First search triggered. Setting _hasSearched=true');
      setState(() => _hasSearched = true);
    }

    final formattedDate =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    final selectedSportId = ref.read(selectedSportProvider);
    final sportsList = ref.read(sportsProvider).value;
    final sportName = selectedSportId != null && sportsList != null
        ? sportsList
              .firstWhere(
                (s) => s.id == selectedSportId,
                orElse: () => sportsList.first,
              )
              .sportsName
        : null;

    final isActualCity = _isActualCityPassing;

    _mapLog(
      'Search params | '
      'distanceFrom=${distanceRange.start} | '
      'distanceTo=${distanceRange.end} | '
      'selectedDate=$formattedDate | '
      'clubType=${ref.read(clubTypeProvider)} | '
      'selectedSport=${ref.read(selectedSportProvider)} | '
      '_userLocation=$_userLocation | '
      'selectedArea=$selectedArea | '
      'isActualCityPassing=$isActualCity',
    );

    // If user selected a city from the dropdown that is NOT their actual city:
    // Only pass the city chosen from dropdown. Do NOT send lat/lng.
    if (!isActualCity) {
      _mapLog('Non-actual city selected ("$selectedArea"). Omitting lat/lng.');
      debugPrint('==================================================');
      debugPrint(
        '🚀 [AddBookingScreen] Requesting Nearby Clubs API (City Only):',
      );
      debugPrint('🏙️ City: $selectedArea');
      debugPrint('🌐 Lat/Lng: OMITTED (User chose non-actual city)');
      debugPrint('==================================================');

      // await ref
      //     .read(nearbyClubsProvider.notifier)
      //     .fetchNearbyClubs(
      //   distanceFrom: distanceRange.start,//distanceRange.start
      //   distanceTo: distanceRange.end,//distanceRange.end
      //   lat: null,
      //   lon: null,
      //   type: ref.read(clubTypeProvider),
      //   startDate: formattedDate,//formattedDate
      //   endDate: formattedDate,
      //   startTime: '',
      //   endTime: '',
      //   sportName: sportName,
      //   cityName: selectedArea,
      // );

      await ref
          .read(nearbyClubsProvider.notifier)
          .fetchNearbyClubs(
            distanceFrom: distanceRange.start,//distanceRange.start
            distanceTo: distanceRange.end,//distanceRange.end
            sportName: sportName,
            cityName: selectedArea,
          );
      _mapLog('fetchNearbyClubs completed with city only');
      return;
    }

    if (_userLocation == null) {
      final user = ref.read(currentUserProvider);
      final signIn = ref.read(signInResponseProvider);
      final latStr = user?.latitude ?? signIn?.user.latitude;
      final lngStr = user?.longitude ?? signIn?.user.longitude;
      if (latStr != null && lngStr != null) {
        final lat = double.tryParse(latStr);
        final lng = double.tryParse(lngStr);
        if (lat != null && lng != null) {
          _userLocation = LatLng(lat, lng);
        }
      }
    }

    // Otherwise, actual city was passed (or no city filter specified). Send lat/lng!
    if (_userLocation != null) {
      _mapLog('Using existing user location for nearby clubs API');

      final lat = _userLocation!.latitude;
      final lon = _userLocation!.longitude;

      final address = await MapService().coordinatesToAddress(lat, lon);
      _mapLog(
        'Nearby Clubs API Call -> Lat: $lat, Lng: $lon, Address: ${address ?? "Address not found"}',
      );
      debugPrint('==================================================');
      debugPrint(
        '🚀 [AddBookingScreen] Requesting Nearby Clubs API (With Lat/Lng):',
      );
      debugPrint('🌐 Lat: $lat, Lng: $lon');
      debugPrint('🏠 Address: ${address ?? "Address not found"}');
      debugPrint('🏙️ City: $selectedArea');
      debugPrint('==================================================');

      await ref
          .read(nearbyClubsProvider.notifier)
          .fetchNearbyClubs(
            distanceFrom: distanceRange.start,
            distanceTo: distanceRange.end,
            lat: lat,
            lon: lon,
            type: ref.read(clubTypeProvider),
            startDate: formattedDate,
            endDate: formattedDate,
            startTime: '',
            endTime: '',
            sportName: sportName,
            cityName: selectedArea,
          );
      _mapLog('fetchNearbyClubs completed using existing location');
      return;
    }

    _mapLog('User location is NULL. Requesting current position again...');

    // Otherwise get current location
    final position = await MapService().getCurrentPosition();

    _mapLog('Position result in _handleApplyFilters: $position');

    if (position != null) {
      setState(() {
        _userLocation = LatLng(position.latitude, position.longitude);
      });

      _mapLog('User location updated from _handleApplyFilters: $_userLocation');

      final lat = position.latitude;
      final lon = position.longitude;

      final address = await MapService().coordinatesToAddress(lat, lon);
      _mapLog(
        'Nearby Clubs API Call -> Lat: $lat, Lng: $lon, Address: ${address ?? "Address not found"}',
      );
      debugPrint('==================================================');
      debugPrint(
        '🚀 [AddBookingScreen] Requesting Nearby Clubs API (With Lat/Lng):',
      );
      debugPrint('🌐 Lat: $lat, Lng: $lon');
      debugPrint('🏠 Address: ${address ?? "Address not found"}');
      debugPrint('🏙️ City: $selectedArea');
      debugPrint('==================================================');

      // Fetch nearby clubs using the API
      await ref
          .read(nearbyClubsProvider.notifier)
          .fetchNearbyClubs(
            distanceFrom: distanceRange.start,
            distanceTo: distanceRange.end,
            lat: lat,
            lon: lon,
            type: ref.read(clubTypeProvider),
            startDate: formattedDate,
            endDate: formattedDate,
            startTime: '',
            endTime: '',
            sportName: sportName,
            cityName: selectedArea,
          );

      _mapLog('fetchNearbyClubs completed after getting current position');
    } else {
      _mapLog('ERROR: Position is NULL in _handleApplyFilters');

      if (mounted) {
        setState(() {
          _locationError = true;
        });
      }
    }
  }

  Widget _buildSelectedClubSection() {
    if (selectedClubData == null) {
      return const SizedBox();
    }

    final club = selectedClubData!;
    final favState = ref.watch(clubFavouriteProvider(club.id));
    final isFavorite = favState.value ?? club.isFavorite;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 6.h, bottom: 10.h),
          child: Text(
            'Selected Club',
            style: GoogleFonts.poppins(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF5A5A5A),
            ),
          ),
        ),
        ClubCard(
          clubItem: club,
          branches: club.branches,
          courts: club.courts,
          statusText: club.displayStatus,
          isSelected: true,
          isFavorite: isFavorite,
          onFavoriteToggle: () async {
            AppLoader.show(context);
            try {
              final messenger = ScaffoldMessenger.of(context);
              final response = await ref
                  .read(clubFavouriteProvider(club.id).notifier)
                  .toggleFavouriteWithClubId();
              if (!mounted || response == null) return;
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      response.isFavorite == 1
                          ? 'Favourite added successfully'
                          : 'Favourite removed successfully',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
            } finally {
              if (mounted) {
                AppLoader.hide(context);
              }
            }
          },
          onTap: () {},
        ),
      ],
    );
  }

  void _showAreaPicker() {
    final sidebarTheme = RoleSidebarThemes.of(widget.role ?? UserRole.member);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CityPickerSheet(
        sidebarTheme: sidebarTheme,
        initialSelectedCity: selectedArea,
        onCitySelected: (cityName) {
          setState(() => selectedArea = cityName);
          _handleApplyFilters();
        },
      ),
    ).whenComplete(() {
      // Reset search state once the sheet is fully dismissed.
      if (mounted) ref.read(citySearchQueryProvider.notifier).state = null;
    });
  }

  void _showDatePicker() async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime initialDate = selectedDate.isBefore(today)
        ? today
        : selectedDate;
    final primaryNavy = AppTheme.onboardingActiveNavy;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryNavy,
              onPrimary: AppTheme.white,
              surface: AppTheme.white,
              onSurface: primaryNavy,
            ),
            datePickerTheme: DatePickerThemeData(
              headerBackgroundColor: primaryNavy,
              headerForegroundColor: AppTheme.white,
              backgroundColor: AppTheme.white,
              dayStyle: GoogleFonts.montserrat(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: primaryNavy,
                textStyle: GoogleFonts.poppins(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
      _handleApplyFilters();
    }
  }

  void _handleNext() {
    int? currentSportId = ref.read(selectedSportProvider);
    final sportsAsync = ref.read(sportsProvider);
    final currentUserId = ref.read(userIdProvider);

    // If no sport was explicitly selected, default to Cricket or the first available sport
    if (currentSportId == null &&
        sportsAsync.hasValue &&
        sportsAsync.value!.isNotEmpty) {
      final cricketSport = sportsAsync.value!.firstWhere(
        (s) => s.sportsName.toLowerCase() == 'cricket',
        orElse: () => sportsAsync.value!.first,
      );
      currentSportId = cricketSport.id;
    }

    if (selectedClubData == null ||
        currentSportId == null ||
        currentUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            currentUserId == null
                ? 'Unable to prepare booking payload. Please sign in again.'
                : AppStrings.pleaseSelectSportAndClub,
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    sportsAsync.whenData((sportsList) {
      final selectedSport = sportsList.firstWhere(
        (sport) => sport.id == currentSportId,
      );

      debugPrint(
        "SelectedSport : ${selectedSport.sportsName} selectedDate : $selectedDate distanceRange : $distanceRange role : ${widget.role}",
      );

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => SelectedClubBookingScreen(
            club: selectedClubData!,
            selectedSport: selectedSport,
            selectedDate: selectedDate,
            distanceRange: distanceRange,
            bookingRequestData: {
              'user_id': currentUserId,
              'sport_id': selectedSport.id,
              'branch_id': selectedClubData!.id,
            },
            role: widget.role,
          ),
        ),
      );
    });
  }

  String _getDayName(int weekday) {
    const days = [
      AppStrings.mon,
      AppStrings.tue,
      AppStrings.wed,
      AppStrings.thu,
      AppStrings.fri,
      AppStrings.sat,
      AppStrings.sun,
    ];
    return days[weekday - 1];
  }

  String _getFullMonthName(int month) {
    const months = [
      AppStrings.january,
      AppStrings.february,
      AppStrings.march,
      AppStrings.april,
      AppStrings.mayLong,
      AppStrings.june,
      AppStrings.july,
      AppStrings.august,
      AppStrings.september,
      AppStrings.october,
      AppStrings.november,
      AppStrings.december,
    ];
    return months[month - 1];
  }

  String _formatPillDate(DateTime date) {
    final dayName = _getDayName(date.weekday);
    final monthName = _getFullMonthName(date.month);
    final day = date.day.toString().padLeft(2, '0');
    return '$dayName, $monthName $day, ${date.year}';
  }
}
