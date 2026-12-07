import 'package:flutter/material.dart';

import '../models/trip_option.dart';
import '../models/trip_step.dart';
import '../utils/route_finder.dart' show discountedFareFor;
import '../utils/trip_steps.dart';
import 'route_label_badge.dart';
import 'trip_step_tile.dart';

const _blue = Color(0xFF1261A6);

// Spacing used across the sheet, so it is easy to adjust in one place.
const double _sidePad = 24; // space from the left / right screen edge
const double _topPad = 14; // space above the grab handle

class RouteDetailsSheet extends StatelessWidget {
  const RouteDetailsSheet({
    super.key,
    required this.option,
    required this.label,
    required this.onStart,
    this.color = _blue,
    this.discounted = false,
  });

  final TripOption option;
  final String label; // R01, R02... same label as the map and the card
  final VoidCallback onStart;
  final Color color; // the trip's map-line color (badge + ride circles)
  final bool discounted; // Student / Senior / PWD toggle

  String _peso(double value) =>
      '₱${value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(2)}';

  // one place that decides which fare to show
  double _legFare(double regular) =>
      discounted ? discountedFareFor(regular) : regular;

  String _transfersText() {
    final n = option.transfers;
    return n == 1 ? '1 transfer' : '$n transfers';
  }

  @override
  Widget build(BuildContext context) {
    final steps = buildSteps(option);

    final summary = [
      if (option.distanceKm > 0) '${option.distanceKm.toStringAsFixed(1)} km',
      _transfersText(),
    ].join(' · ');

    final totalFare = discounted ? option.discountedFare : option.fare;

    return Material(
      color: Colors.white,
      elevation: 12,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Grab handle, with room above it so it is not stuck to the top.
            const SizedBox(height: _topPad),
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFD4D9E0),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Header: label + duration + summary on the left, fare on the right.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _sidePad),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            RouteLabelBadge(
                              label: label,
                              color: color,
                              fontSize: 14,
                            ),
                            Text(
                              '${option.durationMinutes} min',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          summary,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF475467),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _peso(totalFare),
                        style: const TextStyle(
                          color: _blue,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        discounted ? 'Discounted' : 'Regular',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF667085),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Steps
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(_sidePad, 4, _sidePad, 16),
                itemCount: steps.length,
                itemBuilder: (context, index) {
                  final step = steps[index];
                  return TripStepTile(
                    key: ValueKey('route-step-$index'),
                    step: step,
                    rideColor: color,
                    fareText: step.isRide ? _peso(_legFare(step.fare)) : null,
                    isLast: index == steps.length - 1,
                  );
                },
              ),
            ),

            // Start button, with side margins and a shadow like the mockup.
            Padding(
              padding: const EdgeInsets.fromLTRB(_sidePad, 4, _sidePad, 10),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: onStart,
                  style: FilledButton.styleFrom(
                    backgroundColor: _blue,
                    elevation: 6,
                    shadowColor: Colors.black45,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  child: const Text(
                    'Start',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
