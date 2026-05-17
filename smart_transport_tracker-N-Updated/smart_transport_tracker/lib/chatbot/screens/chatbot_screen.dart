import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/chat_provider.dart';
import '../providers/voice_provider.dart';
import '../utils/chatbot_theme.dart';
import '../widgets/chat_composer.dart';
import '../widgets/chat_message_widget.dart';
import '../widgets/suggestion_chips_bar.dart';
import '../widgets/typing_indicator_widget.dart';

/// Full-screen AI chat surface. Manages scroll position and pipes
/// voice input back into the chat notifier.
class ChatbotScreen extends ConsumerStatefulWidget {
  const ChatbotScreen({super.key});

  @override
  ConsumerState<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends ConsumerState<ChatbotScreen> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    // Defer to next frame so the new message is laid out first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 200,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  void _send(String text) {
    ref.read(chatProvider.notifier).sendMessage(text);
    _scrollToBottom();
  }

  Future<void> _toggleMic() async {
    final voice = ref.read(voiceProvider.notifier);
    if (ref.read(voiceProvider).isListening) {
      await voice.stopListening();
      return;
    }
    await voice.startListening(_send);
  }

  Future<void> _confirmClear() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Clear chat?'),
        content: const Text(
            'This will delete the entire conversation, including remotely saved messages.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (result == true) {
      await ref.read(chatProvider.notifier).clearChat();
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(chatProvider);
    final voice = ref.watch(voiceProvider);

    // Auto-scroll whenever a new message lands.
    ref.listen(chatProvider, (prev, next) {
      if (prev?.messages.length != next.messages.length || next.isTyping) {
        _scrollToBottom();
      }
    });

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const _AppBarTitle(),
        actions: [
          IconButton(
            tooltip: 'Clear chat',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: chat.messages.isEmpty ? null : _confirmClear,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: chat.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      itemCount: chat.messages.length + (chat.isTyping ? 1 : 0),
                      itemBuilder: (_, i) {
                        if (i == chat.messages.length && chat.isTyping) {
                          return const TypingIndicatorWidget();
                        }
                        return ChatMessageWidget(message: chat.messages[i]);
                      },
                    ),
            ),
            if (chat.suggestions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: SuggestionChipsBar(
                  suggestions: chat.suggestions,
                  enabled: !chat.isTyping,
                  onSelected: _send,
                ),
              ),
            ChatComposer(
              onSend: _send,
              onMicTap: _toggleMic,
              isListening: voice.isListening,
              enabled: !chat.isTyping,
            ),
          ],
        ),
      ),
    );
  }
}

class _AppBarTitle extends StatelessWidget {
  const _AppBarTitle();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 36,
          width: 36,
          decoration: const BoxDecoration(
            gradient: ChatbotTheme.primaryGradient,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.auto_awesome_rounded,
            color: Colors.white,
            size: 18,
          ),
        ).animate(onPlay: (c) => c.repeat()).shimmer(
            duration: 3.seconds, color: Colors.white.withValues(alpha: 0.3)),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'AI Transport Assistant',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            Row(
              children: [
                Container(
                  height: 8,
                  width: 8,
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Online',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
