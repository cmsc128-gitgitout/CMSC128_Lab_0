import 'package:flutter/material.dart';

// Small colored chip showing the trip label (R01, R02, ...).
// Display-only: the same label is shown on the map, the suggestion card,
// and the details sheet so color is never the only way to tell trips apart.
class RouteLabelBadge extends StatelessWidget {
  const RouteLabelBadge({
    super.key,
    required this.label,
    required this.color,
    this.fontSize = 13,
  });

  final String label;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}