//allows user to start and end anywhere

// walk->ride->walk

import '../models/boarding_point.dart';
import '../models/transit_route.dart';
import '../models/trip_option.dart';
import 'route_finder.dart';
import 'walk_helper.dart';

const double minWalkMeters = 20; //threshold since user might be near the stop alr, just change if ever

// walk leg between map point and a stop 
TripLeg? _buildWalkLeg({
  required BoardingPoint walkFrom,
  required BoardingPoint walkTo,
}) {
  final walkMeters = haversineMeters(
    walkFrom.lat,
    walkFrom.lng,
    walkTo.lat,
    walkTo.lng,
  );
  if (walkMeters<minWalkMeters) return null;  

  return TripLeg.walk(
    from: walkFrom,
    to: walkTo,
    minutes: estimateWalkMinutes(walkMeters),
    distanceKm: walkMeters / 1000,
    path: [
      [walkFrom.lng, walkFrom.lat], 
      [walkTo.lng, walkTo.lat],
    ],
  );
}

// adds the walk legs to a trip that only has rides
TripOption _addWalkLegs({
  required TripOption rideOnlyTrip,
  required BoardingPoint originPoint,
  required BoardingPoint destinationPoint,
}) {
  final firstRide = rideOnlyTrip.legs.first;
  final lastRide = rideOnlyTrip.legs.last;

  final walkToBoardingStop = _buildWalkLeg(
    walkFrom: originPoint,
    walkTo: firstRide.from,
  );
  final walkFromAlightingStop = _buildWalkLeg(
    walkFrom: lastRide.to,
    walkTo: destinationPoint,
  );

  final allLegs = <TripLeg>[];
  var totalMinutes = rideOnlyTrip.durationMinutes;

  if (walkToBoardingStop != null) {
    allLegs.add(walkToBoardingStop);
    totalMinutes += walkToBoardingStop.minutes;
  }

  allLegs.addAll(rideOnlyTrip.legs);

  if (walkFromAlightingStop != null) {
    allLegs.add(walkFromAlightingStop);
    totalMinutes += walkFromAlightingStop.minutes;
  }

  return TripOption(
    legs: allLegs,
    durationMinutes: totalMinutes,
    fare: rideOnlyTrip.fare, // walking is free
    discountedFare: rideOnlyTrip.discountedFare,
  );
}

// use key for checking later if same route nums are used  
String _rideSequenceKey(TripOption trip) {
  final routeNumbers = <String>[];
  for (final leg in trip.legs) {
    if (!leg.isWalk) {
      routeNumbers.add(leg.routeNo);
    }
  }
  return routeNumbers.join('>');
}

//uses walk helper to get the stops given limit (here is 3 rn) from origin and to dest
List<TripOption> findTripsFromPoints({
  required double originLat,
  required double originLng,
  required double destinationLat,
  required double destinationLng,
  required List<BoardingPoint> allStops,
  required List<TransitRoute> routes,
  required BoardingPoint? Function(String stopId) stopById,
  required String Function(String modeId) modeName,
  String originName = 'Start',
  String destinationName = 'Destination',
}) {
  // just wrapped coordinates as BoardingPoints for walk legs and so map can draw and label
  final originPoint = BoardingPoint(
    id: 'origin',
    name: originName,
    lat: originLat,
    lng: originLng,
  );
  final destinationPoint = BoardingPoint(
    id: 'destination',
    name: destinationName,
    lat: destinationLat,
    lng: destinationLng,
  );

  // stops the user can walk to and stops they can walk from

  final stopsNearOrigin = findNearestStops(
    lat: originLat,
    lng: originLng,
    stops: allStops,
  );
  final stopsNearDestination = findNearestStops(
    lat: destinationLat,
    lng: destinationLng,
    stops: allStops,
  );

  // fastest trip for each chain of routes
  final fastestTripPerChain = <String, TripOption>{};

  for (final nearOrigin in stopsNearOrigin) {
    for (final nearDestination in stopsNearDestination) {
      // guard for same stop
      if (nearOrigin.stop.id == nearDestination.stop.id) continue;

      final rideOnlyTrips = findTrips(
        origin: nearOrigin.stop,
        destination: nearDestination.stop,
        routes: routes,
        stopById: stopById,
        modeName: modeName,
      );

      for (final rideOnlyTrip in rideOnlyTrips) {
        final tripWithWalks = _addWalkLegs(
          rideOnlyTrip: rideOnlyTrip,
          originPoint: originPoint,
          destinationPoint: destinationPoint,
        );

        final chainKey = _rideSequenceKey(tripWithWalks);
        final existingTrip = fastestTripPerChain[chainKey]; //keep the pair withshortest duration 

        if (existingTrip == null ||
            tripWithWalks.durationMinutes < existingTrip.durationMinutes) {
          fastestTripPerChain[chainKey] = tripWithWalks;
        }
      }
    }
  }

  // fastest first, if same duration pick one with fewr transfer
  final sortedTrips = fastestTripPerChain.values.toList();
  sortedTrips.sort((tripA, tripB) {
    final byTime = tripA.durationMinutes.compareTo(tripB.durationMinutes);
    if (byTime != 0) return byTime;
    return tripA.transfers.compareTo(tripB.transfers);
  });

  return sortedTrips;
}