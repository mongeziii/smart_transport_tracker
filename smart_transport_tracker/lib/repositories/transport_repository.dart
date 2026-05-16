import 'dart:async';

import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/app_logger.dart';
import '../models/transport_models.dart';
import '../models/vehicle.dart';
import '../services/connectivity_service.dart';
import '../services/data_freshness_service.dart';
import '../services/demo_data_service.dart';
import '../services/demo_drill_alerts.dart';
import '../services/local_storage_service.dart';
import '../services/supabase_service.dart';
import '../services/vehicle_simulation_service.dart';

/// Aggregates vehicle, stop, route and alert data from Supabase
/// or cached / demo data when offline or demo mode.
class TransportRepository {
  TransportRepository._();
  static final TransportRepository instance = TransportRepository._();

  final _demo = DemoDataService.instance;
  final _simulation = VehicleSimulationService.instance;

  // ---- Hive cache (routes box) ---------------------------------------------

  List<Vehicle> _readVehiclesCache() {
    final raw = LocalStorageService.instance.routes
        .get(AppConstants.keyCachedVehicles) as List?;
    if (raw == null) return [];
    return raw
        .whereType<Map>()
        .map((m) => Vehicle.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  Future<void> _writeVehiclesCache(List<Vehicle> list) async {
    await LocalStorageService.instance.routes.put(
      AppConstants.keyCachedVehicles,
      list.map((e) => e.toJson()).toList(),
    );
  }

  List<TransportStop> _readStopsCache() {
    final raw = LocalStorageService.instance.routes
        .get(AppConstants.keyCachedStops) as List?;
    if (raw == null) return [];
    return raw
        .whereType<Map>()
        .map((m) => TransportStop.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  Future<void> _writeStopsCache(List<TransportStop> list) async {
    await LocalStorageService.instance.routes.put(
      AppConstants.keyCachedStops,
      list.map((e) => e.toJson()).toList(),
    );
  }

  List<TransportRoute> _readRoutesCache() {
    final raw = LocalStorageService.instance.routes
        .get(AppConstants.keyCachedRoutes) as List?;
    if (raw == null) return [];
    return raw
        .whereType<Map>()
        .map((m) => TransportRoute.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  Future<void> _writeRoutesCache(List<TransportRoute> list) async {
    await LocalStorageService.instance.routes.put(
      AppConstants.keyCachedRoutes,
      list.map((e) => e.toJson()).toList(),
    );
  }

  List<TransportAlert> _readAlertsCache() {
    final raw = LocalStorageService.instance.routes
        .get(AppConstants.keyCachedAlerts) as List?;
    if (raw == null) return [];
    return raw
        .whereType<Map>()
        .map((m) => TransportAlert.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  Future<void> _writeAlertsCache(List<TransportAlert> list) async {
    await LocalStorageService.instance.routes.put(
      AppConstants.keyCachedAlerts,
      list.map((e) => e.toJson()).toList(),
    );
  }

  Map<String, List<LatLng>> _polylinesFromRoutes(List<TransportRoute> routes) {
    return {
      for (final r in routes)
        if (r.polyline.length >= 2) r.id: r.polyline,
    };
  }

  Future<Map<String, List<LatLng>>> _polylinesForSimulation() async {
    var routes = _readRoutesCache();
    if (routes.isEmpty) {
      routes = await fetchRoutes();
    }
    if (routes.isEmpty) {
      routes = List<TransportRoute>.from(_demo.routes);
    }
    return _polylinesFromRoutes(routes);
  }

  Stream<List<Vehicle>> _watchVehiclesSimulated({
    required Future<Map<String, List<LatLng>>> polylinesFuture,
    required Future<List<Vehicle>> initialVehiclesFuture,
  }) async* {
    var list = await initialVehiclesFuture;
    if (list.isEmpty) {
      list = List<Vehicle>.from(_demo.vehicles);
    }
    final polylines = await polylinesFuture;
    _simulation.reset();
    _simulation.seedFromVehicles(list);

    yield List<Vehicle>.from(list);
    yield* Stream.periodic(VehicleSimulationService.tickInterval, (_) {
      list = _simulation.tick(
        vehicles: list,
        polylinesByRouteId: polylines,
      );
      unawaited(_writeVehiclesCache(list));
      return List<Vehicle>.from(list);
    });
  }

  Stream<List<Vehicle>> _watchVehiclesOfflineOrDemo() {
    return _watchVehiclesSimulated(
      polylinesFuture: _polylinesForSimulation(),
      initialVehiclesFuture: Future(() {
        final cached = _readVehiclesCache();
        return cached.isNotEmpty ? cached : _demo.vehicles;
      }),
    );
  }

  // ---- Vehicles -------------------------------------------------------------

  Future<List<Vehicle>> fetchVehicles() async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) {
      final cached = _readVehiclesCache();
      return cached.isNotEmpty ? cached : _demo.vehicles;
    }
    try {
      final res = await client.from('vehicles').select().limit(50);
      final list = (res as List)
          .map((e) => Vehicle.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      await _writeVehiclesCache(list);
      unawaited(DataFreshnessService.touch());
      return list;
    } catch (e) {
      AppLogger.w('fetchVehicles failed: $e');
      final cached = _readVehiclesCache();
      return cached.isNotEmpty ? cached : _demo.vehicles;
    }
  }

  /// Live vehicle stream: Supabase realtime when online; cached / demo motion offline.
  Stream<List<Vehicle>> watchVehicles() async* {
    final client = SupabaseService.instance.clientOrNull;
    final offline = !ConnectivityService.instance.isOnline;

    if (client == null || offline) {
      yield* _watchVehiclesOfflineOrDemo();
      return;
    }

    // Online: Supabase pg_cron updates vehicles + realtime; client simulation
    // fills gaps between server ticks and when pg_cron is not enabled.
    final polylines = await _polylinesForSimulation();
    final controller = StreamController<List<Vehicle>>();
    var current = await fetchVehicles();
    if (current.isEmpty) {
      current = List<Vehicle>.from(_demo.vehicles);
    }
    _simulation.reset();
    _simulation.seedFromVehicles(current);
    controller.add(List.of(current));
    unawaited(_writeVehiclesCache(current));

    var lastServerPush = DateTime.now();
    Timer? clientTick;

    void emitSimulatedTick() {
      if (controller.isClosed) return;
      current = _simulation.tick(
        vehicles: current,
        polylinesByRouteId: polylines,
      );
      controller.add(List.of(current));
      unawaited(_writeVehiclesCache(current));
    }

    clientTick = Timer.periodic(VehicleSimulationService.tickInterval, (_) {
      final stale = DateTime.now().difference(lastServerPush) >
          const Duration(seconds: 8);
      if (stale) emitSimulatedTick();
    });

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
              _simulation.applyServerVehicle(v);
              current = [
                for (final x in current) if (x.id != v.id) x,
                v,
              ];
              lastServerPush = DateTime.now();
              controller.add(List.of(current));
              unawaited(_writeVehiclesCache(current));
            } catch (e) {
              AppLogger.w('Realtime parse error: $e');
            }
          },
        )
        ..subscribe();
    } catch (e) {
      AppLogger.w('Realtime subscribe failed: $e');
      emitSimulatedTick();
    }

    controller.onCancel = () async {
      clientTick?.cancel();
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
    if (client == null) {
      final cached = _readStopsCache();
      return cached.isNotEmpty ? cached : _demo.stops;
    }
    try {
      final res = await client.from('stops').select();
      final list = (res as List)
          .map((e) =>
              TransportStop.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      await _writeStopsCache(list);
      unawaited(DataFreshnessService.touch());
      return list;
    } catch (e) {
      AppLogger.w('fetchStops failed: $e');
      final cached = _readStopsCache();
      return cached.isNotEmpty ? cached : _demo.stops;
    }
  }

  Future<List<TransportRoute>> fetchRoutes() async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) {
      final cached = _readRoutesCache();
      return cached.isNotEmpty ? cached : _demo.routes;
    }
    try {
      final res = await client.from('routes').select();
      final list = (res as List)
          .map((e) =>
              TransportRoute.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      await _writeRoutesCache(list);
      unawaited(DataFreshnessService.touch());
      return list;
    } catch (e) {
      AppLogger.w('fetchRoutes failed: $e');
      final cached = _readRoutesCache();
      return cached.isNotEmpty ? cached : _demo.routes;
    }
  }

  // ---- Alerts ---------------------------------------------------------------

  Future<List<TransportAlert>> fetchAlerts() async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) {
      final cached = _readAlertsCache();
      final base = cached.isNotEmpty ? cached : _demo.alerts();
      return DemoDrillAlerts.merge(base);
    }
    try {
      final res = await client
          .from('alerts')
          .select()
          .order('created_at', ascending: false)
          .limit(20);
      final list = (res as List)
          .map((e) =>
              TransportAlert.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      await _writeAlertsCache(list);
      unawaited(DataFreshnessService.touch());
      return DemoDrillAlerts.merge(list);
    } catch (e) {
      AppLogger.w('fetchAlerts failed: $e');
      final cached = _readAlertsCache();
      final base = cached.isNotEmpty ? cached : _demo.alerts();
      return DemoDrillAlerts.merge(base);
    }
  }
}
