import 'package:dio/dio.dart';

class GeocodingResult {
  const GeocodingResult({required this.latitude, required this.longitude, required this.displayName});

  final double latitude;
  final double longitude;
  final String displayName;
}

/// Talks to OpenStreetMap's Nominatim API directly — a separate, unauthenticated Dio instance
/// from the app's backend client (`dioProvider`), since this hits a public third-party API with
/// its own base URL and a required User-Agent header, not our own backend.
class GeocodingService {
  GeocodingService()
      : _dio = Dio(BaseOptions(
          baseUrl: 'https://nominatim.openstreetmap.org',
          headers: {'User-Agent': 'YouG (github.com/totaaa654/you-g)'},
        ));

  final Dio _dio;

  Future<List<GeocodingResult>> search(String query) async {
    if (query.trim().length < 3) return [];

    final response = await _dio.get<List<dynamic>>(
      '/search',
      queryParameters: {'q': query, 'format': 'jsonv2', 'limit': 5},
    );

    return (response.data ?? [])
        .map(
          (e) => GeocodingResult(
            latitude: double.parse(e['lat'] as String),
            longitude: double.parse(e['lon'] as String),
            displayName: e['display_name'] as String,
          ),
        )
        .toList();
  }

  /// Best-effort — a failed reverse lookup shouldn't block picking a location, it just means
  /// the address field goes unfilled and the user can type one in by hand.
  Future<String?> reverseGeocode(double latitude, double longitude) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/reverse',
        queryParameters: {'lat': latitude, 'lon': longitude, 'format': 'jsonv2'},
      );
      return response.data?['display_name'] as String?;
    } catch (_) {
      return null;
    }
  }
}
