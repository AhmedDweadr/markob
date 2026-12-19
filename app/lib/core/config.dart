import 'package:flutter/foundation.dart';

abstract final class AppConfig {
  /// Set with --dart-define=API_BASE_URL=... Debug builds default to the
  /// Prism mock seen from the Android emulator; release builds need https.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: kReleaseMode ? '' : 'http://10.0.2.2:4010',
  );

  static const termsVersion = '2026-12-01';
}
