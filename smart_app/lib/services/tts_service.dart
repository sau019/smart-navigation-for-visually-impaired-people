
import 'package:flutter_tts/flutter_tts.dart';

enum TtsState { playing, stopped }

class TtsService {
  late FlutterTts _flutterTts;
  TtsState _ttsState = TtsState.stopped;

  TtsService() {
    _flutterTts = FlutterTts();
    // Set a handler to update state when speaking completes
    _flutterTts.setCompletionHandler(() {
      _ttsState = TtsState.stopped;
    });
  }

  Future<void> speak(String text) async {
    if (text.isNotEmpty && _ttsState == TtsState.stopped) {
      _ttsState = TtsState.playing;
      await _flutterTts.speak(text);
    }
  }

  Future<void> stop() async {
    await _flutterTts.stop();
    _ttsState = TtsState.stopped;
  }
}
