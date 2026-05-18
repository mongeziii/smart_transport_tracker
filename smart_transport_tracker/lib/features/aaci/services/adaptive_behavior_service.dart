import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_logger.dart';
import '../../../services/local_storage_service.dart';
import '../../../services/notification_service.dart';
import '../models/adaptive_mode.dart';

/// Translates an [AdaptiveMode] decision into concrete app-level
/// behavioral changes (persisted to Hive, notification on transitions).
///
/// Other services read [activeMode] to decide whether to suppress
/// animations, use aggressive caching, etc.
class AdaptiveBehaviorService {
  AdaptiveBehaviorService._();
  static final AdaptiveBehaviorService instance = AdaptiveBehaviorService._();

  AdaptiveMode _activeMode = AdaptiveMode.normal;

  AdaptiveMode get activeMode => _activeMode;
  bool get suppressAnimations => _activeMode.suppressAnimations;
  bool get cacheAggressively => _activeMode.cacheAggressively;

  /// Applies a new mode, persists it, and fires a notification on
  /// significant transitions (offline, lowPower).
  Future<void> applyMode(AdaptiveMode mode) async {
    if (mode == _activeMode) return;
    final previous = _activeMode;
    _activeMode = mode;

    await LocalStorageService.instance.write(
      AppConstants.boxSettings,
      AppConstants.keyAaciAdaptiveMode,
      mode.name,
    );

    AppLogger.i('AACI: mode ${previous.label} → ${mode.label}');

    if (mode == AdaptiveMode.offline) {
      await NotificationService.instance.showAaciAlert(
        title: 'Offline mode active',
        body: 'No internet connection. Showing cached route data.',
      );
    } else if (mode == AdaptiveMode.lowPower) {
      await NotificationService.instance.showAaciAlert(
        title: 'Battery Saver active',
        body: 'Animations and refresh rates have been reduced to save power.',
      );
    }
  }

  /// Restores persisted mode from Hive on app startup. Synchronous.
  AdaptiveMode restoreMode() {
    final raw = LocalStorageService.instance.read<String>(
      AppConstants.boxSettings,
      AppConstants.keyAaciAdaptiveMode,
    );
    _activeMode = AdaptiveMode.values.firstWhere(
      (m) => m.name == raw,
      orElse: () => AdaptiveMode.normal,
    );
    AppLogger.d('AACI: restored mode ${_activeMode.label}');
    return _activeMode;
  }
}
