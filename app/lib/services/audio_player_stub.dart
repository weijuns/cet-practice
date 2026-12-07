/// Non-web platforms fall back to the system text-to-speech voice until a
/// native audio player is added.
Future<bool> playAudio(String url) async => false;

Future<void> stopAudio() async {}
