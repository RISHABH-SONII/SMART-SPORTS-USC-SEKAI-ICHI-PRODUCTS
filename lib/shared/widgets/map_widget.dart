import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/config/map_config.dart';
import '../../core/services/map_service.dart';

/// Reusable Google Maps widget for the Smart Sports app
class MapWidget extends StatefulWidget {
  final double? latitude;
  final double? longitude;
  final double? zoom;
  final List<Marker>? markers;
  final Set<Circle>? circles;
  final bool showMyLocation;
  final bool showMyLocationButton;
  final bool enableZoomControls;
  final bool enableTrafficLayer;
  final bool enableBuildings;
  final Function(LatLng)? onMapTap;
  final Function(CameraPosition)? onCameraMove;
  final Function(CameraPosition)? onCameraIdle;
  final Function(LatLng)? onMapLongPress;
  final MapType mapType;
  final double? height;
  final double? width;
  final bool autoGetCurrentLocation;
  final VoidCallback? onLocationError;

  const MapWidget({
    super.key,
    this.latitude,
    this.longitude,
    this.zoom,
    this.markers,
    this.circles,
    this.showMyLocation = true,
    this.showMyLocationButton = true,
    this.enableZoomControls = true,
    this.enableTrafficLayer = false,
    this.enableBuildings = true,
    this.onMapTap,
    this.onCameraMove,
    this.onCameraIdle,
    this.onMapLongPress,
    this.mapType = MapType.normal,
    this.height,
    this.width,
    this.autoGetCurrentLocation = false,
    this.onLocationError,
  });

  @override
  State<MapWidget> createState() => _MapWidgetState();
}

class _MapWidgetState extends State<MapWidget> {
  GoogleMapController? _mapController;
  final MapService _mapService = MapService();
  Position? _currentPosition;
  bool _isLoadingLocation = false;
  bool _locationFetchAttempted = false;
  CameraPosition? _lastCameraPosition;
  Set<Marker> _markers = {};
  CameraPosition? _initialCameraPosition;

  @override
  void initState() {
    super.initState();
    _initializeMap();
  }

  Future<void> _initializeMap() async {
    if (widget.markers != null) {
      _markers = Set<Marker>.from(widget.markers!);
    }

    if (widget.autoGetCurrentLocation) {
      // Request permissions and get location after the first frame
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _requestPermissionsAndGetLocation();
      });
    } else {
      _setInitialCameraPosition();
    }
  }

  Future<void> _requestPermissionsAndGetLocation() async {
    try {
      bool serviceEnabled = await _mapService.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _setInitialCameraPosition();
        if (widget.onLocationError != null) {
          widget.onLocationError!();
        }
        return;
      }

      LocationPermission permission = await _mapService
          .checkLocationPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        permission = await _mapService.requestLocationPermission();
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.unableToDetermine) {
          _setInitialCameraPosition();
          if (widget.onLocationError != null) {
            widget.onLocationError!();
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _setInitialCameraPosition();
        if (widget.onLocationError != null) {
          widget.onLocationError!();
        }
        return;
      }

      await _getCurrentLocation();
    } catch (e) {
      print('Error in MapWidget permission request: $e');
      _setInitialCameraPosition();
      if (widget.onLocationError != null) {
        widget.onLocationError!();
      }
    }
  }

  void _setInitialCameraPosition() {
    _initialCameraPosition = CameraPosition(
      target: LatLng(
        widget.latitude ?? MapConfig.defaultLatitude,
        widget.longitude ?? MapConfig.defaultLongitude,
      ),
      zoom: widget.zoom ?? MapConfig.defaultZoom,
    );
  }

  Future<void> _getCurrentLocation() async {
    _locationFetchAttempted = true;
    setState(() {
      _isLoadingLocation = true;
    });

    try {
      Position? position = await _mapService.getCurrentPosition();
      if (position != null) {
        setState(() {
          _currentPosition = position;
          _initialCameraPosition = CameraPosition(
            target: LatLng(position.latitude, position.longitude),
            zoom: widget.zoom ?? MapConfig.defaultZoom,
          );
        });
      } else {
        _setInitialCameraPosition();
        if (widget.onLocationError != null) {
          widget.onLocationError!();
        }
      }
    } catch (_) {
      _setInitialCameraPosition();
      if (widget.onLocationError != null) {
        widget.onLocationError!();
      }
    } finally {
      setState(() {
        _isLoadingLocation = false;
      });
    }
  }

  Future<void> _onMapCreated(GoogleMapController controller) async {
    _mapController = controller;

    // Only fetch location once — avoid a second attempt if initState's fetch failed
    if (widget.autoGetCurrentLocation && !_locationFetchAttempted) {
      await _getCurrentLocation();
      if (_currentPosition != null && _mapController != null) {
        await _mapController!.animateCamera(
          CameraUpdate.newLatLng(
            LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
          ),
        );
      }
    }
  }

  Future<void> moveToLocation(
    double latitude,
    double longitude, {
    double? zoom,
  }) async {
    if (_mapController != null) {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(latitude, longitude),
          zoom ?? MapConfig.defaultZoom,
        ),
      );
    }
  }

  Future<void> moveToCurrentLocation() async {
    if (_currentPosition != null) {
      await moveToLocation(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );
    } else {
      await _getCurrentLocation();
      if (_currentPosition != null) {
        await moveToLocation(
          _currentPosition!.latitude,
          _currentPosition!.longitude,
        );
      }
    }
  }

  @override
  void didUpdateWidget(MapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.markers != oldWidget.markers) {
      setState(() {
        _markers = widget.markers != null
            ? Set<Marker>.from(widget.markers!)
            : <Marker>{};
      });
    }
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!MapConfig.isApiKeyConfigured) {
      return _buildApiKeyWarning();
    }

    if (_isLoadingLocation && widget.autoGetCurrentLocation) {
      return _buildLoadingWidget();
    }

    if (_initialCameraPosition == null) {
      return _buildLoadingWidget();
    }

    final Set<Marker> allMarkers = Set.from(_markers);
    if (widget.showMyLocation && _currentPosition != null) {
      allMarkers.add(
        Marker(
          markerId: const MarkerId('user_location_marker_map_widget'),
          position: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
          infoWindow: const InfoWindow(title: 'My Location'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          zIndex: 10,
        ),
      );
    }

    Widget mapWidget = GoogleMap(
      onMapCreated: _onMapCreated,
      initialCameraPosition: _initialCameraPosition!,
      markers: allMarkers,
      circles: widget.circles ?? const <Circle>{},
      myLocationEnabled: false, // Disabled native location since we don't request device permissions
      myLocationButtonEnabled: false, // Replaced by manual marker

      zoomControlsEnabled: widget.enableZoomControls,
      trafficEnabled: widget.enableTrafficLayer,
      buildingsEnabled: widget.enableBuildings,
      mapType: widget.mapType,
      compassEnabled: MapConfig.enableCompass,
      onTap: widget.onMapTap,
      onCameraMove: (position) {
        _lastCameraPosition = position;
        widget.onCameraMove?.call(position);
      },
      onCameraIdle: widget.onCameraIdle != null
          ? () {
              if (_lastCameraPosition != null) {
                widget.onCameraIdle!(_lastCameraPosition!);
              }
            }
          : null,
      onLongPress: widget.onMapLongPress,
    );

    if (widget.height != null || widget.width != null) {
      return SizedBox(
        height: widget.height,
        width: widget.width,
        child: mapWidget,
      );
    }

    return mapWidget;
  }

  Widget _buildLoadingWidget() {
    return Container(
      height: widget.height ?? 300,
      width: widget.width ?? double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildApiKeyWarning() {
    return Container(
      height: widget.height ?? 300,
      width: widget.width ?? double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange, width: 2),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.orange,
                size: 48,
              ),
              const SizedBox(height: 16),
              const Text(
                'Google Maps API Key Not Configured',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Please configure your Google Maps API key in:\nlib/core/config/map_config.dart',
                style: TextStyle(fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  // Open documentation or config file
                },
                child: const Text('View Setup Instructions'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
