import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../services/geocoding_service.dart';
import '../utils/app_theme.dart';
import '../utils/service_boundary.dart'; 
import '../widgets/iloilo_map.dart';
import '../widgets/pin_sheet.dart';
import '../widgets/error_state.dart';

// Choose on map screen: the user pans the map under a fixed pin at the center.
// On confirm, the map's center coordinates are returned to the caller via Navigator.pop.
class ChooseOnMapScreen extends StatefulWidget {
  const ChooseOnMapScreen({super.key, this.isStart = false});
  
  // true: blue dot (start), false: red pin (destination)
  final bool isStart;

  @override
  State<ChooseOnMapScreen> createState() => _ChooseOnMapScreenState();
}

class _ChooseOnMapScreenState extends State<ChooseOnMapScreen> {
  // set once the map is created; used to read the camera on confirm.
  MapboxMap? _map;

  // reads the current map center (the point under the pin)
  // then returns it to the previous screen as a (lat, lng) record.
  bool _loading = false;
  bool _mapLoaded = false;
  bool _mapFailed = false;
  int _mapAttempt = 0;
  Timer? _loadTimer;

  String? _placeName;
  String? _placeAddress;
  bool _resolving = true;
  bool _outOfBounds = false;
  int _lookupId = 0; // drops results that arrive after the pin moved again
  Timer? _debounce;


  void _startLoadTimer() {
    _loadTimer?.cancel();
    _loadTimer = Timer(const Duration(seconds: 8), () {
      if (!_mapLoaded && mounted) setState(() => _mapFailed = true);
    });
  }

  @override
  void initState() {
    super.initState();
    _startLoadTimer();
  }

  @override
  void dispose() {
    _loadTimer?.cancel();
    _debounce?.cancel();
    super.dispose();
  }

  // New key rebuilds the MapWidget so it tries loading again.
  void _retryMap() {
    setState(() {
      _mapLoaded = false;
      _mapFailed = false;
      _map = null;
      _mapAttempt++;
    });
    _startLoadTimer();
  }

  Future<void> _confirm() async {
    if (_mapFailed || _resolving || _outOfBounds) return;

    final camera = await _map?.getCameraState();
    if (camera == null || !mounted) return;

    final pos = camera.center.coordinates;
    final lat = pos.lat.toDouble();
    final lng = pos.lng.toDouble();

    // reject pinned location if outside of mia and ilo
    if (!isWithinBounds(lat, lng)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This app only covers Miagao to Iloilo City for now.'),
        ),
      );
      return;
    }

    setState(() => _loading = true);

    final name = _placeName ??
      await _poiNameAt(camera.center) ??
      await GeocodingService.reverse(lat, lng) ??
      'Pinned location';

    if (!mounted) return;
    Navigator.pop(context, (lat: lat, lng: lng, name: name, address: _placeAddress));
  }

  // Name of the POI label under the pin, or null if none is close enough.
  Future<String?> _poiNameAt(Point center) async {
    final map = _map;
    if (map == null) return null;

    final px = await map.pixelForCoordinate(center);
    const r = 24.0; // search radius in screen pixels around the pin
    final box = ScreenBox(
      min: ScreenCoordinate(x: px.x - r, y: px.y - r),
      max: ScreenCoordinate(x: px.x + r, y: px.y + r),
    );

    final hits = await map.queryRenderedFeatures(
      RenderedQueryGeometry.fromScreenBox(box),
      RenderedQueryOptions(layerIds: ['poi-label']), // POI layer in Streets style
    );

    for (final hit in hits) {
      final props = hit?.queriedFeature.feature['properties'];
      final name = props is Map ? props['name'] : null;
      if (name is String && name.isNotEmpty) return name;
    }
    return null;
  }

  // Finger is down on the map: clear the old label so it can't be reused.
  void _onPinMoving() {
    _lookupId++;
    _debounce?.cancel();
    if (_resolving && _placeName == null) return;
    setState(() {
      _placeName = null;
      _placeAddress = null;
      _resolving = true;
    });
  }

  Future<void> _resolvePin() async {
    final map = _map;
    if (map == null || !mounted) return;
    final id = ++_lookupId;
    final camera = await map.getCameraState();
    if (!mounted || id != _lookupId) return;

    final lat = camera.center.coordinates.lat.toDouble();
    final lng = camera.center.coordinates.lng.toDouble();

    if (!isWithinBounds(lat, lng)) {
      setState(() {
        _outOfBounds = true;
        _placeName = null;
        _placeAddress = null;
        _resolving = false;
      });
      return;
    }

    setState(() {
      _outOfBounds = false;
      _resolving = true;
    });

    final poi = await _poiNameAt(camera.center);
    final geo = await GeocodingService.details(lat, lng);
    if (!mounted || id != _lookupId) return;

    setState(() {
      _placeName = poi ?? geo?.name;
      _placeAddress = geo?.address ??
          '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
      _resolving = false;
    });
  }

  void _onMapIdle() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _resolvePin);
  }


  @override
  Widget build(BuildContext context) {
    final isStart = widget.isStart;

    return Scaffold(
      body: Stack(
        children: [
          // Layer 1: map (bounds and style are set inside IloiloMap)
          IloiloMap(
            key: ValueKey(_mapAttempt),
            zoom: 14,
            onMapCreated: (map) => _map = map,
            onMapLoaded: () {
              _loadTimer?.cancel();
              if (!mounted) return;
              setState(() {
                _mapLoaded = true;
                _mapFailed = false;
              });
            },
            // Only a failure before the first load counts. Later tile hiccups are ignored.
            onMapLoadError: () {
              if (!_mapLoaded && mounted && !_mapFailed) {
                setState(() => _mapFailed = true);
              }
            },
            onUserMoved: _onPinMoving,
            onMapIdle: _onMapIdle,
          ),

          // Layer 2: fixed center pin. 
          // IgnorePointer lets touches pass thru to the map so panning still works under the pin.
          // Tip of the pin sits on the exact map center.
          if (_mapFailed)
            Positioned.fill(
              child: Container(
                color: const Color(0xFFECEEF0),
                alignment: Alignment.center,
                child: ErrorState(
                  title: 'Map couldn’t load',
                  onRetry: _retryMap,
                  retryLabel: 'Retry',
                ),
              ),
            )
          else
            IgnorePointer(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 48),
                  child: Icon(
                    Icons.location_on,
                    size: 48,
                    color: _outOfBounds
                        ? const Color(0xFF98A2B3)
                        : (isStart ? AppTheme.primary : AppTheme.destination),
                  ),
                ),
              ),
            ),

          // Layer 3: floating instruction card with the back button
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: _PinHeader(
                  title: isStart ? 'Pin your start location' : 'Pin your destination',
                ),
              ),
            ),
          ),

          // Layer 4: bottom sheet with the confirm button
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: PinSheet(
              isStart: isStart,
              name: _resolving
                ? 'Locating…'
                : _outOfBounds
                    ? 'Outside our service area'
                    : (_placeName ?? 'Pinned location'),
              address: _resolving
                  ? '\u00A0'
                  : _outOfBounds
                      ? 'We cover Miagao to Iloilo City for now. Move the pin to Miagao–Iloilo City'
                      : (_placeAddress ?? '\u00A0'),
              confirmLabel: isStart ? 'Confirm start location' : 'Confirm destination',
              loading: _loading,
              enabled: _mapLoaded && !_mapFailed && !_resolving && !_outOfBounds,
              onConfirm: _confirm,
            ),
          ),
        ],
      ),
    );
  }
}

// Floating card at the top: back arrow, title and a one-line instruction.
class _PinHeader extends StatelessWidget {
  const _PinHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 4,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                  const Text(
                    'Pan and zoom the map under pin',
                    style: TextStyle(fontSize: 13, color: AppTheme.mutedText),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}