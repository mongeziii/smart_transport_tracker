import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/transport_models.dart';
import '../models/vehicle.dart';
import '../repositories/admin_repository.dart';
import '../services/supabase_service.dart';
import 'app_providers.dart';

/// Fleet board for admins (Supabase with route names).
final adminFleetProvider =
    FutureProvider.autoDispose<List<Vehicle>>((ref) async {
  if (ref.watch(currentUserProvider)?.isAdmin != true) return const [];
  return AdminRepository.instance.fetchVehicles();
});

/// Live ticket board for admins (Supabase Realtime when available).
final adminTicketsStreamProvider =
    StreamProvider.autoDispose<List<AdminTicketRow>>((ref) async* {
  final user = ref.watch(currentUserProvider);
  if (!(user?.isAdmin ?? false)) {
    yield const [];
    return;
  }
  final admin = user!;

  final client = SupabaseService.instance.clientOrNull;

  Future<List<AdminTicketRow>> load() =>
      AdminRepository.instance.fetchAllTickets();

  if (client == null) {
    yield await load();
    return;
  }

  final controller = StreamController<List<AdminTicketRow>>();

  Future<void> emit() async {
    final list = await load();
    if (!controller.isClosed) controller.add(list);
  }

  await emit();

  RealtimeChannel? channel;
  try {
    channel = client.channel('admin_tickets_${admin.id}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'tickets',
        callback: (_) => unawaited(emit()),
      )
      ..subscribe();
  } catch (_) {
    await emit();
  }

  ref.onDispose(() async {
    try {
      if (channel != null) await client.removeChannel(channel);
    } catch (_) {}
    await controller.close();
  });

  yield* controller.stream;
});

/// Live alerts for operators (includes acknowledge / flag fields).
final adminAlertsStreamProvider =
    StreamProvider.autoDispose<List<TransportAlert>>((ref) async* {
  final user = ref.watch(currentUserProvider);
  if (!(user?.isAdmin ?? false)) {
    yield const [];
    return;
  }
  final admin = user!;

  final client = SupabaseService.instance.clientOrNull;

  Future<List<TransportAlert>> load() =>
      AdminRepository.instance.fetchAlerts();

  if (client == null) {
    yield await load();
    return;
  }

  final controller = StreamController<List<TransportAlert>>();

  Future<void> emit() async {
    final list = await load();
    if (!controller.isClosed) controller.add(list);
  }

  await emit();

  RealtimeChannel? channel;
  try {
    channel = client.channel('admin_alerts_${admin.id}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'alerts',
        callback: (_) => unawaited(emit()),
      )
      ..subscribe();
  } catch (_) {
    await emit();
  }

  ref.onDispose(() async {
    try {
      if (channel != null) await client.removeChannel(channel);
    } catch (_) {}
    await controller.close();
  });

  yield* controller.stream;
});

/// Ridership rows for reports charts.
final adminRidershipProvider =
    FutureProvider.autoDispose<List<RidershipRow>>((ref) async {
  if (ref.watch(currentUserProvider)?.isAdmin != true) return const [];
  return AdminRepository.instance.fetchRidership();
});

/// Sum of user loyalty balances (not a redemption ledger).
final adminLoyaltyOutstandingProvider =
    FutureProvider.autoDispose<int>((ref) async {
  if (ref.watch(currentUserProvider)?.isAdmin != true) return 0;
  return AdminRepository.instance.fetchTotalLoyaltyPointsOutstanding();
});

final adminLocalSosLogProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  if (ref.watch(currentUserProvider)?.isAdmin != true) return const [];
  return AdminRepository.instance.fetchLocalSosLog();
});
