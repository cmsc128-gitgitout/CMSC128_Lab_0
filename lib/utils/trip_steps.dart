import '../models/trip_option.dart';
import '../models/trip_step.dart';

// Turns the legs of one trip into the rows shown in the route details sheet.
// legs are already in order: walk -> ride -> (ride) -> walk.
List<TripStep> buildSteps(TripOption option) {
  final steps = <TripStep>[];
  final legs = option.legs;

  for (var i = 0; i < legs.length; i++) {
    final leg = legs[i];

    // two rides back to back = the passenger changes vehicles here
    if (i > 0 && !leg.isWalk && !legs[i - 1].isWalk) {
      final previous = legs[i - 1];
      steps.add(TripStep(
        type: StepType.transfer,
        title: 'Transfer at ${previous.to.name}',
        subtitle: '',
        endLat: previous.to.lat,
        endLng: previous.to.lng,
      ));
    }

    steps.add(leg.isWalk ? _walkStep(leg) : _rideStep(leg));
  }

  return steps;
}

TripStep _walkStep(TripLeg leg) {
  return TripStep(
    type: StepType.walk,
    title: 'Walk ${leg.minutes} min',
    subtitle: 'Walk to ${leg.to.name}',
    minutes: leg.minutes,
    distanceMeters: leg.distanceKm * 1000,
    endLat: leg.to.lat,
    endLng: leg.to.lng,
  );
}

TripStep _rideStep(TripLeg leg) {
  return TripStep(
    type: StepType.ride,
    title: 'Ride ${leg.routeName}',
    subtitle: '${leg.minutes} min. ride',
    minutes: leg.minutes,
    distanceMeters: leg.distanceKm * 1000,
    fare: leg.fare,
    routeNo: leg.routeNo,
    modeName: leg.modeName,
    boardAt: leg.from,
    getOffAt: leg.to,
    endLat: leg.to.lat,
    endLng: leg.to.lng,
  );
}