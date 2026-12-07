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
    expect(find.text('Thanks for riding with Tara Larga!'), findsOneWidget);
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

  testWidgets('shows cancelled trip copy and the sad mascot', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              TripArrivalBanner(
                destination: 'Jaro Cathedral',
                title: 'Trip ended early',
                iconColor: Color(0xFFFF9800),
              ),
              Expanded(
                child: SizedBox(
                  height: 420,
                  child: TripCompletionSheet(
                    durationMinutes: 15,
                    distanceKm: 6.2,
                    fare: 17,
                    title: 'Trip cancelled',
                    subtitle: 'You ended this trip before arriving',
                    mascotAsset: 'assets/images/mascot_sad.png',
                    onBackToHome: _noOp,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Trip ended early'), findsOneWidget);
    expect(find.text('Trip cancelled'), findsOneWidget);
    expect(find.text('You ended this trip before arriving'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/mascot_sad.png',
      ),
      findsOneWidget,
    );
  });
}

void _noOp() {}
