import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/voice_service.dart';
import '../../theme/app_colors.dart';

class VoiceAssistantScreen extends ConsumerStatefulWidget {
  const VoiceAssistantScreen({super.key});

  @override
  ConsumerState<VoiceAssistantScreen> createState() =>
      _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState
    extends ConsumerState<VoiceAssistantScreen> {
  final _voice = VoiceAssistantService.instance;
  bool _listening = false;
  String _heard = '';
  String _reply = '';

  @override
  void initState() {
    super.initState();
    _voice.init();
  }

  Future<void> _toggleListen() async {
    if (_listening) {
      await _voice.stopListening();
      setState(() => _listening = false);
      return;
    }
    setState(() {
      _listening = true;
      _heard = '';
      _reply = '';
    });
    await _voice.startListening(onResult: (text) async {
      setState(() {
        _heard = text;
        _listening = false;
        _reply = _interpret(text);
      });
      await _voice.speak(_reply);
    });
  }

  String _interpret(String text) {
    final t = text.toLowerCase();
    if (t.contains('plan') || t.contains('route') || t.contains('to ')) {
      Future.microtask(() {
        if (mounted) context.push('/home/planner');
      });
      return 'Opening the route planner for you.';
    }
    if (t.contains('ticket') || t.contains('scan')) {
      Future.microtask(() {
        if (mounted) context.push('/home/scanner');
      });
      return 'Opening the QR scanner.';
    }
    if (t.contains('alert') || t.contains('news')) {
      Future.microtask(() {
        if (mounted) context.push('/home/alerts');
      });
      return 'Showing the latest alerts.';
    }
    if (t.contains('map') || t.contains('track') || t.contains('vehicle')) {
      Future.microtask(() {
        if (mounted) context.push('/home/tracking');
      });
      return 'Opening the live map.';
    }
    return "I'm not sure how to help yet, but try asking me to plan a route or open the live map.";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Voice assistant')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Text(
                _listening ? 'Listening…' : 'Tap to talk',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                _listening
                    ? 'Try: "Plan a route to Gateway Mall"'
                    : 'Hands-free help with routes, tickets and alerts.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 60),
              _MicButton(active: _listening, onTap: _toggleListen),
              const SizedBox(height: 60),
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
                ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2, end: 0),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MicButton extends StatelessWidget {
  const _MicButton({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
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
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.4),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(
              active ? Icons.mic_rounded : Icons.mic_none_rounded,
              size: 50,
              color: Colors.white,
            ),
          ),
        ],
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
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: fromUser
              ? AppColors.primary
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(18).copyWith(
            bottomRight:
                fromUser ? const Radius.circular(4) : const Radius.circular(18),
            bottomLeft:
                fromUser ? const Radius.circular(18) : const Radius.circular(4),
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
