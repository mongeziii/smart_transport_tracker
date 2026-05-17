import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../utils/chatbot_theme.dart';

/// Animated microphone button. Pulses while listening, otherwise sits
/// quietly. Pure widget — owns no state.
class VoiceButtonWidget extends StatelessWidget {
  const VoiceButtonWidget({
    super.key,
    required this.isListening,
    required this.onTap,
    this.size = 48,
  });

  final bool isListening;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final button = GestureDetector(
      onTap: onTap,
      child: Container(
        height: size,
        width: size,
        decoration: BoxDecoration(
          gradient: isListening
              ? ChatbotTheme.accentGradient
              : ChatbotTheme.primaryGradient,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: (isListening
                      ? ChatbotTheme.accent
                      : ChatbotTheme.primary)
                  .withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
          color: Colors.white,
          size: size * 0.5,
        ),
      ),
    );

    if (!isListening) return button;

    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          height: size * 1.6,
          width: size * 1.6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ChatbotTheme.accent.withValues(alpha: 0.16),
          ),
        )
            .animate(onPlay: (c) => c.repeat())
            .scale(
              begin: const Offset(0.85, 0.85),
              end: const Offset(1.15, 1.15),
              duration: 900.ms,
              curve: Curves.easeInOut,
            )
            .then()
            .scale(
              begin: const Offset(1.15, 1.15),
              end: const Offset(0.85, 0.85),
              duration: 900.ms,
              curve: Curves.easeInOut,
            ),
        button,
      ],
    );
  }
}
