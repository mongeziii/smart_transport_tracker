import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

/// Wraps `speech_to_text` (recognition) and `flutter_tts` (synthesis)
/// behind a single, mockable surface for the chatbot module.
class ChatbotVoiceService {
  ChatbotVoiceService._();
  static final ChatbotVoiceService instance = ChatbotVoiceService._();

  final stt.SpeechToText _stt = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _ready = false;
  bool _listening = false;

  bool get isListening => _listening;

  Future<void> init() async {
    if (_ready) return;
    try {
      _ready = await _stt.initialize(
        onError: (_) {},
        onStatus: (status) {
          _listening = status == 'listening';
        },
      );
      await _tts.setLanguage('en-ZA');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> startListening({
    required void Function(String text) onResult,
    Duration listenFor = const Duration(seconds: 15),
  }) async {
    if (!_ready) await init();
    if (!_ready || _listening) return;

    await _stt.listen(
      listenFor: listenFor,
      pauseFor: const Duration(seconds: 3),
      localeId: 'en_ZA',
      onResult: (result) {
        if (result.finalResult) {
          onResult(result.recognizedWords);
        }
      },
    );
    _listening = true;
  }

  Future<void> stopListening() async {
    if (!_listening) return;
    await _stt.stop();
    _listening = false;
  }

  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> stop() async {
    await _tts.stop();
    await stopListening();
  }
}
