// live nav helpers
// note:

import 'dart:math';
import 'walk_helper.dart';
import '../models/boarding_point.dart';

// stores which point on the route we're closest to and how far off-path we are
class PathSnap {
  const PathSnap({
    required this.closestPointIndex,
    required this.distanceFromPathMeters,
  });

  final int closestPointIndex;
  final double distanceFromPathMeters;
}

// holds the two halves of the route line so the map can gray out what we passed
class SplitPath {
  const SplitPath({
    required this.traveledCoordinates,
    required this.remainingCoordinates,
  });

  final List<List<double>> traveledCoordinates;
  final List<List<double>> remainingCoordinates;
}

// holds the remaining distance and estimated time left for the current leg
class RemainingProgress {
  const RemainingProgress({
    required this.remainingMeters,
    required this.estimatedMinutesLeft,
  });

  final double remainingMeters;
  final int estimatedMinutesLeft;
}

// finds the closest route point to the user's current GPS
// only checks forward from previousPointIndex so we don't jump backward on loops
PathSnap snapToPath({
  required List<List<double>> routeCoordinates,
  required double userLatitude,
  required double userLongitude,
  required int previousPointIndex,
  int maxPointsToLookAhead = 50,
}) {
  // return early if the route has no points so we don't crash on an empty list
  if (routeCoordinates.isEmpty) {
    return const PathSnap(
      closestPointIndex: 0,
      distanceFromPathMeters: double.infinity,
    );
  }

  final int finalRouteIndex = routeCoordinates.length - 1;

  // starting indexshould stay within list bounds
  int searchStartIndex = previousPointIndex;
  if (searchStartIndex < 0) {
    searchStartIndex = 0;
  }
  if (searchStartIndex > finalRouteIndex) {
    searchStartIndex = finalRouteIndex;
  }

  //so that it keeps going forward also handles uturn in cases where the next point is like in front and without this next point picked will be the shprtest distance which is wrong
  int searchEndIndex = searchStartIndex + maxPointsToLookAhead;
  if (searchEndIndex > finalRouteIndex) {
    searchEndIndex = finalRouteIndex;
  }

  int closestIndexFound = searchStartIndex;
  double shortestDistanceMeters = double.infinity;

  // loop through the points ahead and pick whichever one is nearest
  for (int currentIndex = searchStartIndex; currentIndex <= searchEndIndex; currentIndex++) {
    final List<double> routePoint = routeCoordinates[currentIndex];
    final double pointLongitude = routePoint[0]; 
    final double pointLatitude = routePoint[1];

    final double distanceToPointMeters = haversineMeters(
      userLatitude,
      userLongitude,
      pointLatitude,
      pointLongitude,
    );

    if (distanceToPointMeters < shortestDistanceMeters) {
      shortestDistanceMeters = distanceToPointMeters;
      closestIndexFound = currentIndex;
    }
  }

  return PathSnap(
    closestPointIndex: closestIndexFound,
    distanceFromPathMeters: shortestDistanceMeters,
  );
}

//cuts the route at our current point so we can draw traveled vs remaining paths
SplitPath splitLegPath({
  required List<List<double>> routeCoordinates,
  required double userLatitude,
  required double userLongitude,
  required int snappedPointIndex,
}) {
  if (routeCoordinates.isEmpty) {
    return const SplitPath(
      traveledCoordinates: [],
      remainingCoordinates: [],
    );
  }

  final int finalRouteIndex = routeCoordinates.length - 1;

  // clamp the index just in case it's out of range
  int clampedSnapIndex = snappedPointIndex;
  if (clampedSnapIndex < 0) {
    clampedSnapIndex = 0;
  }
  if (clampedSnapIndex > finalRouteIndex) {
    clampedSnapIndex = finalRouteIndex;
  }

  // everything from the start up to curr loc
  final traveledCoordinates = <List<double>>[
    ...routeCoordinates.sublist(0, clampedSnapIndex + 1),
    [userLongitude, userLatitude],
  ];

  // start the remaining line directly on the user's live gps loc  then connect back to the rest of the mapbox route points
  final List<List<double>> remainingCoordinates = <List<double>>[
    [userLongitude, userLatitude],
    ...routeCoordinates.sublist(clampedSnapIndex + 1),
  ];

  return SplitPath(
    traveledCoordinates: traveledCoordinates,
    remainingCoordinates: remainingCoordinates,
  );
}

// adds up the meters fro current snapped point to the end of the leg and converts that distance into an ETA in minutes
RemainingProgress calculateRemainingProgress({
  required List<List<double>> routeCoordinates,
  required double userLatitude,
  required double userLongitude,
  required int snappedPointIndex,
  required bool isWalkingLeg,
}) {
  if (routeCoordinates.isEmpty) {
    return const RemainingProgress(
      remainingMeters: 0,
      estimatedMinutesLeft: 0,
    );
  }
  final int finalRouteIndex = routeCoordinates.length - 1;

  // keep point index within valid list bounds so  app donut crash
  int safeCurrentIndex = snappedPointIndex;
  if (safeCurrentIndex < 0) {
    safeCurrentIndex = 0;
  }
  if (safeCurrentIndex > finalRouteIndex) {
    safeCurrentIndex = finalRouteIndex;
  }

  // remaining = user -> snapped point, then point by point to the end of the leg
  double totalRemainingMeters = 0;

  //distance from the user's live gps to the next point ahead
  final int nextPointIndex = safeCurrentIndex + 1;

  // user -> snapped point
  final List<double> snappedPoint = routeCoordinates[safeCurrentIndex];
    totalRemainingMeters += haversineMeters(
    userLatitude, userLongitude, snappedPoint[1], snappedPoint[0],
  );

  // snapped point -> end of the leg
  for (int currentIndex = safeCurrentIndex; currentIndex < finalRouteIndex; currentIndex++) {
    final List<double> firstPoint = routeCoordinates[currentIndex];
    final List<double> secondPoint = routeCoordinates[currentIndex + 1];
    totalRemainingMeters += haversineMeters(
      firstPoint[1], firstPoint[0], secondPoint[1], secondPoint[0],
    );
  }
  

  // add up the distances between all remaining points along the road
  for (int currentIndex = nextPointIndex; currentIndex < finalRouteIndex; currentIndex++) {
    final List<double> firstPoint = routeCoordinates[currentIndex];
    final List<double> secondPoint = routeCoordinates[currentIndex + 1];

    totalRemainingMeters += haversineMeters(
      firstPoint[1],
      firstPoint[0],
      secondPoint[1],
      secondPoint[0],
    );
  }

  // estimate only average speeds: 1.3 m/s walking, 5.5 m/s (~20 km/h) ride
  final double averageSpeedMetersPerSecond = isWalkingLeg ? 1.3 : 5.5;
  final double remainingSeconds = totalRemainingMeters / averageSpeedMetersPerSecond;

  // round up secs to min
  final int estimatedMinutesLeft = totalRemainingMeters <= 15
      ? 0
      : (remainingSeconds / 60).ceil();

  return RemainingProgress(
    remainingMeters: totalRemainingMeters,
    estimatedMinutesLeft: estimatedMinutesLeft,
  );
}


// holds deets about upcoming stop on a ride leg and how far away it is
class NextStopInfo {
  const NextStopInfo({
    required this.upcomingStop,
    required this.metersToUpcomingStop,
    required this.remainingStopsCount,
    required this.isDropOffStop,
  });

  final BoardingPoint upcomingStop;
  final double metersToUpcomingStop;
  final int remainingStopsCount; // total stops left until dfrop off
  final bool isDropOffStop; 
}

  // calculates the road distance in meters from the user's live gps to a target point ahead
  // measures user gps ->next point -> upto target point
  double metersAlongPath({
    required List<List<double>> routeCoordinates,
    required double userLatitude,
    required double userLongitude,
    required int currentSnappedIndex,
    required int targetRouteIndex,
  }) {  
  if (routeCoordinates.isEmpty) return 0;

  final int finalRouteIndex = routeCoordinates.length - 1;

  // keep inside valid list bounds 
  int safeCurrentIndex = currentSnappedIndex;
  if (safeCurrentIndex < 0) {
    safeCurrentIndex = 0;
  }
  if (safeCurrentIndex > finalRouteIndex) {
    safeCurrentIndex = finalRouteIndex;
  }

  int safeTargetIndex = targetRouteIndex;
  if (safeTargetIndex < 0) {
    safeTargetIndex = 0;
  }
  if (safeTargetIndex > finalRouteIndex) {
    safeTargetIndex = finalRouteIndex;
  }

  final List<double> targetRoutePoint = routeCoordinates[safeTargetIndex];

  // if we already reached or passed the target index; measure straight from the user to it
  if (safeCurrentIndex >= safeTargetIndex) {
    return haversineMeters(
      userLatitude,
      userLongitude,
      targetRoutePoint[1],
      targetRoutePoint[0],
    );
  }

  // first measure the short gap from the user's gps to the next point
  final int nextPointIndex = safeCurrentIndex + 1;
  final List<double> nextRoutePoint = routeCoordinates[nextPointIndex];
  double totalDistanceMeters = haversineMeters(
    userLatitude,
    userLongitude,
    nextRoutePoint[1],
    nextRoutePoint[0],
  );

  // then add up the distances along each road segment upto target point
  for (int segmentIndex = nextPointIndex; segmentIndex < safeTargetIndex; segmentIndex++) {
    final List<double> segmentStartPoint = routeCoordinates[segmentIndex];
    final List<double> segmentEndPoint = routeCoordinates[segmentIndex + 1];

    totalDistanceMeters += haversineMeters(
      segmentStartPoint[1],
      segmentStartPoint[0],
      segmentEndPoint[1],
      segmentEndPoint[0],
    );
  }

  return totalDistanceMeters;
}

  // A stop stays the "next" stop until you're this far past it.
  const double stopReachedBufferMeters = 15;

  // finds the next stop ahead of the user on a ride leg
  // returns null for walking legs sinc walk doesnt need it
  NextStopInfo? findNextStop({
    required List<BoardingPoint> legStops,
    required List<int> stopRouteIndexes,
    required List<List<double>> routeCoordinates,
    required double userLatitude,
    required double userLongitude,
    required int currentSnappedIndex,
  }) {
    if (legStops.isEmpty || legStops.length != stopRouteIndexes.length) {
      return null;
  }

  final int dropOffStopListIndex = legStops.length - 1;

  // default to the final dropoff stop which handle case when alr in last stop
  int upcomingStopListIndex = dropOffStopListIndex;

  // find the first stop in the list whose route index is still ahead of current position
  for (int stopListIndex = 0; stopListIndex <= dropOffStopListIndex; stopListIndex++) {
    final BoardingPoint stop = legStops[stopListIndex];
    final bool isStillAhead = stopRouteIndexes[stopListIndex] > currentSnappedIndex;

    // Buffer is capped at 40% of the gap to the following stop,
    // so close stops never stay stuck on the earlier one.
    double buffer = stopReachedBufferMeters;
    if (stopListIndex < dropOffStopListIndex) {
      final BoardingPoint following = legStops[stopListIndex + 1];
      final double gap = haversineMeters(stop.lat, stop.lng, following.lat, following.lng);
      buffer = min(stopReachedBufferMeters, gap * 0.4);
    }

    final bool isStillAtStop =
        haversineMeters(userLatitude, userLongitude, stop.lat, stop.lng) <= buffer;

    if (isStillAhead || isStillAtStop) {
      upcomingStopListIndex = stopListIndex;
      break;
    }
  }

  final double distanceToUpcomingStopMeters = metersAlongPath(
    routeCoordinates: routeCoordinates,
    userLatitude: userLatitude,
    userLongitude: userLongitude,
    currentSnappedIndex: currentSnappedIndex,
    targetRouteIndex: stopRouteIndexes[upcomingStopListIndex],
  );

  final int stopsUntilDropOff = dropOffStopListIndex - upcomingStopListIndex + 1;
  final bool isFinalDropOffStop = upcomingStopListIndex == dropOffStopListIndex;

  return NextStopInfo(
    upcomingStop: legStops[upcomingStopListIndex],
    metersToUpcomingStop: distanceToUpcomingStopMeters,
    remainingStopsCount: stopsUntilDropOff,
    isDropOffStop: isFinalDropOffStop,
  );
}