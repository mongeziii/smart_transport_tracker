import '../core/constants/app_constants.dart';
import 'local_storage_service.dart';

/// Tracks when remote transport data was last refreshed successfully.
class DataFreshnessService {
  DataFreshnessService._();

  static Future<void> touch() {
    return LocalStorageService.instance.write(
      AppConstants.boxSettings,
      AppConstants.keyLastDataSyncIso,
      DateTime.now().toIso8601String(),
    );
  }

  static DateTime? lastSync() {
    final raw =
        LocalStorageService.instance.settings.get(AppConstants.keyLastDataSyncIso);
    if (raw is! String || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }
}
