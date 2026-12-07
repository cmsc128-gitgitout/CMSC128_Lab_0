import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tara_larga/models/boarding_point.dart';
import 'package:tara_larga/models/transit_route.dart';
import 'package:tara_larga/models/transport_mode.dart';
import 'package:tara_larga/providers/transit_provider.dart';
import 'package:tara_larga/screens/network_screen.dart';
import 'package:tara_larga/services/transit_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('search filters routes by stop and terminals by name', (
    tester,
  ) async {
    final provider = TransitProvider(_FakeTransitService());
    await provider.load();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: NetworkScreen()),
      ),
    );

    await tester.enterText(find.byType(TextField), 'University');
    await tester.pumpAndSettle();
    expect(find.text('Mohon Route'), findsOneWidget);

    await tester.tap(find.text('Terminals'));
    await tester.pumpAndSettle();
    expect(find.text('No terminals match your search'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.enterText(find.byType(TextField), 'Mohon');
    await tester.pumpAndSettle();
    expect(find.text('Mohon Terminal'), findsOneWidget);
  });
}

class _FakeTransitService implements TransitService {
  @override
  Future<List<TransportMode>> fetchTransportModes() async => const [
    TransportMode(id: 'jeepney', name: 'Jeepney'),
  ];

  @override
  Future<List<BoardingPoint>> fetchBoardingPoints() async => const [
    BoardingPoint(
      id: 'cpu',
      name: 'Central Philippine University',
      lat: 10.72,
      lng: 122.55,
    ),
    BoardingPoint(
      id: 'mohon',
      name: 'Mohon Terminal',
      lat: 10.68,
      lng: 122.52,
      isTerminal: true,
    ),
  ];

  @override
  Future<List<TransitRoute>> fetchGoingRoutes() async => const [
    TransitRoute(
      id: 'mohon-route',
      routeNo: 'R1',
      name: 'Mohon Route',
      direction: 'going',
      transportModeId: 'jeepney',
      stopIds: ['cpu'],
      duration: 30,
      minFare: 13,
    ),
  ];

  @override
  Future<List<TransitRoute>> fetchReturningRoutes() async => const [];

  @override
  Future<List<TransitRoute>> fetchRoutes() async => const [];
}
