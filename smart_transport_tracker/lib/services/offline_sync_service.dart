import '../config/env_config.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/app_logger.dart';
import '../models/transport_models.dart';
import 'connectivity_service.dart';
import 'local_storage_service.dart';
import 'supabase_service.dart';

/// Persists lightweight Supabase retry payloads while offline or when writes fail.
class OfflineSyncService {
  OfflineSyncService._();
  static final OfflineSyncService instance = OfflineSyncService._();

  List<Map<String, dynamic>> _readQueue() {
    final raw =
        LocalStorageService.instance.settings.get(AppConstants.keyOfflineSyncQueue);
    if (raw is! List) return [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> _writeQueue(List<Map<String, dynamic>> items) async {
    await LocalStorageService.instance.settings.put(
      AppConstants.keyOfflineSyncQueue,
      items,
    );
  }

  Future<void> enqueueFavoriteInsert(FavoriteRoute fav) async {
    if (EnvConfig.isDemoMode) return;
    final q = _readQueue()
      ..add({
        'op': 'favorite_insert',
        'payload': fav.toJson(),
      });
    await _writeQueue(q);
    AppLogger.i('Queued favorite sync (${q.length} pending).');
  }

  Future<void> enqueueTicketInsert(Ticket ticket) async {
    if (EnvConfig.isDemoMode) return;
    final q = _readQueue()
      ..add({
        'op': 'ticket_insert',
        'payload': ticket.toJson(),
      });
    await _writeQueue(q);
    AppLogger.i('Queued ticket sync (${q.length} pending).');
  }

  /// Replay queued writes when Supabase is available. Safe to call often.
  Future<void> flush() async {
    if (!ConnectivityService.instance.isOnline) return;
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) return;

    var q = _readQueue();
    if (q.isEmpty) return;

    final remaining = <Map<String, dynamic>>[];
    for (final item in q) {
      final op = item['op'] as String?;
      final payload = item['payload'];
      if (op == null || payload is! Map) continue;
      final map = Map<String, dynamic>.from(payload);
      try {
        switch (op) {
          case 'favorite_insert':
            await client.from('favorite_routes').insert(map);
            break;
          case 'ticket_insert':
            await client.from('tickets').insert(map);
            break;
          default:
            remaining.add(item);
        }
      } catch (e) {
        AppLogger.w('Offline flush failed for $op: $e');
        remaining.add(item);
      }
    }
    await _writeQueue(remaining);
    if (remaining.isEmpty) {
      AppLogger.i('Offline sync queue cleared.');
    }
  }
}
