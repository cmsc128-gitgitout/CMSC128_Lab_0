//helper for
//  distance in m
//  est walk time
//  filter nearby stops given range
//use since mapox api is expensive and can ve used offline 


import 'dart:math';
import '../models/boarding_point.dart';

const double walkMetersPerMinute = 80.0; // since aalk per min is est 4.8km/h 

/// boarding point w distance and walk time from loc
class NearbyStop {
  const NearbyStop({
    required this.stop,
    required this.meters,
    required this.walkMinutes,
  });

  final BoardingPoint stop;
  final double meters;
  final int walkMinutes;
}

// formula to  calculate the line distance in meters between 2 coords
double haversineMeters(double lat1, double lng1, double lat2, double lng2) {
  const double earthRadiusMeters = 6371000.0;

  double toRadians(double degrees) => degrees*pi / 180.0;

  final distInLat = toRadians(lat2 - lat1);
  final distInLng = toRadians(lng2 - lng1);

  final a = sin(distInLat / 2) * sin(distInLat / 2) + cos(toRadians(lat1)) * cos(toRadians(lat2)) * sin(distInLng / 2) * sin(distInLng / 2);

  final c = 2 * asin(sqrt(a));
  return earthRadiusMeters * c;
}

//estimates walking time in mins (min of 1minute)
int estimateWalkMinutes(double meters) {
  return max(1, (meters / walkMetersPerMinute).round());
}

// for boarding points within given range
List<NearbyStop> findNearestStops({
  required double lat,
  required double lng,
  required Iterable<BoardingPoint> stops,
  double maxMeters = 800,  //range within 800m
  int limit = 5, //num of stops to filter: 5 (change lang laterb if ever). limit api call as well to 5 if incase there are many stops
}) {
  final nearby = <NearbyStop>[];

  //loop through boarding points in db and cal how far from user using formula
  for (final stop in stops) {
    final distance = haversineMeters(lat, lng, stop.lat, stop.lng);

    if (distance <= maxMeters) {
      nearby.add(
        NearbyStop(
          stop: stop,
          meters: distance,
          walkMinutes: estimateWalkMinutes(distance),
        ),
      );
    }
  }

  // sort so nearest first
  nearby.sort((a, b) => a.meters.compareTo(b.meters));
  return nearby.take(limit).toList();
}