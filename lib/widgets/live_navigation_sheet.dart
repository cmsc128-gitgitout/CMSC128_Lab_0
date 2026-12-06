import 'package:flutter/material.dart';

import 'trip_bottom_sheet.dart';

const _navigationBlue = Color(0xFF1261A6);
const _jeepneyBlue = Color(0xFF101BFF);

enum NavigationInstructionStyle { walking, transit }

class LiveNavigationData {
  const LiveNavigationData({
    required this.destination,
    required this.instruction,
    required this.instructionDetail,
    required this.instructionIcon,
    required this.stepNumber,
    required this.stepCount,
    required this.legs,
    required this.instructions,
    required this.instructionStyle,
    this.instructionHint,
    this.nextStepTitle,
    this.nextStepDetail,
    this.nextStepIcon,
    this.isFinalStep = false,
  }) : assert(
         isFinalStep
             ? nextStepTitle == null &&
                   nextStepDetail == null &&
                   nextStepIcon == null
             : nextStepTitle != null &&
                   nextStepDetail != null &&
                   nextStepIcon != null,
       );

  final String destination;
  final String instruction;
  final String instructionDetail;
  final String? instructionHint;
  final IconData instructionIcon;
  final int stepNumber;
  final int stepCount;
  final List<NavigationLegSummary> legs;
  final List<NavigationInstruction> instructions;
  final NavigationInstructionStyle instructionStyle;
  final String? nextStepTitle;
  final String? nextStepDetail;
  final IconData? nextStepIcon;
  final bool isFinalStep;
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
    this.detail,
    this.isHighlighted = false,
    this.isSectionHeading = false,
    this.isHollow = false,
  });

  final IconData icon;
  final String label;
  final bool isArrival;
  final String? detail;
  final bool isHighlighted;
  final bool isSectionHeading;
  final bool isHollow;
}

class LiveNavigationMockData {
  LiveNavigationMockData._();

  static const walking = LiveNavigationData(
    destination: 'Diversion Road Stop',
    instruction: 'Walk to Diversion Road Stop',
    instructionDetail: 'Go to the main road sidewalk',
    instructionIcon: Icons.directions_walk,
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
        label: 'Continue from your location',
      ),
      NavigationInstruction(
        icon: Icons.location_on_outlined,
        label: 'Arrive at Diversion Road Stop',
        isArrival: true,
      ),
    ],
    instructionStyle: NavigationInstructionStyle.walking,
    nextStepTitle: 'Jeepney to Jaro',
    nextStepDetail: 'Ride 10 min · ₱17 · 0 transfers',
    nextStepIcon: Icons.directions_bus_filled,
  );

  static const transit = LiveNavigationData(
    destination: 'Diversion Road Stop',
    instruction: 'Ride Leganes Jeep (P17)',
    instructionDetail: 'Get off at Jaro Plaza',
    instructionIcon: Icons.directions_bus_filled,
    instructionHint: 'Look for the signboard “LEGANES”',
    stepNumber: 2,
    stepCount: 3,
    legs: [
      NavigationLegSummary(icon: Icons.directions_walk, label: '3 min'),
      NavigationLegSummary(
        icon: Icons.directions_bus,
        label: '10 min',
        isCurrent: true,
      ),
      NavigationLegSummary(icon: Icons.directions_walk, label: '2 min'),
    ],
    instructions: [
      NavigationInstruction(
        icon: Icons.radio_button_checked,
        label: 'GET ON · Diversion Road Stop',
        detail: 'Ride a jeep with “Leganes” on its signboard',
        isHighlighted: true,
      ),
      NavigationInstruction(
        icon: Icons.circle,
        label: 'Landmarks along the route',
        isSectionHeading: true,
      ),
      NavigationInstruction(
        icon: Icons.circle,
        label: 'You’ll see Injap Tower Hotel',
        isHollow: true,
      ),
      NavigationInstruction(
        icon: Icons.circle,
        label: 'You’ll see Jollibee E. Lopez',
        isHollow: true,
      ),
      NavigationInstruction(
        icon: Icons.circle,
        label: 'You’ll see SM Hypermarket Iloilo',
        isHollow: true,
      ),
      NavigationInstruction(
        icon: Icons.radio_button_checked,
        label: 'GET OFF · Jaro Plaza',
        detail: 'Confirm the alighting point with the driver.',
        isArrival: true,
      ),
    ],
    instructionStyle: NavigationInstructionStyle.transit,
    nextStepTitle: 'Walk 2 min to Jaro Cathedral',
    nextStepDetail: '0 transfers',
    nextStepIcon: Icons.directions_walk,
  );

  static const finalWalking = LiveNavigationData(
    destination: 'Jaro Cathedral',
    instruction: 'Walk to Jaro Cathedral',
    instructionDetail: 'Go across the plaza toward the church',
    instructionIcon: Icons.directions_walk,
    stepNumber: 3,
    stepCount: 3,
    legs: [
      NavigationLegSummary(icon: Icons.directions_walk, label: '3 min'),
      NavigationLegSummary(icon: Icons.directions_bus, label: '10 min'),
      NavigationLegSummary(
        icon: Icons.directions_walk,
        label: '2 min',
        isCurrent: true,
      ),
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
        label: 'Continue from your location',
      ),
      NavigationInstruction(
        icon: Icons.location_on_outlined,
        label: 'Arrive at Jaro Cathedral',
        isArrival: true,
      ),
    ],
    instructionStyle: NavigationInstructionStyle.walking,
    isFinalStep: true,
  );

  static const current = transit;
}

class LiveNavigationBanner extends StatelessWidget {
  const LiveNavigationBanner({super.key, required this.data});

  final LiveNavigationData data;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: _navigationBlue,
          elevation: 5,
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(20),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 13),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(
                    data.instructionIcon,
                    size: 22,
                    color: _navigationBlue,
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
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        data.instructionDetail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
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
        ),
        if (data.instructionHint case final hint?)
          Transform.translate(
            offset: const Offset(0, -1),
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFA900),
                borderRadius: BorderRadius.circular(8),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF101828),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class LiveNavigationSheet extends StatelessWidget {
  const LiveNavigationSheet({
    super.key,
    required this.data,
    required this.onCancel,
    required this.onFinish,
    this.onNextStep,
  });

  final LiveNavigationData data;
  final VoidCallback onCancel;
  final VoidCallback onFinish;
  final VoidCallback? onNextStep;

  Future<void> _confirmCancel(BuildContext context) async {
    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (_) => const _EndTripDialog(),
    );
    if (shouldCancel == true) onCancel();
  }

  @override
  Widget build(BuildContext context) {
    final nextStepTitle = data.nextStepTitle;
    final nextStepDetail = data.nextStepDetail;
    final nextStepIcon = data.nextStepIcon;

    return TripBottomSheet(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      'STEP ${data.stepNumber} OF ${data.stepCount}',
                      style: const TextStyle(
                        color: Color(0xFF344054),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      height: 34,
                      child: OutlinedButton(
                        onPressed: () => _confirmCancel(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFE44832),
                          side: const BorderSide(color: Color(0xFFE44832)),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text(
                          'Cancel Trip',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _LegProgress(legs: data.legs),
              ],
            ),
          ),
          Flexible(
            fit: FlexFit.loose,
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              children: [
                for (final instruction in data.instructions)
                  if (data.instructionStyle ==
                      NavigationInstructionStyle.walking)
                    _WalkingInstructionRow(instruction: instruction)
                  else
                    _InstructionRow(instruction: instruction),
              ],
            ),
          ),
          if (data.isFinalStep)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: SizedBox(
                width: double.infinity,
                height: 40,
                child: FilledButton(
                  onPressed: onFinish,
                  style: FilledButton.styleFrom(
                    backgroundColor: _navigationBlue,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text(
                    'Finish',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            )
          else if (nextStepTitle != null &&
              nextStepDetail != null &&
              nextStepIcon != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: _NextStepCard(
                title: nextStepTitle,
                detail: nextStepDetail,
                icon: nextStepIcon,
                onTap: onNextStep,
              ),
            ),
        ],
      ),
    );
  }
}

class _EndTripDialog extends StatelessWidget {
  const _EndTripDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'End Trip?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF101828),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your navigation will stop, and your current trip will be ended',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF475467),
                  fontSize: 12,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 36,
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        style: FilledButton.styleFrom(
                          backgroundColor: _navigationBlue,
                          padding: EdgeInsets.zero,
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Stay',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 36,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFE44832),
                          side: const BorderSide(color: Color(0xFFE44832)),
                          padding: EdgeInsets.zero,
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Cancel Trip',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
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
    final currentLegIndex = legs.indexWhere((leg) => leg.isCurrent);

    return Row(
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
        : _navigationBlue;

    return SizedBox(
      height: instruction.isSectionHeading
          ? 34
          : instruction.detail == null
          ? 34
          : 53,
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(width: 2, color: const Color(0xFF1F52E0)),
                if (!instruction.isSectionHeading)
                  Container(
                    width: instruction.isHighlighted || instruction.isArrival
                        ? 9
                        : instruction.isHollow
                        ? 8
                        : 6,
                    height: instruction.isHighlighted || instruction.isArrival
                        ? 9
                        : instruction.isHollow
                        ? 8
                        : 6,
                    decoration: BoxDecoration(
                      color: instruction.isHighlighted
                          ? const Color(0xFF1F52E0)
                          : instruction.isArrival || instruction.isHollow
                          ? Colors.white
                          : _navigationBlue,
                      shape: BoxShape.circle,
                      border: instruction.isArrival || instruction.isHollow
                          ? Border.all(
                              color: const Color(0xFF1F52E0),
                              width: instruction.isHollow ? 1.5 : 2,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: instruction.isSectionHeading
                ? Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      instruction.label,
                      style: const TextStyle(
                        color: Color(0xFF344054),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                : Container(
                    padding: instruction.isHighlighted
                        ? const EdgeInsets.symmetric(horizontal: 8, vertical: 5)
                        : EdgeInsets.zero,
                    decoration: instruction.isHighlighted
                        ? BoxDecoration(
                            color: const Color(0xFFE4F1FF),
                            borderRadius: BorderRadius.circular(6),
                          )
                        : null,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          instruction.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: instruction.isHighlighted
                                ? const Color(0xFF1F52E0)
                                : instruction.isArrival
                                ? color
                                : const Color(0xFF475467),
                            fontSize: 11,
                            fontWeight:
                                instruction.isHighlighted ||
                                    instruction.isArrival
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        if (instruction.detail != null)
                          Text(
                            instruction.detail!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF667085),
                              fontSize: 9,
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _WalkingInstructionRow extends StatelessWidget {
  const _WalkingInstructionRow({required this.instruction});

  final NavigationInstruction instruction;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFEAECF0))),
      ),
      child: Row(
        children: [
          Icon(
            instruction.icon,
            size: 18,
            color: instruction.isArrival
                ? const Color(0xFF2367FF)
                : const Color(0xFF475467),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              instruction.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: instruction.isArrival
                    ? const Color(0xFF2367FF)
                    : const Color(0xFF101828),
                fontSize: 12,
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
  const _NextStepCard({
    required this.title,
    required this.detail,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String detail;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFE8F2FF),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 58),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: icon == Icons.directions_walk
                    ? _navigationBlue
                    : _jeepneyBlue,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'NEXT STEP',
                      style: TextStyle(
                        color: _navigationBlue,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF101828),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF475467),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 18, color: _navigationBlue),
            ],
          ),
        ),
      ),
    );
  }
}
