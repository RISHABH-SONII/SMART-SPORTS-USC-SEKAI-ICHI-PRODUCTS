import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/clubs/screens/club_detail_screen.dart';
import 'package:smart_sports/core/services/map_service.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/onboarding/models/landing_data_model.dart';
import 'package:smart_sports/onboarding/providers/landing_provider.dart';
import 'package:smart_sports/shared/widgets/distance_slider_widget.dart';
import 'package:smart_sports/shared/widgets/location_banner_widget.dart';
import 'package:smart_sports/shared/widgets/nearest_clubs_map_widget.dart';

class SliderMap extends ConsumerStatefulWidget {
  final String? searchQuery;
  const SliderMap({super.key, this.searchQuery});

  @override
  ConsumerState<SliderMap> createState() => _SliderMapState();
}

class _SliderMapState extends ConsumerState<SliderMap> {
  RangeValues _distanceRange = const RangeValues(1, 50);
  double? _userLat;
  double? _userLon;
  bool _isLoadingLocation = true;

  static const _metersPerMile = 1609.34;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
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
      // No fallback to static lat/lng anymore
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
        });
      }
    }
  }

  List<MapData>? _filterByDistance(
    List<MapData>? data,
    double? userLat,
    double? userLon,
  ) {
    if (data == null || userLat == null || userLon == null) return data;
    final minMeters = _distanceRange.start * _metersPerMile;
    final maxMeters = _distanceRange.end * _metersPerMile;

    return data.where((md) {
      final lat = md.coordinates?.latitude;
      final lon = md.coordinates?.longitude;
      if (lat == null || lon == null) return true;
      final dist = Geolocator.distanceBetween(userLat, userLon, lat, lon);
      return dist >= minMeters && dist <= maxMeters;
    }).toList();
  }

  void _onSelectClub(MapData club) {
    final id = club.clubId ?? club.branchId;
    if (id == null) return;

    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => ClubDetailScreen(clubId: id)));
  }

  @override
  Widget build(BuildContext context) {
    final landingDataAsync = ref.watch(landingDataProvider);
    final locationAsync = ref.watch(landingLocationProvider);

    final rawMapData = landingDataAsync.value?.data?.mapData;
    final locationData = locationAsync.value;

    final effectiveLat = locationData?.latitude ?? _userLat;
    final effectiveLon = locationData?.longitude ?? _userLon;

    final isLocationUnavailable = !_isLoadingLocation && (effectiveLat == null || effectiveLon == null);

    final searchQuery = (widget.searchQuery ?? '').toLowerCase().trim();
    final filteredMapData = _filterByDistance(rawMapData, effectiveLat, effectiveLon)
        ?.where((md) {
          if (searchQuery.isEmpty) return true;
          final name = (md.branchName ?? '').toLowerCase();
          return name.contains(searchQuery);
        })
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: DistanceSliderWidget(
            distanceRange: _distanceRange,
            onChanged: (values) {
              setState(() => _distanceRange = values);
            },
            onChangeEnd: (_) => setState(() {}),
          ),
        ),

        // ── Map (onboarding style, filtered by range) ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _isLoadingLocation
              ? Container(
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
                        child: CircularProgressIndicator(),
                      ),
                    ),
                  ),
                )
              : isLocationUnavailable
                  ? const LocationBannerWidget()
                  : landingDataAsync.when(
                      data: (_) => NearestClubsMapWidget(
                        mapData: filteredMapData,
                        userLatitude: effectiveLat,
                        userLongitude: effectiveLon,
                        onSelectClub: _onSelectClub,
                        pushToDetails: false,
                        distanceRange: _distanceRange,
                      ),
                  loading: () => Container(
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
                  error: (e, _) => Container(
                    height: 180,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF30BE4C), width: 1.5),
                    ),
                    child: const Center(
                      child: Text(
                        'Map unavailable',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),
                ),
        ),

        const SizedBox(height: 8),
      ],
    );
  }
}
