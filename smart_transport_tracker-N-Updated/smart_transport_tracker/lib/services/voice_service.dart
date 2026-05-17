import 'dart:async';

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../core/utils/app_logger.dart';

/// Wraps `flutter_tts` and `speech_to_text` so screens only need
/// to call `init`, `startListening`, `stop`, and `speak`.
///
/// Listens with partial results and completes the session when either a
/// [SpeechRecognitionResult.finalResult] arrives, the engine reports
/// `notListening` / `done`, or the native [listen] future completes. This
/// avoids the UI stuck on "Listening" on many Android builds (and emulators)
/// where finals never arrive with `partialResults: false`.
class VoiceAssistantService {
  VoiceAssistantService._();
  static final VoiceAssistantService instance = VoiceAssistantService._();

  final FlutterTts _tts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _sttReady = false;
  Future<void>? _initFuture;

  /// One-shot listener for the active [listen] session.
  void Function(String text)? _sessionOnResult;
  bool _sessionDelivered = false;
  bool _sessionCancelled = false;
  String _sessionLastWords = '';
  DateTime? _listenStartedAt;

  /// Single-flight: concurrent [init] / [startListening] must not call
  /// `SpeechToText.initialize` twice (platform: "Only one initialize at a time").
  Future<void> init() async {
    if (_sttReady) return;
    if (_initFuture != null) {
      await _initFuture;
      return;
    }
    _initFuture = _initImpl();
    try {
      await _initFuture;
    } finally {
      _initFuture = null;
    }
  }

  Future<bool> _ensureVoicePermissions() async {
    if (kIsWeb) return true;
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) {
      AppLogger.w('Microphone permission denied for voice assistant');
      return false;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final speech = await Permission.speech.request();
      if (!speech.isGranted) {
        AppLogger.w('Speech recognition permission denied on iOS');
        return false;
      }
    }
    return true;
  }

  void _deliverSession(String text) {
    if (_sessionCancelled || _sessionDelivered || _sessionOnResult == null) {
      return;
    }
    _sessionDelivered = true;
    final cb = _sessionOnResult!;
    _sessionOnResult = null;
    cb(text);
  }

  void _handleSttStatus(String status) {
    AppLogger.d('STT status: $status');
    final s = status.toLowerCase();
    if (s.contains('notlistening') || s == 'done') {
      final started = _listenStartedAt;
      if (started != null &&
          DateTime.now().difference(started) <
              const Duration(milliseconds: 900)) {
        return;
      }
      _deliverSession(_sessionLastWords.trim());
    }
  }

  Future<void> _initImpl() async {
    try {
      final ok = await _ensureVoicePermissions();
      if (!ok) {
        _sttReady = false;
        return;
      }
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      _sttReady = await _speech.initialize(
        onStatus: _handleSttStatus,
        onError: (e) {
          AppLogger.w('STT error: $e');
          if (!_sessionCancelled && _sessionOnResult != null) {
            final started = _listenStartedAt;
            if (started != null &&
                DateTime.now().difference(started) <
                    const Duration(milliseconds: 900)) {
              return;
            }
            _deliverSession(_sessionLastWords.trim());
          }
        },
        debugLogging: true,
      );
    } catch (e, st) {
      AppLogger.e('Voice init failed', e, st);
      _sttReady = false;
    }
  }

  /// Picks the first installed locale from [candidates], or null for platform default.
  Future<String?> resolveLocaleWithFallback(List<String> candidates) async {
    try {
      final locales = await _speech.locales();
      final ids = locales.map((l) => l.localeId).toSet();
      for (final c in candidates) {
        if (c.isNotEmpty && ids.contains(c)) return c;
      }
      AppLogger.w('STT: none of $candidates installed — using platform default');
    } catch (e) {
      AppLogger.w('STT locales lookup failed: $e');
    }
    return null;
  }

  /// If [localeId] is set but missing on the device, fall back to platform default.
  Future<String?> _resolveLocale(String? localeId) async {
    if (localeId == null || localeId.isEmpty) return null;
    return resolveLocaleWithFallback([localeId, 'en-ZA', 'en-US']);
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
    String? localeId,
  }) async {
    if (!_sttReady) await init();
    if (!_sttReady) return;

    _sessionCancelled = false;
    _sessionDelivered = false;
    _sessionLastWords = '';
    _sessionOnResult = onResult;
    _listenStartedAt = DateTime.now();

    final preferred = localeId ?? '';
    final useLocale = preferred.isNotEmpty
        ? await resolveLocaleWithFallback(
            preferred == 'zu'
                ? ['zu-ZA', 'en-ZA', 'en-US']
                : [preferred, 'en-ZA', 'en-US'],
          )
        : await resolveLocaleWithFallback(['en-ZA', 'en-US']);

    try {
      await _speech
          .listen(
            onResult: (r) {
              _sessionLastWords = r.recognizedWords;
              if (r.recognizedWords.trim().isNotEmpty) {
                _listenStartedAt = null;
              }
              if (r.finalResult) {
                _deliverSession(r.recognizedWords.trim());
              }
            },
            listenFor: const Duration(seconds: 30),
            pauseFor: const Duration(seconds: 5),
            localeId: useLocale,
            listenOptions: stt.SpeechListenOptions(
              partialResults: true,
              cancelOnError: false,
              listenMode: stt.ListenMode.confirmation,
            ),
          )
          .timeout(const Duration(seconds: 35));
    } on TimeoutException {
      AppLogger.w('STT listen timed out — stopping');
      try {
        await _speech.stop();
      } catch (_) {}
    } catch (e, st) {
      AppLogger.e('STT listen failed', e, st);
      if (!_sessionDelivered) {
        _deliverSession(_sessionLastWords.trim());
      }
    } finally {
      if (!_sessionCancelled && !_sessionDelivered) {
        final started = _listenStartedAt;
        if (started != null &&
            DateTime.now().difference(started) <
                const Duration(milliseconds: 900)) {
          return;
        }
        _deliverSession(_sessionLastWords.trim());
      }
    }
  }

  Future<void> stopListening() async {
    _sessionCancelled = true;
    _sessionOnResult = null;
    _sessionDelivered = true;
    try {
      await _speech.stop();
    } catch (e) {
      AppLogger.w('STT stop: $e');
    }
  }
}
