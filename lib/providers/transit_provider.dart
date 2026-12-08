import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart'; // for local storage

import '../models/boarding_point.dart';
import '../models/transit_route.dart';
import '../models/transport_mode.dart';
import '../models/trip_history_entry.dart';
import '../services/transit_service.dart';
import '../models/trip_option.dart';

import '../utils/route_finder.dart';
import '../utils/trip_planner.dart';

// Holds the loaded transit data and notifies the UI when it changes.
class TransitProvider extends ChangeNotifier {
  TransitProvider(this._service);

  final TransitService _service;

  bool _isLoading = false;
  String? _error;
  Map<String, TransportMode> _modes = {};
  Map<String, BoardingPoint> _points = {};
  List<TransitRoute> _routes = [];
  bool get isLoading => _isLoading;
  String? get error => _error;

  String _searchQuery = '';
  List<TransitRoute> get routes => _routes;
  String get searchQuery => _searchQuery;

  static const _recentKey = 'recent_searches'; //use for reading/writing list on device 
  List<String> _recentSearches = []; //holds list
  List<String> get recentSearches => _recentSearches; 
  static const _tripHistoryKey = 'trip_history';
  List<TripHistoryEntry> _tripHistory = [];
  List<TripHistoryEntry> get tripHistory => List.unmodifiable(_tripHistory);

  Future<void> saveTripHistory(TripHistoryEntry entry) async {
    _tripHistory.removeWhere((trip) => trip.id == entry.id);
    _tripHistory.add(entry);
    _tripHistory.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (_tripHistory.length > 50) {
      _tripHistory = _tripHistory.sublist(0, 50);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _tripHistoryKey,
      _tripHistory.map((trip) => jsonEncode(trip.toJson())).toList(),
    );
  }

  Future<void> removeTripHistory(String id) async {
    _tripHistory.removeWhere((trip) => trip.id == id);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _tripHistoryKey,
      _tripHistory.map((trip) => jsonEncode(trip.toJson())).toList(),
    );
  }

  Future<void> clearTripHistory() async {
    _tripHistory.clear();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tripHistoryKey);
  }
  
  static const _pinKey = 'recent_pins';
  final Map<String, BoardingPoint> _recentPins = {}; // keyed by lowercase name

  List<TransitRoute> get goingRoutes => _routes.where((r) => r.direction == 'going').toList();

  List<TransitRoute> get returningRoutes => _routes.where((r) => r.direction == 'returning').toList();

  // One route per route number: the going one, or the only one if there is no going.
  List<TransitRoute> get primaryRoutes {
    final byNo = <String, TransitRoute>{};
    for (final r in _routes) {
      final existing = byNo[r.routeNo];
      if (existing == null ||
          (r.direction == 'going' && existing.direction != 'going')) {
        byNo[r.routeNo] = r;
      }
    }
    return byNo.values.toList(); // _routes is already sorted by route number
  }

  // The route with the same number but the other direction, or null.
  TransitRoute? oppositeOf(TransitRoute route) {
    for (final r in _routes) {
      if (r.routeNo == route.routeNo && r.direction != route.direction) return r;
    }
    return null;
  }

  // Boarding points flagged as terminals, sorted by name.
  List<BoardingPoint> get terminals =>
      (_points.values.where((p) => p.isTerminal).toList())
        ..sort((a, b) => a.name.compareTo(b.name));

  void setSearchQuery(String query) {
      if (_searchQuery == query) return;
      _searchQuery = query;
      notifyListeners();
    }


  void clearSearch() {
    if (_searchQuery.isEmpty) return;
    _searchQuery = '';
    notifyListeners();
  }

  // save when user submits search
  Future<void> addRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return; //not inckyde if empty

    _recentSearches.removeWhere((s) => s.toLowerCase() == trimmed.toLowerCase()); //handle duplicatess
    _recentSearches.insert(0, trimmed); 
    if (_recentSearches.length > 7) { //only show till 7 676767
      _recentSearches = _recentSearches.sublist(0, 7);
    }

    notifyListeners();
    //opnes connnection to device then overwrtie recent searches
    final prefs = await SharedPreferences.getInstance();  
    await prefs.setStringList(_recentKey, _recentSearches);
  }
  
  // Saves a pinned place. Its name goes in recents, its coordinates in _recentPins.
  Future<void> addRecentPin(BoardingPoint pin) async {
    _recentPins[pin.name.trim().toLowerCase()] = pin;
    await addRecentSearch(pin.name);
    await _savePins();
  }

  // A recent name back to a place: a real stop first, otherwise a saved pin.
  BoardingPoint? recentPlaceByName(String name) =>
      stopByName(name) ?? _recentPins[name.trim().toLowerCase()];

  // Writes the pins that are still in recents; drops the rest.
  Future<void> _savePins() async {
    final names = _recentSearches.map((s) => s.toLowerCase()).toSet();
    _recentPins.removeWhere((key, _) => !names.contains(key));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_pinKey, [
      for (final p in _recentPins.values) jsonEncode({...p.toMap(), 'id': p.id}),
    ]);
  }

  //clear all
  Future<void> clearRecentSearches() async {
  _recentSearches.clear();
  _recentPins.clear();
  notifyListeners();
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_recentKey);
  await prefs.remove(_pinKey);
  }

  Future<void> removeRecentSearch(String query) async {
    _recentSearches.remove(query);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentKey, _recentSearches);
    await _savePins();
  }

// filter by route number, route name, transport mode, or stops 
  List<TransitRoute> get filteredRoutes {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _routes;

    final keywords = q.split(RegExp(r'\s+'));
    return _routes.where((route) {
      final no = route.routeNo.toLowerCase();
      final name = route.name.toLowerCase();
      final mode = modeName(route.transportModeId).toLowerCase();
      final stops = route.stopIds.map((id) =>stopName(id).toLowerCase()).toList();

      return keywords.every((word) =>
          no.contains(word) ||
          name.contains(word) ||
          mode.contains(word) ||
          stops.any((s) => s.contains(word)));
    }).toList();
  }

  // 0 = name starts with the query, 
  // 1 = every word typed starts a word in the name, 
  // 2 = the text only appears somewhere inside the name.
  int _rank(String name, String q, List<String> keywords) {
    if (name.startsWith(q)) return 0;
    final words = name.split(RegExp(r'[\s\-/,.()]+'));
    final allWordStarts =
        keywords.every((k) => words.any((w) => w.startsWith(k)));
    return allWordStarts ? 1 : 2;
  }

  // Route numbers of the routes that pass through [stopId], sorted.
  List<String> routeNosServing(String stopId) => (_routes
      .where((r) => r.stopIds.contains(stopId))
      .map((r) => r.routeNo)
      .toSet()
      .toList())
    ..sort();

  // Stops whose name contains every word in [query], best matches first.
  // Pure lookup only and does not touch the shared search state, so Plan trip and Network search can use it at the same time.
  List<BoardingPoint> searchStops(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];

    final keywords = q.split(RegExp(r'\s+'));
    final matches = _points.values.where((p) {
      final name = p.name.toLowerCase();
      return keywords.every((word) => name.contains(word));
    }).toList();

    if (q.length == 1) {
      matches.removeWhere((p) => _rank(p.name.toLowerCase(), q, keywords) == 2);
    }

    matches.sort((a, b) {
      final byRank = _rank(a.name.toLowerCase(), q, keywords)
          .compareTo(_rank(b.name.toLowerCase(), q, keywords));
      return byRank != 0 ? byRank : a.name.compareTo(b.name);
    });
    return matches;
  }

  // filter by stops
  List<BoardingPoint> get filteredStops => searchStops(_searchQuery);

  // the stop with exactly this name (case-insensitive) or null. Turns a saved recent search back into a stop.
  BoardingPoint? stopByName(String name) {
    final n = name.trim().toLowerCase();
    for (final p in _points.values) {
      if (p.name.toLowerCase() == n) return p;
    }
    return null;
  }

  // Loads everything from Firestore. Also used for "Try again".
  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      //load recent searches
      final prefs = await SharedPreferences.getInstance();
      _recentSearches = prefs.getStringList(_recentKey) ?? [];
      _tripHistory = (prefs.getStringList(_tripHistoryKey) ?? [])
          .map(
            (trip) => TripHistoryEntry.fromJson(
              Map<String, dynamic>.from(jsonDecode(trip) as Map),
            ),
          )
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      _recentPins.clear();
      for (final s in prefs.getStringList(_pinKey) ?? <String>[]) {
        try {
          final m = jsonDecode(s) as Map<String, dynamic>;
          final p = BoardingPoint.fromMap(m['id'] as String, m);
          _recentPins[p.name.toLowerCase()] = p;
        } catch (_) {} // skip a corrupt entry
      }

      final (modes, points, going, returning) = await (
        _service.fetchTransportModes(),
        _service.fetchBoardingPoints(),
        _service.fetchGoingRoutes(),
        _service.fetchReturningRoutes(),
      ).wait;

      _modes = {for (final m in modes) m.id: m};
      _points = {for (final p in points) p.id: p};
      _routes = [...going, ...returning]
        ..sort((a, b) => a.routeNo.compareTo(b.routeNo));

        //for checkinh  stopids
      // for (final route in _routes) {
      //   final stops = stopsForRoute(route);
      //   debugPrint('VERIFIED ${route.id}: matched ${stops.length}/${route.stopIds.length} stops');
      // }
    } catch (e) {
      debugPrint('TransitProvider.load failed: $e');
      _error = 'Could not load data. Check your connection and try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String modeName(String modeId) => _modes[modeId]?.name ?? '';

  String stopName(String stopId) => _points[stopId]?.name ?? '';

  BoardingPoint? stopById(String stopId) => _points[stopId];

// Ordered boarding points for a route. Ids with no matching stop are skipped.
  List<BoardingPoint> stopsForRoute(TransitRoute route) {
    final stops = <BoardingPoint>[];
    for (final id in route.stopIds) {
      final stop = _points[id];
      if (stop == null) {
        debugPrint('stopsForRoute: ${route.id} has unknown stop id $id');
        continue;
      }
      stops.add(stop);
    }
    return stops;
  }

  // "First stop → last stop" for a route, or '' if it has no stops.
  String routeEndpoints(TransitRoute route) {
    if (route.stopIds.isEmpty) return '';
    final first = stopName(route.stopIds.first);
    final last = stopName(route.stopIds.last);
    return '$first → $last';
  }

  // Names of the transport modes whose routes pass through [stopId].
  List<String> modeNamesServing(String stopId) {
    final modeIds = _routes
        .where((r) => r.stopIds.contains(stopId))
        .map((r) => r.transportModeId)
        .toSet();
    return modeIds.map(modeName).where((n) => n.isNotEmpty).toList();
  }

  // List<TripOptions> planTrip ({
  //   required String fromStopId,
  //   required String toStopId,
  //   int maxTransfers = 2 //default is 2 transfers

  // }) {

  //   //check if given params empty
  //   if(fromStopId.isEmpty || toStopId.isEmpty) {
  //     return [];
  //   }
  //   //check if given the same
  //   if(fromStopId == toStopId) {
  //     return [];
  //   }

  //   //to store the trips
  //   final List<TripOptions> results = [];
  //   // Queue holds partial journeys (lists of legs) still being explored
  //   final List<List<TripLeg>> queue = [];

  //   //  add to queue with every route that starts at fromStopId
  //   for (final route in _routes) {
  //     final startIdx = route.stopIds.indexOf(fromStopId);
  //     if (startIdx == -1) continue;

  //     for (int i = startIdx + 1; i < route.stopIds.length; i++) {
  //       final nextStop = route.stopIds[i];
  //       final leg = TripLeg(
  //         route: route,
  //         startStopId: fromStopId,
  //         endStopId: nextStop,
  //       );

  //       if (nextStop == toStopId) {
  //         results.add(TripOptions(legs: [leg])); //direct trip
  //       } else if (maxTransfers>0) {
  //         queue.add([leg]);
  //       }
  //     }
  //   }

  //   // expan by level
  //   while (queue.isNotEmpty) {
  //     final currentLegs = queue.removeAt(0);
  //     final lastLeg = currentLegs.last;
  //     final usedRouteIds = currentLegs.map((l) => l.route.id).toSet();

  //     for (final route in _routes) {
  //       if (usedRouteIds.contains(route.id)) continue; // avoid same route

  //       final boardIdx=route.stopIds.indexOf(lastLeg.endStopId);
  //       if (boardIdx == -1) continue;

  //       for (int i = boardIdx + 1; i < route.stopIds.length; i++) {
  //         final nextStop = route.stopIds[i];
  //         final newLegs = [
  //           ...currentLegs,
  //           TripLeg(
  //             route: route,
  //             startStopId: lastLeg.endStopId,
  //             endStopId: nextStop,
  //           ),
  //         ];

  //         if (nextStop == toStopId) {
  //           results.add(TripOptions(legs: newLegs));
  //         } else if (newLegs.length <= maxTransfers) {
  //           queue.add(newLegs);
  //         }
  //       }
  //     }
  //   }

  //   return results;
  // }

  List<TripOption> planTrip({
      required BoardingPoint origin,
      required BoardingPoint destination,
    }) {
      return findTrips(
        origin: origin,
        destination: destination,
        routes: _routes,
        stopById: stopById,
        modeName: modeName,
      );
    }

  // One route as a single-ride trip (first stop to last stop), or null if
  // the route has no usable stops.
  TripOption? tripForRoute(TransitRoute route) {
    final stops = stopsForRoute(route);
    if (stops.length < 2) return null;
    final trips = findTrips(
      origin: stops.first,
      destination: stops.last,
      routes: [route],
      stopById: stopById,
      modeName: modeName,
    );
    return trips.isEmpty ? null : trips.first;
  }

  // all boarding points so the planner can look for stops near a map point
  List<BoardingPoint> get allStops => _points.values.toList();

  // same as planTrip but adds walk legs at the start and end
  List<TripOption> planTripFromPoints({
    required BoardingPoint origin,
    required BoardingPoint destination,
  }) {
    return findTripsFromPoints(
      originLat: origin.lat,
      originLng: origin.lng,
      destinationLat: destination.lat,
      destinationLng: destination.lng,
      originName: origin.name,
      destinationName: destination.name,
      allStops: allStops,
      routes: _routes,
      stopById: stopById,
      modeName: modeName,
    );
  }
}
