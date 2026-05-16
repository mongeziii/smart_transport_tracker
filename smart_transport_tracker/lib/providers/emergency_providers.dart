import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../services/emergency_service.dart';

/// Bridges [EmergencyService.panicNotify] into Riverpod so any screen can
/// `ref.watch(panicActiveProvider)` without leaking [ChangeNotifier] listeners.
class PanicModeBridge extends ChangeNotifier {
  PanicModeBridge() {
    EmergencyService.instance.panicNotify.addListener(_forward);
  }

  void _forward() => notifyListeners();

  bool get active => EmergencyService.instance.panicNotify.active;

  @override
  void dispose() {
    EmergencyService.instance.panicNotify.removeListener(_forward);
    super.dispose();
  }
}

final panicModeBridgeProvider =
    ChangeNotifierProvider<PanicModeBridge>((ref) {
  final bridge = PanicModeBridge();
  ref.onDispose(bridge.dispose);
  return bridge;
});

/// Whether live panic (periodic location SMS) is running.
final panicActiveProvider = Provider<bool>(
  (ref) => ref.watch(panicModeBridgeProvider).active,
);

/// Latest shared location while panic is active; idle stream may not emit.
final panicLocationStreamProvider = StreamProvider<LatLng?>(
  (ref) => EmergencyService.instance.panicLocationStream,
);
