import 'package:flutter/material.dart';

class LocationAccessDialog extends StatelessWidget {
  const LocationAccessDialog({
    super.key,
    required this.onAllow,
    this.isLocationServicesOff = false,
    this.actionLabel,
  });

  final Future<void> Function() onAllow;
  final bool isLocationServicesOff;
  final String? actionLabel;

  static const _blue = Color(0xFF2184BA);
  static const _ink = Color(0xFF20323F);
  static const _muted = Color(0xFF596875);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipOval(
                child: Image.asset(
                  isLocationServicesOff
                      ? 'assets/images/mascot_location_off.png'
                      : 'assets/images/mascot_gps_on.png',
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  // Fallback if the asset is missing.
                  errorBuilder: (_, __, ___) => Container(
                    width: 80,
                    height: 80,
                    color: const Color(0xFFE7F3FA),
                    child: const Icon(
                      Icons.location_on_outlined,
                      color: _blue,
                      size: 34,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isLocationServicesOff
                    ? 'Location is turned off'
                    : "Allow Tara Larga to access this device's location?",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isLocationServicesOff
                    ? 'Turn on location access for Tara Larga in Settings to use your current location.'
                    : 'Use your location as your starting point for accurate directions.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    await onAllow();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    actionLabel ??
                        (isLocationServicesOff
                            ? 'Open settings'
                            : 'Allow location access'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(foregroundColor: _muted),
                child: const Text('Not now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
