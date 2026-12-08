import 'package:flutter/material.dart';

import 'live_navigation_data.dart';

const _navigationBlue = Color(0xFF1261A6);

class NavigationInstructionList extends StatelessWidget {
  const NavigationInstructionList({
    super.key,
    required this.instructions,
    required this.style,
  });

  final List<NavigationInstruction> instructions;
  final NavigationInstructionStyle style;

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      children: [
        for (final instruction in instructions)
          if (style == NavigationInstructionStyle.walking)
            _WalkingInstructionRow(instruction: instruction)
          else
            _TransitInstructionRow(instruction: instruction),
      ],
    );
  }
}

class _TransitInstructionRow extends StatelessWidget {
  const _TransitInstructionRow({required this.instruction});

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
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    width: instruction.isHighlighted || instruction.isArrival
                        ? 11
                        : 8,
                    height: instruction.isHighlighted || instruction.isArrival
                        ? 11
                        : 8,
                    decoration: BoxDecoration(
                      color: instruction.isCurrent
                          ? const Color(0xFF1F52E0)
                          : Colors.white,
                      shape: BoxShape.circle,
                      border: instruction.isCurrent
                          ? null
                          : Border.all(
                              color: const Color(0xFF1F52E0),
                              width: instruction.isHighlighted ||
                                      instruction.isArrival
                                  ? 2
                                  : 1.5,
                            ),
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
                : AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    padding: instruction.isCurrent
                        ? const EdgeInsets.symmetric(horizontal: 8, vertical: 5)
                        : EdgeInsets.zero,
                    decoration: BoxDecoration(
                      color: instruction.isCurrent
                            ? const Color(0xFFE4F1FF)
                            : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                    ),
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
                                : instruction.isCurrent
                                ? const Color(0xFF101828)
                                : instruction.isPassed
                                ? const Color(0xFF98A2B3)
                                : const Color(0xFF475467),
                            fontSize: 11,
                            fontWeight:
                                instruction.isHighlighted ||
                                    instruction.isArrival ||
                                    instruction.isCurrent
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
    final color = instruction.isCurrent
        ? const Color(0xFF2367FF)
        : instruction.isPassed
        ? const Color(0xFF98A2B3)
        : const Color(0xFF101828);

    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFEAECF0))),
      ),
      child: Row(
        children: [
          Icon(instruction.icon, size: 18, color: color),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              instruction.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: instruction.isCurrent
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