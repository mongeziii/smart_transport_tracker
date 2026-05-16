import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../config/env_config.dart';
import '../models/delay_prediction.dart';
import '../models/transport_models.dart';
import '../models/vehicle.dart';
import '../repositories/tickets_repository.dart';
import '../repositories/transport_repository.dart';
import '../services/ai_prediction_service.dart';
import '../services/location_service.dart';
import '../services/data_freshness_service.dart';
import '../services/weather_service.dart';
import 'app_providers.dart';
import 'connectivity_providers.dart';

/// Last time transport data (vehicles/routes/alerts) was refreshed successfully.
final dataFreshnessProvider = StateProvider<DateTime?>((ref) => null);

void _markDataFresh(Ref ref) {
  final now = DateTime.now();
  ref.read(dataFreshnessProvider.notifier).state = now;
  unawaited(DataFreshnessService.touch());
}

// ---- Location -------------------------------------------------------------

final locationServiceProvider = Provider((ref) => LocationService.instance);

final currentLocationProvider = FutureProvider<LatLng>((ref) async {
  final service = ref.read(locationServiceProvider);
  final res = await service.getCurrentLocation();
  return res.dataOrNull ?? service.fallback;
});

final userLocationProvider = StreamProvider<LatLng?>((ref) async* {
  final service = ref.read(locationServiceProvider);
  final granted = await service.requestPermission();
  if (!granted) {
    yield null;
    return;
  }
  yield* service.getPositionStream().map(
        (pos) => LatLng(pos.latitude, pos.longitude),
      );
});

// ---- Weather --------------------------------------------------------------

/// OpenWeatherMap current weather for default coordinates from [.env]
/// `DEFAULT_LAT` / `DEFAULT_LNG` (falls back to Durban when unset).
final weatherProvider = FutureProvider<Weather>((ref) async {
  return WeatherService.instance.currentWeather(
    lat: EnvConfig.defaultLat,
    lng: EnvConfig.defaultLng,
  );
});

// ---- Vehicles -------------------------------------------------------------

final vehiclesStreamProvider = StreamProvider<List<Vehicle>>((ref) async* {
  ref.watch(deviceOnlineProvider);
  await for (final list in TransportRepository.instance.watchVehicles()) {
    _markDataFresh(ref);
    yield list;
  }
});

final vehiclesProvider = FutureProvider<List<Vehicle>>((ref) async {
  final list = await TransportRepository.instance.fetchVehicles();
  _markDataFresh(ref);
  return list;
});

// ---- Stops & Routes -------------------------------------------------------

final stopsProvider = FutureProvider<List<TransportStop>>((ref) async {
  return TransportRepository.instance.fetchStops();
});

final routesProvider = FutureProvider<List<TransportRoute>>((ref) async {
  final routes = await TransportRepository.instance.fetchRoutes();
  _markDataFresh(ref);
  return routes;
});

// ---- Alerts ---------------------------------------------------------------

final alertsProvider = FutureProvider<List<TransportAlert>>((ref) async {
  final alerts = await TransportRepository.instance.fetchAlerts();
  _markDataFresh(ref);
  return alerts;
});

// ---- AI prediction --------------------------------------------------------

/// Recomputes when [weatherProvider] or [vehiclesStreamProvider] updates
/// so home and map cues stay in sync with the live fleet.
final homeDelayPredictionProvider =
    Provider<AsyncValue<DelayPrediction>>((ref) {
  final weatherAsync = ref.watch(weatherProvider);
  final vehiclesAsync = ref.watch(vehiclesStreamProvider);

  return weatherAsync.when(
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
    data: (weather) {
      if (vehiclesAsync.isLoading) {
        return const AsyncValue.loading();
      }
      if (vehiclesAsync.hasError) {
        return AsyncValue.data(
          AIPredictionService.instance.fleetWidePrediction(
            weather: weather,
            vehicles: const [],
          ),
        );
      }
      final vehicles = vehiclesAsync.requireValue;
      return AsyncValue.data(
        AIPredictionService.instance.fleetWidePrediction(
          weather: weather,
          vehicles: vehicles,
        ),
      );
    },
  );
});

// ---- Tickets --------------------------------------------------------------

final userTicketsProvider = FutureProvider<List<Ticket>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return TicketsRepository.instance.fetchUserTickets(user.id);
});

/// Ticket for `/home/booking/:id`: prefers [userTicketsProvider], then
/// [TicketsRepository.getTicketByBookingReference] so deep links stay in sync
/// with the bookings list after refresh.
final bookingTicketByRefProvider =
    FutureProvider.autoDispose.family<Ticket?, String>((ref, bookingRef) async {
  final key = bookingRef.trim();
  if (key.isEmpty) return null;
  final list = await ref.watch(userTicketsProvider.future);
  final lower = key.toLowerCase();
  for (final t in list) {
    if (t.bookingReference.trim().toLowerCase() == lower) return t;
  }
  return TicketsRepository.instance.getTicketByBookingReference(key);
});

/// When non-null, [LiveTrackingScreen] highlights this favorite and centers the map.
final selectedFavoriteIdProvider = StateProvider<String?>((ref) => null);

/// When non-null, matching vehicle marker is highlighted and the map recenters.
/// Set from [HomeScreen] nearby cards or the live tracking vehicle strip.
final selectedVehicleIdProvider = StateProvider<String?>((ref) => null);

/// Route IDs from the rider's valid tickets — vehicles on these routes get a
/// “booked” emphasis on the live map.
final activeBookedRouteIdsProvider = Provider<Set<String>>((ref) {
  final async = ref.watch(userTicketsProvider);
  return async.maybeWhen(
    data: (tickets) {
      return tickets
          .where((t) =>
              t.isValid &&
              t.routeId != null &&
              t.routeId!.trim().isNotEmpty)
          .map((t) => t.routeId!.trim())
          .toSet();
    },
    orElse: () => const <String>{},
  );
});

// ---- Favorites ------------------------------------------------------------

final favoritesProvider =
    StateNotifierProvider<FavoritesNotifier, List<FavoriteRoute>>((ref) {
  final user = ref.watch(currentUserProvider);
  return FavoritesNotifier(user?.id);
});

class FavoritesNotifier extends StateNotifier<List<FavoriteRoute>> {
  FavoritesNotifier(this._userId) : super(const []) {
    _load();
  }

  final String? _userId;

  void _load() {
    if (_userId == null) return;
    state = FavoritesRepository.instance.getAll(_userId);
  }

  Future<void> add({
    required String origin,
    required String destination,
    String? label,
  }) async {
    if (_userId == null) return;
    await FavoritesRepository.instance.add(
      userId: _userId,
      origin: origin,
      destination: destination,
      label: label,
    );
    _load();
  }

  Future<void> remove(String id) async {
    if (_userId == null) return;
    await FavoritesRepository.instance.remove(
      userId: _userId,
      favoriteId: id,
    );
    _load();
  }
}
