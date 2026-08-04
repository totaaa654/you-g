import 'package:dio/dio.dart';

class GeocodingResult {
  const GeocodingResult({
    required this.latitude,
    required this.longitude,
    required this.displayName,
  });

  final double latitude;
  final double longitude;
  final String displayName;
}

/// Talks to OpenStreetMap's Nominatim API directly — a separate, unauthenticated Dio instance
/// from the app's backend client (`dioProvider`), since this hits a public third-party API with
/// its own base URL and a required User-Agent header, not our own backend.
class GeocodingService {
  GeocodingService()
    : _dio = Dio(
        BaseOptions(
          baseUrl: 'https://nominatim.openstreetmap.org',
          headers: {'User-Agent': 'YouG (github.com/totaaa654/you-g)'},
        ),
      );

  final Dio _dio;

  /// [biasLatitude]/[biasLongitude] (typically the map's current center) nudge Nominatim's
  /// ranking toward that area instead of returning whatever ranks highest worldwide — without
  /// this, a search for a common place name (a mall, a barangay, a street) can easily surface a
  /// same-named place in a different country ahead of the one the user is actually looking at.
  /// `bounded=0` makes this a *soft* preference, not a hard filter, so a genuinely far-away place
  /// can still be found if nothing nearby matches.
  Future<List<GeocodingResult>> search(
    String query, {
    double? biasLatitude,
    double? biasLongitude,
  }) async {
    if (query.trim().length < 3) return [];

    final queryParameters = <String, dynamic>{
      'q': query,
      'format': 'jsonv2',
      'limit': 5,
    };
    if (biasLatitude != null && biasLongitude != null) {
      const boxDegrees =
          1.0; // ~110km at the equator — regional, not street-level, precision
      queryParameters['viewbox'] =
          '${biasLongitude - boxDegrees},${biasLatitude + boxDegrees},${biasLongitude + boxDegrees},${biasLatitude - boxDegrees}';
      queryParameters['bounded'] = 0;
    }

    final response = await _dio.get<List<dynamic>>(
      '/search',
      queryParameters: queryParameters,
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
        queryParameters: {
          'lat': latitude,
          'lon': longitude,
          'format': 'jsonv2',
        },
      );
      return response.data?['display_name'] as String?;
    } catch (_) {
      return null;
    }
  }
}
