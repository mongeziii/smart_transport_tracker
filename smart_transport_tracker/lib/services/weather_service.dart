import 'package:dio/dio.dart';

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

  Future<Weather> currentWeather({
    required double lat,
    required double lng,
  }) async {
    final key = EnvConfig.openWeatherApiKey;
    if (key.isEmpty || EnvConfig.isDemoMode) {
      return Weather.demo();
    }
    try {
      final res = await _dio.get('/weather', queryParameters: {
        'lat': lat,
        'lon': lng,
        'appid': key,
        'units': 'metric',
      });
      return Weather.fromOpenWeather(
        Map<String, dynamic>.from(res.data as Map),
      );
    } catch (e) {
      AppLogger.w('Weather fetch failed; using demo: $e');
      return Weather.demo();
    }
  }
}
