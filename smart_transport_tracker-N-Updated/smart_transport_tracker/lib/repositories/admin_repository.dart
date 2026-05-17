import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/app_logger.dart';
import '../models/transport_models.dart';
import '../models/vehicle.dart';
import '../services/local_storage_service.dart';
import '../services/supabase_service.dart';

/// Row shown on the admin tickets tab (ticket + purchaser profile).
class AdminTicketRow {
  const AdminTicketRow({
    required this.ticket,
    this.userEmail,
    this.userFullName,
  });

  final Ticket ticket;
  final String? userEmail;
  final String? userFullName;

  String get userDisplay =>
      (userEmail?.trim().isNotEmpty == true)
          ? userEmail!
          : (userFullName?.trim().isNotEmpty == true)
              ? userFullName!
              : ticket.userId;

  factory AdminTicketRow.fromJson(Map<String, dynamic> json) {
    final users = json['users'];
    String? email;
    String? name;
    if (users is Map) {
      email = users['email'] as String?;
      name = users['full_name'] as String?;
    }
    return AdminTicketRow(
      ticket: Ticket.fromJson(json),
      userEmail: email,
      userFullName: name,
    );
  }
}

/// Ridership aggregate row for reports.
class RidershipRow {
  const RidershipRow({
    required this.transportType,
    required this.fare,
    required this.purchasedAt,
    required this.status,
  });

  final String transportType;
  final double fare;
  final DateTime? purchasedAt;
  final String status;

  factory RidershipRow.fromJson(Map<String, dynamic> json) {
    return RidershipRow(
      transportType: json['transport_type'] as String? ?? 'taxi',
      fare: (json['fare'] as num?)?.toDouble() ?? 0,
      purchasedAt: json['purchased_at'] != null
          ? DateTime.tryParse(json['purchased_at'].toString())
          : null,
      status: json['status'] as String? ?? 'active',
    );
  }
}

/// Server-backed queries for the operator dashboard. Call sites must
/// enforce `AppUser.isAdmin` in routing; RLS is the second line
/// of defense on Supabase.
class AdminRepository {
  AdminRepository._();
  static final AdminRepository instance = AdminRepository._();

  SupabaseClient? get _client => SupabaseService.instance.clientOrNull;

  static Vehicle _vehicleFromRow(Map<String, dynamic> json) {
    final routes = json['routes'];
    String? routeName = json['route_name'] as String?;
    if (routes is Map && routes['name'] != null) {
      routeName = routes['name'].toString();
    }
    return Vehicle.fromJson({
      ...json,
      if (routeName != null) 'route_name': routeName,
    });
  }

  /// Fleet tab — live vehicles with route names.
  Future<List<Vehicle>> fetchVehicles({int limit = 200}) async {
    final client = _client;
    if (client == null) return [];
    try {
      final res = await client
          .from('vehicles')
          .select('*, routes(name)')
          .order('updated_at', ascending: false)
          .limit(limit);
      return (res as List)
          .map((e) => _vehicleFromRow(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      AppLogger.w('AdminRepository.fetchVehicles: $e');
      return [];
    }
  }

  Future<List<AdminTicketRow>> fetchAllTickets({int limit = 500}) async {
    final client = _client;
    if (client == null) return [];
    try {
      final res = await client
          .from('tickets')
          .select('*, users(full_name, email)')
          .order('purchased_at', ascending: false)
          .limit(limit);
      return (res as List)
          .map((e) =>
              AdminTicketRow.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      AppLogger.w('AdminRepository.fetchAllTickets: $e');
      return [];
    }
  }

  /// Sum of `loyalty_points` across profiles (not a redemption ledger).
  Future<int> fetchTotalLoyaltyPointsOutstanding() async {
    final client = _client;
    if (client == null) return 0;
    try {
      final res = await client.from('users').select('loyalty_points');
      var sum = 0;
      for (final row in res as List) {
        final m = Map<String, dynamic>.from(row as Map);
        sum += (m['loyalty_points'] as int?) ?? 0;
      }
      return sum;
    } catch (e) {
      AppLogger.w('AdminRepository.fetchTotalLoyaltyPointsOutstanding: $e');
      return 0;
    }
  }

  Future<List<TransportAlert>> fetchAlerts({int limit = 200}) async {
    final client = _client;
    if (client == null) return [];
    try {
      final res = await client
          .from('alerts')
          .select('*, routes(name)')
          .order('created_at', ascending: false)
          .limit(limit);
      return (res as List).map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        final routes = m['routes'];
        final alert = TransportAlert.fromJson(m);
        if (routes is Map && routes['name'] != null) {
          final routeName = routes['name'].toString();
          return TransportAlert(
            id: alert.id,
            title: alert.title,
            message: alert.routeId != null
                ? '${alert.message}\nRoute: $routeName'
                : alert.message,
            severity: alert.severity,
            routeId: alert.routeId,
            createdAt: alert.createdAt,
            acknowledgedAt: alert.acknowledgedAt,
            flagged: alert.flagged,
          );
        }
        return alert;
      }).toList();
    } catch (e) {
      AppLogger.w('AdminRepository.fetchAlerts: $e');
      return [];
    }
  }

  /// @deprecated Use [fetchAlerts].
  Future<List<TransportAlert>> fetchAllAlerts({int limit = 200}) =>
      fetchAlerts(limit: limit);

  Future<void> acknowledgeAlert(String alertId) async {
    final client = _client;
    if (client == null) return;
    try {
      await client.from('alerts').update({
        'acknowledged_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', alertId);
    } catch (e) {
      AppLogger.w('AdminRepository.acknowledgeAlert: $e');
      rethrow;
    }
  }

  Future<void> setAlertFlagged(String alertId, bool flagged) async {
    final client = _client;
    if (client == null) return;
    try {
      await client
          .from('alerts')
          .update({'flagged': flagged}).eq('id', alertId);
    } catch (e) {
      AppLogger.w('AdminRepository.setAlertFlagged: $e');
      rethrow;
    }
  }

  /// Reports tab — ticket rows for charts and exports.
  Future<List<RidershipRow>> fetchRidership({int limit = 1000}) async {
    final client = _client;
    if (client == null) return [];
    try {
      final res = await client
          .from('tickets')
          .select('transport_type, fare, purchased_at, status')
          .order('purchased_at', ascending: false)
          .limit(limit);
      return (res as List)
          .map((e) =>
              RidershipRow.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      AppLogger.w('AdminRepository.fetchRidership: $e');
      return [];
    }
  }

  /// Panic sessions started on this device (local audit trail).
  Future<List<Map<String, dynamic>>> fetchLocalSosLog() async {
    final raw =
        LocalStorageService.instance.settings.get(AppConstants.keyLocalSosLog);
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
  }
}
