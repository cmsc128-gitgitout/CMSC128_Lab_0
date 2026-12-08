import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class GeocodingService {
  // Same token the map uses (loaded from .env in main.dart).
  static String get _token => dotenv.env['MAPBOX_ACCESS_TOKEN']?.trim() ?? '';

  // Returns a place name for the coordinates and address, or null if the lookup fails
  static Future<({String? name, String? address})?> details(
    double lat,
    double lng,
  ) async {
    try {
      final uri = Uri.https('api.mapbox.com', '/search/geocode/v6/reverse', {
        'longitude': '$lng',
        'latitude': '$lat',
        'access_token': _token,
      });
      
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;
      final features = jsonDecode(res.body)['features'] as List;
      if (features.isEmpty) return null;
      final props = features.first['properties'] as Map<String, dynamic>;
      return (
        name: props['name'] as String?,
        address: (props['full_address'] ?? props['place_formatted']) as String?,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<String?> reverse(double lat, double lng) async {
    final d = await details(lat, lng);
    return d?.name ?? d?.address;
  }
}