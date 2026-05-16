import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Short-lived toast-style overlay after a voice command (any tab).
class VoiceUiOverlay {
  const VoiceUiOverlay({
    required this.message,
    required this.icon,
    required this.id,
  });

  final String message;
  final IconData icon;

  /// Dismiss timer only clears the overlay if [id] still matches (avoids races).
  final int id;
}

final voiceUiOverlayProvider = StateProvider<VoiceUiOverlay?>((ref) => null);
