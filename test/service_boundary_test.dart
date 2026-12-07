import 'package:flutter_test/flutter_test.dart';
import 'package:tara_larga/utils/service_boundary.dart';

void main() {
  group('ServiceBoundary (Miagao to Iloilo City)', () {
    test('allows coordinates inside Miagao and Iloilo City', () {
      // UPV Miagao
      expect(isWithinBounds(10.6427, 122.2352), isTrue);

      // Guimbal / Tigbauan corridor
      expect(isWithinBounds(10.6748, 122.3712), isTrue);

      // Iloilo City (SM City Iloilo / Jaro)
      expect(isWithinBounds(10.7136, 122.5519), isTrue);
    });

  test('blocks coordinates outside the service area', () {
      // Manila
      expect(isWithinBounds(14.5995, 120.9842), isFalse);

      // San Jose, Antique
      expect(isWithinBounds(10.7450, 121.9410), isFalse);

      // Passi City, Iloilo (north of service area)
      expect(isWithinBounds(11.1086, 122.6416), isFalse);
    });
  });
}