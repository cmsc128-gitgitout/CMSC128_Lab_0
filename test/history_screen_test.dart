import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tara_larga/models/boarding_point.dart';
import 'package:tara_larga/models/transit_route.dart';
import 'package:tara_larga/models/trip_history_entry.dart';
import 'package:tara_larga/models/transport_mode.dart';
import 'package:tara_larga/providers/transit_provider.dart';
import 'package:tara_larga/screens/history_screen.dart';
import 'package:tara_larga/screens/plan_trip_screen.dart';
import 'package:tara_larga/services/transit_service.dart';
import 'package:tara_larga/widgets/history_confirmation_dialog.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('empty history offers navigation to trip planning', (
    tester,
  ) async {
    final provider = TransitProvider(_FakeTransitService());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );

    expect(find.text('No trips yet'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/mascot_gps_on.png',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Plan a trip'));
    await tester.pumpAndSettle();

    expect(find.byType(PlanTripScreen), findsOneWidget);
    expect(find.text('Plan your trip'), findsOneWidget);
  });

  testWidgets('planned trips show endpoint markers and can be cleared', (
    tester,
  ) async {
    final provider = TransitProvider(_FakeTransitService());
    await provider.saveTripHistory(_sampleTrip);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );

    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('Central Philippine University'), findsOneWidget);
    expect(find.text('SM City Iloilo'), findsOneWidget);
    expect(find.text('Jeepney · 18 min · ₱19'), findsOneWidget);
    final originLabel = tester.widget<Text>(
      find.text('Central Philippine University'),
    );
    expect(originLabel.style?.fontSize, 16);
    expect(originLabel.style?.fontWeight, FontWeight.w500);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Icon &&
            widget.icon == Icons.circle &&
            widget.color == const Color(0xFF015798),
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Icon &&
            widget.icon == Icons.location_on_outlined &&
            widget.color == const Color(0xFFD32F2F),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('history-stop-connector')),
      findsOneWidget,
    );

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.byType(HistoryConfirmationDialog), findsOneWidget);
    expect(find.text('Clear History?'), findsOneWidget);
    expect(
      tester
          .getSize(find.byKey(const ValueKey('clear-history-dialog-content')))
          .width,
      280,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('SM City Iloilo'), findsOneWidget);

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear All'));
    await tester.pumpAndSettle();
    expect(find.text('No trips yet'), findsOneWidget);
  });

  testWidgets('trip kebab opens actions for that trip', (tester) async {
    final provider = TransitProvider(_FakeTransitService());
    await provider.saveTripHistory(_sampleTrip);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );

    await tester.tap(find.byTooltip('Trip options'));
    await tester.pumpAndSettle();

    expect(
      find.text('Central Philippine University → SM City Iloilo'),
      findsOneWidget,
    );
    expect(find.text('Go again'), findsNWidgets(2));
    expect(find.text('Remove from history'), findsOneWidget);

    await tester.tap(find.text('Remove from history'));
    await tester.pumpAndSettle();
    expect(find.text('Remove Trip?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('SM City Iloilo'), findsOneWidget);

    await tester.tap(find.byTooltip('Trip options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from history'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove Trip'));
    await tester.pumpAndSettle();
    expect(find.text('No trips yet'), findsOneWidget);
  });

  test('saved trips load from local storage', () async {
    final provider = TransitProvider(_FakeTransitService());
    await provider.saveTripHistory(_sampleTrip);

    final restored = TransitProvider(_FakeTransitService());
    await restored.load();

    expect(restored.tripHistory, hasLength(1));
    expect(restored.tripHistory.single.originId, _sampleTrip.originId);
    expect(
      restored.tripHistory.single.destinationName,
      _sampleTrip.destinationName,
    );
    expect(restored.tripHistory.single.createdAt, _sampleTrip.createdAt);
  });
}

final _sampleTrip = TripHistoryEntry(
  id: 'trip-1',
  originId: 'cpu',
  originName: 'Central Philippine University',
  destinationId: 'sm-city',
  destinationName: 'SM City Iloilo',
  modeName: 'Jeepney',
  durationMinutes: 18,
  fare: 19,
  createdAt: DateTime.now(),
);

class _FakeTransitService implements TransitService {
  @override
  Future<List<TransportMode>> fetchTransportModes() async => const [];

  @override
  Future<List<BoardingPoint>> fetchBoardingPoints() async => const [];

  @override
  Future<List<TransitRoute>> fetchGoingRoutes() async => const [];

  @override
  Future<List<TransitRoute>> fetchReturningRoutes() async => const [];

  @override
  Future<List<TransitRoute>> fetchRoutes() async => const [];
}
