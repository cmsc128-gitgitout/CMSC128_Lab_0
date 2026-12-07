import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

// shown when GPS takes too long to return a position.
class LocationTimeoutDialog extends StatelessWidget {
  const LocationTimeoutDialog({
    super.key,
    required this.onTryAgain,
    required this.onChooseOnMap,
  });

  final VoidCallback onTryAgain;
  final VoidCallback onChooseOnMap;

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
              Image.asset(
                'assets/images/mascot_sad.png',
                width: 120,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.sentiment_dissatisfied_outlined,
                  color: AppTheme.primary,
                  size: 48,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Couldn’t get your location',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Move to an open area, or type a start point instead.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onTryAgain();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Try again'),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onChooseOnMap();
                },
                style: TextButton.styleFrom(foregroundColor: _muted),
                child: const Text('Type a start'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}