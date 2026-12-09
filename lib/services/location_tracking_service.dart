// handles live GPS tracking during navigation so the UI screen stays clean
// checks location permission first before turning on the GPS stream

import 'dart:async';

import 'package:geolocator/geolocator.dart';

import 'location_permission_service.dart';

class LocationTrackingService {
  final LocationPermissionService _permissionService =
      LocationPermissionService();

  //active gps listener so we can turn it off later
  StreamSubscription<Position>? _gpsStreamSubscription;

  // flag ti check if already listening to gps updates
  bool get isTracking => _gpsStreamSubscription != null;

  //starts live gps updates returns the permission result so the screen knows if gps not grante
  Future<LocationAccessOutcome> startTracking({
    required void Function(double latitude, double longitude) onLocationUpdate,
    void Function(Object error)? onGpsError, // handles gps turning off midway
  }) async {
    // avoid starting more than one stream
    if (isTracking) {
      return LocationAccessOutcome.granted;
    }
    final LocationAccessOutcome permissionResult =
        await _permissionService.requestAccess();
    if (permissionResult != LocationAccessOutcome.granted) {
      return permissionResult;
    }

    // updates every 5meters 
    const LocationSettings trackingSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 3,
    );

    _gpsStreamSubscription = Geolocator.getPositionStream( //asks phone for live loc updates
      locationSettings: trackingSettings,
    ).listen(
      (Position currentPosition) {
        onLocationUpdate(currentPosition.latitude, currentPosition.longitude);
      },
      onError: onGpsError, //if loc was off for instance. use to avoif crash
    );

    return LocationAccessOutcome.granted;
  }

  // stops stream when navigation ends
  void stopTracking() {
    _gpsStreamSubscription?.cancel();
    _gpsStreamSubscription = null;
  }
}