import 'package:flutter/material.dart';

import 'end_trip_confirmation_dialog.dart';
import 'live_navigation_data.dart';
import 'navigation_instruction_list.dart';
import 'navigation_leg_progress.dart';
import 'next_step_card.dart';
import 'trip_bottom_sheet.dart';

const _navigationBlue = Color(0xFF1261A6);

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
      builder: (_) => const EndTripConfirmationDialog(),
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
                NavigationLegProgress(legs: data.legs),
              ],
            ),
          ),
          Flexible(
            fit: FlexFit.loose,
            child: NavigationInstructionList(
              instructions: data.instructions,
              style: data.instructionStyle,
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
              child: NextStepCard(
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
