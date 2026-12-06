import 'boarding_point.dart';

enum StepType { walk, ride, transfer }

// One row in the route details timeline.
// title = main instruction, subtitle = sub instruction.
class TripStep {
  const TripStep({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.endLat,
    required this.endLng,
    this.minutes = 0,
    this.distanceMeters = 0,
    this.fare = 0,
    this.routeNo = '',
    this.modeName = '',
    this.boardAt,
    this.getOffAt,
  });

  final StepType type;
  final String title; // "Walk 3 min", "Ride Leganes Jeep", "Transfer at X"
  final String subtitle; // "Walk to Diversion Road Stop", "10 min. ride"

  final int minutes;
  final double distanceMeters; // 0 = hide the distance in the UI
  final double fare; // regular fare, rides only (0 for walk/transfer)

  // rides only: lets the tile show the route color/badge and the icon
  final String routeNo; // e.g. R10
  final String modeName; // e.g. Jeepney

  // rides only: the BOARD / GET OFF rows
  final BoardingPoint? boardAt;
  final BoardingPoint? getOffAt;

  // where this step finishes; live navigation will use this later
  final double endLat;
  final double endLng;

  bool get isWalk => type == StepType.walk;
  bool get isRide => type == StepType.ride;
  bool get isTransfer => type == StepType.transfer;
}