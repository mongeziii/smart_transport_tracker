import 'package:uuid/uuid.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/app_logger.dart';
import '../models/transport_models.dart';
import '../services/demo_data_service.dart';
import '../services/local_storage_service.dart';
import '../services/supabase_service.dart';

class TicketsRepository {
  TicketsRepository._();
  static final TicketsRepository instance = TicketsRepository._();

  final _uuid = const Uuid();

  Future<List<Ticket>> fetchUserTickets(String userId) async {
    // Always read from Hive first for offline support.
    final cached = _readCache(userId);

    final client = SupabaseService.instance.clientOrNull;
    if (client == null) return cached;

    try {
      final res = await client
          .from('tickets')
          .select()
          .eq('user_id', userId)
          .order('purchased_at', ascending: false)
          .limit(50);
      final remote = (res as List)
          .map((e) => Ticket.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      await _writeCache(userId, remote);
      return remote;
    } catch (e) {
      AppLogger.w('fetchUserTickets failed: $e');
      return cached;
    }
  }

  Future<Ticket> purchaseTicket({
    required String userId,
    required String routeName,
    required String origin,
    required String destination,
    required double fare,
    required String transportType,
    String? routeId,
    Duration validity = const Duration(hours: 4),
  }) async {
    final ticket = Ticket(
      id: _uuid.v4(),
      userId: userId,
      routeId: routeId,
      routeName: routeName,
      origin: origin,
      destination: destination,
      qrCode: DemoDataService.instance.generateTicketCode(),
      fare: fare,
      validUntil: DateTime.now().add(validity),
      status: TicketStatus.active,
      transportType: transportType,
      purchasedAt: DateTime.now(),
    );

    final client = SupabaseService.instance.clientOrNull;
    if (client != null) {
      try {
        await client.from('tickets').insert(ticket.toJson());
      } catch (e) {
        AppLogger.w('purchaseTicket insert failed: $e');
      }
    }

    final tickets = _readCache(userId)..insert(0, ticket);
    await _writeCache(userId, tickets);
    return ticket;
  }

  Future<void> cancelTicket({
    required String userId,
    required String ticketId,
  }) async {
    final client = SupabaseService.instance.clientOrNull;
    if (client != null) {
      try {
        await client.from('tickets').update({
          'status': TicketStatus.cancelled.name,
        }).eq('id', ticketId);
      } catch (e) {
        AppLogger.w('cancelTicket failed: $e');
      }
    }
    final tickets = _readCache(userId)
        .map((t) => t.id == ticketId
            ? Ticket(
                id: t.id,
                userId: t.userId,
                routeId: t.routeId,
                routeName: t.routeName,
                origin: t.origin,
                destination: t.destination,
                qrCode: t.qrCode,
                fare: t.fare,
                validUntil: t.validUntil,
                status: TicketStatus.cancelled,
                transportType: t.transportType,
                purchasedAt: t.purchasedAt,
              )
            : t)
        .toList();
    await _writeCache(userId, tickets);
  }

  // ---- Hive cache -----------------------------------------------------------

  List<Ticket> _readCache(String userId) {
    final raw =
        LocalStorageService.instance.tickets.get('user_$userId') as List?;
    if (raw == null) return [];
    return raw
        .whereType<Map>()
        .map((m) => Ticket.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  Future<void> _writeCache(String userId, List<Ticket> tickets) async {
    await LocalStorageService.instance.tickets.put(
      'user_$userId',
      tickets.map((t) => t.toJson()).toList(),
    );
  }
}

class FavoritesRepository {
  FavoritesRepository._();
  static final FavoritesRepository instance = FavoritesRepository._();

  final _uuid = const Uuid();

  List<FavoriteRoute> getAll(String userId) {
    final raw = LocalStorageService.instance.favorites.get('user_$userId')
        as List?;
    if (raw == null) return [];
    return raw
        .whereType<Map>()
        .map((m) => FavoriteRoute.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  Future<void> add({
    required String userId,
    required String origin,
    required String destination,
    String? label,
  }) async {
    final list = getAll(userId);
    if (list.any((f) =>
        f.origin.toLowerCase() == origin.toLowerCase() &&
        f.destination.toLowerCase() == destination.toLowerCase())) {
      return;
    }
    final fav = FavoriteRoute(
      id: _uuid.v4(),
      userId: userId,
      origin: origin,
      destination: destination,
      label: label,
      createdAt: DateTime.now(),
    );
    list.insert(0, fav);
    await LocalStorageService.instance.favorites.put(
      'user_$userId',
      list.map((f) => f.toJson()).toList(),
    );

    final client = SupabaseService.instance.clientOrNull;
    if (client != null) {
      try {
        await client.from('favorite_routes').insert(fav.toJson());
      } catch (e) {
        AppLogger.w('Favorite insert failed: $e');
      }
    }
  }

  Future<void> remove({
    required String userId,
    required String favoriteId,
  }) async {
    final list = getAll(userId)..removeWhere((f) => f.id == favoriteId);
    await LocalStorageService.instance.favorites.put(
      'user_$userId',
      list.map((f) => f.toJson()).toList(),
    );
    final client = SupabaseService.instance.clientOrNull;
    if (client != null) {
      try {
        await client.from('favorite_routes').delete().eq('id', favoriteId);
      } catch (e) {
        AppLogger.w('Favorite remove failed: $e');
      }
    }
  }
}

class RatingsRepository {
  RatingsRepository._();
  static final RatingsRepository instance = RatingsRepository._();

  final _uuid = const Uuid();

  Future<void> submit(Rating rating) async {
    final client = SupabaseService.instance.clientOrNull;
    if (client != null) {
      try {
        await client.from('ratings').insert(rating.toJson());
        return;
      } catch (e) {
        AppLogger.w('Rating insert failed: $e');
      }
    }
    // demo: persist into Hive under settings
    final list = (LocalStorageService.instance.settings.get('ratings') as List?) ??
        [];
    list.add(rating.toJson());
    await LocalStorageService.instance.settings.put('ratings', list);
  }

  Rating buildRating({
    required String userId,
    required String vehicleId,
    required double overall,
    required double punctuality,
    required double cleanliness,
    required double safety,
    double? driverBehavior,
    String? reviewText,
  }) {
    return Rating(
      id: _uuid.v4(),
      userId: userId,
      vehicleId: vehicleId,
      overall: overall,
      punctuality: punctuality,
      cleanliness: cleanliness,
      safety: safety,
      driverBehavior: driverBehavior,
      reviewText: reviewText,
      createdAt: DateTime.now(),
    );
  }

  /// Award loyalty points after submitting a rating.
  int pointsForRating() => AppConstants.pointsPerRating;
}
