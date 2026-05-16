import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:uuid/uuid.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/app_logger.dart';
import '../models/transport_models.dart';
import '../services/demo_data_service.dart';
import '../services/data_freshness_service.dart';
import '../services/local_storage_service.dart';
import '../services/offline_sync_service.dart';
import '../services/supabase_service.dart';

class TicketsRepository {
  TicketsRepository._();
  static final TicketsRepository instance = TicketsRepository._();

  final _uuid = const Uuid();

  static bool forceDemoSeedEnabled() =>
      LocalStorageService.instance.settings.get(AppConstants.keyForceDemoSeed) ==
      true;

  static bool _shouldSeedDemoData() =>
      forceDemoSeedEnabled() || SupabaseService.instance.clientOrNull == null;

  Future<List<Ticket>> _ensureDemoTicketsIfNeeded(String userId) async {
    final cached = _readCache(userId);
    if (cached.isNotEmpty) return cached;

    final demo = DemoDataService.instance.ticketsForUser(userId);
    if (demo.isEmpty) return cached;
    await _writeCache(userId, demo);
    return demo;
  }

  /// Writes sample tickets and favorites for [userId] (Settings → demo seed).
  Future<void> seedDemoDataForUser(String userId) async {
    final tickets = DemoDataService.instance.ticketsForUser(userId);
    await _writeCache(userId, tickets);
    final favs = DemoDataService.instance.favoritesForUser(userId);
    await LocalStorageService.instance.favorites.put(
      'user_$userId',
      favs.map((f) => f.toJson()).toList(),
    );
    AppLogger.i('Demo seed written for user $userId');
  }

  sb.SupabaseClient? _authenticatedClientFor(String userId) {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) return null;
    final session = client.auth.currentSession;
    if (session == null) return null;
    if (session.user.id != userId) {
      AppLogger.w(
        'Skipping user-owned Supabase write: session user does not match payload user_id.',
      );
      return null;
    }
    return client;
  }

  Future<List<Ticket>> fetchUserTickets(String userId) async {
    final cached = _readCache(userId);
    final client = _authenticatedClientFor(userId);

    if (client != null) {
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
        unawaited(DataFreshnessService.touch());
        if (remote.isNotEmpty) return remote;
        if (forceDemoSeedEnabled()) {
          return _ensureDemoTicketsIfNeeded(userId);
        }
        return remote;
      } catch (e) {
        AppLogger.w('fetchUserTickets failed: $e');
        if (cached.isNotEmpty) return cached;
      }
    }

    if (cached.isNotEmpty) return cached;
    if (_shouldSeedDemoData()) {
      return _ensureDemoTicketsIfNeeded(userId);
    }
    return cached;
  }

  Future<Ticket?> getTicketById(String userId, String ticketId) async {
    final tid = ticketId.trim();
    if (tid.isEmpty) return null;

    for (final t in _readCache(userId)) {
      if (t.id == tid) return t;
    }

    final client = _authenticatedClientFor(userId);
    if (client == null) {
      final demo = await _ensureDemoTicketsIfNeeded(userId);
      for (final t in demo) {
        if (t.id == tid) return t;
      }
      return null;
    }
    try {
      final result = await client
          .from('tickets')
          .select()
          .eq('id', tid)
          .eq('user_id', userId)
          .maybeSingle();
      if (result == null) return null;
      return Ticket.fromJson(Map<String, dynamic>.from(result as Map));
    } catch (e) {
      AppLogger.w('getTicketById failed: $e');
      for (final t in _readCache(userId)) {
        if (t.id == tid) return t;
      }
      return null;
    }
  }

  Future<Ticket?> getTicketByBookingReference(String ref) async {
    final trimmed = ref.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();

    Ticket? fromHive() {
      final box = LocalStorageService.instance.tickets;
      for (final k in box.keys) {
        if (k is! String || !k.startsWith('user_')) continue;
        final raw = box.get(k) as List?;
        if (raw == null) continue;
        for (final m in raw.whereType<Map>()) {
          final t = Ticket.fromJson(Map<String, dynamic>.from(m));
          if (t.bookingReference.trim().toLowerCase() == lower) return t;
        }
      }
      return null;
    }

    final client = SupabaseService.instance.clientOrNull;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null) {
      return fromHive();
    }
    final authed = _authenticatedClientFor(uid);
    if (authed == null) {
      return fromHive();
    }
    try {
      final result = await authed
          .from('tickets')
          .select()
          .eq('booking_reference', trimmed)
          .eq('user_id', uid)
          .maybeSingle();
      if (result == null) return fromHive();
      return Ticket.fromJson(Map<String, dynamic>.from(result as Map));
    } catch (e) {
      AppLogger.w('getTicketByBookingReference failed: $e');
      return fromHive();
    }
  }

  Future<Ticket> purchaseTicket({
    required String userId,
    required String routeName,
    required String origin,
    required String destination,
    required double fare,
    required String transportType,
    required String paymentMethod,
    String? routeId,
    Duration validity = const Duration(hours: 4),
  }) async {
    final id = _uuid.v4();
    final bookingRef =
        id.replaceAll('-', '').substring(0, 8).toUpperCase();
    final ticket = Ticket(
      id: id,
      userId: userId,
      routeId: routeId,
      routeName: routeName,
      origin: origin,
      destination: destination,
      fare: fare,
      validUntil: DateTime.now().add(validity),
      status: TicketStatus.active,
      transportType: transportType,
      purchasedAt: DateTime.now(),
      paymentMethod: paymentMethod,
      bookingReference: bookingRef,
    );

    final client = _authenticatedClientFor(userId);
    if (client != null) {
      try {
        await client.from('tickets').insert(ticket.toJson());
      } catch (e) {
        AppLogger.w('purchaseTicket insert failed: $e');
        await OfflineSyncService.instance.enqueueTicketInsert(ticket);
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
    final client = _authenticatedClientFor(userId);
    if (client != null) {
      try {
        await client.from('tickets').update({
          'status': TicketStatus.cancelled.name,
        }).eq('id', ticketId).eq('user_id', userId);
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
                fare: t.fare,
                validUntil: t.validUntil,
                status: TicketStatus.cancelled,
                transportType: t.transportType,
                purchasedAt: t.purchasedAt,
                paymentMethod: t.paymentMethod,
                bookingReference: t.bookingReference,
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
    final list = raw
        .whereType<Map>()
        .map((m) => FavoriteRoute.fromJson(Map<String, dynamic>.from(m)))
        .toList();

    if (list.isEmpty && TicketsRepository._shouldSeedDemoData()) {
      final demo = DemoDataService.instance.favoritesForUser(userId);
      if (demo.isNotEmpty) {
        // Best-effort persistence; UI doesn't depend on it.
        LocalStorageService.instance.favorites.put(
          'user_$userId',
          demo.map((f) => f.toJson()).toList(),
        );
      }
      return demo;
    }
    return list;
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

    final client = TicketsRepository.instance._authenticatedClientFor(userId);
    if (client != null) {
      try {
        await client.from('favorite_routes').insert(fav.toJson());
      } catch (e) {
        AppLogger.w('Favorite insert failed: $e');
        await OfflineSyncService.instance.enqueueFavoriteInsert(fav);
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
        await client
            .from('favorite_routes')
            .delete()
            .eq('id', favoriteId)
            .eq('user_id', userId);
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
    final client =
        TicketsRepository.instance._authenticatedClientFor(rating.userId);
    if (client != null) {
      try {
        await client.from('ratings').insert(rating.toJson());
        return;
      } catch (e) {
        AppLogger.w('Rating insert failed: $e');
      }
    }
    // demo: persist into Hive under settings
    final list =
        (LocalStorageService.instance.settings.get('ratings') as List?) ?? [];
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
