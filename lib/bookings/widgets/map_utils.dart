import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:smart_sports/common/models/nearby_club_branch.dart';

class MapUtils {
  static void updateCameraToFitMarkers(
    List<NearbyClubBranch> branches,
    LatLng? userLocation,
    GoogleMapController? mapController,
  ) {
    debugPrint('🎥 _updateCameraToFitMarkers called');
    debugPrint('🏟️ Branch count: ${branches.length}');
    debugPrint('📍 User location: $userLocation');

    if (branches.isEmpty || mapController == null) return;

    double minLat = branches.first.coordinates.latitude;
    double maxLat = branches.first.coordinates.latitude;
    double minLon = branches.first.coordinates.longitude;
    double maxLon = branches.first.coordinates.longitude;

    if (userLocation != null) {
      minLat = math.min(minLat, userLocation.latitude);
      maxLat = math.max(maxLat, userLocation.latitude);
      minLon = math.min(minLon, userLocation.longitude);
      maxLon = math.max(maxLon, userLocation.longitude);
    }

    for (var branch in branches) {
      minLat = math.min(minLat, branch.coordinates.latitude);
      maxLat = math.max(maxLat, branch.coordinates.latitude);
      minLon = math.min(minLon, branch.coordinates.longitude);
      maxLon = math.max(maxLon, branch.coordinates.longitude);
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLon),
      northeast: LatLng(maxLat, maxLon),
    );
    debugPrint(
      '📦 Bounds: minLat=$minLat, maxLat=$maxLat, minLon=$minLon, maxLon=$maxLon',
    );
    // If only one point (user or single branch), just move camera there
    if (minLat == maxLat && minLon == maxLon) {
      mapController.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(minLat, minLon), 14.0),
      );
    } else {
      try {
        mapController.animateCamera(CameraUpdate.newLatLngBounds(bounds, 40.0));
        debugPrint('✅ Camera animated to bounds');
      } catch (e) {
        debugPrint('❌ Camera animation failed: $e');
      }
      // _mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 40.0));
    }
  }
}
