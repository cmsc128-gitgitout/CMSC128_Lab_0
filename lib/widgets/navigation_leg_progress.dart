import 'package:flutter/material.dart';

import 'live_navigation_data.dart';

const _navigationBlue = Color(0xFF1261A6);

class NavigationLegProgress extends StatelessWidget {
  const NavigationLegProgress({super.key, required this.legs});

  final List<NavigationLegSummary> legs;

  @override
  Widget build(BuildContext context) {
    final currentLegIndex = legs.indexWhere((leg) => leg.isCurrent);

    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var index = 0; index < legs.length; index++) ...[
              if (index > 0) ...[
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, size: 16, color: Color(0xFF98A2B3)),
                const SizedBox(width: 4),
              ],
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: legs[index].isCurrent
                      ? const Color(0xFFD8E9FF)
                      : index < currentLegIndex
                      ? const Color(0xFFE2F8D8)
                      : const Color(0xFFF2F4F7),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: legs[index].isViewed && !legs[index].isCurrent
                        ? (index < currentLegIndex
                              ? const Color(0xFF5C8E4B)
                              : const Color(0xFF667085))
                        : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      index < currentLegIndex ? Icons.check : legs[index].icon,
                      size: 16,
                      color: legs[index].isCurrent
                          ? _navigationBlue
                          : index < currentLegIndex
                          ? const Color(0xFF5C8E4B)
                          : const Color(0xFF667085),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      legs[index].label,
                      style: TextStyle(
                        color: legs[index].isCurrent
                            ? _navigationBlue
                            : const Color(0xFF667085),
                        fontSize: 12,
                        fontWeight: legs[index].isCurrent
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
