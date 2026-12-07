import 'package:flutter/material.dart';

import 'trip_bottom_sheet.dart';
import 'trip_primary_button.dart';

class TripCompletionSheet extends StatelessWidget {
  const TripCompletionSheet({
    super.key,
    required this.durationMinutes,
    required this.distanceKm,
    required this.fare,
    required this.onBackToHome,
  });

  final int durationMinutes;
  final double distanceKm;
  final double fare;
  final VoidCallback onBackToHome;

  String _formatFare(double value) =>
      '₱${value.toStringAsFixed(value % 1 == 0 ? 0 : 2)}';

  Widget _stat(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFD1E7FB),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF667085),
                fontSize: 11,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: Color(0xFF101828),
                fontSize: 12,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TripBottomSheet(
      child: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/mascot.png',
              width: 76,
              height: 66,
              fit: BoxFit.contain,
              semanticLabel: 'Tara Larga mascot',
            ),
            const SizedBox(height: 6),
            const Text(
              'Trip complete',
              style: TextStyle(
                color: Color(0xFF101828),
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Saved to your trip history',
              style: TextStyle(color: Color(0xFF667085), fontSize: 12),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                children: [
                  _stat('Time', '$durationMinutes min'),
                  const SizedBox(width: 6),
                  _stat('Distance', '${distanceKm.toStringAsFixed(1)} km'),
                  const SizedBox(width: 6),
                  _stat('Fare', _formatFare(fare)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TripPrimaryButton(label: 'Back to home', onPressed: onBackToHome),
          ],
        ),
      ),
    );
  }
}

class TripArrivalBanner extends StatelessWidget {
  const TripArrivalBanner({super.key, required this.destination});

  final String destination;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Material(
      color: const Color(0xFF1261A6),
      elevation: 5,
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 13),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(7),
              ),
              child: const Icon(
                Icons.location_on_outlined,
                size: 22,
                color: Color(0xFF1261A6),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "You've arrived!",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    destination,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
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
