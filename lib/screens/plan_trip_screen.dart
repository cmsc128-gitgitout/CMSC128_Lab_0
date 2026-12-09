import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../utils/app_theme.dart';
import '../utils/service_boundary.dart';
import '../models/boarding_point.dart';
import '../providers/transit_provider.dart';
import '../services/location_permission_service.dart';
import '../widgets/location_access_dialog.dart';
import '../widgets/location_field.dart';
import '../widgets/place_tile.dart';
import '../widgets/search_section_label.dart';

import '../widgets/error_state.dart';
import '../widgets/location_timeout_dialog.dart';

import 'choose_on_map_screen.dart';
import 'route_results_screen.dart';

// Test only: flutter run --dart-define=FORCE_GPS_TIMEOUT=true
const _forceGpsTimeout = bool.fromEnvironment('FORCE_GPS_TIMEOUT');

// Which of the two inputs the user is currently editing.
enum _Field { origin, destination }

// Plan your trip screen: start and destination inputs
// has results container (for either recents / live suggestions) below.
class PlanTripScreen extends StatefulWidget {
  const PlanTripScreen({
    super.key,
    this.locEnabled = false,
    this.locationPermissionService,
  });

  // Whether live loc is available. Placeholder flag until the location feature exists.
  final bool locEnabled;
  final LocationPermissionService? locationPermissionService;

  @override
  State<PlanTripScreen> createState() => _PlanTripScreenState();
}

class _PlanTripScreenState extends State<PlanTripScreen> {
  final _originCtrl = TextEditingController();
  final _destCtrl = TextEditingController();
  final _originFocus = FocusNode();
  final _destFocus = FocusNode();
  late bool _locationEnabled = widget.locEnabled;
  late final LocationPermissionService _locationPermissionService =
      widget.locationPermissionService ?? LocationPermissionService();
  bool _locationDialogVisible = false;
  bool _locationRequestInProgress = false;
  bool _locating = false;     // for loading screen

  // The field the list below belongs to; follows focus
  _Field _active = _Field.destination;

  // Stops the user picked for each field
  // null when field is empty or its text was typed by hand (or is "Your Location")
  // TODO: widen to a shared place model so map pins and the user's current location can be stored too.
  BoardingPoint? _origin;
  BoardingPoint? _destination;

  // Text shown in the start field when the user's location is used
  static const _currentLocLabel = 'Your Location';

  // Id for the GPS start. It is not a real stop, so it gets its own id.
  static const _gpsId = 'current_location';

  // Runs once when the screen opens. 
  // Sets up the listeners that keep _active in sync with whichever field has focus.
  @override
  void initState() {
    super.initState();

    // Location on: start is prefilled.
    // Location off: start stays empty and shows its hint so the user picks a start themselves.
    if (_locationEnabled) {
      _originCtrl.text = _currentLocLabel;
      _fillCurrentLocation();
    }

    _originFocus.addListener(() {
      if (!_originFocus.hasFocus) return;
      setState(() => _active = _Field.origin);

      // Select the "Your location" label so typing replaces it
      if (_originCtrl.text == _currentLocLabel) {
        _originCtrl.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _originCtrl.text.length,
        );
      }
    });

    _destFocus.addListener(() {
      if (!_destFocus.hasFocus) return;
      setState(() => _active = _Field.destination);

      if (_destCtrl.text == _currentLocLabel) {
        _destCtrl.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _destCtrl.text.length,
        );
      }
    });
  }

  // Runs when the screen closes.
  // Controllers and focus nodes must be disposed manually, or they leak memory.
  @override
  void dispose() {
    _originCtrl.dispose();
    _destCtrl.dispose();
    _originFocus.dispose();
    _destFocus.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant PlanTripScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.locEnabled != widget.locEnabled) {
      setState(() {
        _locationEnabled = widget.locEnabled;
        if (_locationEnabled) {
          _setText(_originCtrl, _currentLocLabel);
          _fillCurrentLocation();
        }
      });
    }
  }

  // Controller of the field the user is currently editing.
  TextEditingController get _activeCtrl =>
      _active == _Field.origin ? _originCtrl : _destCtrl;

  // True when both fields hold the same picked stop.
  // Shows the inline error and blocks the results screen; clears itself as soon as either field changes.
  bool get _sameStops {
    // Both fields say "Your Location": the same place, whatever is stored.
    if (_originCtrl.text == _currentLocLabel &&
        _destCtrl.text == _currentLocLabel) {
      return true;
    }
    return _origin != null &&
        _destination != null &&
        _origin!.id == _destination!.id;
  }

  // Sets a field's text and keeps the cursor at the end (Assigning controller.text directly can reset the cursor position)
  void _setText(TextEditingController ctrl, String text) {
    ctrl.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  // Swaps the two inputs.
  void _swap() {
    final origin = _originCtrl.text;
    setState(() {
      _setText(_originCtrl, _destCtrl.text);
      _setText(_destCtrl, origin);
      final stop = _origin;
      _origin = _destination;
      _destination = stop;
    });
  }

  // Fills the active field with the picked stop and remembers it.
  // Then focus moves to the other field if it is still empty, so the user can finish the trip.
  void _pick(BoardingPoint stop) {
    // Areject picked stops outside mia to ilo
    if (!isWithinBounds(stop.lat, stop.lng)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This app only covers Miagao to Iloilo City for now.'),
        ),
      );
      return;
    }

    // remember it for next time (shared history, max 7, saved on the device)
    context.read<TransitProvider>().addRecentSearch(stop.name);

    setState(() {
      _setText(_activeCtrl, stop.name);
      if (_active == _Field.origin) {
        _origin = stop;
      } else {
        _destination = stop;
      }
    });

    // Both fields filled: the route results step will start here.
    _focusNextEmpty(_active);
  }

  // After filling a field: focus the other one if empty, else close the keyboard.
  void _focusNextEmpty(_Field filled) {
    if (filled == _Field.origin && _destCtrl.text.isEmpty) {
      _destFocus.requestFocus();
    } else if (filled == _Field.destination && _originCtrl.text.isEmpty) {
      _originFocus.requestFocus();
    } else if (_sameStops) {
      _destFocus.requestFocus();
    } else {
      FocusScope.of(context).unfocus();
      _maybeShowRoutes();
    }
  }

  // Opens the results screen once both stops are picked from the list.
  void _maybeShowRoutes() {
    final origin = _origin;
    final destination = _destination;
    if (origin == null || destination == null) return;

    // check before nav
    if (!isWithinBounds(origin.lat, origin.lng) ||
        !isWithinBounds(destination.lat, destination.lng)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This app only covers Miagao to Iloilo City for now.'),
        ),
      );
      return;
    }

    if (_sameStops) return; // the inline banner explains why
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            RouteResultsScreen(origin: origin, destination: destination),
      ),
    );
  }

  // What the user typed in the active field.
  // The "Your location" label is not a search, so it counts as empty and recents show instead.
  String get _query {
    final text = _activeCtrl.text.trim();
    final picked = _active == _Field.origin ? _origin : _destination;

    // The "Your Location" label or a place already picked (stop, pin, GPS)
    // is not a search, so show recents instead.
    if (text == _currentLocLabel || (picked != null && picked.name == text)) {
      return '';
    }
    return text;
  }

  // Second line under a stop's name: terminal flag or the modes serving it.
  String _detailFor(TransitProvider transit, BoardingPoint stop) {
    if (stop.id.startsWith('pin_')) return stop.address ?? 'Pinned location';
    
    final nos = transit.routeNosServing(stop.id);
    final shown = nos.take(4).join(', ');
    final more = nos.length > 4 ? ' +${nos.length - 4}' : '';
    final parts = [
      if (stop.isTerminal) 'Terminal',
      if (nos.isNotEmpty) 'Routes $shown$more',
    ];
    return parts.isEmpty ? 'Boarding point' : parts.join(' · ');
  }

  // Recents shown while the active field is empty.
  List<BoardingPoint> _recents(TransitProvider transit) => transit
      .recentSearches
      .map(transit.recentPlaceByName)
      .whereType<BoardingPoint>()
      .toList();

  // True when the stop's name is in the saved history.
  bool _isRecent(TransitProvider transit, BoardingPoint stop) => transit
      .recentSearches
      .any((s) => s.toLowerCase() == stop.name.toLowerCase());

  // Live suggestions from provider's stops search.
  // Matching recents come first so they keep their clock icon.
  List<BoardingPoint> _search(TransitProvider transit, String query) =>
      transit.searchStops(query);

  // Opens the map pin picker and fills the field that was active when tapped.
  Future<void> _chooseOnMap() async {
    // Capture now: focus (and so _active) can change while the map is open.
    final target = _active;

    final picked = await Navigator.of(context)
        .push<({double lat, double lng, String name, String? address})>(
          MaterialPageRoute(
            builder: (_) => ChooseOnMapScreen(isStart: target == _Field.origin),
          ),
        );
    if (picked == null || !mounted) return;

    //reject map picks outside Miagao to Iloilo City
    if (!isWithinBounds(picked.lat, picked.lng)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This app only covers Miagao to Iloilo City for now.'),
        ),
      );
      return;
    }

    // Same idea as the GPS start: not a real stop, so it gets its own id.
    // Same coordinates in both fields give the same id, so the "same stops" banner still works.
    final point = BoardingPoint(
      id: 'pin_${picked.lat.toStringAsFixed(5)}_${picked.lng.toStringAsFixed(5)}',
      name: picked.name,
      lat: picked.lat,
      lng: picked.lng,
      address: picked.address,
    );
    context.read<TransitProvider>().addRecentPin(point);

    setState(() {
      _setText(target == _Field.origin ? _originCtrl : _destCtrl, picked.name);
      if (target == _Field.origin) {
        _origin = point;
      } else {
        _destination = point;
      }
    });

    _focusNextEmpty(target);
  }

  // "Use my current location".
  Future<void> _useCurrentLocation() async {
    // Location already on: just refill the start with real coordinates.
    if (_locationEnabled) {
      await _fillCurrentLocation(showProgress: true);
      return;
    }
    
    if (_locationDialogVisible || _locationRequestInProgress) return;
    _locationDialogVisible = true;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => LocationAccessDialog(
          isLocationServicesOff: true,
          actionLabel: 'Allow location access',
          onAllow: _requestLocationPermission,
        ),
      );
    } finally {
      _locationDialogVisible = false;
    }
  }

  // Checks GPS can return a position within 10 s before filling "Your Location".
  Future<void> _fillCurrentLocation({bool showProgress = false}) async {
    if (showProgress && _locating) return;
    try {
      if (_forceGpsTimeout) throw TimeoutException('forced for testing');

      if (showProgress) setState(() => _locating = true);
      final Position pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 10),
          ),
        );
      } finally {
        if (showProgress && mounted) setState(() => _locating = false);
      }

      if (!mounted) return;

      // reject GPS position if user is outside Miagao to Iloilo City. NOTE: need icall to check if outside
      if (!isWithinBounds(pos.latitude, pos.longitude)) {
        if (_originCtrl.text == _currentLocLabel) {
          setState(() {
            _setText(_originCtrl, '');
            _origin = null;
          });
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your current location is outside Miagao and Iloilo City.'),
          ),
        );
        return;
      }

      setState(() {
        _setText(_originCtrl, _currentLocLabel);
        _origin = BoardingPoint(
          id: _gpsId,
          name: _currentLocLabel,
          lat: pos.latitude,
          lng: pos.longitude,
        );
      });

      // Opens the results when the destination is already picked.
      _focusNextEmpty(_Field.origin);

    } catch (_) {
      // Timeout, permission denied or location services off.
      if (!mounted) return;

      if (_originCtrl.text == _currentLocLabel) {
        setState(() {
          _setText(_originCtrl, '');
          _origin = null;
        });
      }

      // plan screen is covered (e.g. live nav is on top): don't show the dialog
      if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;

      // The start field is left untouched, so it falls back to empty "Start location".
      await showDialog<void>(
        context: context,
        builder: (_) => LocationTimeoutDialog(
          onTryAgain: () => _fillCurrentLocation(showProgress: true),
          onChooseOnMap: () => _originFocus.requestFocus(),
        ),
      );
    }
  }

  Future<void> _requestLocationPermission() async {
    if (_locationRequestInProgress) return;
    _locationRequestInProgress = true;
    try {
      final outcome = await _locationPermissionService.requestAccess();
      if (!mounted) return;

      switch (outcome) {
        case LocationAccessOutcome.granted:
          setState(() => _locationEnabled = true);
          await _fillCurrentLocation(showProgress: true);
          break;
        case LocationAccessOutcome.servicesDisabled:
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                kIsWeb
                    ? 'Location services are turned off. Enable location in your browser settings.'
                    : 'Location services are turned off. Enable them to use location.',
              ),
              action: kIsWeb
                  ? null
                  : SnackBarAction(
                      label: 'Settings',
                      onPressed: _openLocationSettings,
                    ),
            ),
          );
          break;
        case LocationAccessOutcome.denied:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission was denied.')),
          );
          break;
        case LocationAccessOutcome.deniedForever:
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Location access is blocked. Enable it in app settings.',
              ),
              action: kIsWeb
                  ? null
                  : SnackBarAction(
                      label: 'App settings',
                      onPressed: Geolocator.openAppSettings,
                    ),
            ),
          );
          break;
        case LocationAccessOutcome.unableToDetermine:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not determine location permission.'),
            ),
          );
          break;
      }
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not request location permission: ${error.message ?? error.code}',
          ),
        ),
      );
    } finally {
      _locationRequestInProgress = false;
    }
  }

  Future<void> _openLocationSettings() async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enable location in your browser settings.'),
        ),
      );
      return;
    }

    try {
      final opened = await Geolocator.openLocationSettings();
      if (!mounted || opened) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open location settings. Enable location services manually.',
          ),
        ),
      );
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open location settings: ${error.message ?? error.code}',
          ),
        ),
      );
    }
  }

  // Container below the fields:
  // - field empty: recents
  // - user typing: live suggestions (recents are hidden; matching ones are mixed into suggestions)
  Widget _buildResults(TransitProvider transit) {
    // The stop list comes from Firestore, so it can still be loading or have failed.
    // Both states reuse the provider's own flags and retry.
    if (transit.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final isTyping = _query.isNotEmpty;
    final stops = isTyping ? _search(transit, _query) : _recents(transit);

    return ListView(
      padding: EdgeInsets.zero,
      // Hide the keyboard when the user scrolls the list.
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        // Always available, in every state.
        ListTile(
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.iconBox,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.map_outlined,
              size: 22,
              color: AppTheme.primary,
            ),
          ),
          title: const Text(
            'Choose on map',
            style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black),
          ),
          onTap: _chooseOnMap,
        ),

        // Shown whenever the start isn't already "Your Location".
        if (_originCtrl.text != _currentLocLabel)
          ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.iconBox,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.my_location,
                size: 22,
                color: AppTheme.primary,
              ),
            ),
            title: const Text(
              'Use my current location',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
            subtitle: _locationEnabled
                ? null
                : const Text(
                    'Location is off',
                    style: TextStyle(fontSize: 12, color: AppTheme.mutedText),
                  ),
            onTap: _useCurrentLocation,
          ),

        if (transit.error != null)
          ErrorState(title: 'Couldn’t load places', onRetry: transit.load)
        else if (stops.isEmpty)
          (isTyping
              ? const _NoResults(
                  asset: 'assets/images/mascot_no_results.png',
                  title: 'No places found',
                  message: "Check the spelling, or choose the place on the map. Make sure it's in Iloilo City.",
                )
              : const _NoResults(
                  asset: 'assets/images/mascot.png',
                  message: 'Places you search will show up here',
                  width: 140,
                  opacity: 0.6,
                ))
        else ...[
          SectionLabel(
            isTyping ? 'SUGGESTIONS' : 'RECENT',
            trailing: isTyping
                ? null
                : TextButton(
                    onPressed: transit.clearRecentSearches,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Clear'),
                  ),
          ),
          for (final stop in stops)
            if (isTyping)
              // Suggestions: plain tile
              PlaceTile(
                name: stop.name,
                detail: _detailFor(transit, stop),
                isRecent: _isRecent(transit, stop),
                onTap: () => _pick(stop),
              )
            else
              // Recents: tile with a remove X on the right
              Row(
                children: [
                  Expanded(
                    child: PlaceTile(
                      name: stop.name,
                      detail: _detailFor(transit, stop),
                      isRecent: true,
                      onTap: () => _pick(stop),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    tooltip: 'Remove',
                    onPressed: () => transit.removeRecentSearch(stop.name),
                  ),
                ],
              ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final transit = context.watch<TransitProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      // Header: blue bar, back arrow, title
      appBar: AppBar(
        centerTitle: false,
        title: const Text(
          'Plan your trip',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Start + destination fields and the swap button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        LocationField(
                          controller: _originCtrl,
                          focusNode: _originFocus,
                          hint: _locating ? 'Locating…' : 'Start location',
                          icon: Icons.circle,
                          iconSize: 12,
                          iconColor: AppTheme.primary,
                          emphasized: _originCtrl.text == _currentLocLabel,
                          onChanged: (_) =>
                              setState(() => _origin = null), // origin field
                        ),
                        const SizedBox(height: 10),
                        LocationField(
                          controller: _destCtrl,
                          focusNode: _destFocus,
                          hint: 'Where to?',
                          icon: Icons.location_on_outlined,
                          iconColor: AppTheme.destination,
                          autofocus: true,
                          hasError: _sameStops,
                          emphasized: _destCtrl.text == _currentLocLabel,
                          onChanged: (_) => setState(() => _destination = null),
                        ), // destination field
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton.outlined(
                    onPressed: _swap,
                    tooltip: 'Swap start and destination',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.primary,
                      side: const BorderSide(color: Color(0xFFD9DEE5)),
                    ),
                    icon: const Icon(Icons.swap_vert),
                  ),
                ],
              ),
            ),

            if (_sameStops)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: _SameStopsBanner(),
              ),

            // The results container (recents / suggestions) goes here.
            Expanded(child: _buildResults(transit)),
          ],
        ),
      ),
    );
  }
}

// Shown while typing when no stop matches.
class _NoResults extends StatelessWidget {
  const _NoResults({
    this.title,
    this.message,
    required this.asset,
    this.width = 200,
    this.opacity = 1,
  });

  final String? title;
  final String? message;
  final String asset;
  final double width;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 32, 32, 24),
      child: Column(
        children: [
          Opacity(
            opacity: opacity,
            child: Image.asset(
              asset,
              width: width,
              errorBuilder: (_, _, _) => const Icon(
                Icons.search_off,
                size: 72,
                color: AppTheme.mutedText,
              ),
            ),
          ),
          if (title != null) ...[
            const SizedBox(height: 16),
            Text(
              title!,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.mutedText,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Red message under the fields when start and destination are the same.
class _SameStopsBanner extends StatelessWidget {
  const _SameStopsBanner();

  static const _text = Color(0xFF8A1C12);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.errorFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 20, color: AppTheme.destination),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Start and destination are the same',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _text,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Choose a different place to see your routes.',
                  style: TextStyle(fontSize: 13, color: _text),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}