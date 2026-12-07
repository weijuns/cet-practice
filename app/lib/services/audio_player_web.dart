import 'dart:js_interop';

import 'package:web/web.dart' as web;

web.HTMLAudioElement? _audio;

/// Plays a pronunciation MP3 from a URL through an HTMLAudioElement.
///
/// Returns false when the browser blocks playback or the URL cannot be
/// loaded, so the caller can decide how to handle it.
Future<bool> playAudio(String url) async {
  try {
    final web.HTMLAudioElement audio = _audio ??= web.HTMLAudioElement();
    audio.pause();
    audio.src = url;
    audio.volume = 1.0;
    await audio.play().toDart;
    return true;
  } catch (_) {
    return false;
  }
}

Future<void> stopAudio() async {
  _audio?.pause();
}
