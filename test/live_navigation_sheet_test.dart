import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tara_larga/widgets/live_navigation_banner.dart';
import 'package:tara_larga/widgets/live_navigation_data.dart';
import 'package:tara_larga/widgets/live_navigation_sheet.dart';
import 'package:tara_larga/widgets/trip_bottom_sheet.dart';

void main() {
  testWidgets('renders transit navigation details and handles cancel', (
    WidgetTester tester,
  ) async {
    var cancelled = false;
    final data = LiveNavigationMockData.current;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              LiveNavigationBanner(data: data),
              Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    height: 440,
                    child: LiveNavigationSheet(
                      data: data,
                      onCancel: () => cancelled = true,
                      onFinish: () {},
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Ride Leganes Jeep (P17)'), findsOneWidget);
    expect(find.text('Get off at Jaro Plaza'), findsOneWidget);
    expect(find.text('Look for the signboard “LEGANES”'), findsOneWidget);
    expect(find.byType(TripBottomSheet), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(TripBottomSheet),
        matching: find.byWidgetPredicate(
          (widget) => widget is Material && widget.color == Colors.white,
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('STEP 2 OF 3'), findsOneWidget);
    expect(find.text('GET ON · Diversion Road Stop'), findsOneWidget);
    expect(find.text('GET OFF · Jaro Plaza'), findsOneWidget);
    expect(find.text('Walk 2 min to Jaro Cathedral'), findsOneWidget);

    await tester.tap(find.text('Cancel Trip'));
    await tester.pumpAndSettle();

    expect(find.text('End Trip?'), findsOneWidget);
    expect(
      find.text(
        'Your navigation will stop, and your current trip will be ended',
      ),
      findsOneWidget,
    );
    expect(
      tester
          .getSize(find.byKey(const ValueKey('end-trip-dialog-content')))
          .width,
      lessThanOrEqualTo(320),
    );
    expect(cancelled, isFalse);

    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(find.text('End Trip?'), findsNothing);
    expect(cancelled, isFalse);

    await tester.tap(find.text('Cancel Trip'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Cancel Trip'),
      ),
    );
    await tester.pumpAndSettle();
    expect(cancelled, isTrue);
  });

  testWidgets('walking instructions advance to the transit step', (
    WidgetTester tester,
  ) async {
    var data = LiveNavigationMockData.walking;
    var finished = false;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Column(
              children: [
                LiveNavigationBanner(data: data),
                Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      height: 440,
                      child: LiveNavigationSheet(
                        data: data,
                        onCancel: () {},
                        onFinish: () => finished = true,
                        onNextStep: () => setState(() {
                          data = switch (data.stepNumber) {
                            1 => LiveNavigationMockData.transit,
                            2 => LiveNavigationMockData.finalWalking,
                            _ => data,
                          };
                        }),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Walk to Diversion Road Stop'), findsOneWidget);
    expect(find.text('STEP 1 OF 3'), findsOneWidget);
    expect(find.text('Depart from your location'), findsOneWidget);
    expect(find.text('Turn right toward the stop'), findsOneWidget);
    expect(find.text('Arrive at Diversion Road Stop'), findsOneWidget);
    final walkingArrivalBottom = tester
        .getBottomLeft(find.text('Arrive at Diversion Road Stop'))
        .dy;
    final walkingNextStepTop = tester.getTopLeft(find.text('NEXT STEP')).dy;
    expect(walkingNextStepTop - walkingArrivalBottom, lessThan(40));

    await tester.tap(find.text('Jeepney to Jaro'));
    await tester.pumpAndSettle();

    expect(find.text('Ride Leganes Jeep (P17)'), findsOneWidget);
    expect(find.text('STEP 2 OF 3'), findsOneWidget);
    expect(find.text('GET ON · Diversion Road Stop'), findsOneWidget);
    expect(find.text('Look for the signboard “LEGANES”'), findsOneWidget);
    final transitArrivalBottom = tester
        .getBottomLeft(find.text('GET OFF · Jaro Plaza'))
        .dy;
    final transitNextStepTop = tester.getTopLeft(find.text('NEXT STEP')).dy;
    expect(transitNextStepTop - transitArrivalBottom, lessThan(48));

    await tester.tap(find.text('Walk 2 min to Jaro Cathedral'));
    await tester.pumpAndSettle();

    expect(find.text('Walk to Jaro Cathedral'), findsOneWidget);
    expect(find.text('STEP 3 OF 3'), findsOneWidget);
    expect(find.text('Arrive at Jaro Cathedral'), findsOneWidget);
    expect(find.text('Finish'), findsOneWidget);
    expect(find.text('NEXT STEP'), findsNothing);

    await tester.tap(find.text('Finish'));
    expect(finished, isTrue);
  });
}
