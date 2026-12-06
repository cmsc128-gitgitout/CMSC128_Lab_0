import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

// "Use your location" banner shown under the search pill when GPS is off.
class LocationBanner extends StatelessWidget {
  const LocationBanner({
    super.key,
    required this.onTurnOn,
    required this.onDismiss,
  });

  final VoidCallback onTurnOn;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 4,
      shadowColor: Colors.black38,
      shape: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
        child: Row(
          children: [
            // Placeholder icon until the mascot/location-off asset is ready.
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: Color(0xFFE7F3FA),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.location_disabled,
                  size: 22, color: AppTheme.primary),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Use your location',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'Start from where you are',
                    style: TextStyle(fontSize: 12, color: Color(0xFF5F6368)),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: onTurnOn,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                minimumSize: const Size(0, 36),
              ),
              child: const Text('Turn on'),
            ),
            IconButton(
              onPressed: onDismiss,
              icon: const Icon(Icons.close, size: 20),
              tooltip: 'Dismiss',
            ),
          ],
        ),
      ),
    );
  }
}