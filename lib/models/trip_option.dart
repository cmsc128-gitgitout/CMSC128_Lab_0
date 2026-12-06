import 'boarding_point.dart';

enum LegType { ride, walk } // NEW

// One ride on a single route, from one boarding point to another.
class TripLeg {
  const TripLeg({
    required this.routeNo,
    required this.routeName,
    required this.modeName,
    required this.from,
    required this.to,
    required this.minutes,
    required this.distanceKm,
    required this.fare,
    required this.path,
    this.type = LegType.ride, // NEW
    this.stops = const [], // NEW
    this.stopPathIndex = const [], // NEW
  });

  // for walk leg, no route no. and no fare
  const TripLeg.walk({
    required this.from,
    required this.to,
    required this.minutes,
    required this.distanceKm,
    required this.path,
  })  : type = LegType.walk,
        routeNo = '',
        routeName = 'Walk',
        modeName = 'Walk',
        fare = 0,
        stops = const [],
        stopPathIndex = const [];

  final LegType type; // NEW
  final String routeNo; // e.g. JR10
  final String routeName;
  final String modeName; // e.g. Jeepney ('' if unknown)
  final BoardingPoint from;
  final BoardingPoint to;
  final int minutes;
  final double distanceKm;
  final double fare;
  final List<List<double>> path; // [lng, lat], only the part this leg rides

  //for live nav and rides
  final List<BoardingPoint> stops;
  final List<int> stopPathIndex;

  bool get isWalk => type == LegType.walk; // NEW
}

// One suggested way to get from the start to the destination.
// 1 leg = direct, 2+ legs = with transfers.
class TripOption {
  const TripOption({
    required this.legs,
    required this.durationMinutes,
    required this.fare,
    required this.discountedFare,
  });

  final List<TripLeg> legs;
  final int durationMinutes; // rides + estimated wait at each transfer
  final double fare;
  final double discountedFare;

  // for transfers exclude walk
  int get transfers {
    var rides = 0;
    for (final leg in legs) {
      if (!leg.isWalk) {
        rides++; // only count the rides
      }
    }
    if (rides > 0) {
      return rides - 1; // 2 rides = 1 transfer
    }
    return 0; 
  }

  double get distanceKm => legs.fold(0.0, (sum, l) => sum + l.distanceKm);

  // The whole trip as one line, in [lng, lat] order for Mapbox.
  List<List<double>> get path => [for (final l in legs) ...l.path];
}