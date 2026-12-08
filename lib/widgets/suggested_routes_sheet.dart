import 'package:flutter/material.dart';

import '../models/trip_option.dart';
import '../utils/trip_colors.dart';
import 'route_label_badge.dart';

class SuggestedRoutesSheet extends StatefulWidget {
  const SuggestedRoutesSheet({
    super.key,
    required this.options,
    required this.onSelected,
    this.discounted = false,
    this.onDiscountedChanged,
  });

  final List<TripOption> options; // must not be empty (the screen checks)
  final ValueChanged<TripOption> onSelected;
  final bool discounted; // Student / Senior / PWD toggle (owned by the screen)
  final ValueChanged<bool>? onDiscountedChanged;

  @override
  State<SuggestedRoutesSheet> createState() => _SuggestedRoutesSheetState();
}

class _SuggestedRoutesSheetState extends State<SuggestedRoutesSheet> {
  static const _sortOptions = ['Fastest', 'Cheapest', 'Fewest Transfers'];

  int _selectedSort = 0;

  double _fareOf(TripOption o) =>
      widget.discounted ? o.discountedFare : o.fare;

  int _byTime(TripOption a, TripOption b) =>
      a.durationMinutes.compareTo(b.durationMinutes);

  List<TripOption> get _sortedOptions {
    final list = List<TripOption>.of(widget.options);
    switch (_selectedSort) {
      case 1: // Cheapest: fare, ties by duration
        list.sort((a, b) {
          final c = _fareOf(a).compareTo(_fareOf(b));
          return c != 0 ? c : _byTime(a, b);
        });
      case 2: // Fewest transfers: transfers, ties by duration
        list.sort((a, b) {
          final c = a.transfers.compareTo(b.transfers);
          return c != 0 ? c : _byTime(a, b);
        });
      default: // Fastest: duration, ties by transfers (matches the finder)
        list.sort((a, b) {
          final c = _byTime(a, b);
          return c != 0 ? c : a.transfers.compareTo(b.transfers);
        });
    }
    return list;
  }

  void _changeSort(int index) {
    if (index == _selectedSort) return;
    setState(() => _selectedSort = index);
  }

  void _select(TripOption option) => widget.onSelected(option);

  @override
  Widget build(BuildContext context) {
    final sorted = _sortedOptions;

    return DraggableScrollableSheet(
      initialChildSize: 0.50,
      minChildSize: 0.32,
      maxChildSize: 0.86,
      snap: true,
      snapSizes: const [0.50, 0.86],
      builder: (context, scrollController) {
        return Material(
          color: const Color(0xFFF7F9FC),
          elevation: 12,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: ListView(
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD4D9E0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var i = 0; i < _sortOptions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: _SortOption(
                        label: _sortOptions[i],
                        selected: _selectedSort == i,
                        onTap: () => _changeSort(i),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    '${sorted.length} ${sorted.length == 1 ? 'route' : 'routes'} found',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: const [
                      Text(
                        'Discounted Fare',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Student / Senior / PWD',
                        style: TextStyle(
                          fontSize: 9,
                          color: Color(0xFF667085),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Switch(
                    value: widget.discounted,
                    activeTrackColor: const Color(0xFF1261A6),
                    onChanged: widget.onDiscountedChanged,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final option in sorted)
                _RouteOptionCard(
                  option: option,
                  // Always the index in the original list (not the sorted
                  // position) so label and color stay tied to the same trip
                  // as the map when the sort changes.
                  label: tripLabel(widget.options.indexOf(option)),
                  color: tripColor(widget.options.indexOf(option)),
                  fare: _fareOf(option),
                  onTap: () => _select(option),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SortOption extends StatelessWidget {
  const _SortOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFF1261A6) : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? const Color(0xFF1261A6) : const Color(0xFFDDE3EA),
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 32,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : Colors.black87,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RouteOptionCard extends StatelessWidget {
  const _RouteOptionCard({
    required this.option,
    required this.label,
    required this.fare,
    required this.color,
    required this.onTap,
  });

  final TripOption option;
  final String label; // R01, R02... same as the chip on the map
  final double fare; // already discounted or regular
  final Color color; // accent stripe, matches the line on the map
  final VoidCallback onTap;

  String _peso(double v) =>
      '₱${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';

  // Card title: the route's name for a direct ride, otherwise
  // "first boarding stop to last drop-off" for trips with transfers.
  String get _title {
    final rides = option.legs.where((l) => !l.isWalk).toList();
    if (rides.isEmpty) return '';
    if (rides.length == 1) return rides.first.routeName;
    return '${rides.first.from.name} to ${rides.last.to.name}';
  }

  // "15 min · 6.2 km · 0 transfers" (km hidden when the data has no length)
  String get _details => [
        '${option.durationMinutes} min',
        if (option.distanceKm > 0) '${option.distanceKm.toStringAsFixed(1)} km',
        option.transfers == 1 ? '1 transfer' : '${option.transfers} transfers',
      ].join(' · ');

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: const Color(0xFFEEF3F8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xFFD6E0E9)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 4,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            RouteLabelBadge(label: label, color: color),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _peso(fare),
                              style: const TextStyle(
                                color: Color(0xFF1261A6),
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.chevron_right,
                              size: 18,
                              color: Color(0xFF667085),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _details,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF475467),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _RouteLegs(legs: option.legs),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RouteLegs extends StatelessWidget {
  const _RouteLegs({required this.legs});

  final List<TripLeg> legs;

  static const _rideColor = Color(0xFF1261A6);
  static const _walkColor = Color(0xFFB0B7C3);

  // Mode only ("Jeep", "E-bus"); the route number now lives in the step tiles.
  String _label(TripLeg leg) {
    if (leg.isWalk) return 'Walk';
    return leg.modeName.isEmpty ? leg.routeNo : leg.modeName;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < legs.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            flex: legs[i].isWalk ? 2 : 4, // walks are shorter bars than rides
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: legs[i].isWalk ? _walkColor : _rideColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _label(legs[i]),
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF475467),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}