import 'package:flutter/material.dart';

import '../models/trip_option.dart';
import '../widgets/live_navigation_data.dart';
import 'live_nav.dart';
import 'route_finder.dart' show discountedFareFor;

String _distance(double meters) => meters >= 1000
    ? '${(meters / 1000).toStringAsFixed(1)} km'
    : '${meters.round()} m';

String _peso(double v) =>
    '₱${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';

// Builds what the live navigation banner and sheet show for the current leg.
// legIndex = the step to show. liveLegIndex = the step GPS is on (defaults to legIndex)
// progress / nextStop describe the live leg, so other steps use planned values.
LiveNavigationData buildLiveNavigationData({
  required TripOption trip,
  required int legIndex,
  int? liveLegIndex,
  RemainingProgress? progress,
  NextStopInfo? nextStop,
  String? gpsError,
  bool discounted = false,
}) {
  final legs = trip.legs;
  final index = legIndex.clamp(0, legs.length - 1).toInt();
  final live = (liveLegIndex ?? index).clamp(0, legs.length - 1).toInt();
  final isLiveStep = index == live;
  final leg = legs[index];
  final isLast = index == legs.length - 1;
  final next = isLast ? null : legs[index + 1];

  final stepProgress = isLiveStep ? progress : null;
  final stepNextStop = isLiveStep ? nextStop : null;

  final minutesLeft = stepProgress?.estimatedMinutesLeft ?? leg.minutes;
  final metersLeft = stepProgress?.remainingMeters ?? leg.distanceKm * 1000;
  final liveMinutesLeft = progress?.estimatedMinutesLeft ?? legs[live].minutes;

  // Banner line 2
  final String detail;
  if (leg.isWalk) {
    detail = '${_distance(metersLeft)} · $minutesLeft min left';
  } else if (stepNextStop == null) {
    detail = 'Get off at ${leg.to.name}';
  } else if (stepNextStop.isDropOffStop) {
    detail =
        'Get off at ${leg.to.name} · ${_distance(stepNextStop.metersToUpcomingStop)}';
  } else {
    detail =
        'Next stop: ${stepNextStop.upcomingStop.name} · ${_distance(stepNextStop.metersToUpcomingStop)}';
  }

  // Next step card fields (kept for the data model; the sheet no longer shows them)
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

  var instructions = leg.isWalk
      ? _walkInstructions(leg, metersLeft)
      : _rideInstructions(leg, stepNextStop);
  if (!isLiveStep) {
    final passed = index < live;
    instructions = [for (final i in instructions) i.asPreview(passed: passed)];
  }

  return LiveNavigationData(
    destination: leg.to.name,
    instruction: leg.isWalk
        ? 'Walk to ${leg.to.name}'
        : 'Ride ${leg.routeName} (${_peso(discounted ? discountedFareFor(leg.fare) : leg.fare)})',
    instructionDetail: detail,
    instructionHint: gpsError ?? _signboardHint(leg, stepNextStop),
    instructionIcon:
        leg.isWalk ? Icons.directions_walk : Icons.directions_bus_filled,
    stepNumber: index + 1,
    stepCount: legs.length,
    legs: [
      for (var i = 0; i < legs.length; i++)
        NavigationLegSummary(
          icon: legs[i].isWalk ? Icons.directions_walk : Icons.directions_bus,
          label: '${i == live ? liveMinutesLeft : legs[i].minutes} min',
          isCurrent: i == live,
          isViewed: i == index,
        ),
    ],
    instructions: instructions,
    instructionStyle: leg.isWalk
        ? NavigationInstructionStyle.walking
        : NavigationInstructionStyle.transit,
    nextStepTitle: nextTitle,
    nextStepDetail: nextDetail,
    nextStepIcon: nextIcon,
    isFinalStep: isLast,
  );
}

// No turn-by-turn data exists yet, so walking shows heading and arrival.
// "Head toward" is the current (blue) row until the last 50 m, then "Arrive" takes over.
List<NavigationInstruction> _walkInstructions(TripLeg leg, double metersLeft) {
  final nearArrival = metersLeft <= 50;
  return [
    NavigationInstruction(
      icon: Icons.north,
      label: 'Head toward ${leg.to.name}',
      isCurrent: !nearArrival,
      isPassed: nearArrival,
    ),
    NavigationInstruction(
      icon: Icons.location_on_outlined,
      label: 'Arrive at ${leg.to.name}',
      isArrival: true,
      isCurrent: nearArrival,
    ),
  ];
}

// GET ON, the next few stops (passed ones are marked), then GET OFF.
List<NavigationInstruction> _rideInstructions(
  TripLeg leg,
  NextStopInfo? nextStop,
) {
  final stops = leg.stops;  // includes the boarding and drop-off stops

  // Index (in `stops`) of the next stop. Anything before it is passed.
  final upcomingIndex = nextStop == null 
      ? 0 
      : (stops.length - nextStop.remainingStopsCount)
            .clamp(0, stops.length)
            .toInt();
  
  final atBoarding = nextStop == null || upcomingIndex == 0;
  final atDropOff = nextStop != null && upcomingIndex >= stops.length - 1;
  
  final between = [
    for (var i = 0; i < stops.length; i++)
      if (stops[i].id != leg.from.id && stops[i].id != leg.to.id)
        (
          stop: stops[i],
          passed: i < upcomingIndex,
          current: i == upcomingIndex,
        ),
  ];

  return [
    NavigationInstruction(
      icon: Icons.radio_button_checked,
      label: 'GET ON · ${leg.from.name}',
      detail: leg.routeName,
      isHighlighted: true,
      isCurrent: atBoarding,
    ),
    if (between.isNotEmpty)
      const NavigationInstruction(
        icon: Icons.circle,
        label: 'Landmarks along the route',
        isSectionHeading: true,
      ),
    for (final s in between)
      NavigationInstruction(
        icon: Icons.circle,
        label: s.current ? 'You’ll see ${s.stop.name}' : s.stop.name,
        isHollow: true,
        isPassed: s.passed,
        isCurrent: s.current,
      ),
    NavigationInstruction(
      icon: Icons.radio_button_checked,
      label: 'GET OFF · ${leg.to.name}',
      detail: 'Confirm the alighting point with the driver.',
      isArrival: true,
      isCurrent: atDropOff,
    ),
  ];
}

// "Look for the sign ..." strip. Only at the start of a ride leg.
String? _signboardHint(TripLeg leg, NextStopInfo? nextStop) {
  if (leg.isWalk) return null;

  // Before the first GPS update, nextStop is null, so we're still at boarding.
  final stops = leg.stops;
  final upcomingIndex = nextStop == null
      ? 0
      : (stops.length - nextStop.remainingStopsCount)
            .clamp(0, stops.length)
            .toInt();
  if (upcomingIndex > 0) return null; // already riding

  // for now, UPV rides carry a fixed "UPV" sign, not the route name.
  if (leg.routeName.toUpperCase().startsWith('UPV')) {
    return 'Look for the sign “UPV”';
  }

  // routeName looks like "Leganes Jeep"; the signboard is just "LEGANES".
  final board = leg.routeName
      .replaceAll(RegExp(r'\s*jeep(ney)?\s*$', caseSensitive: false), '')
      .trim()
      .toUpperCase();
  if (board.isEmpty) return null;
  return 'Look for the signboard “$board”';
}