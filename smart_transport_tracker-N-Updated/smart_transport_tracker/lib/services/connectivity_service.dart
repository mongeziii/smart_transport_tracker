import 'package:connectivity_plus/connectivity_plus.dart';

import '../core/utils/app_logger.dart';

/// Tracks device connectivity for offline-first data paths.
///
/// [applyConnectivity] is invoked from [deviceOnlineProvider] so repository
/// code and this service stay aligned with the same stream the UI uses.
class ConnectivityService {
  ConnectivityService._();
  static final ConnectivityService instance = ConnectivityService._();

  final Connectivity _connectivity = Connectivity();
  bool _online = true;

  /// Latest known state: `false` when there is no usable network path.
  bool get isOnline => _online;

  static bool _listOnline(List<ConnectivityResult> results) =>
      !results.contains(ConnectivityResult.none);

  /// Sync from OS connectivity results (e.g. [connectivity_plus] stream).
  void applyConnectivity(List<ConnectivityResult> results) {
    final next = _listOnline(results);
    if (_online != next) {
      AppLogger.i('Connectivity: online=$next');
    }
    _online = next;
  }

  Future<void> init() async {
    try {
      final initial = await _connectivity.checkConnectivity();
      applyConnectivity(initial);
      AppLogger.i('Connectivity: initial online=$_online');
    } catch (e, st) {
      AppLogger.w('Connectivity init failed; assuming online: $e');
      AppLogger.d(st);
      _online = true;
    }
  }
}
