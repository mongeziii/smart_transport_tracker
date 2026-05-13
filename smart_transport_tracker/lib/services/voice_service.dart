import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../core/utils/app_logger.dart';

/// Wraps `flutter_tts` and `speech_to_text` so screens only need
/// to call `start`, `stop` and `speak`.
class VoiceAssistantService {
  VoiceAssistantService._();
  static final VoiceAssistantService instance = VoiceAssistantService._();

  final FlutterTts _tts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _sttReady = false;

  Future<void> init() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.setPitch(1.0);
      _sttReady = await _speech.initialize(
        onStatus: (s) => AppLogger.d('STT status: $s'),
        onError: (e) => AppLogger.w('STT error: $e'),
      );
    } catch (e, st) {
      AppLogger.e('Voice init failed', e, st);
    }
  }

  Future<void> speak(String text) async {
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      AppLogger.w('TTS speak failed: $e');
    }
  }

  Future<void> stopSpeaking() => _tts.stop();

  bool get available => _sttReady;
  bool get isListening => _speech.isListening;

  Future<void> startListening({
    required void Function(String text) onResult,
  }) async {
    if (!_sttReady) await init();
    if (!_sttReady) return;
    await _speech.listen(
      onResult: (r) {
        if (r.finalResult) onResult(r.recognizedWords);
      },
      listenFor: const Duration(seconds: 15),
      pauseFor: const Duration(seconds: 3),
      partialResults: false,
    );
  }

  Future<void> stopListening() => _speech.stop();
}
