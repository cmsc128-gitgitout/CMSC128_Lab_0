// live nav helpers
// note:

import 'dart:math';
import 'walk_helper.dart';
import '../models/boarding_point.dart';

// stores which point on the route we're closest to and how far off-path we are
class PathSnap {
  const PathSnap({
    required this.closestPointIndex, // start index of the nearest segment
    required this.distanceFromPathMeters,
    this.projectedLatitude,
    this.projectedLongitude,
  });

  final int closestPointIndex;
  final double distanceFromPathMeters;
  final double? projectedLatitude; // user's position projected onto the path
  final double? projectedLongitude;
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

// closest point on segment a->b to p, as t in 0..1
double _segT(List<double> a, List<double> b, double px, double py) {
  final dx = b[0] - a[0], dy = b[1] - a[1];
  final len2 = dx * dx + dy * dy;
  if (len2 == 0) return 0;
  return (((px - a[0]) * dx + (py - a[1]) * dy) / len2).clamp(0.0, 1.0);
}

// finds the nearest path segment to the user, searching forward only
PathSnap snapToPath({
  required List<List<double>> routeCoordinates,
  required double userLatitude,
  required double userLongitude,
  required int previousPointIndex,
  int maxPointsToLookAhead = 50,
}) {
  if (routeCoordinates.length < 2) {
    return const PathSnap(
      closestPointIndex: 0,
      distanceFromPathMeters: double.infinity,
    );
  }

  final int lastSegment = routeCoordinates.length - 2;
  final int start = previousPointIndex.clamp(0, lastSegment).toInt();
  final int end = min(start + maxPointsToLookAhead, lastSegment);

  int bestIndex = start;
  double bestDistance = double.infinity;
  double bestLat = userLatitude, bestLng = userLongitude;

  for (int i = start; i <= end; i++) {
    final a = routeCoordinates[i];
    final b = routeCoordinates[i + 1];
    final t = _segT(a, b, userLongitude, userLatitude);
    final pLng = a[0] + t * (b[0] - a[0]);
    final pLat = a[1] + t * (b[1] - a[1]);
    final d = haversineMeters(userLatitude, userLongitude, pLat, pLng);
    if (d < bestDistance) {
      bestDistance = d;
      bestIndex = i;
      bestLat = pLat;
      bestLng = pLng;
    }
  }

  return PathSnap(
    closestPointIndex: bestIndex,
    distanceFromPathMeters: bestDistance,
    projectedLatitude: bestLat,
    projectedLongitude: bestLng,
  );
}

// cuts the route at the projected point: traveled vs remaining
SplitPath splitLegPath({
  required List<List<double>> routeCoordinates,
  required double userLatitude,
  required double userLongitude,
  required int snappedPointIndex,
  double? projectedLatitude,
  double? projectedLongitude,
}) {
  if (routeCoordinates.length < 2) {
    return SplitPath(
      traveledCoordinates: const [],
      remainingCoordinates: routeCoordinates,
    );
  }

  final int seg = snappedPointIndex.clamp(0, routeCoordinates.length - 2).toInt();
  final cut = [
    projectedLongitude ?? userLongitude,
    projectedLatitude ?? userLatitude,
  ];

  return SplitPath(
    traveledCoordinates: [...routeCoordinates.sublist(0, seg + 1), cut],
    remainingCoordinates: [cut, ...routeCoordinates.sublist(seg + 1)],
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
    safeCurrentIndex = finalRouteIndex;  }


  //distance from the user's live gps to the next point ahead
  // user -> end of the nearest segment, then point by point to the end of the leg
  final int nextPointIndex = min(safeCurrentIndex + 1, finalRouteIndex);

  final List<double> nextRoutePoint = routeCoordinates[nextPointIndex];

  // remaining = user -> snapped point, then point by point to the end of the leg
  double totalRemainingMeters = haversineMeters(
    userLatitude, userLongitude, nextRoutePoint[1], nextRoutePoint[0],
  );

  for (int currentIndex = nextPointIndex; currentIndex < finalRouteIndex; currentIndex++) {
    final firstPoint = routeCoordinates[currentIndex];
    final secondPoint = routeCoordinates[currentIndex + 1];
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