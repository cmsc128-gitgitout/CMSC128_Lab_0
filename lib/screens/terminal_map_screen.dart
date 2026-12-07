import 'package:flutter/material.dart';

import '../models/boarding_point.dart';
import '../widgets/iloilo_map.dart';

// Full-screen map showing one terminal's pin.
class TerminalMapScreen extends StatelessWidget {
  const TerminalMapScreen({super.key, required this.terminal});

  final BoardingPoint terminal;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IloiloMap(
              centerLat: terminal.lat,
              centerLng: terminal.lng,
              zoom: 19,
              markers: [
                MapMarker(
                  lat: terminal.lat,
                  lng: terminal.lng,
                  colorHex: '#D32F2F',
                ),
              ],
            ),
          ),
          Positioned(
            top: topInset + 16,
            left: 16,
            child: Material(
              color: const Color(0xFF1261A6),
              elevation: 5,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}