import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

/// Resolves the API base URL for local development. Overridable at build time with
/// `--dart-define=API_BASE_URL=https://your-staging-url` for staging/prod builds.
class ApiConfig {
  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;

    // Android emulator can't reach the host machine via "localhost" — 10.0.2.2 is the
    // documented alias for the host loopback interface. iOS simulator and web can use
    // localhost directly since they share the host's network namespace.
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:5283';
    }

    return 'http://localhost:5283';
  }

  static const String apiVersion = 'v1';

  /// Resolves a possibly-relative URL (e.g. "/uploads/profile-pictures/xyz.jpg", as returned by
  /// the profile picture upload endpoint) against [baseUrl]. The backend deliberately returns a
  /// relative path rather than guessing an absolute one — it has no way to know whether this
  /// client reaches it via localhost, 10.0.2.2 (Android emulator), a LAN IP, or a deployed domain,
  /// so resolving it client-side against the same base the client is already using to reach the
  /// API is the only value that's guaranteed reachable. URLs that are already absolute (e.g.
  /// Google Sign-In's externally-hosted avatar URLs) pass through unchanged.
  static String? resolveUrl(String? url) {
    if (url == null || url.isEmpty || url.startsWith('http')) return url;
    return '$baseUrl$url';
  }
}
