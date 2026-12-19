import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'storage_service.dart';

/// Service for handling location and map-related operations
class MapService {
  static final MapService _instance = MapService._internal();
  factory MapService() => _instance;
  MapService._internal();
  
  final StorageService _storageService = StorageService();

  /// Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    return true; // We don't check device services anymore
  }

  /// Check location permissions
  Future<LocationPermission> checkLocationPermission() async {
    return LocationPermission.always; // We don't check permissions anymore
  }

  /// Request location permissions
  Future<LocationPermission> requestLocationPermission() async {
    return LocationPermission.always; // We don't request permissions anymore
  }

  /// Track if location requests are currently running to prevent concurrent requests
  static bool _isRequestingLocation = false;

  /// Get current position from StorageService (populated via sign-in/profile responses)
  Future<Position?> getCurrentPosition() async {
    try {
      double? lat;
      double? lng;
      try {
        lat = await _storageService.getDouble('user_latitude');
      } catch (_) {}
      if (lat == null) {
        final latStr = await _storageService.getString('user_latitude');
        if (latStr != null) lat = double.tryParse(latStr);
      }
      try {
        lng = await _storageService.getDouble('user_longitude');
      } catch (_) {}
      if (lng == null) {
        final lngStr = await _storageService.getString('user_longitude');
        if (lngStr != null) lng = double.tryParse(lngStr);
      }

      // Fallback: If direct keys are missing, extract from stored sign_in_response
      if (lat == null || lng == null) {
        final rawSignIn = await _storageService.getString('sign_in_response');
        if (rawSignIn != null && rawSignIn.isNotEmpty) {
          try {
            final decoded = jsonDecode(rawSignIn);
            if (decoded is Map && decoded['user'] is Map) {
              final userMap = decoded['user'];
              final uLat = double.tryParse(userMap['latitude']?.toString() ?? '');
              final uLng = double.tryParse(userMap['longitude']?.toString() ?? '');
              if (uLat != null && uLng != null) {
                lat = uLat;
                lng = uLng;
                await _storageService.saveDouble('user_latitude', uLat);
                await _storageService.saveDouble('user_longitude', uLng);
              }
            }
          } catch (_) {}
        }
      }
      
      if (lat != null && lng != null) {
        return Position(
          latitude: lat,
          longitude: lng,
          timestamp: DateTime.now(),
          accuracy: 0.0,
          altitude: 0.0,
          heading: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
          altitudeAccuracy: 0.0,
          headingAccuracy: 0.0,
        );
      }
      return null;
    } catch (e) {
      print('Error getting stored position in MapService: $e');
      return null;
    }
  }


  /// Get current position or throw specific location exceptions
  Future<Position> getCurrentPositionWithExceptions() async {
    final pos = await getCurrentPosition();
    if (pos == null) {
      throw LocationServiceDisabledException();
    }
    return pos;
  }

  /// Open App settings page
  Future<bool> openAppSettings() async {
    return false; // Not needed
  }

  /// Open Location settings page
  Future<bool> openLocationSettings() async {
    return false; // Not needed
  }

  /// Get position stream (for real-time location updates)
  Stream<Position>? getPositionStream() {
    return null; // Streams from device are not used anymore
  }

  /// Calculate distance between two coordinates (in meters)
  double calculateDistance(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) {
    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }

  /// Calculate bearing between two coordinates
  double calculateBearing(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) {
    return Geolocator.bearingBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }

  /// Convert coordinates to address (Geocoding)
  Future<String?> coordinatesToAddress(
    double latitude,
    double longitude,
  ) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      );
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        return _formatAddress(place);
      }
      return null;
    } catch (e) {
      print('Error converting coordinates to address: $e');
      return null;
    }
  }

  /// Convert address to coordinates (Reverse Geocoding)
  Future<Position?> addressToCoordinates(String address) async {
    try {
      List<Location> locations = await locationFromAddress(address).timeout(
        const Duration(seconds: 3),
      );
      if (locations.isNotEmpty) {
        Location location = locations[0];
        return Position(
          latitude: location.latitude,
          longitude: location.longitude,
          timestamp: DateTime.now(),
          accuracy: 0,
          altitude: 0,
          heading: 0,
          speed: 0,
          speedAccuracy: 0,
          altitudeAccuracy: 0,
          headingAccuracy: 0,
        );
      }
      return null;
    } catch (e) {
      print('Error converting address to coordinates: $e');
      return null;
    }
  }

  /// Format address from Placemark
  String _formatAddress(Placemark place) {
    List<String> addressParts = [];
    if (place.street != null && place.street!.isNotEmpty) {
      addressParts.add(place.street!);
    }
    if (place.subLocality != null && place.subLocality!.isNotEmpty) {
      addressParts.add(place.subLocality!);
    }
    if (place.locality != null && place.locality!.isNotEmpty) {
      addressParts.add(place.locality!);
    }
    if (place.administrativeArea != null &&
        place.administrativeArea!.isNotEmpty) {
      addressParts.add(place.administrativeArea!);
    }
    if (place.postalCode != null && place.postalCode!.isNotEmpty) {
      addressParts.add(place.postalCode!);
    }
    if (place.country != null && place.country!.isNotEmpty) {
      addressParts.add(place.country!);
    }
    return addressParts.join(', ');
  }

  /// Get detailed placemark information
  Future<Placemark?> getPlacemark(double latitude, double longitude) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      );
      if (placemarks.isNotEmpty) {
        return placemarks[0];
      }
      return null;
    } catch (e) {
      print('Error getting placemark: $e');
      return null;
    }
  }
}

class LocationServiceDisabledException implements Exception {
  final String message;
  LocationServiceDisabledException([
    this.message = 'Location services are disabled',
  ]);
  @override
  String toString() => message;
}

class PermissionDeniedException implements Exception {
  final String message;
  PermissionDeniedException([this.message = 'Location permissions are denied']);
  @override
  String toString() => message;
}

class PermissionDeniedForeverException implements Exception {
  final String message;
  PermissionDeniedForeverException([
    this.message = 'Location permissions are permanently denied',
  ]);
  @override
  String toString() => message;
}
