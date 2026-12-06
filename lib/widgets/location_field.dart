import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

// Rounded text input for the start and destination fields.
// The focused field gets a primary-colored border and a light blue fill, which shows the user which field the list below belongs to.
// hasError turns the field red (e.g. start and destination are the same).
class LocationField extends StatelessWidget {
  const LocationField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.icon,
    required this.iconColor,
    this.iconSize = 24,
    this.autofocus = false,
    this.hasError = false,
    this.emphasized = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final IconData icon;
  final Color iconColor;
  final double iconSize;
  final bool autofocus;                   // focus and open the keyboard when first shown
  final bool hasError;                    // red border + fill
  final bool emphasized;                  // bold primary text (e.g. "Your Location")
  final ValueChanged<String>? onChanged;  // fires on typing only

  static const _focusedFill = Color(0xFFEAF1FC);

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    const errorBorder = BorderSide(color: AppTheme.destination, width: 2);


    // Rebuilds on text and focus changes so the X and the fill update by themselves.
    return ListenableBuilder(
      listenable: Listenable.merge([controller, focusNode]),
      builder: (context, _) {
        final hasText = controller.text.isNotEmpty;
        final fill = hasError
            ? AppTheme.errorFill
            : focusNode.hasFocus
                ? _focusedFill
                : AppTheme.fieldFill;

        return TextField(
          controller: controller,
          focusNode: focusNode,
          autofocus: autofocus,
          onChanged: onChanged,
          style: emphasized && hasText
              ? const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                )
              : null,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppTheme.mutedText),
            filled: true,
            fillColor: fill,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
            prefixIcon: Icon(icon, size: iconSize, color: iconColor),
            // Clear X: only when there is text
            suffixIcon: !hasText
                ? null
                : IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    tooltip: 'Clear',
                    onPressed: () {
                      controller.clear();
                      onChanged?.call(''); // clear does not fire onChanged itself
                      focusNode.requestFocus(); // keep typing in this field
                    },
                  ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: hasError ? errorBorder : BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: hasError
                  ? errorBorder
                  : const BorderSide(color: AppTheme.primary, width: 2),
            ),
          ),
        );
      },
    );
  }
}