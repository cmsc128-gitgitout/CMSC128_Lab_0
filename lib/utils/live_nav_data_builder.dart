import 'package:flutter/material.dart';

import '../models/trip_option.dart';
import '../widgets/live_navigation_data.dart';
import 'live_nav.dart';

String _distance(double meters) => meters >= 1000
    ? '${(meters / 1000).toStringAsFixed(1)} km'
    : '${meters.round()} m';

String _peso(double v) =>
    '₱${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';

// Builds what the live navigation banner and sheet show for the current leg.
// progress / nextStop are null until the first GPS update, so it falls back to the planned values.
LiveNavigationData buildLiveNavigationData({
  required TripOption trip,
  required int legIndex,
  RemainingProgress? progress,
  NextStopInfo? nextStop,
  String? gpsError,
}) {
  final legs = trip.legs;
  final index = legIndex.clamp(0, legs.length - 1).toInt();
  final leg = legs[index];
  final isLast = index == legs.length - 1;
  final next = isLast ? null : legs[index + 1];

  final minutesLeft = progress?.estimatedMinutesLeft ?? leg.minutes;
  final metersLeft = progress?.remainingMeters ?? leg.distanceKm * 1000;

  // Banner line 2
  final String detail;
  if (leg.isWalk) {
    detail = '${_distance(metersLeft)} · $minutesLeft min left';
  } else if (nextStop == null) {
    detail = 'Get off at ${leg.to.name}';
  } else if (nextStop.isDropOffStop) {
    detail =
        'Get off at ${leg.to.name} · ${_distance(nextStop.metersToUpcomingStop)}';
  } else {
    detail =
        'Next stop: ${nextStop.upcomingStop.name} · ${_distance(nextStop.metersToUpcomingStop)}';
  }

  // Next step card (none on the last leg)
  String? nextTitle;
  String? nextDetail;
  IconData? nextIcon;
  if (next != null) {
    if (next.isWalk) {
      nextTitle = 'Walk ${next.minutes} min to ${next.to.name}';
      nextDetail = _distance(next.distanceKm * 1000);
      nextIcon = Icons.directions_walk;
    } else {
      nextTitle = 'Ride ${next.routeName}';
      nextDetail = 'Ride ${next.minutes} min · ${_peso(next.fare)}';
      nextIcon = Icons.directions_bus_filled;
    }
  }

  return LiveNavigationData(
    destination: leg.to.name,
    instruction: leg.isWalk ? 'Walk to ${leg.to.name}' : 'Ride ${leg.routeName}',
    instructionDetail: detail,
    instructionHint: gpsError, // shows as the amber strip under the banner
    instructionIcon:
        leg.isWalk ? Icons.directions_walk : Icons.directions_bus_filled,
    stepNumber: index + 1,
    stepCount: legs.length,
    legs: [
      for (var i = 0; i < legs.length; i++)
        NavigationLegSummary(
          icon: legs[i].isWalk ? Icons.directions_walk : Icons.directions_bus,
          label: '${i == index ? minutesLeft : legs[i].minutes} min',
          isCurrent: i == index,
        ),
    ],
    instructions: leg.isWalk
        ? _walkInstructions(leg, metersLeft, minutesLeft)
        : _rideInstructions(leg, nextStop),
    instructionStyle: leg.isWalk
        ? NavigationInstructionStyle.walking
        : NavigationInstructionStyle.transit,
    nextStepTitle: nextTitle,
    nextStepDetail: nextDetail,
    nextStepIcon: nextIcon,
    isFinalStep: isLast,
  );
}

// No turn-by-turn data exists yet, so walking shows heading, distance left and arrival.
List<NavigationInstruction> _walkInstructions(
  TripLeg leg,
  double metersLeft,
  int minutesLeft,
) => [
  NavigationInstruction(icon: Icons.north, label: 'Head toward ${leg.to.name}'),
  NavigationInstruction(
    icon: Icons.straighten,
    label: '${_distance(metersLeft)} left · about $minutesLeft min',
  ),
  NavigationInstruction(
    icon: Icons.location_on_outlined,
    label: 'Arrive at ${leg.to.name}',
    isArrival: true,
  ),
];

// GET ON, the next few stops (passed ones drop off the list), then GET OFF.
List<NavigationInstruction> _rideInstructions(
  TripLeg leg,
  NextStopInfo? nextStop,
) {
  final stops = leg.stops;
  final upcomingIndex =
      nextStop == null ? 0 : stops.length - nextStop.remainingStopsCount;

  final upcoming = [
    for (var i = 0; i < stops.length; i++)
      if (i >= upcomingIndex &&
          stops[i].id != leg.from.id &&
          stops[i].id != leg.to.id)
        stops[i],
  ].take(4).toList();

  return [
    if (upcomingIndex <= 1) // hide once we've left the boarding stop
      NavigationInstruction(
        icon: Icons.radio_button_checked,
        label: 'GET ON · ${leg.from.name}',
        detail: leg.routeName,
        isHighlighted: true,
      ),
    if (upcoming.isNotEmpty)
      const NavigationInstruction(
        icon: Icons.circle,
        label: 'Stops along the route',
        isSectionHeading: true,
      ),
    for (final stop in upcoming)
      NavigationInstruction(icon: Icons.circle, label: stop.name, isHollow: true),
    NavigationInstruction(
      icon: Icons.radio_button_checked,
      label: 'GET OFF · ${leg.to.name}',
      detail: 'Confirm the alighting point with the driver.',
      isArrival: true,
    ),
  ];
}