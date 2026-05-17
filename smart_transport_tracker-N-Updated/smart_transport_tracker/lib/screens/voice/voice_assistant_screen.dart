import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/utils/geo_utils.dart';
import '../../models/vehicle.dart';
import '../../providers/app_providers.dart';
import '../../providers/data_providers.dart';
import '../../providers/voice_intent_providers.dart';
import '../../services/emergency_service.dart';
import '../../services/voice_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/sos_bottom_sheet.dart';
import '../../widgets/voice_command_overlay.dart';

class VoiceAssistantScreen extends ConsumerStatefulWidget {
  const VoiceAssistantScreen({super.key});

  @override
  ConsumerState<VoiceAssistantScreen> createState() =>
      _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends ConsumerState<VoiceAssistantScreen> {
  final _voice = VoiceAssistantService.instance;
  bool _listening = false;
  String _heard = '';
  String _reply = '';
  String? _statusHint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(settingsProvider).voiceAssistantEnabled) {
        unawaited(_voice.init());
      }
    });
  }

  Future<void> _toggleListen() async {
    final voiceOn = ref.read(settingsProvider).voiceAssistantEnabled;
    if (!voiceOn) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Turn on Voice assistant in Settings first.'),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Settings',
              onPressed: () => context.push('/home/settings'),
            ),
          ),
        );
      }
      return;
    }

    if (_listening) {
      await _voice.stopListening();
      if (mounted) setState(() => _listening = false);
      return;
    }

    await _checkAndListen();
  }

  Future<void> _checkAndListen() async {
    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      if (mounted) {
        setState(() {
          _listening = false;
          _statusHint =
              'Microphone permission required. '
              'Enable in phone Settings → Apps → '
              'Smart Transport → Permissions';
        });
      }
      return;
    }
    await _startListening();
  }

  Future<void> _startListening() async {
    setState(() {
      _listening = true;
      _heard = '';
      _reply = '';
      _statusHint = null;
    });

    await _voice.init();
    if (!_voice.available) {
      if (mounted) {
        setState(() {
          _listening = false;
          _statusHint = 'Microphone not available';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Speech recognition is not available. Check microphone permission in system settings.',
            ),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Settings',
              onPressed: openAppSettings,
            ),
          ),
        );
      }
      return;
    }

    await _voice.startListening(
      localeId: ref.read(settingsProvider).languageCode == 'zu'
          ? 'zu-ZA'
          : 'en-ZA',
      onResult: (text) {
        if (!mounted) return;
        final t = text.trim();
        if (t.isEmpty) {
          setState(() {
            _heard = '';
            _listening = false;
            _statusHint =
                'Tap the mic and speak clearly, e.g. '
                '"plan route" or "live map"';
          });
          return;
        }
        setState(() {
          _heard = t;
          _listening = false;
          _statusHint = null;
        });
        unawaited(_handleTranscript(t));
      },
    );
  }

  Future<void> _handleTranscript(String text) async {
    if (await _tryEmergencyVoice(text)) {
      if (mounted) {
        setState(() => _reply = 'Emergency action started.');
      }
      return;
    }
    final reply = await _interpret(text);
    if (!mounted) return;
    setState(() => _reply = reply);
    await _voice.speak(reply);
  }

  static const _emergencyPhrases = [
    'call police',
    'police',
    '10111',
    'call ambulance',
    'ambulance',
    '10177',
    'emergency',
    'help me',
    'sos',
    'i need help',
    'call for help',
    'netcare',
    'call netcare',
  ];

  Future<bool> _tryEmergencyVoice(String transcript) async {
    final t = transcript.toLowerCase();
    if (!_emergencyPhrases.any((p) => t.contains(p))) return false;

    if (!mounted) return true;
    final allow = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Emergency action'),
        content: Text(
          'You said: “${transcript.trim().isEmpty ? '…' : transcript.trim()}”.\n\n'
          'Continue only if you really need emergency services.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (allow != true) {
      await _voice.speak('Cancelled. Stay safe.');
      return true;
    }

    if (t.contains('police') || t.contains('10111')) {
      await _voice.speak('Calling SA Police now');
      await EmergencyService.instance.callNumber('10111');
      return true;
    }
    if (t.contains('netcare')) {
      await _voice.speak('Calling Netcare now');
      await EmergencyService.instance.callNumber('0829119');
      return true;
    }
    if (t.contains('ambulance') || t.contains('10177')) {
      await _voice.speak('Calling ambulance now');
      await EmergencyService.instance.callNumber('10177');
      return true;
    }

    await _voice.speak('Opening emergency options');
    if (mounted) {
      await showSosBottomSheet(context);
    }
    return true;
  }

  Future<String> _interpret(String text) async {
    final t = text.toLowerCase();

    if ((t.contains('next') &&
            (t.contains('booking') ||
                t.contains('ticket') ||
                t.contains('ride'))) ||
        t.contains('show my next booking')) {
      if (mounted) context.go('/home/history');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(ticketsScrollSignalProvider.notifier).state++;
      });
      presentVoiceUiOverlay(
        ref,
        'Next active booking',
        Icons.confirmation_number_rounded,
      );
      return 'Opened your bookings and moved to your next active trip.';
    }

    if (t.contains('highlight') &&
        (t.contains('favorite') ||
            t.contains('favourite') ||
            t.contains('favorites'))) {
      final favs = ref.read(favoritesProvider);
      if (favs.isEmpty) {
        return 'You have no favorite routes saved yet. Add one from the route planner.';
      }
      ref.read(selectedVehicleIdProvider.notifier).state = null;
      ref.read(selectedFavoriteIdProvider.notifier).state = favs.first.id;
      ref.read(voiceFavoritePulseProvider.notifier).state = true;
      if (mounted) context.go('/home/tracking');
      presentVoiceUiOverlay(ref, 'Favorites on map', Icons.star_rounded);
      Future<void>.delayed(const Duration(milliseconds: 2600), () {
        if (!mounted) return;
        ref.read(voiceFavoritePulseProvider.notifier).state = false;
      });
      return 'Highlighting your favorite routes on the map.';
    }

    if (t.contains('nearest') ||
        t.contains('closest vehicle') ||
        (t.contains('locate') && t.contains('vehicle'))) {
      final loc = ref.read(userLocationProvider).valueOrNull;
      final vehicles =
          ref.read(vehiclesStreamProvider).valueOrNull ?? const <Vehicle>[];
      if (loc == null || vehicles.isEmpty) {
        if (mounted) context.go('/home/tracking');
        presentVoiceUiOverlay(ref, 'Live map', Icons.map_rounded);
        return 'Opening the live map — waiting for location or vehicles.';
      }
      var best = vehicles.first;
      var bestD = GeoUtils.haversineMeters(
        loc.latitude,
        loc.longitude,
        best.latitude,
        best.longitude,
      );
      for (final v in vehicles.skip(1)) {
        final d = GeoUtils.haversineMeters(
          loc.latitude,
          loc.longitude,
          v.latitude,
          v.longitude,
        );
        if (d < bestD) {
          bestD = d;
          best = v;
        }
      }
      ref.read(selectedFavoriteIdProvider.notifier).state = null;
      ref.read(selectedVehicleIdProvider.notifier).state = best.id;
      if (mounted) context.go('/home/tracking');
      presentVoiceUiOverlay(ref, 'Nearest vehicle', Icons.near_me_rounded);
      return 'Located the nearest vehicle and opened the live map.';
    }

    if (t.contains('plan') || t.contains('route') || t.contains('to ')) {
      presentVoiceUiOverlay(ref, 'Route planner', Icons.alt_route_rounded);
      Future.microtask(() {
        if (mounted) context.push('/home/planner');
      });
      return 'Opening the route planner for you.';
    }
    if (t.contains('ticket') || t.contains('booking') || t.contains('history')) {
      presentVoiceUiOverlay(ref, 'Bookings', Icons.history_rounded);
      Future.microtask(() {
        if (mounted) context.go('/home/history');
      });
      return 'Opening your bookings.';
    }
    if (t.contains('alert') || t.contains('news')) {
      presentVoiceUiOverlay(
        ref,
        'Alerts',
        Icons.notifications_active_rounded,
      );
      Future.microtask(() {
        if (mounted) context.go('/home/alerts');
      });
      return 'Showing the latest alerts.';
    }
    if (t.contains('map') || t.contains('track') || t.contains('vehicle')) {
      presentVoiceUiOverlay(ref, 'Live map', Icons.map_rounded);
      Future.microtask(() {
        if (mounted) context.go('/home/tracking');
      });
      return 'Opening the live map.';
    }
    return "I'm not sure how to help yet, but try asking me to plan a route, "
        'open the live map, show your next booking, or highlight favorites.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final voiceOn = ref.watch(settingsProvider).voiceAssistantEnabled;

    return Scaffold(
      appBar: AppBar(title: const Text('Voice assistant')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: PremiumCard(
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 14),
            radius: 22,
            child: Column(
              children: [
                if (!voiceOn) ...[
                  Icon(Icons.mic_off_rounded,
                      size: 40, color: theme.colorScheme.outline),
                  const SizedBox(height: 12),
                  Text(
                    'Voice assistant is off',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Enable it under Settings → Voice assistant, then return here.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => context.push('/home/settings'),
                    icon: const Icon(Icons.settings_rounded, size: 20),
                    label: const Text('Open Settings'),
                  ),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),
                ],
                const SizedBox(height: 8),
                Text(
                  !voiceOn
                      ? 'Preview'
                      : (_listening
                          ? 'Listening…'
                          : (_statusHint ?? 'Tap to talk')),
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  !voiceOn
                      ? 'When enabled, you can say things like “show my next booking” or “open the live map”.'
                      : _statusHint ??
                          (_listening
                              ? 'Try: "Show my next booking" or "Highlight favorites"'
                              : 'Hands-free: planner, live map, bookings, alerts, nearest vehicle.'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (voiceOn &&
                    ref.watch(settingsProvider).languageCode == 'zu') ...[
                  const SizedBox(height: 10),
                  Text(
                    'isiZulu: try “vula imephu” (open the map) or “ngicela usizo” (I need help). '
                    'Listening uses zu-ZA when Zulu is selected in Settings.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (voiceOn) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        label: const Text('Next booking'),
                        onPressed: () => unawaited(
                          _handleTranscript('show my next booking'),
                        ),
                      ),
                      ActionChip(
                        label: const Text('Live map'),
                        onPressed: () =>
                            unawaited(_handleTranscript('open the live map')),
                      ),
                      ActionChip(
                        label: const Text('Planner'),
                        onPressed: () =>
                            unawaited(_handleTranscript('plan a route')),
                      ),
                      ActionChip(
                        label: const Text('Nearest vehicle'),
                        onPressed: () => unawaited(
                          _handleTranscript('nearest vehicle'),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 36),
                _MicButton(
                  active: _listening,
                  enabled: voiceOn,
                  onTap: () => unawaited(_toggleListen()),
                ),
                const SizedBox(height: 36),
                if (_heard.isNotEmpty)
                  _BubbleMessage(
                    text: _heard,
                    fromUser: true,
                  ).animate().fadeIn().slideY(begin: 0.2, end: 0),
                if (_reply.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _BubbleMessage(
                    text: _reply,
                    fromUser: false,
                  )
                      .animate()
                      .fadeIn(delay: 200.ms)
                      .slideY(begin: 0.2, end: 0),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MicButton extends StatelessWidget {
  const _MicButton({
    required this.active,
    required this.enabled,
    required this.onTap,
  });

  final bool active;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (active)
              Container(
                height: 180,
                width: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.15),
                ),
              )
                  .animate(onPlay: (c) => c.repeat())
                  .scale(
                      duration: 1200.ms,
                      begin: const Offset(0.85, 0.85),
                      end: const Offset(1.05, 1.05))
                  .then()
                  .scale(
                      duration: 1200.ms,
                      begin: const Offset(1.05, 1.05),
                      end: const Offset(0.85, 0.85)),
            Container(
              height: 120,
              width: 120,
              decoration: BoxDecoration(
                gradient: enabled
                    ? AppColors.cardGradient
                    : LinearGradient(
                        colors: [
                          AppColors.primary.withValues(alpha: 0.35),
                          AppColors.secondary.withValues(alpha: 0.35),
                        ],
                      ),
                shape: BoxShape.circle,
                boxShadow: enabled
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.4),
                          blurRadius: 24,
                          spreadRadius: 2,
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                active ? Icons.mic_rounded : Icons.mic_none_rounded,
                size: 50,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BubbleMessage extends StatelessWidget {
  const _BubbleMessage({required this.text, required this.fromUser});

  final String text;
  final bool fromUser;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: fromUser
              ? AppColors.primary
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(18).copyWith(
            bottomRight: fromUser
                ? const Radius.circular(4)
                : const Radius.circular(18),
            bottomLeft: fromUser
                ? const Radius.circular(18)
                : const Radius.circular(4),
          ),
        ),
        child: Text(
          text,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: fromUser ? Colors.white : null,
          ),
        ),
      ),
    );
  }
}
