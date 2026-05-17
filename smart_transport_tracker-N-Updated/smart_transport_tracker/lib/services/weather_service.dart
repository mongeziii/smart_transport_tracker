import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/env_config.dart';
import '../core/utils/app_logger.dart';
import '../models/transport_models.dart';

class WeatherService {
  WeatherService._() {
    _dio = Dio(BaseOptions(
      baseUrl: 'https://api.openweathermap.org/data/2.5',
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 6),
    ));
  }

  static final WeatherService instance = WeatherService._();
  late final Dio _dio;

  /// True when [key] looks like a real OpenWeatherMap app id (not empty / placeholder).
  static bool isConfiguredKey(String key) {
    final k = key.trim();
    if (k.isEmpty) return false;
    final lower = k.toLowerCase();
    const placeholders = <String>{
      'your-openweather-api-key',
      'demo-weather-key',
      'placeholder',
      'changeme',
    };
    return !placeholders.contains(lower);
  }

  /// Current weather at [lat] / [lng] using [EnvConfig.openWeatherApiKey].
  /// Uses `units=metric` (°C, m/s wind). Returns [Weather.demo] if no key or on error.
  Future<Weather> currentWeather({
    required double lat,
    required double lng,
  }) async {
    final key = EnvConfig.openWeatherApiKey;
    if (!isConfiguredKey(key)) {
      return Weather.demo();
    }
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/weather',
        queryParameters: <String, dynamic>{
          'lat': lat,
          'lon': lng,
          'appid': key,
          'units': 'metric',
          'lang': 'en',
        },
      );
      final data = res.data;
      if (data == null) {
        AppLogger.w('Weather response empty; using demo.');
        return Weather.demo();
      }
      if (kDebugMode) {
        debugPrint('Weather response: $data');
      }
      return Weather.fromOpenWeather(data);
    } catch (e) {
      AppLogger.w('Weather fetch failed; using demo: $e');
      return Weather.demo();
    }
  }
}
