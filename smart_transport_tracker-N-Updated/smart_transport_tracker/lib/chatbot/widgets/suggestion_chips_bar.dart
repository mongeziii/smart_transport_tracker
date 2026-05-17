import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../utils/chatbot_theme.dart';

/// Horizontally-scrolling row of suggestion chips. Tapping any chip
/// emits its label to [onSelected].
class SuggestionChipsBar extends StatelessWidget {
  const SuggestionChipsBar({
    super.key,
    required this.suggestions,
    required this.onSelected,
    this.enabled = true,
  });

  final List<String> suggestions;
  final ValueChanged<String> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (suggestions.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: suggestions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final label = suggestions[i];
          return InkWell(
            onTap: enabled ? () => onSelected(label) : null,
            borderRadius: BorderRadius.circular(ChatbotTheme.radiusLg),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
              decoration: BoxDecoration(
                color: Theme.of(context).chipTheme.backgroundColor,
                borderRadius: BorderRadius.circular(ChatbotTheme.radiusLg),
                border: Border.all(
                  color: Theme.of(context).dividerColor,
                  width: 1,
                ),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          )
              .animate(delay: Duration(milliseconds: i * 50))
              .fadeIn(duration: 250.ms)
              .slideX(begin: 0.2, end: 0);
        },
      ),
    );
  }
}
