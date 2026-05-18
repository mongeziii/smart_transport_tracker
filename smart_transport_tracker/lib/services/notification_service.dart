import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/utils/app_logger.dart';

/// Local notifications wrapper. Push (FCM) is wired in from the
/// app entry point; this service is for in-app + scheduled alerts.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iOS = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _plugin.initialize(
        const InitializationSettings(android: android, iOS: iOS),
      );
      _ready = true;
    } catch (e, st) {
      AppLogger.e('Notifications init failed', e, st);
    }
  }

  Future<void> showAaciAlert({
    required String title,
    required String body,
    int id = 9000,
  }) async {
    if (!_ready) await init();
    try {
      await _plugin.show(
        id,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'aaci_insights',
            'AACI Insights',
            channelDescription: 'Proactive commute intelligence alerts.',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    } catch (e, st) {
      AppLogger.e('AACI notification failed', e, st);
    }
  }

  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_ready) await init();
    try {
      await _plugin.show(
        id,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'transport_alerts',
            'Transport alerts',
            channelDescription: 'Alerts about routes, delays and tickets.',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    } catch (e, st) {
      AppLogger.e('Notification show failed', e, st);
    }
  }
}
