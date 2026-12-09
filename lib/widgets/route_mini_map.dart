import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

class RouteMiniMap extends StatefulWidget {
  const RouteMiniMap({
    super.key,
    required this.startLat,
    required this.startLng,
    required this.endLat,
    required this.endLng,
    this.routePath = const [],
    this.routeColor = '#1261A6',
  }) : pinOnly = false;

  // One red pin at a single point (used by the terminal cards).
  const RouteMiniMap.pin({
    super.key,
    required double lat,
    required double lng,
  }) : startLat = lat,
       startLng = lng,
       endLat = lat,
       endLng = lng,
       routePath = const [],
       routeColor = '#D32F2F',
       pinOnly = true;

  final double startLat;
  final double startLng;
  final double endLat;
  final double endLng;
  final List<List<double>> routePath;
  final String routeColor;
  final bool pinOnly; // true = just a pin at the center, no route line

  @override
  State<RouteMiniMap> createState() => _RouteMiniMapState();
}

class _RouteMiniMapState extends State<RouteMiniMap> {
  static const _routeSourceId = 'route-mini-map-route-source';
  static const _stopsSourceId = 'route-mini-map-stops-source';
  static const _lineLayerId = 'route-mini-map-line';
  static const _stopLayerId = 'route-mini-map-stops';
  static const double _pinSize = 40;

  MapboxMap? _map;
  bool _styleLoaded = false;

  static List<List<double>> _coordinatesFor(RouteMiniMap map) {
    final path = map.routePath.where((point) => point.length >= 2).toList();
    if (path.length >= 2) return path;
    return [
      [map.startLng, map.startLat],
      [map.endLng, map.endLat],
    ];
  }

  static bool _sameCoordinates(
    List<List<double>> first,
    List<List<double>> second,
  ) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (first[index].length < 2 ||
          second[index].length < 2 ||
          first[index][0] != second[index][0] ||
          first[index][1] != second[index][1]) {
        return false;
      }
    }
    return true;
  }

  String _routeGeoJson(List<List<double>> coordinates) => jsonEncode({
    'type': 'FeatureCollection',
    'features': [
      {
        'type': 'Feature',
        'properties': {'color': widget.routeColor},
        'geometry': {'type': 'LineString', 'coordinates': coordinates},
      },
    ],
  });

  String _stopsGeoJson(List<List<double>> coordinates) => jsonEncode({
    'type': 'FeatureCollection',
    'features': [
      {
        'type': 'Feature',
        'properties': {'color': '#1261A6'},
        'geometry': {'type': 'Point', 'coordinates': coordinates.first},
      },
      {
        'type': 'Feature',
        'properties': {'color': '#D32F2F'},
        'geometry': {'type': 'Point', 'coordinates': coordinates.last},
      },
    ],
  });

  // NEW: the camera code that used to live in onMapCreated.
  Future<void> _fitCamera() async {
    final map = _map;
    if (map == null || !mounted) return;

    if (widget.pinOnly) {
      await map.setCamera(
        CameraOptions(
          center: Point(
            coordinates: Position(widget.startLng, widget.startLat),
          ),
          zoom: 15,
        ),
      );
      return;
    }

    final points = [
      for (final c in _coordinatesFor(widget))
        Point(coordinates: Position(c[0], c[1])),
    ];
    final camera = await map.cameraForCoordinates(
      points,
      MbxEdgeInsets(top: 30, left: 30, bottom: 30, right: 30),
      null,
      null,
    );
    await map.setCamera(camera);
  }

  Future<void> _drawRoute() async {
    final map = _map;
    if (map == null || !_styleLoaded || !mounted) return;

    final style = map.style;
    if (await style.styleLayerExists(_stopLayerId)) {
      await style.removeStyleLayer(_stopLayerId);
    }
    if (await style.styleLayerExists(_lineLayerId)) {
      await style.removeStyleLayer(_lineLayerId);
    }
    if (await style.styleSourceExists(_stopsSourceId)) {
      await style.removeStyleSource(_stopsSourceId);
    }
    if (await style.styleSourceExists(_routeSourceId)) {
      await style.removeStyleSource(_routeSourceId);
    }

    // Pin mode: the pin is a Flutter icon on top of the map, not a map layer.
    if (widget.pinOnly) return;

    final coordinates = _coordinatesFor(widget);
    await style.addSource(
      GeoJsonSource(id: _routeSourceId, data: _routeGeoJson(coordinates)),
    );
    await style.addSource(
      GeoJsonSource(id: _stopsSourceId, data: _stopsGeoJson(coordinates)),
    );
    await style.addLayer(
      LineLayer(
        id: _lineLayerId,
        sourceId: _routeSourceId,
        lineColorExpression: ['get', 'color'],
        lineWidth: 3,
        lineCap: LineCap.ROUND,
        lineJoin: LineJoin.ROUND,
      ),
    );
    await style.addLayer(
      CircleLayer(
        id: _stopLayerId,
        sourceId: _stopsSourceId,
        circleRadius: 5,
        circleColorExpression: ['get', 'color'],
        circleStrokeColor: 0xFFFFFFFF,
        circleStrokeWidth: 2,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant RouteMiniMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameCoordinates(
          _coordinatesFor(oldWidget),
          _coordinatesFor(widget),
        ) ||
        oldWidget.routeColor != widget.routeColor) {
      // CHANGED: redraw the route, then refit the camera to it.
      unawaited(_drawRoute().then((_) => _fitCamera()));
    }
  }

  @override
  Widget build(BuildContext context) {
    // CHANGED: removed the unused `points` list that was here.
    return SizedBox(
      height: 160,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // In pin mode touches pass through, so the map can't be dragged.
            IgnorePointer(
              ignoring: widget.pinOnly,
              child: MapWidget(
                styleUri: MapboxStyles.MAPBOX_STREETS,
                textureView: true,
                // CHANGED: only saves the controller now.
                onMapCreated: (map) => _map = map,
                onStyleLoadedListener: (_) {
                  _styleLoaded = true;
                  unawaited(_drawRoute());
                },
                // NEW: fits the camera once the map has loaded with a size.
                onMapLoadedListener: (_) => unawaited(_fitCamera()),
              ),
            ),

            // The pin, only for terminal cards. Moved up so its tip sits on
            // the map center.
            if (widget.pinOnly)
              Transform.translate(
                offset: const Offset(0, -_pinSize * 5 / 12),
                child: const Icon(
                  Icons.location_on,
                  size: _pinSize,
                  color: Color(0xFFD32F2F),
                ),
              ),
          ],
        ),
      ),
    );
  }
}