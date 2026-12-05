import 'package:flutter/material.dart';

const _navigationBlue = Color(0xFF1261A6);
const _jeepneyBlue = Color(0xFF101BFF);

class LiveNavigationData {
  const LiveNavigationData({
    required this.destination,
    required this.instruction,
    required this.instructionDetail,
    required this.stepNumber,
    required this.stepCount,
    required this.legs,
    required this.instructions,
    required this.nextStepTitle,
    required this.nextStepDetail,
  });

  final String destination;
  final String instruction;
  final String instructionDetail;
  final int stepNumber;
  final int stepCount;
  final List<NavigationLegSummary> legs;
  final List<NavigationInstruction> instructions;
  final String nextStepTitle;
  final String nextStepDetail;
}

class NavigationLegSummary {
  const NavigationLegSummary({
    required this.icon,
    required this.label,
    this.isCurrent = false,
  });

  final IconData icon;
  final String label;
  final bool isCurrent;
}

class NavigationInstruction {
  const NavigationInstruction({
    required this.icon,
    required this.label,
    this.isArrival = false,
  });

  final IconData icon;
  final String label;
  final bool isArrival;
}

class LiveNavigationMockData {
  LiveNavigationMockData._();

  static const current = LiveNavigationData(
    destination: 'Diversion Road Stop',
    instruction: 'Walk to Diversion Road Stop',
    instructionDetail: 'Go to the main road sidewalk',
    stepNumber: 1,
    stepCount: 3,
    legs: [
      NavigationLegSummary(
        icon: Icons.directions_walk,
        label: '3 min',
        isCurrent: true,
      ),
      NavigationLegSummary(icon: Icons.directions_bus, label: '10 min'),
      NavigationLegSummary(icon: Icons.directions_walk, label: '2 min'),
    ],
    instructions: [
      NavigationInstruction(
        icon: Icons.north,
        label: 'Depart from your location',
      ),
      NavigationInstruction(
        icon: Icons.turn_right,
        label: 'Turn right toward the stop',
      ),
      NavigationInstruction(
        icon: Icons.north,
        label: 'Continue along Diversion Road',
      ),
      NavigationInstruction(
        icon: Icons.location_on_outlined,
        label: 'Arrive at Diversion Road Stop',
        isArrival: true,
      ),
    ],
    nextStepTitle: 'Jeepney to Jaro',
    nextStepDetail: 'Ride 10 min · ₱17 · 0 transfers',
  );
}

class LiveNavigationBanner extends StatelessWidget {
  const LiveNavigationBanner({super.key, required this.data});

  final LiveNavigationData data;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Material(
      color: _navigationBlue,
      elevation: 5,
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 12),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(7),
              ),
              child: const Icon(
                Icons.directions_walk,
                size: 19,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.instruction,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    data.instructionDetail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.navigation_outlined,
              size: 20,
              color: Colors.white70,
            ),
          ],
        ),
      ),
    );
  }
}

class LiveNavigationSheet extends StatelessWidget {
  const LiveNavigationSheet({
    super.key,
    required this.data,
    required this.onCancel,
  });

  final LiveNavigationData data;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 12,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
              child: Column(
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4D9E0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        'STEP ${data.stepNumber} OF ${data.stepCount}',
                        style: const TextStyle(
                          color: Color(0xFF344054),
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        height: 27,
                        child: OutlinedButton(
                          onPressed: onCancel,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFE44832),
                            side: const BorderSide(color: Color(0xFFE44832)),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text(
                            'Cancel Trip',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _LegProgress(legs: data.legs),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                children: [
                  for (final instruction in data.instructions)
                    _InstructionRow(instruction: instruction),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: _NextStepCard(
                title: data.nextStepTitle,
                detail: data.nextStepDetail,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegProgress extends StatelessWidget {
  const _LegProgress({required this.legs});

  final List<NavigationLegSummary> legs;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var index = 0; index < legs.length; index++) ...[
          if (index > 0) ...[
            const SizedBox(width: 5),
            const Icon(Icons.chevron_right, size: 13, color: Color(0xFF98A2B3)),
            const SizedBox(width: 5),
          ],
          Icon(
            legs[index].icon,
            size: 15,
            color: legs[index].isCurrent
                ? _navigationBlue
                : const Color(0xFF667085),
          ),
          const SizedBox(width: 3),
          Text(
            legs[index].label,
            style: TextStyle(
              color: legs[index].isCurrent
                  ? _navigationBlue
                  : const Color(0xFF667085),
              fontSize: 10,
              fontWeight: legs[index].isCurrent
                  ? FontWeight.w700
                  : FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

class _InstructionRow extends StatelessWidget {
  const _InstructionRow({required this.instruction});

  final NavigationInstruction instruction;

  @override
  Widget build(BuildContext context) {
    final color = instruction.isArrival
        ? const Color(0xFF2367FF)
        : const Color(0xFF344054);

    return Container(
      constraints: const BoxConstraints(minHeight: 39),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFEAECF0))),
      ),
      child: Row(
        children: [
          Icon(instruction.icon, size: 16, color: color),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              instruction.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: instruction.isArrival
                    ? FontWeight.w600
                    : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NextStepCard extends StatelessWidget {
  const _NextStepCard({required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 45),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F2FF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.directions_bus_filled,
            size: 18,
            color: _jeepneyBlue,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'NEXT STEP',
                  style: TextStyle(
                    color: _navigationBlue,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF101828),
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF475467), fontSize: 8),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, size: 16, color: _navigationBlue),
        ],
      ),
    );
  }
}
