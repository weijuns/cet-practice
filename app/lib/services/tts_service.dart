import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Thin wrapper around the platform text-to-speech engine.
///
/// Web uses the browser SpeechSynthesis API. Desktop and mobile use the
/// platform voice. All failures are swallowed: a missing voice or a browser
/// autoplay block should never break the quiz.
class TtsService {
  TtsService._();

  static final TtsService instance = TtsService._();

  final FlutterTts _tts = FlutterTts();
  bool _configured = false;

  Future<void> _configure() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
      if (!kIsWeb) {
        await _tts.awaitSpeakCompletion(true);
      }
    } catch (_) {
      // Keep going; speak() may still work with platform defaults.
    } finally {
      _configured = true;
    }
  }

  Future<void> speak(String text) async {
    final String value = text.trim();
    if (value.isEmpty) return;
    try {
      if (!_configured) await _configure();
      await _tts.stop();
      await _tts.speak(value);
    } catch (_) {
      // Autoplay restrictions and missing engines are non-fatal.
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore.
    }
  }
}
