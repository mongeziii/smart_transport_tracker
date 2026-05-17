import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../providers/connectivity_providers.dart';
import '../providers/data_providers.dart';
import '../routes/app_router.dart';
import '../services/emergency_service.dart';
import '../services/offline_sync_service.dart';
import 'sos_bottom_sheet.dart';
import 'voice_command_overlay.dart';

/// Keeps shake-to-SOS in sync with settings and a stable navigator context.
class ShakeSosHost extends ConsumerStatefulWidget {
  const ShakeSosHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ShakeSosHost> createState() => _ShakeSosHostState();
}

class _ShakeSosHostState extends ConsumerState<ShakeSosHost> {
  bool? _lastShake;

  void _onShake() {
    if (!ref.read(settingsProvider).shakeSosEnabled) return;
    final ctx = rootNavigatorKey.currentContext;
    if (ctx != null) {
      showSosBottomSheet(ctx);
    }
  }

  @override
  void dispose() {
    EmergencyService.instance.stopShakeDetection();
    super.dispose();
  }

  void _invalidateDataAfterConnectivityChange() {
    ref.invalidate(vehiclesStreamProvider);
    ref.invalidate(vehiclesProvider);
    ref.invalidate(stopsProvider);
    ref.invalidate(routesProvider);
    ref.invalidate(alertsProvider);
    ref.invalidate(userTicketsProvider);
    ref.invalidate(weatherProvider);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(deviceOnlineProvider, (previous, next) {
      if (previous == null || previous == next) return;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        if (next) {
          await OfflineSyncService.instance.flush();
        }
        _invalidateDataAfterConnectivityChange();
        if (next && previous == false) {
          final ctx = rootNavigatorKey.currentContext;
          if (ctx != null && ctx.mounted) {
            ScaffoldMessenger.of(ctx).showSnackBar(
              const SnackBar(
                content: Text('Back online — refreshing data.'),
                behavior: SnackBarBehavior.floating,
                duration: Duration(seconds: 2),
              ),
            );
          }
        }
      });
    });

    final shake = ref.watch(settingsProvider.select((s) => s.shakeSosEnabled));
    if (_lastShake != shake) {
      _lastShake = shake;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        EmergencyService.instance.startShakeDetection(
          enabled: shake,
          onPhoneShake: _onShake,
        );
      });
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        const Positioned(
          left: 16,
          right: 16,
          bottom: 96,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: VoiceCommandBubble(),
          ),
        ),
      ],
    );
  }
}
