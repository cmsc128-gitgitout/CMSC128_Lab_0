// checks if a location is inside the area t

import 'walk_helper.dart';

// set to true while testing outside Iloilo just set to false if ever
const bool skipBoundsCheck = false;

const double serviceCenterLatitude = 10.6900;
const double serviceCenterLongitude = 122.4000;
const double serviceRadiusMeters = 28000; // 28 km to include mia

// bounding box so mapbox only return those within
String serviceAreaBoundingBox() {
  return '122.15,10.60,122.65,10.82';
}

// istrue if the point is inside the covered area
bool isWithinBounds(double latitude, double longitude) {
  if (skipBoundsCheck) return true;

  final double metersFromCenter = haversineMeters(
    serviceCenterLatitude,
    serviceCenterLongitude,
    latitude,
    longitude,
  );

  return metersFromCenter <= serviceRadiusMeters;
}