import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Loads runtime environment variables from `.env`.
///
/// Falls back to demo values when keys are missing so the app
/// can boot in offline / demo mode for development.
class EnvConfig {
  EnvConfig._();

  static String _get(String key, {String fallback = ''}) {
    try {
      return dotenv.env[key] ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  static String get supabaseUrl =>
      _get('SUPABASE_URL', fallback: 'https://demo.supabase.co');

  static String get supabaseAnonKey =>
      _get('SUPABASE_ANON_KEY', fallback: 'demo-anon-key');

  static String get mapboxAccessToken =>
      _get('MAPBOX_ACCESS_TOKEN', fallback: '');

  static String get openWeatherApiKey =>
      _get('OPENWEATHER_API_KEY', fallback: '');

  static double get defaultLat =>
      double.tryParse(_get('DEFAULT_LAT')) ?? -29.8587;

  static double get defaultLng =>
      double.tryParse(_get('DEFAULT_LNG')) ?? 31.0218;

  static bool get isDemoMode {
    final value = _get('ENABLE_DEMO_MODE', fallback: 'false').toLowerCase();
    return value == 'true' || supabaseUrl.contains('demo.supabase.co');
  }

  /// Alias for [isDemoMode] (reads `ENABLE_DEMO_MODE` from `.env`).
  static bool get demoMode => isDemoMode;

  static bool get voiceAssistantEnabled =>
      _get('ENABLE_VOICE_ASSISTANT', fallback: 'true').toLowerCase() == 'true';

  static bool get offlineModeEnabled =>
      _get('ENABLE_OFFLINE_MODE', fallback: 'true').toLowerCase() == 'true';
}
