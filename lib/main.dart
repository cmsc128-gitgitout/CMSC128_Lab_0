import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';


// map imports
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

// screens imports
import 'screens/title_screen.dart';

// providers and services imports
import 'providers/transit_provider.dart';
import 'providers/navigation_provider.dart';
import 'services/transit_service.dart';
// import 'models/boarding_point.dart'; //for test stops

// widgets imports
import 'utils/app_theme.dart';
import 'utils/walk_helper.dart'; //for testing walk
// import 'utils/live_nav.dart'; //for testing findNextStop

void main() async {
  debugPrint(haversineMeters(10.762368, 122.577782, 10.733472, 122.560543).round().toString());

  // Ensures Flutter is initialized before calling asynchronous setup operations.
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');
  final mapboxAccessToken = dotenv.env['MAPBOX_ACCESS_TOKEN']?.trim();
  if (mapboxAccessToken == null || mapboxAccessToken.isEmpty) {
    throw StateError(
      'MAPBOX_ACCESS_TOKEN is missing from .env. '
      'Copy .env.example to .env and add your Mapbox public access token.',
    );
  }

  // Initializes Firebase using the platform-specific configuration.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Must be set before any MapWidget is created.
  MapboxOptions.setAccessToken(mapboxAccessToken);

  // for ttest next stop detection 
//   final testPath = [
//     [122.560, 10.700],
//     [122.561, 10.700],
//     [122.562, 10.700],
//     [122.563, 10.700],
//   ];
//   final testStops = [
//     BoardingPoint(id: 'A', name: 'Stop A', lat: 10.700, lng: 122.560),
//     BoardingPoint(id: 'B', name: 'Stop B', lat: 10.700, lng: 122.562),
//     BoardingPoint(id: 'C', name: 'Stop C', lat: 10.700, lng: 122.563),
//   ];
//   final testNext = findNextStop(
//     legStops: testStops,
//     stopRouteIndexes: [0, 2, 3],
//     routeCoordinates: testPath,
//     userLatitude: 10.700,
//     userLongitude: 122.5605,
//     currentSnappedIndex: 0,
//   );
//   debugPrint('${testNext?.upcomingStop.name}, ${testNext?.metersToUpcomingStop.round()} m, ${testNext?.remainingStopsCount} left, dropoff: ${testNext?.isDropOffStop}');


// // test live map path snapping, path splitting, and remaining progress
//   const double mockUserLat = 10.700;
//   const double mockUserLng = 122.5605;

//   final PathSnap testSnap = snapToPath(
//     routeCoordinates: testPath,
//     userLatitude: mockUserLat,
//     userLongitude: mockUserLng,
//     previousPointIndex: 0,
//   );

//   final SplitPath testSplit = splitLegPath(
//     routeCoordinates: testPath,
//     userLatitude: mockUserLat,
//     userLongitude: mockUserLng,
//     snappedPointIndex: testSnap.closestPointIndex,
//   );

//   final RemainingProgress testProgress = calculateRemainingProgress(
//     routeCoordinates: testPath,
//     userLatitude: mockUserLat,
//     userLongitude: mockUserLng,
//     snappedPointIndex: testSnap.closestPointIndex,
//     isWalkingLeg: false, // false = ride (~20 km/h), true = walk (1.3 m/s)
//   );

//   debugPrint(
//     'Snap -> index: ${testSnap.closestPointIndex}, off-path: ${testSnap.distanceFromPathMeters.round()} m\n'
//     'Split -> traveled: ${testSplit.traveledCoordinates.length} pts, remaining: ${testSplit.remainingCoordinates.length} pts\n'
//     'Progress -> ${testProgress.remainingMeters.round()} m left, ETA: ${testProgress.estimatedMinutesLeft} min',
//   );



  runApp(
    MultiProvider(
      providers: [
        // Creates the provider with TransitService and immediately loads transit data.
        ChangeNotifierProvider(
          create: (_) => TransitProvider(TransitService())..load(),
        ),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
      ],
      child: const TaraLargaApp(),
    ),
  );
}

// App entry point
class TaraLargaApp extends StatelessWidget {
  const TaraLargaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tara Larga!',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const TitleScreen(),
    );
  }
}