import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/boarding_point.dart';
import '../models/trip_option.dart';
import '../providers/transit_provider.dart';
import '../utils/app_theme.dart';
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

  late BoardingPoint _origin;
  late BoardingPoint _destination;

  List<TripOption> _options = const [];
  TripOption? _selectedOption;
  bool _isNavigating = false;
  bool _tripCompleted = false;
  bool _tripCancelled = false;
  int _navigationStep = 0;

  // Student / Senior / PWD toggle
  bool _discounted = false;

  // Map lines and stop markers for the current selection.
  List<MapLine> _lines = const [];
  List<MapMarker> _markers = const [];

  @override
  void initState() {
    super.initState();
    _origin = widget.origin;
    _destination = widget.destination;
    final preset = widget.initialOption;
    if (preset != null) {
      _options = [preset];
      _selectedOption = preset;
      _buildMapData();
    } else {
      _compute();
    }
  }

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

  void _selectOption(TripOption option) {
    setState(() {
      _selectedOption = option;
      _buildMapData();
    });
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
      _isNavigating = false;
      _navigationStep = 0;
      _buildMapData();
    });
  }

  // One place that decides what "back" does, used by the header arrow and
  // the system back (PopScope):
  // navigation -> details -> comparison -> Plan a trip.
  void _handleBack() {
    if (_isNavigating) {
      _cancelNavigation();
    } else if (_selectedOption != null) {
      _showSuggestedRoutes();
    } else {
      Navigator.of(context).maybePop();
    }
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
      // The old selection belongs to the old trips, so clear it.
      _selectedOption = null;
      _isNavigating = false;
      _navigationStep = 0;
      _compute();
    });
  }

  void _startNavigation() {
    setState(() {
      _isNavigating = true;
      _tripCompleted = false;
      _tripCancelled = false;
      _navigationStep = 0;
    });
  }

  void _advanceNavigationStep() {
    setState(() {
      if (_navigationStep < 2) _navigationStep++;
    });
  }

  void _cancelNavigation() {
    setState(() {
      _isNavigating = false;
      _tripCompleted = false;
      _tripCancelled = true;
      _navigationStep = 0;
    });
  }

  void _finishNavigation() {
    setState(() {
      _isNavigating = false;
      _tripCompleted = true;
      _tripCancelled = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final topInset = MediaQuery.of(context).padding.top;
    final selectedOption = _selectedOption;
    final navigationData = switch (_navigationStep) {
      0 => LiveNavigationMockData.walking,
      1 => LiveNavigationMockData.transit,
      _ => LiveNavigationMockData.finalWalking,
    };

    return PopScope(
      // Let the system pop normally from the comparison list, or when opened
      // from a route card (no list behind it). Otherwise handle back ourselves.
      canPop:
          !_isNavigating &&
          (selectedOption == null || widget.initialOption != null),
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        body: Stack(
          children: [
            // Map: draws all options until one is selected.
            Positioned.fill(
              child: IloiloMap(
                lines: _lines,
                markers: _markers,
                // Keep the trips inside the part of the map the UI does not cover.
                cameraPadding: EdgeInsets.fromLTRB(
                  40,
                  topInset + 120,
                  40,
                  size.height * 0.6,
                ),
              ),
            ),

            // One header for every state; only the back action differs.
            if (selectedOption == null)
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
                      onBack: _handleBack,
                      onSwap: _swap,
                    ),
                  ),
                ),
              )
            else if (_tripCompleted || _tripCancelled)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: TripArrivalBanner(
                  destination: _destination.name,
                  title:
                      _tripCancelled ? 'Trip ended early' : "You've arrived!",
                  iconColor: _tripCancelled
                      ? const Color(0xFFFF9800)
                      : const Color(0xFF1261A6),
                ),
              )
            else if (_isNavigating)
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

            if (_options.isEmpty)
              Align(
                alignment: Alignment.bottomCenter,
                child: _NoRouteCard(
                  origin: _origin.name,
                  destination: _destination.name,
                ),
              )
            else if (selectedOption != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height:
                    size.height *
                    (_isNavigating
                        ? 0.48
                        : _tripCompleted || _tripCancelled
                        ? 0.35
                        : 0.52),
                child: _isNavigating
                    ? LiveNavigationSheet(
                        data: navigationData,
                        onCancel: _cancelNavigation,
                        onFinish: _finishNavigation,
                        onNextStep: _navigationStep < 2
                            ? _advanceNavigationStep
                            : null,
                      )
                    : (_tripCompleted || _tripCancelled
                          ? TripCompletionSheet(
                              durationMinutes: selectedOption.durationMinutes,
                              distanceKm: selectedOption.distanceKm,
                              fare: _discounted
                                  ? selectedOption.discountedFare
                                  : selectedOption.fare,
                              title: _tripCancelled
                                  ? 'Trip cancelled'
                                  : 'Trip complete',
                              subtitle: _tripCancelled
                                  ? 'You ended this trip before arriving'
                                  : 'Saved to your trip history',
                              mascotAsset: _tripCancelled
                                  ? 'assets/images/mascot_sad.png'
                                  : 'assets/images/mascot.png',
                              onBackToHome: () => Navigator.of(context)
                                  .popUntil((route) => route.isFirst),
                            )
                          : RouteDetailsSheet(
                              option: selectedOption,
                              label:
                                  tripLabel(_options.indexOf(selectedOption)),
                              color:
                                  tripColor(_options.indexOf(selectedOption)),
                              discounted: _discounted,
                              onStart: _startNavigation,
                            )),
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