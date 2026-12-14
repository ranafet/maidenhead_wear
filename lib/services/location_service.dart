import 'dart:async';

import 'package:geolocator/geolocator.dart';

class LocationAccessException implements Exception {
  const LocationAccessException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Small adapter around geolocator so permission and service failures can be
/// tested without platform channels.
abstract interface class LocationPlatform {
  Future<bool> get serviceEnabled;
  Future<LocationPermission> get permission;
  Future<LocationPermission> requestPermission();
  Future<Position> currentPosition();
  Stream<Position> positionStream();
  Future<LocationAccuracyStatus> get accuracyStatus;
}

class GeolocatorPlatformAdapter implements LocationPlatform {
  const GeolocatorPlatformAdapter();

  @override
  Future<bool> get serviceEnabled => Geolocator.isLocationServiceEnabled();
  @override
  Future<LocationPermission> get permission => Geolocator.checkPermission();
  @override
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();
  @override
  Future<Position> currentPosition() => Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 25),
    ),
  );
  @override
  Stream<Position> positionStream() => Geolocator.getPositionStream(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10,
    ),
  );
  @override
  Future<LocationAccuracyStatus> get accuracyStatus =>
      Geolocator.getLocationAccuracy();
}

/// Foreground-only location access. The stream has a distance filter and is
/// started by the screen only while it is visible to avoid background polling.
class LocationService {
  LocationService({this.platform = const GeolocatorPlatformAdapter()});

  final LocationPlatform platform;

  Future<Position> currentPosition() async {
    if (!await platform.serviceEnabled) {
      throw const LocationAccessException('Location services are turned off.');
    }

    var permission = await platform.permission;
    if (permission == LocationPermission.denied) {
      permission = await platform.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw LocationAccessException(
        permission == LocationPermission.deniedForever
            ? 'Location permission is blocked. Enable it in system settings.'
            : 'Location permission was denied.',
      );
    }

    try {
      return await platform.currentPosition();
    } on TimeoutException {
      throw const LocationAccessException(
        'No GPS fix yet. Move to an open area and try again.',
      );
    }
  }

  Stream<Position> positionStream() => platform.positionStream();

  Future<bool> get isLocationEnabled => platform.serviceEnabled;

  Future<LocationAccuracyStatus> get accuracyStatus => platform.accuracyStatus;
}
