import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/emergency_providers.dart';
import '../services/emergency_service.dart';
import '../theme/app_colors.dart';

/// Compact SOS / panic chip for app bars and headers.
class SosPanicToolbarChip extends ConsumerWidget {
  const SosPanicToolbarChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(panicActiveProvider);
    if (!active) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: AppColors.danger.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emergency_share_rounded,
                  size: 16, color: AppColors.danger),
              const SizedBox(width: 6),
              Text(
                'SOS LIVE',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-width banner with stop control (e.g. Alerts tab).
class SosPanicBanner extends ConsumerWidget {
  const SosPanicBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(panicActiveProvider);
    if (!active) return const SizedBox.shrink();
    final locAsync = ref.watch(panicLocationStreamProvider);
    final loc = locAsync.valueOrNull ??
        EmergencyService.instance.lastPanicLocation;
    final locLabel = loc != null
        ? '${loc.latitude.toStringAsFixed(4)}, ${loc.longitude.toStringAsFixed(4)}'
        : 'Waiting for GPS…';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Material(
        color: const Color(0xFF6A1010),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: Colors.white, size: 26),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Emergency location sharing active',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Last fix: $locLabel · SMS every 2 min',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: EmergencyService.instance.stopPanicMode,
                child: const Text(
                  'Stop',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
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

/// Small header badge for Home (next to actions).
class SosPanicHeaderDot extends ConsumerWidget {
  const SosPanicHeaderDot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(panicActiveProvider);
    if (!active) return const SizedBox.shrink();
    return Tooltip(
      message: 'SOS location sharing is active',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        margin: const EdgeInsets.only(right: 4),
        decoration: BoxDecoration(
          color: AppColors.danger,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: AppColors.danger.withValues(alpha: 0.45),
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emergency, color: Colors.white, size: 14),
            const SizedBox(width: 4),
            Text(
              'SOS',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Map overlay: shows last panic coordinates when sharing is on.
class SosPanicMapOverlay extends ConsumerWidget {
  const SosPanicMapOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(panicActiveProvider);
    if (!active) return const SizedBox.shrink();
    final locAsync = ref.watch(panicLocationStreamProvider);
    final loc = locAsync.valueOrNull ??
        EmergencyService.instance.lastPanicLocation;
    return Positioned(
      top: 52,
      left: 16,
      right: 16,
      child: IgnorePointer(
        child: _PanicMapInfoPill(
          text: loc == null
              ? 'SOS sharing — waiting for location… Use the SOS button to stop.'
              : 'SOS LIVE · ${loc.latitude.toStringAsFixed(4)}, ${loc.longitude.toStringAsFixed(4)}. Map stays interactive — stop from SOS.',
        ),
      ),
    );
  }
}

class _PanicMapInfoPill extends StatelessWidget {
  const _PanicMapInfoPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xCC6A1010),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            const Icon(Icons.location_searching_rounded,
                color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
