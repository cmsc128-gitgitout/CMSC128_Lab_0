import 'package:flutter/material.dart';

enum NavigationInstructionStyle { walking, transit }

class LiveNavigationData {
  const LiveNavigationData({
    required this.destination,
    required this.instruction,
    required this.instructionDetail,
    required this.instructionIcon,
    required this.stepNumber,
    required this.stepCount,
    required this.legs,
    required this.instructions,
    required this.instructionStyle,
    this.instructionHint,
    this.nextStepTitle,
    this.nextStepDetail,
    this.nextStepIcon,
    this.isFinalStep = false,
  }) : assert(
         isFinalStep
             ? nextStepTitle == null &&
                   nextStepDetail == null &&
                   nextStepIcon == null
             : nextStepTitle != null &&
                   nextStepDetail != null &&
                   nextStepIcon != null,
       );

  final String destination;
  final String instruction;
  final String instructionDetail;
  final String? instructionHint;
  final IconData instructionIcon;
  final int stepNumber;
  final int stepCount;
  final List<NavigationLegSummary> legs;
  final List<NavigationInstruction> instructions;
  final NavigationInstructionStyle instructionStyle;
  final String? nextStepTitle;
  final String? nextStepDetail;
  final IconData? nextStepIcon;
  final bool isFinalStep;
}

class NavigationLegSummary {
  const NavigationLegSummary({
    required this.icon,
    required this.label,
    this.isCurrent = false,
    this.isViewed = false, // the step the sheet is showing
  });

  final IconData icon;
  final String label;
  final bool isCurrent;
  final bool isViewed;
}

class NavigationInstruction {
  const NavigationInstruction({
    required this.icon,
    required this.label,
    this.isArrival = false,
    this.detail,
    this.isHighlighted = false,
    this.isSectionHeading = false,
    this.isHollow = false,
    this.isPassed = false,
    this.isCurrent = false,
  });

  final IconData icon;
  final String label;
  final bool isArrival;
  final String? detail;
  final bool isHighlighted;
  final bool isSectionHeading;
  final bool isHollow;
  final bool isPassed;      // the ride already went past this stop
  final bool isCurrent;     // where the bus is now: filled dot + highlighted row

  NavigationInstruction asPreview({required bool passed}) => NavigationInstruction(
    icon: icon,
    label: label,
    isArrival: isArrival,
    detail: detail,
    isHighlighted: isHighlighted,
    isSectionHeading: isSectionHeading,
    isHollow: isHollow,
    isPassed: passed && !isSectionHeading,
    isCurrent: false,
  );
}

class LiveNavigationMockData {
  LiveNavigationMockData._();

  static const walking = LiveNavigationData(
    destination: 'Diversion Road Stop',
    instruction: 'Walk to Diversion Road Stop',
    instructionDetail: 'Go to the main road sidewalk',
    instructionIcon: Icons.directions_walk,
    stepNumber: 1,
    stepCount: 3,
    legs: [
      NavigationLegSummary(
        icon: Icons.directions_walk,
        label: '3 min',
        isCurrent: true,
      ),
      NavigationLegSummary(icon: Icons.directions_bus, label: '10 min'),
      NavigationLegSummary(icon: Icons.directions_walk, label: '2 min'),
    ],
    instructions: [
      NavigationInstruction(
        icon: Icons.north,
        label: 'Depart from your location',
      ),
      NavigationInstruction(
        icon: Icons.turn_right,
        label: 'Turn right toward the stop',
      ),
      NavigationInstruction(
        icon: Icons.north,
        label: 'Continue from your location',
      ),
      NavigationInstruction(
        icon: Icons.location_on_outlined,
        label: 'Arrive at Diversion Road Stop',
        isArrival: true,
      ),
    ],
    instructionStyle: NavigationInstructionStyle.walking,
    nextStepTitle: 'Jeepney to Jaro',
    nextStepDetail: 'Ride 10 min · ₱17 · 0 transfers',
    nextStepIcon: Icons.directions_bus_filled,
  );

  static const transit = LiveNavigationData(
    destination: 'Diversion Road Stop',
    instruction: 'Ride Leganes Jeep (P17)',
    instructionDetail: 'Get off at Jaro Plaza',
    instructionIcon: Icons.directions_bus_filled,
    instructionHint: 'Look for the signboard “LEGANES”',
    stepNumber: 2,
    stepCount: 3,
    legs: [
      NavigationLegSummary(icon: Icons.directions_walk, label: '3 min'),
      NavigationLegSummary(
        icon: Icons.directions_bus,
        label: '10 min',
        isCurrent: true,
      ),
      NavigationLegSummary(icon: Icons.directions_walk, label: '2 min'),
    ],
    instructions: [
      NavigationInstruction(
        icon: Icons.radio_button_checked,
        label: 'GET ON · Diversion Road Stop',
        detail: 'Ride a jeep with “Leganes” on its signboard',
        isHighlighted: true,
      ),
      NavigationInstruction(
        icon: Icons.circle,
        label: 'Landmarks along the route',
        isSectionHeading: true,
      ),
      NavigationInstruction(
        icon: Icons.circle,
        label: 'You’ll see Injap Tower Hotel',
        isHollow: true,
      ),
      NavigationInstruction(
        icon: Icons.circle,
        label: 'You’ll see Jollibee E. Lopez',
        isHollow: true,
      ),
      NavigationInstruction(
        icon: Icons.circle,
        label: 'You’ll see SM Hypermarket Iloilo',
        isHollow: true,
      ),
      NavigationInstruction(
        icon: Icons.radio_button_checked,
        label: 'GET OFF · Jaro Plaza',
        detail: 'Confirm the alighting point with the driver.',
        isArrival: true,
      ),
    ],
    instructionStyle: NavigationInstructionStyle.transit,
    nextStepTitle: 'Walk 2 min to Jaro Cathedral',
    nextStepDetail: '0 transfers',
    nextStepIcon: Icons.directions_walk,
  );

  static const finalWalking = LiveNavigationData(
    destination: 'Jaro Cathedral',
    instruction: 'Walk to Jaro Cathedral',
    instructionDetail: 'Go across the plaza toward the church',
    instructionIcon: Icons.directions_walk,
    stepNumber: 3,
    stepCount: 3,
    legs: [
      NavigationLegSummary(icon: Icons.directions_walk, label: '3 min'),
      NavigationLegSummary(icon: Icons.directions_bus, label: '10 min'),
      NavigationLegSummary(
        icon: Icons.directions_walk,
        label: '2 min',
        isCurrent: true,
      ),
    ],
    instructions: [
      NavigationInstruction(
        icon: Icons.north,
        label: 'Depart from your location',
      ),
      NavigationInstruction(
        icon: Icons.turn_right,
        label: 'Turn right toward the stop',
      ),
      NavigationInstruction(
        icon: Icons.north,
        label: 'Continue from your location',
      ),
      NavigationInstruction(
        icon: Icons.location_on_outlined,
        label: 'Arrive at Jaro Cathedral',
        isArrival: true,
      ),
    ],
    instructionStyle: NavigationInstructionStyle.walking,
    isFinalStep: true,
  );

  static const current = transit;
}
