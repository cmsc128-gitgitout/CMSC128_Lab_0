import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tara_larga/widgets/live_navigation_sheet.dart';
import 'package:tara_larga/widgets/trip_bottom_sheet.dart';

void main() {
  testWidgets('renders mock navigation details and handles cancel', (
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
                    height: 320,
                    child: LiveNavigationSheet(
                      data: data,
                      onCancel: () => cancelled = true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Walk to Diversion Road Stop'), findsOneWidget);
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
    expect(find.text('STEP 1 OF 3'), findsOneWidget);
    expect(find.text('Arrive at Diversion Road Stop'), findsOneWidget);
    expect(find.text('Jeepney to Jaro'), findsOneWidget);

    await tester.tap(find.text('Cancel Trip'));
    expect(cancelled, isTrue);
  });
}
