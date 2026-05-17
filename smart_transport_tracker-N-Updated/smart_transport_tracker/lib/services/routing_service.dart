import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';

import '../config/env_config.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/app_logger.dart';
import '../core/utils/geo_utils.dart';
import '../models/transport_models.dart';

/// Computes route alternatives between two points.
///
/// Uses the Mapbox Directions API when a token is configured;
/// otherwise falls back to a deterministic haversine-based plan
/// so the trip planner remains usable offline / in demo mode.
class RoutingService {
  RoutingService._() {
    _dio = Dio(BaseOptions(
      baseUrl: 'https://api.mapbox.com/directions/v5/mapbox',
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 6),
    ));
  }

  static final RoutingService instance = RoutingService._();
  late final Dio _dio;
  final _uuid = const Uuid();

  /// True when [token] looks like a real Mapbox public token (not empty / placeholder).
  static bool isConfiguredToken(String token) {
    final t = token.trim();
    if (t.isEmpty) return false;
    final lower = t.toLowerCase();
    const placeholders = <String>{
      'your-mapbox-access-token',
      'demo-mapbox-token',
      'placeholder',
      'changeme',
    };
    if (placeholders.contains(lower)) return false;
    return t.startsWith('pk.');
  }

  /// Mapbox profile for [transportType] (lng,lat order in request path).
  static String mapboxProfile(String transportType) {
    final mode = transportType.toLowerCase().trim();
    switch (mode) {
      case 'walk':
      case 'walking':
        return 'walking';
      case 'taxi':
      case 'bus':
      case 'minibus':
      case 'rapid':
      case 'transit':
      default:
        return 'driving-traffic';
    }
  }

  /// Returns 1–3 route alternatives between [origin] and [destination].
  Future<List<RoutePlan>> planRoute({
    required LatLng origin,
    required LatLng destination,
    String transportType = 'taxi',
  }) async {
    final token = EnvConfig.mapboxAccessToken;

    if (isConfiguredToken(token)) {
      try {
        final profile = mapboxProfile(transportType);
        final path =
            '/$profile/${origin.longitude},${origin.latitude};'
            '${destination.longitude},${destination.latitude}';
        final res = await _dio.get<Map<String, dynamic>>(
          path,
          queryParameters: <String, dynamic>{
            'access_token': token,
            'geometries': 'geojson',
            'alternatives': 'true',
            'steps': 'true',
            'overview': 'full',
          },
        );
        if (kDebugMode) {
          debugPrint('Mapbox response: ${res.data}');
        }
        final routes = (res.data?['routes'] as List?) ?? const [];
        if (routes.isEmpty) {
          return _fallbackPlan(origin, destination, transportType);
        }
        return routes.take(3).map<RoutePlan>((r) {
          final coords = ((r['geometry']?['coordinates'] as List?) ?? [])
              .map<LatLng>((c) => LatLng(
                    (c[1] as num).toDouble(),
                    (c[0] as num).toDouble(),
                  ))
              .toList();
          final distance = (r['distance'] as num?)?.toDouble() ?? 0;
          final duration = (r['duration'] as num?)?.toInt() ?? 0;
          return RoutePlan(
            id: _uuid.v4(),
            summary: r['summary']?.toString() ?? 'Route',
            distanceMeters: distance,
            durationSeconds: duration,
            points: coords,
            fare: estimateFare(
              distanceKm: distance / 1000,
              transportType: transportType,
            ),
            transportType: transportType,
          );
        }).toList();
      } catch (e) {
        AppLogger.w('Mapbox routing failed; using fallback: $e');
      }
    }

    return _fallbackPlan(origin, destination, transportType);
  }

  /// Build a deterministic haversine-based plan with two slightly
  /// curved alternatives, so the UI stays useful offline.
  List<RoutePlan> _fallbackPlan(
    LatLng a,
    LatLng b,
    String transportType,
  ) {
    final distance = GeoUtils.haversineMeters(
      a.latitude,
      a.longitude,
      b.latitude,
      b.longitude,
    );
    // Assume average 35 km/h in town traffic.
    final seconds = ((distance / 1000) / 35 * 3600).round();

    return [
      RoutePlan(
        id: _uuid.v4(),
        summary: 'Direct',
        distanceMeters: distance,
        durationSeconds: seconds,
        points: _sample(a, b, curve: 0),
        fare: estimateFare(
          distanceKm: distance / 1000,
          transportType: transportType,
        ),
        transportType: transportType,
      ),
      RoutePlan(
        id: _uuid.v4(),
        summary: 'Scenic',
        distanceMeters: distance * 1.18,
        durationSeconds: (seconds * 1.25).round(),
        points: _sample(a, b, curve: 0.0035),
        fare: estimateFare(
          distanceKm: distance * 1.18 / 1000,
          transportType: transportType,
        ),
        transportType: transportType,
      ),
    ];
  }

  /// Sample a polyline of N points between [a] and [b] with optional
  /// perpendicular curve so the alternative routes don't overlap.
  List<LatLng> _sample(LatLng a, LatLng b, {double curve = 0}) {
    const steps = 16;
    final points = <LatLng>[];
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final lat = a.latitude + (b.latitude - a.latitude) * t;
      final lng = a.longitude + (b.longitude - a.longitude) * t;
      // Sin curve perpendicular to A→B
      final offset = math.sin(t * math.pi) * curve;
      points.add(LatLng(lat + offset, lng + offset));
    }
    return points;
  }

  /// Public helper used by the trip planner & ticketing screens.
  static double estimateFare({
    required double distanceKm,
    required String transportType,
  }) {
    final b = fareBreakdown(
      distanceKm: distanceKm,
      transportType: transportType,
    );
    return b.total;
  }

  /// Base fare and distance line items (same rules as [estimateFare]).
  static ({double base, double distance, double total}) fareBreakdown({
    required double distanceKm,
    required String transportType,
  }) {
    final hour = DateTime.now().hour;
    final isPeak = AppConstants.peakHoursMorning.contains(hour) ||
        AppConstants.peakHoursEvening.contains(hour);
    final multiplier =
        AppConstants.transportTypeMultiplier[transportType] ?? 1.0;
    final peak = isPeak ? AppConstants.peakHourMultiplier : 1.0;
    final base = AppConstants.baseFare * multiplier * peak;
    final distance = distanceKm * AppConstants.ratePerKm * multiplier * peak;
    final total = double.parse((base + distance).toStringAsFixed(2));
    return (
      base: double.parse(base.toStringAsFixed(2)),
      distance: double.parse(distance.toStringAsFixed(2)),
      total: total,
    );
  }
}
