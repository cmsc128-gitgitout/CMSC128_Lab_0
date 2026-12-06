import 'package:flutter/material.dart';

import '../models/trip_step.dart';

const _blue = Color(0xFF1261A6);
const _walkCircle = Color(0xFFC9E2F7);
const _grey = Color(0xFF667085);

// Labels for the BOARD / GET OFF rows.
const _boardLabel = 'BOARD';
const _getOffLabel = 'GET OFF';

// One row of the route details timeline: icon on the left with a dashed
// line down to the next row, instructions on the right.
class TripStepTile extends StatelessWidget {
  const TripStepTile({
    super.key,
    required this.step,
    required this.rideColor,
    this.fareText,
    this.isLast = false,
  });

  final TripStep step;
  final Color rideColor; // circle color for ride steps (matches the map line)
  final String? fareText; // already formatted/discounted by the sheet
  final bool isLast; // last row has no dashed line below it

  static const double _railWidth = 36;

  String _distanceText() {
    final meters = step.distanceMeters;
    if (meters <= 0) return '';
    return meters >= 1000
        ? '${(meters / 1000).toStringAsFixed(1)} km'
        : '${meters.round()} m';
  }

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: _railWidth,
            child: Column(
              children: [
                _icon(),
                if (!isLast)
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: _DashedLine(),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: step.isTransfer ? _transferText() : _content(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _icon() {
    if (step.isTransfer) {
      return Container(
        width: 22,
        height: 22,
        margin: const EdgeInsets.symmetric(horizontal: 7),
        decoration: const BoxDecoration(
          color: Color(0xFFE4E7EC),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.swap_horiz, size: 14, color: _grey),
      );
    }

    return Container(
      width: _railWidth,
      height: _railWidth,
      decoration: BoxDecoration(
        color: step.isWalk ? _walkCircle : rideColor,
        shape: BoxShape.circle,
      ),
      child: Icon(
        step.isWalk ? Icons.directions_walk : Icons.directions_bus_filled,
        size: 20,
        color: step.isWalk ? const Color(0xFF101828) : Colors.white,
      ),
    );
  }

  Widget _transferText() {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Text(
        step.title,
        style: const TextStyle(
          fontSize: 12,
          color: _grey,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _content() {
    final distance = step.isWalk ? _distanceText() : '';
    final fare = step.isRide ? fareText : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                step.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (distance.isNotEmpty)
              Text(distance, style: const TextStyle(fontSize: 14, color: _grey)),
            if (fare != null)
              Text(
                fare,
                style: const TextStyle(
                  color: _blue,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          step.subtitle,
          style: const TextStyle(fontSize: 12, color: _grey),
        ),
        if (step.isRide) ...[
          const SizedBox(height: 4),
          _StopRow(label: _boardLabel, name: step.boardAt?.name ?? ''),
          _StopRow(label: _getOffLabel, name: step.getOffAt?.name ?? ''),
        ],
      ],
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({required this.label, required this.name});

  final String label;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 1),
      child: Row(
        children: [
          SizedBox(
            width: 62,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: _blue,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              '· $name',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Color(0xFF344054)),
            ),
          ),
        ],
      ),
    );
  }
}

// Vertical dashed line that fills whatever height it is given.
class _DashedLine extends StatelessWidget {
  const _DashedLine();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedPainter(),
      child: const SizedBox(width: 2),
    );
  }
}

class _DashedPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const dash = 4.0;
    const gap = 4.0;
    final paint = Paint()
      ..color = const Color(0xFF98A2B3)
      ..strokeWidth = 1.5;
    final x = size.width / 2;
    for (var y = 0.0; y < size.height; y += dash + gap) {
      final end = (y + dash) > size.height ? size.height : y + dash;
      canvas.drawLine(Offset(x, y), Offset(x, end), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}