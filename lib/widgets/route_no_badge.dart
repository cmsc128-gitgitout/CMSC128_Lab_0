import 'package:flutter/material.dart';

// Light blue route number label (JR10, JR02, ...). Same look for every route.
class RouteNoBadge extends StatelessWidget {
  const RouteNoBadge({super.key, required this.routeNo, this.size = 38});

  final String routeNo;
  final double size;

  static const _bg = Color(0xFFC9E2F7);
  static const _fg = Color(0xFF1261A6);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(10),
      ),
      // scaleDown keeps longer codes (e.g. JR10A) inside the box
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          routeNo,
          style: const TextStyle(
            color: _fg,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}