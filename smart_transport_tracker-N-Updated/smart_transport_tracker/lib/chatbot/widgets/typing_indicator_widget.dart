import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../utils/chatbot_theme.dart';

/// Three pulsing dots inside an assistant bubble — shown while the AI
/// engine is "thinking".
class TypingIndicatorWidget extends StatelessWidget {
  const TypingIndicatorWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 56, 6),
      child: Row(
        children: [
          Container(
            height: 30,
            width: 30,
            decoration: const BoxDecoration(
              gradient: ChatbotTheme.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 16,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: dark
                  ? ChatbotTheme.assistantBubbleDark
                  : ChatbotTheme.assistantBubbleLight,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(ChatbotTheme.radiusMd),
                topRight: Radius.circular(ChatbotTheme.radiusMd),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(ChatbotTheme.radiusMd),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Dot(delay: 0),
                const SizedBox(width: 4),
                _Dot(delay: 180),
                const SizedBox(width: 4),
                _Dot(delay: 360),
              ],
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 200.ms)
        .slideY(begin: 0.2, end: 0, curve: Curves.easeOut);
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.delay});

  final int delay;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 8,
      width: 8,
      decoration: BoxDecoration(
        color: ChatbotTheme.primary,
        shape: BoxShape.circle,
      ),
    )
        .animate(onPlay: (c) => c.repeat())
        .fadeIn(duration: 400.ms, delay: Duration(milliseconds: delay))
        .then()
        .fadeOut(duration: 400.ms);
  }
}
