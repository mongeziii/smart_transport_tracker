import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_logger.dart';
import '../../../models/vehicle.dart';
import '../../../services/location_service.dart';
import '../../../services/weather_service.dart';
import '../models/aaci_context.dart';
import '../models/adaptive_mode.dart';
import 'commute_learning_service.dart';

/// Collects all 10 AACI context signals on a configurable timer and
/// emits [AACIContext] snapshots via a broadcast stream.
///
/// Signals sampled:
///   1+2  Location & traffic proxy (vehicle speeds)
///   3+4  Weather conditions
///   5+10 Historical delay score & behavioral patterns
///   6    Battery percentage
///   7    Network quality
///   8    Peak hour detection
///   9    Vehicle crowdedness (dominant occupancy)
class AACIContextEngine {
  AACIContextEngine._();
  static final AACIContextEngine instance = AACIContextEngine._();

  final _battery = Battery();
  final _connectivity = Connectivity();
  final _controller = StreamController<AACIContext>.broadcast();

  Timer? _timer;
  AdaptiveMode _currentMode = AdaptiveMode.normal;
  AACIContext? _lastContext;
  List<Vehicle> Function()? _vehiclesGetter;

  Stream<AACIContext> get contextStream => _controller.stream;
  AACIContext? get lastContext => _lastContext;

  /// Starts (or restarts) the sampling timer.
  /// [vehiclesGetter] is called on every tick to get the latest vehicle list.
  void start({List<Vehicle> Function()? vehiclesGetter}) {
    _vehiclesGetter = vehiclesGetter ?? _vehiclesGetter;
    _timer?.cancel();
    _timer = Timer.periodic(_currentMode.contextSampleInterval, (_) {
      _sample();
    });
    // Fire immediately on start
    _sample();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Updates the adaptive mode and restarts the timer with the new interval.
  void updateMode(AdaptiveMode mode) {
    if (mode == _currentMode) return;
    _currentMode = mode;
    if (_timer != null) {
      start(); // restart with new interval
    }
  }

  Future<void> _sample() async {
    if (_controller.isClosed) return;
    try {
      final now = DateTime.now();

      // Signal 1+2: Location
      final locResult = await LocationService.instance.getCurrentLocation();
      final location =
          locResult.dataOrNull ?? LocationService.instance.fallback;

      // Signal 3+4: Weather (WeatherService caches; no extra API cost)
      final weather = await WeatherService.instance.currentWeather(
        lat: location.latitude,
        lng: location.longitude,
      );

      // Signal 6: Battery (guarded — returns -1 on desktop/web/emulator)
      int batteryPercent = -1;
      try {
        batteryPercent = await _battery.batteryLevel;
      } catch (_) {
        // Battery API unavailable on some platforms — silently ignore
      }

      // Signal 7: Network quality
      List<ConnectivityResult> connectivityResults = [];
      try {
        connectivityResults = await _connectivity.checkConnectivity();
      } catch (_) {
        connectivityResults = [ConnectivityResult.none];
      }
      final networkQuality = _mapConnectivity(connectivityResults);

      // Signal 8: Peak hour
      final hour = now.hour;
      final isPeakHour = AppConstants.peakHoursMorning.contains(hour) ||
          AppConstants.peakHoursEvening.contains(hour);

      // Signal 9+1: Vehicles — crowdedness & traffic proxy via speed
      final vehicles = _vehiclesGetter?.call() ?? const <Vehicle>[];
      final activeVehicles =
          vehicles.where((v) => v.status == VehicleStatus.active).toList();
      final avgSpeed = activeVehicles.isEmpty
          ? 40.0
          : activeVehicles.map((v) => v.speed).reduce((a, b) => a + b) /
              activeVehicles.length;
      final dominantOccupancy = _worstOccupancy(activeVehicles);

      // Signal 5+10: Historical delay from learning service
      final historicalScore = CommuteLearningService.instance
          .historicalDelayScoreFor(dayOfWeek: now.weekday, hour: hour);

      final ctx = AACIContext(
        capturedAt: now,
        location: location,
        weather: weather,
        nearbyVehicles: vehicles,
        activeAlertCount: 0, // injected by the provider layer when known
        batteryPercent: batteryPercent,
        networkQuality: networkQuality,
        isPeakHour: isPeakHour,
        averageRouteSpeed: avgSpeed,
        dominantOccupancy: dominantOccupancy,
        historicalDelayScore: historicalScore,
        currentMode: _currentMode,
      );

      // Only emit if context actually changed (prevents spurious rebuilds)
      if (_lastContext != ctx) {
        _lastContext = ctx;
        _controller.add(ctx);
        AppLogger.d(
          'AACI context: battery=$batteryPercent% '
          'net=${networkQuality.label} '
          'peak=$isPeakHour '
          'speed=${avgSpeed.toStringAsFixed(1)}km/h '
          'mode=${_currentMode.label}',
        );
      }
    } catch (e, st) {
      AppLogger.e('AACIContextEngine._sample failed', e, st);
    }
  }

  NetworkQuality _mapConnectivity(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet)) {
      return NetworkQuality.excellent;
    }
    if (results.contains(ConnectivityResult.mobile)) {
      return NetworkQuality.good;
    }
    return NetworkQuality.none;
  }

  Occupancy _worstOccupancy(List<Vehicle> vehicles) {
    if (vehicles.isEmpty) return Occupancy.low;
    return vehicles
        .map((v) => v.occupancy)
        .reduce((a, b) => a.index > b.index ? a : b);
  }

  void dispose() {
    stop();
    _controller.close();
  }
}
