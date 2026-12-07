import 'package:flutter/material.dart';

import 'end_trip_confirmation_dialog.dart';
import 'live_navigation_data.dart';
import 'navigation_instruction_list.dart';
import 'navigation_leg_progress.dart';
import 'next_step_card.dart';

const _navigationBlue = Color(0xFF1261A6);

// Collapsed height (without the bottom safe area): grab handle, step row and leg chips.
const double liveNavigationSheetMinHeight = 100;
// How far the sheet can be dragged up, as a fraction of the screen.
const double _expandedFraction = 0.62;

class LiveNavigationSheet extends StatelessWidget {
  const LiveNavigationSheet({
    super.key,
    required this.data,
    required this.onCancel,
    required this.onFinish,
    this.isTripFinished = false,
    this.onNextStep,
  });

  final LiveNavigationData data;
  final VoidCallback onCancel;
  final VoidCallback onFinish;
  final bool isTripFinished;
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
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final nextStepTitle = data.nextStepTitle;
    final nextStepDetail = data.nextStepDetail;
    final nextStepIcon = data.nextStepIcon;

    // Must be placed in something with a fixed height (Positioned.fill).
    return LayoutBuilder(
      builder: (context, constraints) {
        final minFraction =
            ((liveNavigationSheetMinHeight + bottomInset) /
                    constraints.maxHeight)
                .clamp(0.1, _expandedFraction)
                .toDouble();

        return DraggableScrollableSheet(
          initialChildSize: minFraction,
          minChildSize: minFraction,
          maxChildSize: _expandedFraction,
          snap: true,
          builder: (context, scrollController) {
            return Material(
              color: Colors.white,
              elevation: 12,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListView(
                controller: scrollController,
                padding: EdgeInsets.only(bottom: bottomInset),
                children: [
                  // Grab handle
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Container(
                        width: 48,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD4D9E0),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),

                  // Always visible: step number, Cancel Trip, and the whole trip as chips.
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
                                onPressed: isTripFinished ? null : () => _confirmCancel(context),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor:isTripFinished
                                    ? const Color(0xFF98A2B3)
                                    : const Color(0xFFE44832),
                                  side: BorderSide(
                                    color: isTripFinished
                                      ? const Color(0xFFD0D5DD)
                                      : const Color(0xFFE44832),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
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

                  // Revealed when the sheet is dragged up.
                  NavigationInstructionList(
                    instructions: data.instructions,
                    style: data.instructionStyle,
                  ),
                  if (data.isFinalStep)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: SizedBox(
                        width: double.infinity,
                        height: 40,
                        child: FilledButton(
                          onPressed: isTripFinished ? onFinish : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: _navigationBlue,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: const Text(
                            'Finish',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (nextStepTitle != null &&
                      nextStepDetail != null &&
                      nextStepIcon != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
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
          },
        );
      },
    );
  }
}