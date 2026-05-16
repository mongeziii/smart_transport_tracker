import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../providers/data_providers.dart';
import '../services/emergency_service.dart';
import '../services/location_service.dart';
import 'sos_bottom_sheet.dart';

/// Floating SOS control: short tap opens the sheet; 3s hold calls contact + SMS + delayed dial.
class SosButton extends ConsumerStatefulWidget {
  const SosButton({super.key});

  @override
  ConsumerState<SosButton> createState() => _SosButtonState();
}

class _SosButtonState extends ConsumerState<SosButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  Timer? _holdTicker;
  int _holdElapsedMs = 0;
  bool _holdTriggered = false;

  static const _holdTargetMs = 3000;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _holdTicker?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  void _cancelHold() {
    _holdTicker?.cancel();
    _holdTicker = null;
    if (_holdElapsedMs > 0 && !_holdTriggered) {
      setState(() => _holdElapsedMs = 0);
    } else {
      _holdElapsedMs = 0;
    }
  }

  void _onTapDown(TapDownDetails _) {
    _holdTriggered = false;
    _holdTicker?.cancel();
    _holdElapsedMs = 0;
    _holdTicker = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted) return;
      setState(() {
        _holdElapsedMs += 50;
      });
      if (_holdElapsedMs >= _holdTargetMs) {
        _holdTicker?.cancel();
        _holdTicker = null;
        _holdTriggered = true;
        _holdElapsedMs = 0;
        unawaited(_onLongPressComplete());
      }
    });
  }

  void _onTapUp(TapUpDetails _) {
    _cancelHold();
  }

  void _onTapCancel() {
    _cancelHold();
  }

  Future<void> _onLongPressComplete() async {
    final settings = ref.read(settingsProvider);
    final phone = settings.emergencyContactPhone.trim();
    final name = settings.emergencyContactName.trim();
    if (phone.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Add a personal emergency contact in Profile first.'),
          ),
        );
      }
      return;
    }

    final loc = await ref.read(currentLocationProvider.future);
    if (!mounted) return;

    await EmergencyService.instance.sendLocationSMS(
      phone: phone,
      lat: loc.latitude,
      lng: loc.longitude,
    );
    if (!mounted) return;

    final stream = LocationService.instance.watchPosition();
    EmergencyService.instance.startPanicMode(
      contactPhone: phone,
      locationStream: stream,
      onTick: () {},
      sendImmediateLocationSms: false,
    );

    final displayName = name.isEmpty ? 'your contact' : name;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _SosCallingOverlay(displayName: displayName),
    );

    if (!mounted) return;
    if (result == true) {
      EmergencyService.instance.stopPanicMode();
      return;
    }
    await EmergencyService.instance.callNumber(phone);
  }

  void _onShortTap() {
    if (_holdTriggered) return;
    showSosBottomSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_holdElapsedMs / _holdTargetMs).clamp(0.0, 1.0);

    return Semantics(
      button: true,
      label: 'SOS emergency',
      child: GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        onTap: _onShortTap,
        child: SizedBox(
          width: 72,
          height: 72,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (_holdElapsedMs > 0)
                SizedBox(
                  width: 72,
                  height: 72,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 4,
                    color: Colors.white,
                    backgroundColor: Colors.white24,
                  ),
                ),
              ScaleTransition(
                scale: Tween<double>(begin: 0.94, end: 1.06).animate(
                  CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
                ),
                child: Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD32F2F),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x66000000),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Text(
                    'SOS',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SosCallingOverlay extends StatefulWidget {
  const _SosCallingOverlay({required this.displayName});

  final String displayName;

  @override
  State<_SosCallingOverlay> createState() => _SosCallingOverlayState();
}

class _SosCallingOverlayState extends State<_SosCallingOverlay> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 5), () {
      if (mounted) Navigator.of(context).pop(false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: const Color(0xFF6A1010),
        title: const Icon(Icons.phone_in_talk, color: Colors.white, size: 48),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Calling ${widget.displayName}…',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'The call will start in 5 seconds. Tap cancel if this was a mistake.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _timer?.cancel();
              Navigator.of(context).pop(true);
            },
            child: const Text('Cancel', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
