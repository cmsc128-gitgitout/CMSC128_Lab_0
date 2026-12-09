//descrip: manages live navigation state so the screen only calls startNavigation/stopNavigation
//runs our live_nav  on every location update
import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/trip_option.dart';
import '../services/location_permission_service.dart';
import '../services/location_tracking_service.dart';
import '../utils/live_nav.dart';
import '../utils/service_boundary.dart'; 

// how close in meters to the end of a leg before we count it as arrived. just change it later if ever
const double arrivalThresholdMeters = 30;

class NavigationProvider extends ChangeNotifier {
  final LocationTrackingService _trackingService = LocationTrackingService();

  TripOption? _activeTrip;
  bool _isNavigating = false;
  bool _isTripFinished = false;
  int _currentLegIndex = 0;
  int _lastSnappedPointIndex = 0; 
  String? _gpsErrorMessage; 

  PathSnap? _latestSnap;
  SplitPath? _currentSplitPath;
  RemainingProgress? _remainingProgress;
  NextStopInfo? _nextStop; 

  DateTime? _tripStartedAt;   
  DateTime? _tripEndedAt; 
  Timer? _firstFixTimer;

  double? _userLatitude; 
  double? _userLongitude;

  TripOption? get activeTrip => _activeTrip;
  bool get isNavigating => _isNavigating;
  bool get isTripFinished => _isTripFinished;
  int get currentLegIndex => _currentLegIndex;
  String? get gpsErrorMessage => _gpsErrorMessage;
  PathSnap? get latestSnap => _latestSnap;
  SplitPath? get currentSplitPath => _currentSplitPath;
  RemainingProgress? get remainingProgress => _remainingProgress;
  NextStopInfo? get nextStop => _nextStop; 

  double? get userLatitude => _userLatitude;    
  double? get userLongitude => _userLongitude;  

  // Distance covered so far (whole trip if finished).
  double get traveledKm {
    final trip = _activeTrip;
    if (trip == null) return 0;
    if (_isTripFinished) return trip.distanceKm;

    var km = 0.0;
    for (var i = 0; i < _currentLegIndex; i++) {
      km += trip.legs[i].distanceKm;
    }
    final leg = trip.legs[_currentLegIndex];
    final leftKm =
        (_remainingProgress?.remainingMeters ?? leg.distanceKm * 1000) / 1000;
    km += (leg.distanceKm - leftKm).clamp(0.0, leg.distanceKm).toDouble();
    return km;
  }

  // Minutes from start to arrival (or to now, if still going). At least 1.
  int get elapsedMinutes {
    final start = _tripStartedAt;
    if (start == null) return 0;
    final m = (_tripEndedAt ?? DateTime.now()).difference(start).inMinutes;
    return m < 1 ? 1 : m;
  }

  // walk or jeepney leg the user is currently on
  TripLeg? get currentLeg {
    final TripOption? trip = _activeTrip;
    if (trip == null) return null;
    return trip.legs[_currentLegIndex];
  }

  // starts following the user's GPS for this trip, return permission result
  Future<LocationAccessOutcome> startNavigation(TripOption selectedTrip) async {
    _activeTrip = selectedTrip;
    _isNavigating = true;
    _isTripFinished = false;
    _currentLegIndex = 0;
    _lastSnappedPointIndex = 0;
    _latestSnap = null;
    _currentSplitPath = null;
    _remainingProgress = null;
    _nextStop = null; 
    _userLatitude = null;
    _userLongitude = null;
    _gpsErrorMessage = null;
    _tripStartedAt = DateTime.now();
    _tripEndedAt = null;
    notifyListeners();

    final LocationAccessOutcome permissionResult =
        await _trackingService.startTracking(
      onLocationUpdate: onPositionUpdate,
      onGpsError: _handleGpsError,
    );

    // if permission was denied or gpsturned off, reset back to idle
    if (permissionResult != LocationAccessOutcome.granted) {
      _isNavigating = false;
      _activeTrip = null;
      notifyListeners();
    }

    // if permission was given but app can't find location
    if (permissionResult == LocationAccessOutcome.granted) {
      _firstFixTimer?.cancel();
      _firstFixTimer = Timer(const Duration(seconds: 15), () {
        if (_isNavigating && _userLatitude == null && _gpsErrorMessage == null) {
          _gpsErrorMessage = "Can't find your location. Move to an open area.";
          notifyListeners();
        }
      });
    }

    return permissionResult;
  }

  // stops live navigation and off gps stream
  void stopNavigation() {
    _trackingService.stopTracking();
    _isNavigating = false;
    _activeTrip = null;
    _isTripFinished = false;
    _currentLegIndex = 0;
    _userLatitude = null;
    _userLongitude = null;
    _tripStartedAt = null;
    _tripEndedAt = null;
    _firstFixTimer?.cancel();
    notifyListeners();
  }

  // runs if the phone loses GPS signal or the user turns location off mid-trip
  void _handleGpsError(Object error) {
    _gpsErrorMessage = 'Oops, GPS signal lost. Kindly, check your location settings.';
    notifyListeners();
  }

  // runs for every pos
  void onPositionUpdate(double userLatitude, double userLongitude) {
    final TripOption? trip = _activeTrip;
    final TripLeg? activeLeg = currentLeg;
    if (!_isNavigating || trip == null || activeLeg == null) return;

    // stop snap then warnif user moves outside boundary
    if (!isWithinBounds(userLatitude, userLongitude)) {
      _gpsErrorMessage = 'Oops, you are outside the Miagao and Iloilo City service area. ';
      notifyListeners();
      return;
    }

    // clear prev warning
    _gpsErrorMessage = null;

    _userLatitude = userLatitude;
    _userLongitude = userLongitude;



    //step by step live nav
    //find where we are on the current leg's path
    final PathSnap snapResult = snapToPath(
      routeCoordinates: activeLeg.path,
      userLatitude: userLatitude,
      userLongitude: userLongitude,
      previousPointIndex: _lastSnappedPointIndex,
    );
    _lastSnappedPointIndex = snapResult.closestPointIndex;
    _latestSnap = snapResult;

    //split line into passed vs remaining for map
    _currentSplitPath = splitLegPath(
      routeCoordinates: activeLeg.path,
      userLatitude: userLatitude,
      userLongitude: userLongitude,
      snappedPointIndex: snapResult.closestPointIndex,
      projectedLatitude: snapResult.projectedLatitude,
      projectedLongitude: snapResult.projectedLongitude,
    );

    //calc meters and mins left
    final RemainingProgress progressResult = calculateRemainingProgress(
      routeCoordinates: activeLeg.path,
      userLatitude: userLatitude,
      userLongitude: userLongitude,
      snappedPointIndex: snapResult.closestPointIndex,
      isWalkingLeg: activeLeg.isWalk,
    );
    _remainingProgress = progressResult;

    // next stop for ride only
    _nextStop = activeLeg.isWalk
        ? null
        : findNextStop(
            legStops: activeLeg.stops,
            stopRouteIndexes: activeLeg.stopPathIndex,
            routeCoordinates: activeLeg.path,
            userLatitude: userLatitude,
            userLongitude: userLongitude,
            currentSnappedIndex: snapResult.closestPointIndex,
          );

    // check if reached end
    if (progressResult.remainingMeters <= arrivalThresholdMeters) {
      final bool isOnFinalLeg = _currentLegIndex >= trip.legs.length - 1;
      if (isOnFinalLeg) {
        _tripEndedAt = DateTime.now();
        _isTripFinished = true;
        _isNavigating = false;
        _firstFixTimer?.cancel();
        _trackingService.stopTracking(); // turn off gps stream once arrived
      } else {
        // move to the next leg if there is so like walk->ride->walk
        _currentLegIndex++;
        _lastSnappedPointIndex = 0; //reset for the new path
        _currentSplitPath = null;
        _remainingProgress = null;
        _nextStop = null; 
      }
    }

    notifyListeners();
  }

  // Debug only: jump to the next leg without moving.
    void debugSkipLeg() {
      final trip = _activeTrip;
      if (trip == null || _currentLegIndex >= trip.legs.length - 1) return;
      _currentLegIndex++;
      _lastSnappedPointIndex = 0;
      _currentSplitPath = null;
      _remainingProgress = null;
      _nextStop = null;
      notifyListeners();
    }

  //makes sure stream is turned off after each use
  @override
  void dispose() {
    _trackingService.stopTracking();
    _firstFixTimer?.cancel();
    super.dispose();
  }
}