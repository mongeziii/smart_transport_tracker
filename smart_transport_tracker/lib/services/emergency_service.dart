import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shake/shake.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/env_config.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/app_logger.dart';
import '../models/emergency_contact.dart';
import 'local_storage_service.dart';

/// Notifies listeners when panic mode (periodic location SMS) is on/off.
class PanicModeNotify extends ChangeNotifier {
  bool _active = false;

  bool get active => _active;

  void setActive(bool value) {
    if (_active == value) return;
    _active = value;
    notifyListeners();
  }
}

class _QueuedLocationSms {
  const _QueuedLocationSms({
    required this.phone,
    required this.lat,
    required this.lng,
  });

  final String phone;
  final double lat;
  final double lng;
}

/// SA / eThekwini emergency lines and SOS actions (call, SMS, panic, shake).
class EmergencyService {
  EmergencyService._() {
    panicNotify.addListener(_broadcastPanicStreams);
    _panicActiveStreamController.add(false);
    _panicLocationStreamController.add(null);
  }

  static final EmergencyService instance = EmergencyService._();

  static const List<EmergencyContact> defaultServices = [
    EmergencyContact(
      name: 'SA Police',
      phone: '10111',
      type: 'service',
      icon: 'police',
    ),
    EmergencyContact(
      name: 'Ambulance',
      phone: '10177',
      type: 'service',
      icon: 'ambulance',
    ),
    EmergencyContact(
      name: 'Netcare 911',
      phone: '0829119',
      type: 'service',
      icon: 'hospital',
      displayPhone: '082 911 9',
    ),
    EmergencyContact(
      name: 'Fire & Rescue',
      phone: '10177',
      type: 'service',
      icon: 'fire',
    ),
    EmergencyContact(
      name: 'eThekwini Emergency',
      phone: '0800203030',
      type: 'service',
      icon: 'city',
      displayPhone: '0800 203 030',
    ),
  ];

  final PanicModeNotify panicNotify = PanicModeNotify();

  final StreamController<bool> _panicActiveStreamController =
      StreamController<bool>.broadcast();
  final StreamController<LatLng?> _panicLocationStreamController =
      StreamController<LatLng?>.broadcast();

  ShakeDetector? _shakeDetector;
  Timer? _panicTimer;
  StreamSubscription<LatLng>? _panicLocationSub;
  LatLng? _lastPanicLocation;
  final List<_QueuedLocationSms> _smsQueue = [];

  /// Fires whenever panic mode toggles (including initial listeners).
  Stream<bool> get panicActiveStream => _panicActiveStreamController.stream;

  /// Location updates while panic is active; [null] when panic stops.
  Stream<LatLng?> get panicLocationStream => _panicLocationStreamController.stream;

  LatLng? get lastPanicLocation =>
      panicNotify.active ? _lastPanicLocation : null;

  void _broadcastPanicStreams() {
    final a = panicNotify.active;
    if (!_panicActiveStreamController.isClosed) {
      _panicActiveStreamController.add(a);
    }
    if (!a && !_panicLocationStreamController.isClosed) {
      _panicLocationStreamController.add(null);
    }
  }

  Future<bool> _ensureCallPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return true;
    }
    final s = await Permission.phone.request();
    return s.isGranted || s.isLimited;
  }

  Future<bool> _ensureSmsPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return true;
    }
    final s = await Permission.sms.request();
    return s.isGranted || s.isLimited;
  }

  Future<void> callNumber(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (digits.isEmpty) return;
    await _ensureCallPermission();
    final uri = Uri(scheme: 'tel', path: digits);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        AppLogger.w('Cannot launch dialer (offline or unsupported). Queued.');
        _queueCallReminder(digits);
      }
    } catch (e, st) {
      AppLogger.w('callNumber failed: $e');
      AppLogger.d(st);
      _queueCallReminder(digits);
    }
  }

  void _queueCallReminder(String digits) {
    AppLogger.i('Demo/offline: call to $digits not launched — try again online.');
  }

  Future<void> sendLocationSMS({
    required String phone,
    required double lat,
    required double lng,
  }) async {
    final digits = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (digits.isEmpty) return;

    if (EnvConfig.isDemoMode) {
      AppLogger.i(
        'Demo mode: skipped real SMS to $digits at $lat,$lng (UI still updates).',
      );
      return;
    }

    await _ensureSmsPermission();
    final body =
        'EMERGENCY ALERT from Smart Transport Tracker!\n'
        'I need help. My location:\n'
        'https://maps.google.com/?q=$lat,$lng\n'
        'Sent automatically.';
    final uri = Uri.parse(
      'sms:$digits?body=${Uri.encodeComponent(body)}',
    );
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _enqueueSms(phone: digits, lat: lat, lng: lng);
      }
    } catch (e, st) {
      AppLogger.w('sendLocationSMS failed: $e');
      AppLogger.d(st);
      _enqueueSms(phone: digits, lat: lat, lng: lng);
    }
  }

  void _enqueueSms({
    required String phone,
    required double lat,
    required double lng,
  }) {
    _smsQueue.add(_QueuedLocationSms(phone: phone, lat: lat, lng: lng));
    AppLogger.w(
      'SMS queued for $phone (${_smsQueue.length} pending) — will retry on next panic tick.',
    );
  }

  Future<void> _flushSmsQueue() async {
    if (_smsQueue.isEmpty) return;
    final copy = List<_QueuedLocationSms>.from(_smsQueue);
    _smsQueue.clear();
    for (final item in copy) {
      await sendLocationSMS(
        phone: item.phone,
        lat: item.lat,
        lng: item.lng,
      );
    }
  }

  /// Sends location SMS every 2 minutes until [stopPanicMode].
  ///
  /// [sendImmediateLocationSms]: when `false`, skips the first SMS (e.g. SOS
  /// long-press already sent one) and only runs periodic sends.
  void startPanicMode({
    required String contactPhone,
    required Stream<LatLng> locationStream,
    required void Function() onTick,
    bool sendImmediateLocationSms = true,
  }) {
    stopPanicMode();
    panicNotify.setActive(true);
    unawaited(_appendLocalSosLog('panic_mode'));

    _panicLocationSub = locationStream.listen((loc) {
      _lastPanicLocation = loc;
      if (panicNotify.active && !_panicLocationStreamController.isClosed) {
        _panicLocationStreamController.add(loc);
      }
    });

    Future<void> tick() async {
      onTick();
      await _flushSmsQueue();
      final loc = _lastPanicLocation;
      if (loc == null) return;
      await sendLocationSMS(
        phone: contactPhone,
        lat: loc.latitude,
        lng: loc.longitude,
      );
    }

    if (sendImmediateLocationSms) {
      unawaited(tick());
    }
    _panicTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      unawaited(tick());
    });
  }

  void stopPanicMode() {
    _panicTimer?.cancel();
    _panicTimer = null;
    _panicLocationSub?.cancel();
    _panicLocationSub = null;
    _lastPanicLocation = null;
    panicNotify.setActive(false);
  }

  /// Starts listening for shakes. [enabled] should follow settings.
  void startShakeDetection({
    required bool enabled,
    required void Function() onPhoneShake,
  }) {
    _shakeDetector?.stopListening();
    _shakeDetector = null;
    if (!enabled) return;
    if (kIsWeb) return;

    _shakeDetector = ShakeDetector.autoStart(
      onPhoneShake: (_) => onPhoneShake(),
      shakeThresholdGravity: 3.0,
      shakeSlopTimeMS: 500,
      shakeCountResetTime: 3000,
      minimumShakeCount: 3,
    );
  }

  void stopShakeDetection() {
    _shakeDetector?.stopListening();
    _shakeDetector = null;
  }

  Future<void> _appendLocalSosLog(String source) async {
    try {
      final box = LocalStorageService.instance.settings;
      final raw = box.get(AppConstants.keyLocalSosLog);
      final list = <Map<String, dynamic>>[];
      if (raw is List) {
        for (final e in raw.whereType<Map>()) {
          list.add(Map<String, dynamic>.from(e));
        }
      }
      list.insert(0, {
        'at': DateTime.now().toUtc().toIso8601String(),
        'source': source,
      });
      if (list.length > 40) {
        list.removeRange(40, list.length);
      }
      await box.put(AppConstants.keyLocalSosLog, list);
    } catch (e, st) {
      AppLogger.w('_appendLocalSosLog failed: $e');
      AppLogger.d(st);
    }
  }
}
