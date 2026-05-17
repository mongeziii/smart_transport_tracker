import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/chat_message.dart';
import '../utils/chatbot_theme.dart';
import '../utils/formatters.dart';

/// A single rounded chat bubble. Renders differently for user vs.
/// assistant senders and animates in with a fade + slide.
class ChatMessageWidget extends StatelessWidget {
  const ChatMessageWidget({
    super.key,
    required this.message,
  });

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isUser ? 56 : 12,
        4,
        isUser ? 12 : 56,
        4,
      ),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isUser) ...[
                _AssistantAvatar(),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    gradient: isUser ? ChatbotTheme.primaryGradient : null,
                    color: isUser
                        ? null
                        : (dark
                            ? ChatbotTheme.assistantBubbleDark
                            : ChatbotTheme.assistantBubbleLight),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(ChatbotTheme.radiusMd),
                      topRight: const Radius.circular(ChatbotTheme.radiusMd),
                      bottomLeft: Radius.circular(
                          isUser ? ChatbotTheme.radiusMd : 4),
                      bottomRight: Radius.circular(
                          isUser ? 4 : ChatbotTheme.radiusMd),
                    ),
                    boxShadow: [
                      if (isUser)
                        BoxShadow(
                          color: ChatbotTheme.primary.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                    ],
                  ),
                  child: SelectableText(
                    message.text,
                    style: TextStyle(
                      color: isUser
                          ? Colors.white
                          : (dark ? Colors.white : Colors.black87),
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: EdgeInsets.only(left: isUser ? 0 : 40, right: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  ChatFormatters.messageStamp(message.createdAt),
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (!isUser && message.confidence != null) ...[
                  const SizedBox(width: 6),
                  _ConfidenceBadge(value: message.confidence!),
                ],
              ],
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 220.ms)
        .slideY(begin: 0.12, end: 0, curve: Curves.easeOut, duration: 220.ms);
  }
}

class _AssistantAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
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
    );
  }
}

class _ConfidenceBadge extends StatelessWidget {
  const _ConfidenceBadge({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final pct = (value * 100).round();
    final color = value >= 0.75
        ? Colors.green
        : value >= 0.5
            ? Colors.orange
            : Colors.redAccent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt_rounded, size: 11, color: color),
          const SizedBox(width: 2),
          Text(
            '$pct%',
            style: TextStyle(
                fontSize: 10, color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
