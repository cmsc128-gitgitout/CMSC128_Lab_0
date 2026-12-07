import 'package:flutter/material.dart';

import 'route_mini_map.dart';
import 'route_no_badge.dart';

// Expandable card for one route. Fares show "TBD" when no fare is given.
class RouteCard extends StatefulWidget {
  const RouteCard({
    super.key,
    this.badge = '',
    this.routeNo = '',
    this.title = '',
    this.via = '',
    this.travelTime = '',
    this.code = '',
    this.regularFare,
    this.discountedFare,
    this.dropOffs = const [],
    this.isReturning = false,
    this.hasReturning = true,
    this.onDirectionChanged,
    this.onMapTap,
    this.initiallyExpanded = false,
    this.routePath = const [],
    this.routeColor = '#1261A6',
    this.startLat, // start point of the route (first stop)
    this.startLng,
    this.endLat, // end point of the route (last stop)
    this.endLng,
  });

  final String badge; // vehicle label, e.g. JEEP / E-BUS
  final String routeNo; // e.g. JR10, shown in the light blue label
  final String title; // e.g. route name
  final String via; // e.g. "CPU Jeep" (rendered as "via CPU Jeep")
  final String travelTime; // e.g. "~35 min"
  final String code; // optional extra line (not in the current design)
  final double? regularFare; // null = show TBD
  final double? discountedFare; // shown as the "Student" fare; null = TBD
  final List<String> dropOffs; // names of the stops after the first
  final double? startLat; // null = no map shown
  final double? startLng;
  final double? endLat;
  final double? endLng;
  final bool isReturning; // which direction the card is showing
  final bool hasReturning; // false = no returning route, button disabled
  final ValueChanged<bool>? onDirectionChanged; // true = returning
  final VoidCallback? onMapTap;
  final bool initiallyExpanded;
  final List<List<double>> routePath;
  final String routeColor;

  @override
  State<RouteCard> createState() => _RouteCardState();
}

class _RouteCardState extends State<RouteCard> {
  late bool _expanded = widget.initiallyExpanded;
  bool _showAllStops = false;

  List<List<double>> get _routeCoordinates =>
      widget.routePath.where((point) => point.length >= 2).toList();

  bool get _hasMap =>
      _routeCoordinates.length >= 2 ||
      (widget.startLat != null &&
          widget.startLng != null &&
          widget.endLat != null &&
          widget.endLng != null);

  // "via CPU Jeep · ~35 min" (skips whichever part is empty)
  String get _subtitle => [
        if (widget.via.isNotEmpty) 'via ${widget.via}',
        if (widget.travelTime.isNotEmpty) widget.travelTime,
      ].join(' · ');

  String get _fareText {
    final fare = widget.regularFare;
    if (fare == null) return 'TBD';
    return '₱${fare.toStringAsFixed(fare % 1 == 0 ? 0 : 2)}';
  }

  @override
  void didUpdateWidget(covariant RouteCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isReturning != widget.isReturning) _showAllStops = false;
  }

  // The map only. RouteMiniMap handles its own size and rounded corners.
  Widget _buildMap() {
    if (!_hasMap) return const SizedBox.shrink();
    final path = _routeCoordinates;
    final start = path.length >= 2 ? path.first : null;
    final end = path.length >= 2 ? path.last : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onMapTap,
        // IgnorePointer: the map is a native view that would swallow the tap.
        child: IgnorePointer(
          child: RouteMiniMap(
            startLat: start?[1] ?? widget.startLat!,
            startLng: start?[0] ?? widget.startLng!,
            endLat: end?[1] ?? widget.endLat!,
            endLng: end?[0] ?? widget.endLng!,
            routePath: path,
            routeColor: widget.routeColor,
          ),
        ),
      ),
    );
  }

  Widget _buildDetails() {
    const previewCount = 2;
    final all = widget.dropOffs;
    final shown = _showAllStops ? all : all.take(previewCount).toList();
    final extra = all.length - previewCount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'COMMON STOPS',
            style: TextStyle(
              color: Color(0xFF667085),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 6),
          for (final name in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(name, style: const TextStyle(fontSize: 13)),
            ),
          if (extra > 0)
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => setState(() => _showAllStops = !_showAllStops),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _showAllStops ? 'Show less' : '+ $extra more',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF1261A6),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      _showAllStops
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 16,
                      color: const Color(0xFF1261A6),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // One of the Going / Returning buttons
  Widget _directionButton({
    required String label,
    required bool selected,
    required VoidCallback? onTap,
  }) {
    return SizedBox(
      height: 40,
      child: selected
          ? FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1261A6),
                shape: const StadiumBorder(),
              ),
              child: Text(label),
            )
          : OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF1261A6),
                side: const BorderSide(color: Color(0xFF75A9D7)),
                shape: const StadiumBorder(),
              ),
              child: Text(label),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        // Blue border when open, soft grey when collapsed (as in the design).
        border: Border.all(
          color: _expanded ? const Color(0xFF9CC4E6) : const Color(0xFFE6EBF0),
          width: 1.2,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() {
              _expanded = !_expanded;
              if (!_expanded) _showAllStops = false;
            }),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
              child: Row(
                children: [
                  if (widget.routeNo.isNotEmpty)
                    RouteNoBadge(routeNo: widget.routeNo)
                  else
                    Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7F1FB),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.directions_bus_outlined,
                        color: Color(0xFF1261A6),
                        size: 21,
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                        if (_subtitle.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              _subtitle,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF667085),
                              ),
                            ),
                          ),
                        if (widget.code.isNotEmpty)
                          Text(
                            widget.code,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF667085),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Student fare, top right.
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _fareText,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1261A6),
                        ),
                      ),
                      const Text(
                        'Regular',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFF667085),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: const Color(0xFF1261A6),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.topCenter,
            child: _expanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Divider(height: 1, color: Color(0xFFE8EDF2)),
                      _buildDetails(),
                      _buildMap(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                        child:Row(
                          children: [
                            Expanded(
                              child: _directionButton(
                                label: 'Going',
                                selected: !widget.isReturning,
                                onTap: () => widget.onDirectionChanged?.call(false),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _directionButton(
                                label: 'Returning',
                                selected: widget.isReturning,
                                onTap: widget.hasReturning
                                    ? () => widget.onDirectionChanged?.call(true)
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
