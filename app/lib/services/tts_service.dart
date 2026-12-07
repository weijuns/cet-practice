import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'audio_player.dart';

/// Plays the bundled pronunciation for a word.
///
/// On web the MP3 is played directly; if the browser blocks playback or the
/// asset is missing, it falls back to the platform text-to-speech engine.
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

  Future<void> speak(String text, {String audio = ''}) async {
    final String value = text.trim();
    if (value.isEmpty) return;

    if (audio.isNotEmpty) {
      final bool played = await playAudio(audio);
      if (played) return;
      // On web the browser voice is the robotic fallback the bundled audio is
      // meant to replace; stay silent instead and let the next tap retry.
      if (kIsWeb) return;
    }

    try {
      if (!_configured) await _configure();
      await _tts.stop();
      await _tts.speak(value);
    } catch (_) {
      // Autoplay restrictions and missing engines are non-fatal.
    }
  }

  Future<void> stop() async {
    await stopAudio();
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore.
    }
  }
}
