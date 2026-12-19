import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:smart_sports/clubs/screens/club_detail_screen.dart';
import 'package:smart_sports/core/services/map_service.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/onboarding/models/landing_data_model.dart';

class NearestClubsMapWidget extends StatefulWidget {
  final List<MapData>? mapData;
  final double? userLatitude;
  final double? userLongitude;
  final Function(MapData) onSelectClub;
  final bool pushToDetails;
  final String? location;
  final bool showLocation;
  final RangeValues? distanceRange;
  final bool showLegend;
  final bool showOuterContainer;
  final bool showGeofence;
  final double? geofenceRadius;
  final String? geofenceUnit;
  final List<int>? selectedClubIds;
  final bool isFromAddBooking;

  const NearestClubsMapWidget({
    super.key,
    required this.mapData,
    this.userLatitude,
    this.userLongitude,
    required this.onSelectClub,
    this.pushToDetails = true,
    this.location,
    this.showLocation = false,
    this.distanceRange,
    this.showLegend = true,
    this.showOuterContainer = true,
    this.showGeofence = false,
    this.geofenceRadius,
    this.geofenceUnit,
    this.selectedClubIds,
    this.isFromAddBooking = false,
  });

  @override
  State<NearestClubsMapWidget> createState() => _NearestClubsMapWidgetState();
}

class _NearestClubsMapWidgetState extends State<NearestClubsMapWidget> {
  GoogleMapController? _mapController;
  final Map<String, BitmapDescriptor> _markerIcons = {};
  MapData? _selectedClub;
  bool _iconsInitialized = false;
  Timer? _cameraDebounceTimer;
  final Map<String, BitmapDescriptor> _distanceLabelIcons = {};
  LatLng? _currentDeviceLocation;

  @override
  void initState() {
    super.initState();
    _initMarkerIcons();
    _updateDistanceTextIcons();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _checkAndRequestLocationPermission();
    });
  }

  @override
  void dispose() {
    _cameraDebounceTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkAndRequestLocationPermission() async {
    try {
      if (!widget.isFromAddBooking &&
          (widget.userLatitude == null || widget.userLongitude == null)) {
        final position = await MapService().getCurrentPosition();
        if (position != null && mounted) {
          setState(() {
            _currentDeviceLocation = LatLng(position.latitude, position.longitude);
          });
          _fitMapToMarkers(immediate: true);
        }
      }
    } catch (e) {
      debugPrint('Error getting location in NearestClubsMapWidget: $e');
    }
  }

  @override
  void didUpdateWidget(covariant NearestClubsMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mapData != oldWidget.mapData && _selectedClub != null) {
      final selectedId = _selectedClub!.branchId ?? _selectedClub!.clubId;
      MapData? refreshed;
      if (widget.mapData != null && selectedId != null) {
        for (final item in widget.mapData!) {
          if ((item.branchId ?? item.clubId) == selectedId) {
            refreshed = item;
            break;
          }
        }
      }
      _selectedClub = refreshed;
    }
    // Move camera to fit markers if data changed, debounced
    if ((widget.mapData != oldWidget.mapData ||
            widget.distanceRange != oldWidget.distanceRange ||
            widget.geofenceRadius != oldWidget.geofenceRadius ||
            widget.geofenceUnit != oldWidget.geofenceUnit ||
            widget.userLatitude != oldWidget.userLatitude ||
            widget.userLongitude != oldWidget.userLongitude) &&
        _mapController != null) {
      _cameraDebounceTimer?.cancel();
      _cameraDebounceTimer = Timer(const Duration(milliseconds: 100), () {
        if (mounted) {
          _fitMapToMarkers(immediate: true);
        }
      });
    }
    if (widget.geofenceRadius != oldWidget.geofenceRadius ||
        widget.geofenceUnit != oldWidget.geofenceUnit ||
        widget.showGeofence != oldWidget.showGeofence ||
        widget.userLatitude != oldWidget.userLatitude ||
        widget.userLongitude != oldWidget.userLongitude ||
        widget.mapData != oldWidget.mapData ||
        !listEquals(widget.selectedClubIds, oldWidget.selectedClubIds)) {
      _updateDistanceTextIcons();
    }
  }

  Future<void> _initMarkerIcons() async {
    _markerIcons['A'] = await _createCustomMarker(const Color(0xFF34C759), 'A');
    _markerIcons['R'] = await _createCustomMarker(Colors.amber, 'R');
    _markerIcons['X'] = await _createCustomMarker(Colors.red, 'X');
    if (mounted) {
      setState(() {
        _iconsInitialized = true;
      });
    }
  }

  Future<BitmapDescriptor> _createCustomMarker(Color color, String text) async {
    final ui.PictureRecorder pictureRecorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(pictureRecorder);
    const double size = 56.0;
    const double radius = size / 2;

    // Draw background circle with shadow
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawCircle(const Offset(radius, radius + 1), radius - 1.5, shadowPaint);

    final Paint paint = Paint()..color = color;
    canvas.drawCircle(const Offset(radius, radius), radius - 3, paint);

    // Draw white border
    final Paint borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawCircle(const Offset(radius, radius), radius - 3, borderPaint);

    // Draw text
    final TextPainter textPainter = TextPainter(textDirection: ui.TextDirection.ltr);
    textPainter.text = TextSpan(
      text: text,
      style: GoogleFonts.poppins(
        fontSize: 25.0,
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

  Future<void> _updateDistanceTextIcons() async {
    if (!widget.showGeofence ||
        widget.userLatitude == null ||
        widget.userLongitude == null ||
        widget.geofenceRadius == null ||
        widget.mapData == null) {
      return;
    }

    final isMiles =
        (widget.geofenceUnit?.toLowerCase() == 'miles' ||
        widget.geofenceUnit?.toLowerCase() == 'mile' ||
        widget.geofenceUnit?.toLowerCase() == 'mi');
    final unitStr = isMiles ? 'Mi' : 'Km';
    final Set<String> neededLabels = {};
    final List<String> labelsToGenerate = [];

    for (int i = 0; i < widget.mapData!.length; i++) {
      final md = widget.mapData![i];
      final lat = md.coordinates?.latitude;
      final lon = md.coordinates?.longitude;
      if (lat != null && lon != null) {
        if (widget.selectedClubIds == null ||
            widget.selectedClubIds!.isEmpty ||
            !_isClubOrBranchSelected(md)) {
          continue;
        }
        final double distanceInMeters = Geolocator.distanceBetween(
          widget.userLatitude!,
          widget.userLongitude!,
          lat,
          lon,
        );
        final double distanceVal = isMiles
            ? distanceInMeters / 1609.344
            : distanceInMeters / 1000.0;

        if (distanceInMeters > 100.0) {
          final labelText = '${distanceVal.toStringAsFixed(1)} $unitStr';
          neededLabels.add(labelText);
          if (!_distanceLabelIcons.containsKey(labelText)) {
            labelsToGenerate.add(labelText);
          }
        }
      }
    }

    // Generate any missing labels
    for (final label in labelsToGenerate) {
      final icon = await _createCustomTextMarker(label);
      _distanceLabelIcons[label] = icon;
    }

    // Clean up labels that are no longer needed
    _distanceLabelIcons.removeWhere((key, _) => !neededLabels.contains(key));

    if (mounted) {
      setState(() {});
    }
  }

  Future<BitmapDescriptor> _createCustomTextMarker(String text) async {
    final ui.PictureRecorder pictureRecorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(pictureRecorder);

    // Style for the main filled text
    final TextPainter textPainter = TextPainter(textDirection: ui.TextDirection.ltr);
    textPainter.text = TextSpan(
      text: text,
      style: GoogleFonts.poppins(
        fontSize: 14.0,
        color: Colors.red,
        fontWeight: FontWeight.bold,
      ),
    );
    textPainter.layout();

    // Style for the white outline/halo (drawn underneath)
    final TextPainter outlinePainter = TextPainter(textDirection: ui.TextDirection.ltr);
    outlinePainter.text = TextSpan(
      text: text,
      style: GoogleFonts.poppins(
        fontSize: 14.0,
        fontWeight: FontWeight.bold,
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..color = Colors.white,
      ),
    );
    outlinePainter.layout();

    final double width = textPainter.width + 10;
    final double height = textPainter.height + 6;

    // Draw outline first
    outlinePainter.paint(canvas, const Offset(5, 3));
    // Draw main text on top
    textPainter.paint(canvas, const Offset(5, 3));

    final image = await pictureRecorder.endRecording().toImage(
      width.toInt(),
      height.toInt(),
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data != null) {
      return BitmapDescriptor.fromBytes(data.buffer.asUint8List());
    }
    return BitmapDescriptor.defaultMarker;
  }

  LatLngBounds _getBoundsOfDistance(double lat, double lon, double maxMiles) {
    final double radiusInMeters = maxMiles * 1609.34;
    final double latDelta = radiusInMeters / 111132.0;
    final double lonDelta = radiusInMeters / (111132.0 * math.cos(lat * math.pi / 180.0));

    return LatLngBounds(
      southwest: LatLng(lat - latDelta, lon - lonDelta),
      northeast: LatLng(lat + latDelta, lon + lonDelta),
    );
  }

  void _fitMapToMarkers({bool immediate = false}) {
    if (_mapController == null) return;

    final double? activeLat =
        widget.userLatitude ??
        (widget.isFromAddBooking ? null : _currentDeviceLocation?.latitude);
    final double? activeLng =
        widget.userLongitude ??
        (widget.isFromAddBooking ? null : _currentDeviceLocation?.longitude);

    if (widget.showGeofence) {
      if (activeLat != null && activeLng != null) {
        final double radiusInMeters = _getGeofenceRadiusInMeters();
        final double radiusMiles = radiusInMeters / 1609.344;
        final double boundsRadiusMiles = math.max(radiusMiles * 1.15, 0.2);

        final bounds = _getBoundsOfDistance(activeLat, activeLng, boundsRadiusMiles);
        final boundsUpdate = CameraUpdate.newLatLngBounds(bounds, 30.0);
        if (immediate) {
          _mapController!.moveCamera(boundsUpdate);
        } else {
          Future.delayed(const Duration(milliseconds: 200), () {
            if (_mapController != null && mounted) {
              _mapController!.animateCamera(boundsUpdate);
            }
          });
        }
      }
      return;
    }

    if (widget.distanceRange != null && activeLat != null && activeLng != null) {
      final bounds = _getBoundsOfDistance(
        activeLat,
        activeLng,
        widget.distanceRange!.end,
      );
      final boundsUpdate = CameraUpdate.newLatLngBounds(bounds, 20.0);
      if (immediate) {
        _mapController!.moveCamera(boundsUpdate);
      } else {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (_mapController != null && mounted) {
            _mapController!.animateCamera(boundsUpdate);
          }
        });
      }
      return;
    }

    if (widget.mapData == null || widget.mapData!.isEmpty) {
      if (activeLat != null && activeLng != null) {
        final posUpdate = CameraUpdate.newCameraPosition(
          CameraPosition(target: LatLng(activeLat, activeLng), zoom: 14.0),
        );
        if (immediate) {
          _mapController!.moveCamera(posUpdate);
        } else {
          Future.delayed(const Duration(milliseconds: 300), () {
            if (_mapController != null && mounted) {
              _mapController!.animateCamera(posUpdate);
            }
          });
        }
      }
      return;
    }

    double minLat = widget.mapData!.first.coordinates?.latitude ?? 0.0;
    double maxLat = widget.mapData!.first.coordinates?.latitude ?? 0.0;
    double minLon = widget.mapData!.first.coordinates?.longitude ?? 0.0;
    double maxLon = widget.mapData!.first.coordinates?.longitude ?? 0.0;

    if (activeLat != null && activeLng != null) {
      minLat = math.min(minLat, activeLat);
      maxLat = math.max(maxLat, activeLat);
      minLon = math.min(minLon, activeLng);
      maxLon = math.max(maxLon, activeLng);
    }

    for (var md in widget.mapData!) {
      final lat = md.coordinates?.latitude;
      final lon = md.coordinates?.longitude;
      if (lat != null && lon != null) {
        minLat = math.min(minLat, lat);
        maxLat = math.max(maxLat, lat);
        minLon = math.min(minLon, lon);
        maxLon = math.max(maxLon, lon);
      }
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLon),
      northeast: LatLng(maxLat, maxLon),
    );

    CameraUpdate boundsUpdate;
    if (minLat == maxLat && minLon == maxLon) {
      boundsUpdate = CameraUpdate.newCameraPosition(
        CameraPosition(target: LatLng(minLat, minLon), zoom: 14.0),
      );
    } else {
      boundsUpdate = CameraUpdate.newLatLngBounds(bounds, 50.0);
    }

    if (immediate) {
      _mapController!.moveCamera(boundsUpdate);
    } else {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (_mapController != null && mounted) {
          _mapController!.animateCamera(boundsUpdate);
        }
      });
    }
  }

  double _getGeofenceRadiusInMeters() {
    final double radiusVal = widget.geofenceRadius ?? 5.0;
    final isMiles =
        (widget.geofenceUnit?.toLowerCase() == 'miles' ||
        widget.geofenceUnit?.toLowerCase() == 'mile' ||
        widget.geofenceUnit?.toLowerCase() == 'mi');

    return isMiles ? radiusVal * 1609.344 : radiusVal * 1000.0;
  }

  Set<Circle> _buildCircles() {
    final Set<Circle> circles = {};
    if (widget.showGeofence && widget.geofenceRadius != null) {
      final double? activeLat =
          widget.userLatitude ??
          (widget.isFromAddBooking ? null : _currentDeviceLocation?.latitude);
      final double? activeLng =
          widget.userLongitude ??
          (widget.isFromAddBooking ? null : _currentDeviceLocation?.longitude);
      if (activeLat != null && activeLng != null) {
        final double radiusInMeters = _getGeofenceRadiusInMeters();
        circles.add(
          Circle(
            circleId: const CircleId('geofence_circle'),
            center: LatLng(activeLat, activeLng),
            radius: radiusInMeters,
            strokeWidth: 2,
            strokeColor: Colors.red,
            fillColor: Colors.red.withValues(alpha: 0.08),
          ),
        );
      }
    }
    return circles;
  }

  bool _isClubOrBranchSelected(MapData md) {
    if (widget.selectedClubIds == null || widget.selectedClubIds!.isEmpty) {
      return false;
    }
    final selectedSet = widget.selectedClubIds!.toSet();
    if (md.branchId != null && selectedSet.contains(md.branchId)) {
      return true;
    }
    if (md.clubId != null && selectedSet.contains(md.clubId)) {
      return true;
    }
    return false;
  }

  Set<Polyline> _buildPolylines() {
    final Set<Polyline> polylines = {};
    final double? activeLat =
        widget.userLatitude ??
        (widget.isFromAddBooking ? null : _currentDeviceLocation?.latitude);
    final double? activeLng =
        widget.userLongitude ??
        (widget.isFromAddBooking ? null : _currentDeviceLocation?.longitude);

    if (widget.showGeofence &&
        activeLat != null &&
        activeLng != null &&
        widget.geofenceRadius != null &&
        widget.mapData != null &&
        widget.selectedClubIds != null &&
        widget.selectedClubIds!.isNotEmpty) {
      final userLatLng = LatLng(activeLat, activeLng);

      for (int i = 0; i < widget.mapData!.length; i++) {
        final md = widget.mapData![i];
        final lat = md.coordinates?.latitude;
        final lon = md.coordinates?.longitude;
        if (lat != null && lon != null) {
          if (!_isClubOrBranchSelected(md)) {
            continue;
          }
          final double distanceInMeters = Geolocator.distanceBetween(
            activeLat,
            activeLng,
            lat,
            lon,
          );

          if (distanceInMeters > 10.0) {
            polylines.add(
              Polyline(
                polylineId: PolylineId(
                  'polyline_to_club_${md.branchId ?? md.clubId ?? i}',
                ),
                points: [userLatLng, LatLng(lat, lon)],
                color: Colors.red,
                width: 3,
              ),
            );
          }
        }
      }
    }
    return polylines;
  }

  @override
  Widget build(BuildContext context) {
    final double? activeLat =
        widget.userLatitude ??
        (widget.isFromAddBooking ? null : _currentDeviceLocation?.latitude);
    final double? activeLng =
        widget.userLongitude ??
        (widget.isFromAddBooking ? null : _currentDeviceLocation?.longitude);

    final Set<Marker> markers = {};
    if (widget.mapData != null && _iconsInitialized) {
      for (int i = 0; i < widget.mapData!.length; i++) {
        final md = widget.mapData![i];
        final lat = md.coordinates?.latitude;
        final lon = md.coordinates?.longitude;
        if (lat != null && lon != null) {
          final statusInfo = _resolveStatusInfo(md, i);
          final BitmapDescriptor icon =
              _markerIcons[statusInfo.code] ?? BitmapDescriptor.defaultMarker;

          markers.add(
            Marker(
              markerId: MarkerId('nearest_clubs_branch_${md.branchId ?? i}'),
              position: LatLng(lat, lon),
              icon: icon,
              onTap: () {
                setState(() {
                  _selectedClub = md;
                });
              },
            ),
          );
        }
      }
    }

    if (activeLat != null && activeLng != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('user_location_marker'),
          position: LatLng(activeLat, activeLng),
          infoWindow: const InfoWindow(title: 'My Location'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          zIndex: 10,
        ),
      );
    }

    if (widget.showGeofence && activeLat != null && activeLng != null) {
      if (widget.mapData != null) {
        final isMiles =
            (widget.geofenceUnit?.toLowerCase() == 'miles' ||
            widget.geofenceUnit?.toLowerCase() == 'mile' ||
            widget.geofenceUnit?.toLowerCase() == 'mi');
        final unitStr = isMiles ? 'Mi' : 'Km';

        for (int i = 0; i < widget.mapData!.length; i++) {
          final md = widget.mapData![i];
          final lat = md.coordinates?.latitude;
          final lon = md.coordinates?.longitude;
          if (lat != null && lon != null) {
            final double distanceInMeters = Geolocator.distanceBetween(
              activeLat,
              activeLng,
              lat,
              lon,
            );
            final double distanceVal = isMiles
                ? distanceInMeters / 1609.344
                : distanceInMeters / 1000.0;

            if (distanceInMeters > 100.0) {
              if (widget.selectedClubIds == null ||
                  widget.selectedClubIds!.isEmpty ||
                  !_isClubOrBranchSelected(md)) {
                continue;
              }
              final labelText = '${distanceVal.toStringAsFixed(1)} $unitStr';
              final icon = _distanceLabelIcons[labelText];

              if (icon != null) {
                final double midLat = (activeLat + lat) / 2;
                final double midLon = (activeLng + lon) / 2;
                markers.add(
                  Marker(
                    markerId: MarkerId('distance_label_${md.branchId ?? md.clubId ?? i}'),
                    position: LatLng(midLat, midLon),
                    icon: icon,
                    anchor: const Offset(0.5, 0.5),
                  ),
                );
              }
            }
          }
        }
      }
    }

    final firstCoord = (widget.mapData != null && widget.mapData!.isNotEmpty)
        ? widget.mapData!.first.coordinates
        : null;
    final LatLng initialPos = widget.userLatitude != null && widget.userLongitude != null
        ? LatLng(widget.userLatitude!, widget.userLongitude!)
        : (firstCoord?.latitude != null && firstCoord?.longitude != null
              ? LatLng(firstCoord!.latitude!, firstCoord.longitude!)
              : (_currentDeviceLocation ?? const LatLng(21.1738, 79.0672)));

    final mapWidget = Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(target: initialPos, zoom: 12.0),
          onMapCreated: (controller) {
            _mapController = controller;
            _fitMapToMarkers();
          },
          markers: markers,
          circles: _buildCircles(),
          polylines: _buildPolylines(),
          myLocationEnabled:
              !widget.showGeofence &&
              (widget.userLatitude != null || !widget.isFromAddBooking),
          zoomControlsEnabled: false,
          myLocationButtonEnabled: false,
          onTap: (_) {
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() {
              _selectedClub = null;
            });
          },
          gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
            Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
          },
        ),
        // Dynamic custom popup info window
        if (_selectedClub != null) _buildCustomInfoWindow(_selectedClub!),
      ],
    );

    if (!widget.showOuterContainer) {
      return mapWidget;
    }

    return Container(
      decoration: BoxDecoration(
        color: widget.isFromAddBooking ? Colors.white : null,
        gradient: !widget.isFromAddBooking ? AppTheme.onboardingCardGradient : null,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Visibility(
            visible: widget.showLocation,
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'Location: ',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.redAccent,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        widget.location ?? 'Address not available',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),

          // Map viewport rounded container
          Container(
            height: 185.h,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(borderRadius: BorderRadius.circular(14), child: mapWidget),
          ),
          if (widget.showLegend) ...[
            const SizedBox(height: 14),

            // Legend Items Row
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 10.w,
                runSpacing: 6.h,
                children: [
                  _buildLegendItem('A', const Color(0xFF34C759), 'Slots Available'),
                  _buildLegendItem('R', Colors.amber, 'Slots Rushing'),
                  _buildLegendItem('X', Colors.red, 'Slots Not Available'),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Guidance Instruction Text
            Center(
              child: Text(
                'You can change the club selection of your choice from Map.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.redAccent,
                  fontSize: 9.5.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLegendItem(String letter, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16.w,
          height: 16.h,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: Text(
              letter,
              style: TextStyle(
                color: Colors.white,
                fontSize: 8.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 2.5),
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF1E293B),
            fontSize: 8.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  ({String code, String label, Color color}) _resolveStatusInfo(
    MapData club, [
    int fallbackIndex = 0,
  ]) {
    final raw = club.slotsStatus
        ?.trim()
        .toLowerCase()
        .replaceAll('-', '_')
        .replaceAll(' ', '_');
    if (raw != null && raw.isNotEmpty) {
      switch (raw) {
        case 'available':
          return (code: 'A', label: 'Available', color: const Color(0xFF22C55E));
        case 'rushing':
        case 'partial':
          return (code: 'R', label: 'Rushing', color: Colors.amber);
        case 'busy':
        case 'booked':
        case 'full':
        case 'unavailable':
        case 'not_available':
        case 'notavailable':
          return (code: 'X', label: 'Busy', color: Colors.red);
      }
    }
    final int statusIndex = (club.branchId ?? fallbackIndex) % 3;
    if (statusIndex == 0) {
      return (code: 'A', label: 'Available', color: const Color(0xFF22C55E));
    } else if (statusIndex == 1) {
      return (code: 'R', label: 'Rushing', color: Colors.amber);
    }
    return (code: 'X', label: 'Busy', color: Colors.red);
  }

  Widget _buildCustomInfoWindow(MapData club) {
    final statusInfo = _resolveStatusInfo(club);
    final String statusText = statusInfo.label;
    final Color statusColor = statusInfo.color;
    final double ratingValue =
        club.exactRating ?? (club.rating as num?)?.toDouble() ?? 0.0;
    final String ratingStr = ratingValue.toStringAsFixed(1);
    final int discount = club.discount ?? 0;

    final String displayLocation = () {
      final city = club.address?.city;
      final state = club.address?.state;
      if (city != null && city.isNotEmpty) {
        if (state != null && state.isNotEmpty) {
          return '$city, $state';
        }
        return city;
      }
      return 'N/A';
    }();

    return Positioned(
      top: 8.h,
      right: 8.w,
      child: PointerInterceptor(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Left pointer triangle
            Padding(
              padding: const EdgeInsets.only(top: 22.0),
              child: CustomPaint(
                size: const Size(7, 11),
                painter: _LeftTrianglePainter(color: Colors.white),
              ),
            ),
            // Floating Card Window
            Container(
              width: 250.w,
              padding: EdgeInsets.all(10.r),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row 1: Title + Available Badge + 3-dots icon
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          club.branchName ?? 'Elite Sports Arena',
                          style: GoogleFonts.poppins(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1B263B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: 4.w),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
                        decoration: BoxDecoration(
                          color: statusColor,
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        child: Text(
                          statusText,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 8.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      SizedBox(width: 2.w),
                      Icon(Icons.more_vert, color: const Color(0xFF007AFF), size: 16.sp),
                    ],
                  ),
                  SizedBox(height: 6.h),

                  // Row 2: Location pill (Left) + Special Discount text (Right)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Location Pill
                      Flexible(
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                          decoration: BoxDecoration(
                            color: const Color(0xFF8BB7FE),
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                          child: Text(
                            displayLocation,
                            style: GoogleFonts.poppins(
                              fontSize: 8.5.sp,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      // Special Discount Text
                      if (discount > 0) ...[
                        SizedBox(width: 8.w),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$discount% Off',
                              style: GoogleFonts.poppins(
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1B263B),
                                height: 1.2,
                              ),
                            ),
                            Text(
                              'SPECIAL DISCOUNT',
                              style: GoogleFonts.poppins(
                                fontSize: 8.5.sp,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF1B263B),
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 8.h),

                  // Row 3: Rating (Left) + Select Club Button (Right)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Rating Block
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rating',
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF8E8E93),
                              fontSize: 8.sp,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 1.h),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                ratingStr,
                                style: GoogleFonts.poppins(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1B263B),
                                ),
                              ),
                              SizedBox(width: 3.w),
                              Row(
                                children: List.generate(5, (idx) {
                                  final starRating = ratingValue;
                                  final isFull = idx < starRating.floor();
                                  final isHalf = !isFull && (idx < starRating);

                                  return Icon(
                                    isFull
                                        ? Icons.star_rounded
                                        : (isHalf
                                              ? Icons.star_half_rounded
                                              : Icons.star_outline_rounded),
                                    color: (isFull || isHalf)
                                        ? const Color(0xFFFFC107)
                                        : const Color(0xFFD1D1D6),
                                    size: 11.sp,
                                  );
                                }),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // Select Club Button
                      GestureDetector(
                        onTap: () {
                          widget.onSelectClub(club);
                          if (widget.pushToDetails && club.clubId != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ClubDetailScreen(clubId: club.clubId!),
                              ),
                            );
                          }
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                          decoration: BoxDecoration(
                            color: const Color(0xFF007AFF),
                            borderRadius: BorderRadius.circular(16.r),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF007AFF).withValues(alpha: 0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            'Select Club',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 9.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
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
    );
  }
}

class _LeftTrianglePainter extends CustomPainter {
  final Color color;

  _LeftTrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height / 2)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LeftTrianglePainter oldDelegate) => false;
}
