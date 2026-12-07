import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

// Bottom sheet of the Choose on map screen: the pinned place (name + address)
// and the confirm button.
class PinSheet extends StatelessWidget {
  const PinSheet({
    super.key,
    required this.isStart,
    required this.confirmLabel,
    required this.onConfirm,
    this.loading = false,
    this.enabled = true,
    this.name,
    this.address,
  });

  final bool isStart;           // blue pin (start) or red pin (destination)
  final String confirmLabel;    // e.g. "Confirm destination"
  final VoidCallback onConfirm;
  final bool loading;           // confirm is resolving the place name
  final bool enabled;           // false: confirm is greyed out (e.g. map failed)
  final String? name;           // null until the pinned place is known
  final String? address;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 8,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.location_on,
                    size: 28,
                    color: isStart ? AppTheme.primary : AppTheme.destination,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name ?? 'Pinned location',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (address != null)
                          Text(
                            address!,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppTheme.mutedText,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: (loading || !enabled) ? null : onConfirm,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                  // Faded blue like the wireframe, instead of the default grey.
                  disabledBackgroundColor: AppTheme.primary.withValues(alpha: 0.4),
                  disabledForegroundColor: Colors.white,
                ),
                child: loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        confirmLabel,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}