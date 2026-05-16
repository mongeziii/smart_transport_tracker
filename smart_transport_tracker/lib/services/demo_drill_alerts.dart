import '../core/constants/app_constants.dart';
import '../models/transport_models.dart';
import 'local_storage_service.dart';

/// Optional training alerts merged into the normal alerts feed.
class DemoDrillAlerts {
  DemoDrillAlerts._();

  static bool enabled() {
    return LocalStorageService.instance.settings.get(AppConstants.keyDemoIncidentDrill) ==
        true;
  }

  static List<TransportAlert> samples() {
    final now = DateTime.now();
    return [
      TransportAlert(
        id: 'drill_training_info',
        title: 'Planned route maintenance',
        message:
            'Short delays possible on affected corridors until 18:00. Allow extra travel time.',
        severity: AlertSeverity.info,
        createdAt: now,
      ),
      TransportAlert(
        id: 'drill_training_danger',
        title: 'Severe weather advisory',
        message:
            'Heavy rain reported along some routes. Check the live map for caution corridors.',
        severity: AlertSeverity.danger,
        createdAt: now.subtract(const Duration(minutes: 2)),
      ),
    ];
  }

  static List<TransportAlert> merge(List<TransportAlert> remote) {
    if (!enabled()) return remote;
    return [...samples(), ...remote];
  }
}
