import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tara_larga/widgets/live_navigation_banner.dart';
import 'package:tara_larga/widgets/live_navigation_data.dart';
import 'package:tara_larga/widgets/live_navigation_sheet.dart';

// The footer only shows once the sheet is dragged up.
Future<void> expandSheet(WidgetTester tester) async {
  await tester.fling(find.textContaining('STEP '), const Offset(0, -300), 1000);
  await tester.pumpAndSettle();
}

Widget host(Widget banner, Widget sheet) => MaterialApp(
  home: Scaffold(
    body: Column(
      children: [
        banner,
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(height: 440, child: sheet),
          ),
        ),
      ],
    ),
  ),
);

void main() {
  testWidgets('renders transit navigation details and handles cancel', (
    WidgetTester tester,
  ) async {
    var cancelled = false;
    final data = LiveNavigationMockData.current;

    await tester.pumpWidget(
      host(
        LiveNavigationBanner(data: data),
        LiveNavigationSheet(
          data: data,
          onCancel: () => cancelled = true,
          onFinish: () {},
        ),
      ),
    );

    expect(find.text('Ride Leganes Jeep (P17)'), findsOneWidget);
    expect(find.text('Get off at Jaro Plaza'), findsOneWidget);
    expect(find.text('Look for the signboard “LEGANES”'), findsOneWidget);
    expect(find.text('STEP 2 OF 3'), findsOneWidget);
    expect(find.text('GET ON · Diversion Road Stop'), findsOneWidget);
    expect(find.text('GET OFF · Jaro Plaza'), findsOneWidget);
    expect(find.text('NEXT STEP'), findsNothing);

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

  testWidgets('footer: Back is disabled on step 1, Next moves on, '
      'Finish replaces Next on the last step', (WidgetTester tester) async {
    var data = LiveNavigationMockData.walking;
    var finished = false;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => host(
          LiveNavigationBanner(data: data),
          LiveNavigationSheet(
            data: data,
            isTripFinished: true,
            onCancel: () {},
            onFinish: () => finished = true,
            onBack: () => setState(() {
              data = switch (data.stepNumber) {
                3 => LiveNavigationMockData.transit,
                2 => LiveNavigationMockData.walking,
                _ => data,
              };
            }),
            onNext: () => setState(() {
              data = switch (data.stepNumber) {
                1 => LiveNavigationMockData.transit,
                2 => LiveNavigationMockData.finalWalking,
                _ => data,
              };
            }),
          ),
        ),
      ),
    );

    expect(find.text('STEP 1 OF 3'), findsOneWidget);
    expect(find.text('NEXT STEP'), findsNothing);
    await expandSheet(tester);

    // Step 1: Previous is disabled.
    final back = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Previous'),
    );
    expect(back.onPressed, isNull);

    // Step 2: Previous works.
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 2 OF 3'), findsOneWidget);
    expect(find.text('GET ON · Diversion Road Stop'), findsOneWidget);

    // Step 3: Finish replaces Next.
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 3 OF 3'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    expect(find.text('Finish'), findsOneWidget);

    await tester.tap(find.text('Finish'));
    expect(finished, isTrue);

    await tester.tap(find.text('Previous'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 2 OF 3'), findsOneWidget);
  });
}