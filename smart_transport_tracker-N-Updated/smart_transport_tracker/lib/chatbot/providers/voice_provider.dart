import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/voice_service.dart';

class VoiceState {
  const VoiceState({
    this.isListening = false,
    this.lastTranscript = '',
  });

  final bool isListening;
  final String lastTranscript;

  VoiceState copyWith({bool? isListening, String? lastTranscript}) =>
      VoiceState(
        isListening: isListening ?? this.isListening,
        lastTranscript: lastTranscript ?? this.lastTranscript,
      );
}

class VoiceNotifier extends StateNotifier<VoiceState> {
  VoiceNotifier({ChatbotVoiceService? service})
      : _service = service ?? ChatbotVoiceService.instance,
        super(const VoiceState()) {
    _service.init();
  }

  final ChatbotVoiceService _service;

  Future<void> startListening(void Function(String) onText) async {
    state = state.copyWith(isListening: true, lastTranscript: '');
    await _service.startListening(onResult: (text) {
      state = state.copyWith(isListening: false, lastTranscript: text);
      onText(text);
    });
  }

  Future<void> stopListening() async {
    await _service.stopListening();
    state = state.copyWith(isListening: false);
  }

  Future<void> speak(String text) => _service.speak(text);
}

final voiceProvider =
    StateNotifierProvider<VoiceNotifier, VoiceState>((ref) => VoiceNotifier());
