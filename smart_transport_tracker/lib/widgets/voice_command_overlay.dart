import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/voice_ui_overlay_provider.dart';
import '../theme/app_colors.dart';

int _voiceOverlaySeq = 0;

/// Shows [voiceUiOverlayProvider] as a floating bubble above the bottom nav.
void presentVoiceUiOverlay(WidgetRef ref, String message, IconData icon) {
  final id = ++_voiceOverlaySeq;
  ref.read(voiceUiOverlayProvider.notifier).state =
      VoiceUiOverlay(message: message, icon: icon, id: id);
  Future<void>.delayed(const Duration(milliseconds: 2800), () {
    final cur = ref.read(voiceUiOverlayProvider);
    if (cur != null && cur.id == id) {
      ref.read(voiceUiOverlayProvider.notifier).state = null;
    }
  });
}

class VoiceCommandBubble extends ConsumerWidget {
  const VoiceCommandBubble({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overlay = ref.watch(voiceUiOverlayProvider);
    if (overlay == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    return Material(
      key: ValueKey('${overlay.id}_${overlay.message}'),
      elevation: 10,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(22),
      color: theme.colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(overlay.icon, color: AppColors.primary, size: 22),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                overlay.message,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 220.ms, curve: Curves.easeOut)
        .slideY(begin: 0.12, end: 0, duration: 280.ms, curve: Curves.easeOutCubic);
  }
}
