import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tara_larga/widgets/trip_completion_sheet.dart';
import 'package:tara_larga/widgets/trip_primary_button.dart';

void main() {
  testWidgets('shows trip summary, mascot, arrival banner and home action', (
    tester,
  ) async {
    var returnedHome = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const TripArrivalBanner(destination: 'Jaro Cathedral'),
              Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    height: 420,
                    child: TripCompletionSheet(
                      durationMinutes: 15,
                      distanceKm: 6.2,
                      fare: 17,
                      onBackToHome: () => returnedHome = true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("You've arrived!"), findsOneWidget);
    expect(find.text('Jaro Cathedral'), findsOneWidget);
    expect(find.text('Trip complete'), findsOneWidget);
    expect(find.text('Saved to your trip history'), findsOneWidget);
    expect(find.text('15 min'), findsOneWidget);
    expect(find.text('6.2 km'), findsOneWidget);
    expect(find.text('₱17'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/mascot.png',
      ),
      findsOneWidget,
    );
    final homeButton = find.widgetWithText(FilledButton, 'Back to home');
    expect(tester.getTopLeft(homeButton).dx, 22);
    expect(tester.getSize(homeButton).height, 40);

    await tester.tap(find.widgetWithText(TripPrimaryButton, 'Back to home'));
    expect(returnedHome, isTrue);
  });
}
