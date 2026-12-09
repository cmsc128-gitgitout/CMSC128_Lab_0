import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'end_trip_confirmation_dialog.dart';
import 'live_navigation_data.dart';
import 'navigation_instruction_list.dart';
import 'navigation_leg_progress.dart';

const _navigationBlue = Color(0xFF1261A6);

// Collapsed height (without the bottom safe area): grab handle, step row and leg chips.
const double liveNavigationSheetMinHeight = 108;
// Tallest the sheet may get, as a fraction of the screen. Longer content scrolls.
const double _maxFraction = 0.62;
// Back / Next / Finish row, without the bottom safe area.
const double _footerHeight = 64;

class LiveNavigationSheet extends StatefulWidget {
  const LiveNavigationSheet({
    super.key,
    required this.data,
    required this.onCancel,
    required this.onFinish,
    this.isTripFinished = false,
    this.onBack,
    this.onNext,
    this.liveStepNumber,
    this.onGoToLive,
    this.onDebugSkip,
    this.onRecenter,
  });

  final LiveNavigationData data;
  final VoidCallback onCancel;
  final VoidCallback onFinish;
  final bool isTripFinished;
  final VoidCallback? onBack; // null = Back stays disabled
  final VoidCallback? onNext; // null = Next stays disabled

  final int? liveStepNumber; // the step GPS is on; differs from data.stepNumber while previewing
  final VoidCallback? onGoToLive;
  final VoidCallback? onDebugSkip; // debug builds: long-press Next skips a leg
  final VoidCallback? onRecenter; // when set, a recenter button floats above the sheet

  @override
  State<LiveNavigationSheet> createState() => _LiveNavigationSheetState();
}

class _LiveNavigationSheetState extends State<LiveNavigationSheet> {
  // Whether the sheet is dragged up. Drives the footer and keeps the sheet open when the step (and so its height) changes.
  bool _expanded = false;

  // Sheet height as a fraction of the screen, tagged with the sheet's key so a value from the previous step's sheet is ignored.
  final _extent = ValueNotifier<(String, double)?>(null);

  void _setExtent((String, double) value) {
    // A notification can arrive while the framework is building.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.idle) {
      _extent.value = value;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _extent.value = value;
      });
    }
  }

  @override
  void dispose() {
    _extent.dispose();
    super.dispose();
  }

  static const double _previewBarHeight = 52;

  bool get _isPreview =>
      widget.liveStepNumber != null &&
      widget.liveStepNumber != widget.data.stepNumber;

  Future<void> _confirmCancel() async {
    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (_) => const EndTripConfirmationDialog(),
    );
    if (shouldCancel == true) widget.onCancel();
  }

  // Height of the instruction rows. Matches the row heights in navigation_instruction_list.dart; update both if you change them.
  double _instructionsHeight(LiveNavigationData data) {
    if (data.instructionStyle == NavigationInstructionStyle.walking) {
      return data.instructions.length * 50.0;
    }
    var height = 0.0;
    for (final i in data.instructions) {
      height += (i.isSectionHeading || i.detail == null) ? 34 : 53;
    }
    return height;
  }

  Widget _footer(LiveNavigationData data, double bottomInset) {
    final canGoBack = data.stepNumber > 1 && widget.onBack != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 12 + bottomInset),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            TextButton(
              onPressed: canGoBack ? widget.onBack : null,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF344054),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.chevron_left, size: 20),
                  Text('Previous', style: TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            if (data.isFinalStep)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: FilledButton(
                    onPressed: widget.isTripFinished ? widget.onFinish : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: _navigationBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    child: const Text(
                      'Finish',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              )
            else ...[
              const Spacer(),
              TextButton(
                onPressed: widget.onNext,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF344054),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Next', style: TextStyle(fontWeight: FontWeight.w600)),
                    Icon(Icons.chevron_right, size: 20),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    // Must be placed in something with a fixed height (Positioned.fill).
    return LayoutBuilder(
      builder: (context, constraints) {
        final screen = constraints.maxHeight;

        final minFraction =
            ((liveNavigationSheetMinHeight + bottomInset) / screen)
                .clamp(0.1, _maxFraction)
                .toDouble();

        // Collapsed block + list padding + rows + footer, capped.
        final contentFraction =
            ((liveNavigationSheetMinHeight +
                        8 +
                        (_isPreview ? _previewBarHeight : 0) +
                        _instructionsHeight(data) +
                        _footerHeight +
                        bottomInset) /
                    screen)
                .clamp(minFraction, _maxFraction)
                .toDouble();
        final sheetKey = '${data.stepNumber}-${contentFraction.toStringAsFixed(3)}';
        final initialFraction = _expanded ? contentFraction : minFraction;

        final sheet = NotificationListener<DraggableScrollableNotification>(
          onNotification: (n) {
            _setExtent((sheetKey, n.extent));
            final expanded = n.extent > n.minExtent + 0.02;
            if (expanded != _expanded) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _expanded = expanded);
              });
            }
            return false;
          },
          child: DraggableScrollableSheet(
            // A new step can change the height; the sheet only reads its
            // sizes once, so rebuild it per step.
            key: ValueKey(sheetKey),
            initialChildSize: initialFraction,
            minChildSize: minFraction,
            maxChildSize: contentFraction,
            snap: true,
            builder: (context, scrollController) {
              return Material(
                color: Colors.white,
                elevation: 12,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    ListView(
                      controller: scrollController,
                      padding: EdgeInsets.only(
                        bottom: _footerHeight + bottomInset,
                      ),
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
                                      onPressed: widget.isTripFinished
                                          ? null
                                          : _confirmCancel,
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: widget.isTripFinished
                                            ? const Color(0xFF98A2B3)
                                            : const Color(0xFFE44832),
                                        side: BorderSide(
                                          color: widget.isTripFinished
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

                        if (_isPreview)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                            child: Material(
                              color: const Color(0xFFE8F1FD),
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: widget.onGoToLive,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  child: Row(
                                    children: [
                                      Text(
                                        'Viewing Step ${data.stepNumber}',
                                        style: const TextStyle(
                                          color: Color(0xFF344054),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        'Go to Step ${widget.liveStepNumber}',
                                        style: const TextStyle(
                                          color: _navigationBlue,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const Icon(
                                        Icons.chevron_right,
                                        size: 18,
                                        color: _navigationBlue,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                        // Revealed when the sheet is dragged up.
                        NavigationInstructionList(
                          instructions: data.instructions,
                          style: data.instructionStyle,
                        ),
                      ],
                    ),

                    // Pinned footer: only while the sheet is open.
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: IgnorePointer(
                        ignoring: !_expanded,
                        child: AnimatedOpacity(
                          opacity: _expanded ? 1 : 0,
                          duration: const Duration(milliseconds: 150),
                          child: ColoredBox(
                            color: Colors.white,
                            child: _footer(data, bottomInset),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            sheet,
            if (widget.onRecenter != null)
              ValueListenableBuilder<(String, double)?>(
                valueListenable: _extent,
                builder: (context, value, _) {
                  final extent = (value != null && value.$1 == sheetKey)
                      ? value.$2
                      : initialFraction;
                  return Positioned(
                    right: 16,
                    bottom: extent * screen + 12,
                    child: FloatingActionButton.small(
                      heroTag: 'recenter',
                      onPressed: widget.onRecenter,
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF1261A6),
                      tooltip: 'Recenter',
                      child: const Icon(Icons.my_location),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}