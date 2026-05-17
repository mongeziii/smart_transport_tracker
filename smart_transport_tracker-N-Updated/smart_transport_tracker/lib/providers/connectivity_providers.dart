import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/connectivity_service.dart';

/// Raw connectivity updates from the OS.
final connectivityResultsProvider =
    StreamProvider<List<ConnectivityResult>>((ref) {
  return Connectivity().onConnectivityChanged;
});

/// App connectivity snapshot for banners and offline UI.
class AppConnectivity {
  const AppConnectivity({required this.isOffline});

  final bool isOffline;
}

/// Whether the device appears to have a network path (optimistic until first event).
final deviceOnlineProvider = Provider<bool>((ref) {
  final async = ref.watch(connectivityResultsProvider);
  return async.when(
    data: (results) {
      ConnectivityService.instance.applyConnectivity(results);
      return ConnectivityService.instance.isOnline;
    },
    loading: () => ConnectivityService.instance.isOnline,
    error: (_, __) => ConnectivityService.instance.isOnline,
  );
});

/// Connectivity state used by demo/offline banners (`isOffline` when no network).
final connectivityProvider = Provider<AppConnectivity>((ref) {
  final online = ref.watch(deviceOnlineProvider);
  return AppConnectivity(isOffline: !online);
});
