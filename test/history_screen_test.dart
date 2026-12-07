import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tara_larga/models/boarding_point.dart';
import 'package:tara_larga/models/transit_route.dart';
import 'package:tara_larga/models/transport_mode.dart';
import 'package:tara_larga/providers/transit_provider.dart';
import 'package:tara_larga/screens/history_screen.dart';
import 'package:tara_larga/screens/plan_trip_screen.dart';
import 'package:tara_larga/services/transit_service.dart';

void main() {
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
}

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
