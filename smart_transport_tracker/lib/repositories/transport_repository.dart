import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/app_logger.dart';
import '../models/transport_models.dart';
import '../models/vehicle.dart';
import '../services/demo_data_service.dart';
import '../services/supabase_service.dart';

/// Aggregates vehicle, stop, route and alert data from Supabase
/// or the in-memory demo provider, depending on configuration.
class TransportRepository {
  TransportRepository._();
  static final TransportRepository instance = TransportRepository._();

  final _demo = DemoDataService.instance;

  // ---- Vehicles -------------------------------------------------------------

  Future<List<Vehicle>> fetchVehicles() async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) return _demo.vehicles;
    try {
      final res = await client.from('vehicles').select().limit(50);
      return (res as List)
          .map((e) => Vehicle.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      AppLogger.w('fetchVehicles failed, using demo: $e');
      return _demo.vehicles;
    }
  }

  /// Live vehicle stream. In demo mode, simulates movement on a
  /// timer; in production, listens to the Supabase realtime channel.
  Stream<List<Vehicle>> watchVehicles() async* {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) {
      yield _demo.vehicles;
      yield* Stream.periodic(const Duration(seconds: 4), (_) {
        return _demo.tickVehiclePositions();
      });
      return;
    }

    final controller = StreamController<List<Vehicle>>();
    var current = await fetchVehicles();
    controller.add(current);

    RealtimeChannel? channel;
    try {
      channel = client.channel('public:vehicles')
        ..onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'vehicles',
          callback: (payload) {
            try {
              final v = Vehicle.fromJson(
                Map<String, dynamic>.from(payload.newRecord),
              );
              current = [
                for (final x in current) if (x.id != v.id) x,
                v,
              ];
              controller.add(List.of(current));
            } catch (e) {
              AppLogger.w('Realtime parse error: $e');
            }
          },
        )
        ..subscribe();
    } catch (e) {
      AppLogger.w('Realtime subscribe failed: $e');
    }

    controller.onCancel = () async {
      try {
        if (channel != null) await client.removeChannel(channel);
      } catch (_) {}
      await controller.close();
    };

    yield* controller.stream;
  }

  // ---- Stops & Routes -------------------------------------------------------

  Future<List<TransportStop>> fetchStops() async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) return _demo.stops;
    try {
      final res = await client.from('stops').select();
      return (res as List)
          .map((e) =>
              TransportStop.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      AppLogger.w('fetchStops failed, using demo: $e');
      return _demo.stops;
    }
  }

  Future<List<TransportRoute>> fetchRoutes() async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) return _demo.routes;
    try {
      final res = await client.from('routes').select();
      return (res as List)
          .map((e) =>
              TransportRoute.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      AppLogger.w('fetchRoutes failed, using demo: $e');
      return _demo.routes;
    }
  }

  // ---- Alerts ---------------------------------------------------------------

  Future<List<TransportAlert>> fetchAlerts() async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) return _demo.alerts();
    try {
      final res = await client
          .from('alerts')
          .select()
          .order('created_at', ascending: false)
          .limit(20);
      return (res as List)
          .map((e) =>
              TransportAlert.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      AppLogger.w('fetchAlerts failed, using demo: $e');
      return _demo.alerts();
    }
  }
}
