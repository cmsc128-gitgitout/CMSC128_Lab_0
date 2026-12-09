import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

import '../models/boarding_point.dart';
import '../models/trip_option.dart';
import '../models/trip_history_entry.dart';
import '../providers/transit_provider.dart';

// for live nav imports
import '../providers/navigation_provider.dart';
import '../services/location_permission_service.dart';
import '../utils/live_nav_data_builder.dart';

import '../utils/app_theme.dart';
import '../utils/route_finder.dart' show discountedFareFor;
import '../widgets/iloilo_map.dart';
import '../widgets/live_navigation_banner.dart';
import '../widgets/live_navigation_data.dart';
import '../widgets/live_navigation_sheet.dart';
import '../widgets/route_details_sheet.dart';
import '../widgets/suggested_routes_sheet.dart';
import '../widgets/trip_completion_sheet.dart';
import '../utils/trip_colors.dart';

// Shown after the user picked a start and a destination: map with all trips drawn, a top card, and the list of trips.
class RouteResultsScreen extends StatefulWidget {
  const RouteResultsScreen({
    super.key,
    required this.origin,
    required this.destination,
    this.initialOption,
    this.colorHex,
  });

  final BoardingPoint origin;
  final BoardingPoint destination;
  final TripOption? initialOption;
  final String? colorHex;
  @override
  State<RouteResultsScreen> createState() => _RouteResultsScreenState();
}

class _RouteResultsScreenState extends State<RouteResultsScreen> {
  static const _startHex = '#1261A6';
  static const _endHex = '#D32F2F';
  static const _walkHex = '#667085';
  static const _passedHex = '#B0B7C3'; // grey for the part already traveled

  late BoardingPoint _origin;
  late BoardingPoint _destination;

  List<TripOption> _options = const [];
  TripOption? _selectedOption;

  // Student / Senior / PWD toggle
  bool _discounted = false;
  String? _historyEntryId;
  DateTime? _historyCreatedAt;

  // Map lines and stop markers for the current selection.
  List<MapLine> _lines = const [];
  List<MapMarker> _markers = const [];

  final _mapKey = GlobalKey<IloiloMapState>();
  late final NavigationProvider _nav;
  int _focusedLeg = -1; // last leg the camera zoomed to
  bool _following = true;
  int? _previewIndex; // null = showing the live step

  @override
  void initState() {
    super.initState();
    _origin = widget.origin;
    _destination = widget.destination;

    _nav = context.read<NavigationProvider>();
    _nav.addListener(_onNavUpdate);

    final preset = widget.initialOption;
    if (preset != null) {
      _options = [preset];
      _selectedOption = preset;
      _buildMapData();
    } else {
      _compute();
    }
  }  

  @override
  void dispose() {
    _nav.removeListener(_onNavUpdate);
    super.dispose();
  }

  _TripSummary? _summary;

  void _finishTrip() => _endTrip(cancelled: false);
  void _cancelTrip() => _endTrip(cancelled: true);

  void _endTrip({required bool cancelled}) {
    final option = _nav.activeTrip;
    if (option == null) return;

    final summary = _TripSummary(
      destinationName: _destination.name,
      durationMinutes: _nav.elapsedMinutes,
      distanceKm: cancelled ? _nav.traveledKm : option.distanceKm,
      fare: cancelled
          ? _fareSoFar(option, _nav.currentLegIndex)
          : (_discounted ? option.discountedFare : option.fare),
      cancelled: cancelled,
    );
    _nav.stopNavigation(); // clears activeTrip, so capture first
    setState(() {
      _summary = summary;
      _previewIndex = null;
    });
  }

  // Fare for the rides up to and including the current leg.
  double _fareSoFar(TripOption trip, int legIndex) {
    var total = 0.0;
    for (var i = 0; i <= legIndex; i++) {
      final leg = trip.legs[i];
      if (leg.isWalk) continue;
      total += _discounted ? discountedFareFor(leg.fare) : leg.fare;
    }
    return total;
  }

  void _backToHome() =>
      Navigator.of(context).popUntil((route) => route.isFirst);

  // Finds the trips for the current start/destination. Call inside setState when the screen is already showing.
  void _compute() {
    final transit = context.read<TransitProvider>();
    _options = transit.planTripFromPoints(
      origin: _origin,
      destination: _destination,
    );
    _buildMapData();
  }

  // The route card's color if given, otherwise the option's palette color.
  String _hexFor(TripOption option) =>
      widget.colorHex ?? tripColorHex(_options.indexOf(option));

  void _buildMapData() {
    final selected = _selectedOption;

    // Same color as the selected trip's card stripe.
    final selectedHex = selected == null
        ? null
        : tripColorHex(_options.indexOf(selected));

    if (selected == null) {
      _lines = [
        for (var i = _options.length - 1; i >= 0; i--)
          MapLine(
            coordinates: _options[i].path,
            colorHex: tripColorHex(i),
            label: tripLabel(i),
          ),
      ];
    } else {
      // Selected: rides solid in the trip color, walks dashed grey.
      _lines = [
        for (final leg in selected.legs)
          MapLine(
            coordinates: leg.path,
            colorHex: leg.isWalk ? _walkHex : selectedHex!,
            dashed: leg.isWalk,
          ),
      ];
    }

    // Transfer markers: where each ride ends, except the last ride.
    final rides = selected == null
        ? <TripLeg>[]
        : selected.legs.where((l) => !l.isWalk).toList();

    _markers = [
      for (var i = 0; i < rides.length - 1; i++)
        MapMarker(
          lat: rides[i].to.lat,
          lng: rides[i].to.lng,
          colorHex: selectedHex!,
        ),
      MapMarker(lat: _origin.lat, lng: _origin.lng, colorHex: _startHex),
      MapMarker(
        lat: _destination.lat,
        lng: _destination.lng,
        colorHex: _endHex,
      ),
    ];
  }

  Future<void> _selectOption(TripOption option) async {
    setState(() {
      _selectedOption = option;
      _buildMapData();
    });

    final createdAt = _historyCreatedAt ?? DateTime.now();
    final entryId =
        _historyEntryId ?? createdAt.microsecondsSinceEpoch.toString();
    _historyCreatedAt = createdAt;
    _historyEntryId = entryId;
    final modes = option.legs
        .where((leg) => !leg.isWalk && leg.modeName.isNotEmpty)
        .map((leg) => leg.modeName)
        .toSet();
    final entry = TripHistoryEntry(
      id: entryId,
      originId: _origin.id,
      originName: _origin.name,
      destinationId: _destination.id,
      destinationName: _destination.name,
      modeName: modes.isEmpty ? 'Transit' : modes.join(' · '),
      durationMinutes: option.durationMinutes,
      fare: _discounted ? option.discountedFare : option.fare,
      createdAt: createdAt,
    );

    try {
      await context.read<TransitProvider>().saveTripHistory(entry);
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save this trip to History: $error')),
      );
    }
  }

  // Details -> comparison list. If the screen was opened from a route card
  // there is no list to go back to, so it leaves the screen instead.
  void _showSuggestedRoutes() {
    if (widget.initialOption != null) {
      Navigator.of(context).maybePop(); // opened from a route card
      return;
    }
    setState(() {
      _selectedOption = null;
      _buildMapData();
    });
  }

  void _setDiscounted(bool value) {
    if (value == _discounted) return;
    setState(() => _discounted = value);
  }

  void _swap() {
    setState(() {
      final tmp = _origin;
      _origin = _destination;
      _destination = tmp;
      _historyEntryId = null;
      _historyCreatedAt = null;
      // The old selection belongs to the old trips, so clear it.
      _selectedOption = null;
      _compute();
    });
  }

  Future<void> _startNavigation() async {
    final option = _selectedOption;
    if (option == null) return;
    if (kDebugMode) {
      for (final leg in option.legs.where((l) => !l.isWalk)) {
        for (final s in [...leg.stops, leg.to]) {
          debugPrint('${leg.routeNo} ${s.name}: lat ${s.lat}, lng ${s.lng}');
        }
      }
    }
    _following = true;
    _previewIndex = null;
    
    final outcome =
        await context.read<NavigationProvider>().startNavigation(option);
    if (!mounted) return;
    if (outcome == LocationAccessOutcome.granted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(_permissionMessage(outcome))));
  }

  void _endNavigation() => context.read<NavigationProvider>().stopNavigation();

  // Runs on every GPS update. Keeps the camera on the user while following.
  void _onNavUpdate() {
    if (!_nav.isNavigating) {
      _focusedLeg = -1;
      return;
    }

    // Leg changed (or first update): zoom to the leg.
    if (_focusedLeg != _nav.currentLegIndex) {
      _focusedLeg = _nav.currentLegIndex;
      if (_previewIndex == _nav.currentLegIndex) {
        // GPS reached the step being viewed, so it is the live step now.
        _previewIndex = null;
        _following = true;
      }
      // Previewing another step: leave the camera alone.
      if (_previewIndex == null) _focusCurrentLeg();
      return;
    }

    // Same leg: just follow the user.
    final lat = _nav.userLatitude, lng = _nav.userLongitude;
    if (!_following || lat == null || lng == null) return;
    _mapKey.currentState?.followUser(lat, lng);
  }

  void _focusLeg(int index, {bool preview = false}) {
    final trip = _nav.activeTrip;
    if (trip == null || !mounted) return;
    final leg = trip.legs[index];
    final media = MediaQuery.of(context);
    _mapKey.currentState?.fitToCoordinates(
      leg.path,
      padding: EdgeInsets.fromLTRB(
        40,
        media.padding.top + 90,
        40,
        // Previewing happens with the sheet open, so leave more room below.
        preview
            ? media.size.height * 0.5
            : liveNavigationSheetMinHeight + media.padding.bottom + 24,
      ),
    );
  }

  void _focusCurrentLeg() => _focusLeg(_nav.currentLegIndex);

  // Back / Next: view another step. GPS still decides the live step.
  void _previewStep(int index) {
    final trip = _nav.activeTrip;
    if (trip == null) return;
    final target = index.clamp(0, trip.legs.length - 1).toInt();
    if (target == _nav.currentLegIndex) {
      _goToLiveStep();
      return;
    }
    setState(() {
      _previewIndex = target;
      _following = false;
    });
    _focusLeg(target, preview: true);
  }

  void _goToLiveStep() {
    setState(() => _previewIndex = null);
    _recenter();
  }

  void _recenter() {
    final lat = _nav.userLatitude, lng = _nav.userLongitude;
    setState(() => _following = true);
    if (lat != null && lng != null) {
      _mapKey.currentState?.followUser(lat, lng, zoom: 17);
    }
  }

  String _permissionMessage(LocationAccessOutcome outcome) => switch (outcome) {
    LocationAccessOutcome.servicesDisabled =>
      'Turn on location services to start navigation.',
    LocationAccessOutcome.denied => 'Location permission was denied.',
    LocationAccessOutcome.deniedForever =>
      'Location access is blocked. Enable it in settings.',
    _ => 'Could not start navigation. Try again.',
  };

  // Past legs and the traveled part of the current leg go grey.
  List<MapLine> _navigationLines(
    NavigationProvider nav,
    TripOption trip,
    String hex,
  ) {
    final split = nav.currentSplitPath;
    final current = nav.currentLegIndex;
    final lines = <MapLine>[];
    for (var i = 0; i < trip.legs.length; i++) {
      final leg = trip.legs[i];
      final color = leg.isWalk ? _walkHex : hex;
      if (i < current) {
        lines.add(MapLine(coordinates: leg.path, colorHex: _passedHex, dashed: leg.isWalk));
      } else if (i == current && split != null) {
        lines.add(MapLine(coordinates: split.traveledCoordinates, colorHex: _passedHex, dashed: leg.isWalk));
        lines.add(MapLine(coordinates: split.remainingCoordinates, colorHex: color, dashed: leg.isWalk));
      } else {
        lines.add(MapLine(coordinates: leg.path, colorHex: color, dashed: leg.isWalk));
      }
    }
    return lines;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final topInset = MediaQuery.of(context).padding.top;
    final selectedOption = _selectedOption;
    final nav = context.watch<NavigationProvider>();
    final navTrip = nav.activeTrip;
    final isNavigating = navTrip != null;
    final navigationData = navTrip == null
        ? null
        : buildLiveNavigationData(
            trip: navTrip,
            legIndex: nav.currentLegIndex,
            liveLegIndex: nav.currentLegIndex,
            progress: nav.remainingProgress,
            nextStop: nav.nextStop,
            gpsError: nav.gpsErrorMessage,
          );
    final liveIndex = nav.currentLegIndex;
    final viewIndex = (_previewIndex != null && _previewIndex != liveIndex)
        ? _previewIndex!
        : liveIndex;
    final viewData = navTrip == null
        ? null
        : viewIndex == liveIndex
        ? navigationData
        : buildLiveNavigationData(
            trip: navTrip,
            legIndex: viewIndex,
            liveLegIndex: liveIndex,
            progress: nav.remainingProgress,
            nextStop: nav.nextStop,
          );

    return PopScope(
      canPop: !isNavigating,   // false while a trip is running
      child: Scaffold(
        body: Stack(
          children: [
            // Map: draws all options until one is selected.
            Positioned.fill(
              child: IloiloMap(
                key: _mapKey,
                onUserMoved: () {
                  if (isNavigating && _following) setState(() => _following = false);
                },
                lines: navTrip != null
                    ? _navigationLines(nav, navTrip, _hexFor(navTrip))
                    : _lines,
                markers: _markers,
                // Keep the trips inside the part of the map the UI does not cover.
                showLocationPuck: isNavigating,
                fitOnChange: !isNavigating,
                cameraPadding: EdgeInsets.fromLTRB(
                  40,
                  topInset + 120,
                  40,
                  size.height * 0.6,
                ),
              ),
            ),
            if (_summary case final s?)
              Positioned(
                top: 0, 
                left: 0, 
                right: 0,
                child: TripArrivalBanner(
                  destination: s.destinationName,
                  title: s.cancelled ? 'Trip ended early' : "You've arrived!",
                  iconColor: s.cancelled
                      ? const Color(0xFFFF9800)
                      : const Color(0xFF1261A6),
                ),
              )
            else if (selectedOption == null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: _TripHeader(
                      origin: _origin.name,
                      destination: _destination.name,
                      onBack: () => Navigator.of(context).maybePop(),
                      onSwap: _swap,
                    ),
                  ),
                ),
              )
            else if (navigationData != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LiveNavigationBanner(data: navigationData),
              )
            else
              Positioned(
                top: topInset + 16,
                left: 16,
                child: Material(
                  color: const Color(0xFF1261A6),
                  elevation: 5,
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: 'Back to suggested routes',
                    onPressed: _showSuggestedRoutes,
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                ),
              ),

            if (_summary case final s?)
              Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  height: 360 + MediaQuery.paddingOf(context).bottom,
                  child: TripCompletionSheet(
                    durationMinutes: s.durationMinutes,
                    distanceKm: s.distanceKm,
                    fare: s.fare,
                    title: s.cancelled ? 'Trip cancelled' : 'Trip complete',
                    subtitle: s.cancelled
                        ? 'You ended this trip before arriving'
                        : 'Thanks for riding with Tara Larga!',
                    mascotAsset: s.cancelled
                        ? 'assets/images/mascot_sad.png'
                        : 'assets/images/mascot.png',
                    onBackToHome: _backToHome,
                  ),
                ),
              )
            else if (_options.isEmpty)
              Align(
                alignment: Alignment.bottomCenter,
                child: _NoRouteCard(
                  origin: _origin.name,
                  destination: _destination.name,
                ),
              )
            else if (selectedOption != null && navigationData != null && viewData != null)
              Positioned.fill(
                child: LiveNavigationSheet(
                  data: viewData,
                  liveStepNumber: navigationData.stepNumber,
                  isTripFinished: nav.isTripFinished,
                  onCancel: _cancelTrip,
                  onFinish: _finishTrip,
                  onBack: () => _previewStep(viewIndex - 1),
                  onNext: () => _previewStep(viewIndex + 1),
                  onGoToLive: _goToLiveStep,
                  onDebugSkip: kDebugMode
                      ? context.read<NavigationProvider>().debugSkipLeg
                      : null,
                ),
              )
            else if (selectedOption != null)
              Positioned(
                left: 0, 
                right: 0, 
                bottom: 0,
                height: size.height * 0.52,
                child: RouteDetailsSheet(
                  option: selectedOption,
                  label: tripLabel(_options.indexOf(selectedOption)),
                  color: colorFromHex(_hexFor(selectedOption)),
                  discounted: _discounted,
                  onStart: _startNavigation,
                ),
              )
            else
              Positioned.fill(
                child: SuggestedRoutesSheet(
                  key: ObjectKey(_options),
                  options: _options,
                  onSelected: _selectOption,
                  discounted: _discounted,
                  onDiscountedChanged: _setDiscounted,
                ),
              ),
            if (isNavigating && !_following)
              Positioned(
                right: 16,
                top: topInset + 140,
                child: FloatingActionButton.small(
                  heroTag: 'recenter',
                  onPressed: _recenter,
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.primary,
                  tooltip: 'Recenter',
                  child: const Icon(Icons.my_location),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TripHeader extends StatelessWidget {
  const _TripHeader({
    required this.origin,
    required this.destination,
    required this.onBack,
    required this.onSwap,
  });

  final String origin;
  final String destination;
  final VoidCallback onBack;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 6,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(
          children: [
            IconButton(icon: const Icon(Icons.arrow_back), onPressed: onBack),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StopRow(
                    icon: Icons.circle,
                    size: 10,
                    color: AppTheme.primary,
                    name: origin,
                  ),
                  const SizedBox(height: 8),
                  _StopRow(
                    icon: Icons.circle,
                    size: 10,
                    color: const Color(0xFFD32F2F),
                    name: destination,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _SwapButton(onTap: onSwap),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}

// Round swap button, styled like the one on the Plan your trip screen.
class _SwapButton extends StatelessWidget {
  const _SwapButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Swap start and destination',
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(
          side: BorderSide(color: Color(0xFFD5E3F0)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const SizedBox(
            width: 40,
            height: 40,
            child: Icon(Icons.swap_vert, size: 20, color: Color(0xFF1261A6)),
          ),
        ),
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({
    required this.icon,
    required this.size,
    required this.color,
    required this.name,
  });

  final IconData icon;
  final double size;
  final Color color;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: size, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

class _NoRouteCard extends StatelessWidget {
  const _NoRouteCard({required this.origin, required this.destination});

  final String origin;
  final String destination;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 12,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/mascot_sad.png',
                width: 96,
                // Fallback if the asset is missing.
                errorBuilder: (_, _, _) => const Icon(
                  Icons.directions_off_outlined,
                  size: 36,
                  color: Color(0xFF667085),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'No route found',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'No ride connects $origin to $destination. '
                'Try swapping them or picking a different stop.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF475467)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripSummary {
  const _TripSummary({
    required this.destinationName,
    required this.durationMinutes,
    required this.distanceKm,
    required this.fare,
    required this.cancelled,
  });
  final String destinationName;
  final int durationMinutes;
  final double distanceKm;
  final double fare;
  final bool cancelled;
}