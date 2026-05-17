import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../models/delay_prediction.dart';
import '../models/transport_models.dart';
import '../models/vehicle.dart';
import '../repositories/tickets_repository.dart';
import '../repositories/transport_repository.dart';
import '../services/ai_prediction_service.dart';
import '../services/location_service.dart';
import '../services/weather_service.dart';
import 'app_providers.dart';

// ---- Location -------------------------------------------------------------

final currentLocationProvider = FutureProvider<LatLng>((ref) async {
  final res = await LocationService.instance.getCurrentLocation();
  return res.dataOrNull ?? LocationService.instance.fallback;
});

// ---- Weather --------------------------------------------------------------

final weatherProvider = FutureProvider<Weather>((ref) async {
  final loc = await ref.watch(currentLocationProvider.future);
  return WeatherService.instance.currentWeather(
    lat: loc.latitude,
    lng: loc.longitude,
  );
});

// ---- Vehicles -------------------------------------------------------------

final vehiclesStreamProvider = StreamProvider<List<Vehicle>>((ref) {
  return TransportRepository.instance.watchVehicles();
});

final vehiclesProvider = FutureProvider<List<Vehicle>>((ref) async {
  return TransportRepository.instance.fetchVehicles();
});

// ---- Stops & Routes -------------------------------------------------------

final stopsProvider = FutureProvider<List<TransportStop>>((ref) async {
  return TransportRepository.instance.fetchStops();
});

final routesProvider = FutureProvider<List<TransportRoute>>((ref) async {
  return TransportRepository.instance.fetchRoutes();
});

// ---- Alerts ---------------------------------------------------------------

final alertsProvider = FutureProvider<List<TransportAlert>>((ref) async {
  return TransportRepository.instance.fetchAlerts();
});

// ---- AI prediction --------------------------------------------------------

final homeDelayPredictionProvider = FutureProvider<DelayPrediction>((ref) async {
  final weather = await ref.watch(weatherProvider.future);
  return AIPredictionService.instance.quickHomeCardPrediction(weather: weather);
});

// ---- Tickets --------------------------------------------------------------

final userTicketsProvider = FutureProvider<List<Ticket>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return TicketsRepository.instance.fetchUserTickets(user.id);
});

// ---- Favorites ------------------------------------------------------------

final favoritesProvider = StateNotifierProvider<FavoritesNotifier,
    List<FavoriteRoute>>((ref) {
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
