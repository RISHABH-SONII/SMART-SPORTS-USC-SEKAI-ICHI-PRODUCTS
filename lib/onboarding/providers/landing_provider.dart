import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/core/repository/landing_repository.dart';
import 'package:smart_sports/bookings/providers/sports_provider.dart';

import '../../auth/models/sign_in_response.dart';
import '../../auth/providers/auth_provider.dart';
import '../../common/models/api_models.dart';
import '../../core/services/map_service.dart';
import '../../core/services/storage_service.dart';
import '../models/landing_data_model.dart';

class UserCoordinates {
  final double latitude;
  final double longitude;

  const UserCoordinates(this.latitude, this.longitude);
}

enum LocationStatus { loading, granted, denied, deniedForever, servicesDisabled, error }

class LocationState {
  final LocationStatus status;
  final UserCoordinates? coordinates;
  final String? errorMessage;

  const LocationState({required this.status, this.coordinates, this.errorMessage});

  const LocationState.loading()
    : status = LocationStatus.loading,
      coordinates = null,
      errorMessage = null;

  const LocationState.granted(UserCoordinates coords)
    : status = LocationStatus.granted,
      coordinates = coords,
      errorMessage = null;

  const LocationState.denied()
    : status = LocationStatus.denied,
      coordinates = null,
      errorMessage = null;

  const LocationState.deniedForever()
    : status = LocationStatus.deniedForever,
      coordinates = null,
      errorMessage = null;

  const LocationState.servicesDisabled()
    : status = LocationStatus.servicesDisabled,
      coordinates = null,
      errorMessage = null;

  const LocationState.error(String message)
    : status = LocationStatus.error,
      coordinates = null,
      errorMessage = message;
}

class LocationNotifier extends StateNotifier<LocationState> {
  final Ref? _ref;
  LocationNotifier([this._ref]) : super(const LocationState.loading()) {
    checkAndRequestLocation();
    _listenToAuth();
  }

  void _listenToAuth() {
    final r = _ref;
    if (r == null) return;
    r.listen<UserProfile?>(currentUserProvider, (previous, next) {
      if (next != null) {
        final latStr = next.latitude;
        final lngStr = next.longitude;
        if (latStr != null && lngStr != null) {
          final lat = double.tryParse(latStr);
          final lng = double.tryParse(lngStr);
          if (lat != null && lng != null) {
            Future(() => updateCoordinates(lat, lng));
          }
        }
      }
    });

    r.listen<SignInResponse?>(signInResponseProvider, (previous, next) {
      if (next != null) {
        final latStr = next.user.latitude;
        final lngStr = next.user.longitude;
        if (latStr != null && lngStr != null) {
          final lat = double.tryParse(latStr);
          final lng = double.tryParse(lngStr);
          if (lat != null && lng != null) {
            Future(() => updateCoordinates(lat, lng));
          }
        }
      }
    });
  }

  void updateCoordinates(double latitude, double longitude) {
    if (!mounted) return;
    final coords = UserCoordinates(latitude, longitude);
    state = LocationState.granted(coords);
    if (_completer != null && !_completer!.isCompleted) {
      _completer!.complete(coords);
    }
  }

  final _mapService = MapService();
  Completer<UserCoordinates?>? _completer;

  Future<UserCoordinates?> get coordinatesFuture {
    if (state.status != LocationStatus.loading) {
      return Future.value(state.coordinates);
    }
    _completer ??= Completer<UserCoordinates?>();
    return _completer!.future;
  }

  Future<void> checkAndRequestLocation() async {
    if (state.status != LocationStatus.loading) {
      state = const LocationState.loading();
    }
    _completer ??= Completer<UserCoordinates?>();
    try {
      final position = await _mapService.getCurrentPosition();
      if (position != null) {
        final coords = UserCoordinates(position.latitude, position.longitude);
        state = LocationState.granted(coords);
        if (_completer != null && !_completer!.isCompleted) {
          _completer!.complete(coords);
        }
        return;
      }

      // Check if lat/lng is available in auth state, profile, or sign-in response
      final r = _ref;
      if (r != null) {
        final user = r.read(currentUserProvider);
        final signIn = r.read(signInResponseProvider);
        final latStr = user?.latitude ?? signIn?.user.latitude;
        final lngStr = user?.longitude ?? signIn?.user.longitude;
        if (latStr != null && lngStr != null) {
          final lat = double.tryParse(latStr);
          final lng = double.tryParse(lngStr);
          if (lat != null && lng != null) {
            updateCoordinates(lat, lng);
            await StorageService().saveDouble('user_latitude', lat);
            await StorageService().saveDouble('user_longitude', lng);
            return;
          }
        }
      }

      state = const LocationState.servicesDisabled();
      if (_completer != null && !_completer!.isCompleted) {
        _completer!.complete(null);
      }
    } catch (e) {
      state = LocationState.error(e.toString());
      if (_completer != null && !_completer!.isCompleted) {
        _completer!.complete(null);
      }
    } finally {
      _completer = null;
    }
  }

  Future<void> openAppSettings() async {
    await _mapService.openAppSettings();
  }

  Future<void> openLocationSettings() async {
    await _mapService.openLocationSettings();
  }
}

final locationStateProvider = StateNotifierProvider<LocationNotifier, LocationState>((
  ref,
) {
  return LocationNotifier(ref);
});

final landingRepositoryProvider = Provider<LandingRepository>((ref) {
  return LandingRepository();
});

final landingLocationProvider = FutureProvider<UserCoordinates?>((ref) async {
  final locState = ref.watch(locationStateProvider);
  if (locState.status == LocationStatus.loading) {
    return await ref.read(locationStateProvider.notifier).coordinatesFuture;
  }
  return locState.coordinates;
});

final landingCategoryIndexProvider = StateProvider<int?>((ref) => 1);

final landingSportIndexProvider = StateProvider<int?>((ref) => null);

final landingBaseDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

final landingDateIndexProvider = StateProvider<int?>((ref) => 0);

final landingTimeProvider = StateProvider<String?>((ref) => null);

final isClubsExpandedProvider = StateProvider<bool>((ref) => false);

final isRecommendedCoachesExpandedProvider = StateProvider<bool>((ref) => false);

final isTrendingCoachesExpandedProvider = StateProvider<bool>((ref) => false);

final isTournamentsExpandedProvider = StateProvider<bool>((ref) => false);

final isEquipmentsExpandedProvider = StateProvider<bool>((ref) => false);

final likedItemsProvider = StateNotifierProvider<LikedItemsNotifier, Set<String>>((ref) {
  return LikedItemsNotifier();
});

class LikedItemsNotifier extends StateNotifier<Set<String>> {
  LikedItemsNotifier() : super({});

  void toggleLike(String key) {
    if (state.contains(key)) {
      state = {...state}..remove(key);
    } else {
      state = {...state}..add(key);
    }
  }

  void initializeLikes(List<String> keys) {
    state = keys.toSet();
  }

  void syncClubs(List<String> backendLikedClubKeys) {
    // Safely merge backend states for clubs while retaining other categories (e.g. equipment)
    final nonClubKeys = state.where((key) => !key.startsWith('club_'));
    state = {...nonClubKeys, ...backendLikedClubKeys};
  }
}

final landingDataProvider = FutureProvider<LandingDataModel?>((ref) async {
  final auth = ref.watch(authStateProvider);
  final bool requiresAuth = auth.isAuthenticated;

  final location = await ref.watch(landingLocationProvider.future);
  final categoryIndex = ref.watch(landingCategoryIndexProvider);
  final sportIndex = ref.watch(landingSportIndexProvider);
  final dateIndex = ref.watch(landingDateIndexProvider);
  final baseDate = ref.watch(landingBaseDateProvider);
  final time = ref.watch(landingTimeProvider);

  final repository = ref.read(landingRepositoryProvider);

  String? type;
  if (categoryIndex != null) {
    if (categoryIndex == 2) type = 'clubs';
    if (categoryIndex == 3) type = 'coaches';
    if (categoryIndex == 4) type = 'tournaments';
    if (categoryIndex == 5) type = 'equipments';
  }

  final bool shouldSendFilters = categoryIndex != 3 && categoryIndex != 5;

  String? sportName;
  if (sportIndex != null && shouldSendFilters) {
    final sportsList = ref.watch(sportsProvider).value ?? [];
    if (sportIndex >= 0 && sportIndex < sportsList.length) {
      sportName = sportsList[sportIndex].sportsName;
    }
  }

  String? dateStr;
  if (dateIndex != null && shouldSendFilters) {
    final targetDate = baseDate.add(Duration(days: dateIndex));
    dateStr = DateFormat('yyyy-MM-dd').format(targetDate);
  }

  final String? timeToSend = shouldSendFilters ? time : null;

  try {
    debugPrint(
      '[landingDataProvider] Triggering Landing Load! requiresAuth: $requiresAuth | type: $type | sport: $sportName | date: $dateStr | time: $timeToSend',
    );

    final data = await repository.getLandingData(
      requiresAuth: requiresAuth,
      latitude: location?.latitude ?? 0.0,
      longitude: location?.longitude ?? 0.0,
      type: type,
      sportName: sportName,
      date: dateStr,
      time: timeToSend,
    );

    return data;
  } catch (e, stack) {
    debugPrint('[landingDataProvider] Error occurred: $e\n$stack');
    rethrow;
  }
});
