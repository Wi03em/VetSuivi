import 'package:speech_to_text/speech_to_text.dart';

class SpeechToTextService {
  final SpeechToText _speech = SpeechToText();

  bool _isInitialized = false;

  bool get isListening => _speech.isListening;

  /// Initialize the speech recognition engine.
  Future<bool> initialize({void Function(String)? onError}) async {
    if (_isInitialized) return true;

    _isInitialized = await _speech.initialize(
      onError: (error) {
        onError?.call(error.errorMsg);
      },
    );

    return _isInitialized;
  }

  /// Start listening and return recognized words.
  Future<void> startListening({
    required void Function(String) onResult,
    String? localeId,
    void Function(String)? onError,
  }) async {
    if (!_isInitialized) {
      final available = await initialize(onError: onError);

      if (!available) {
        onError?.call('Speech recognition is not available.');
        return;
      }
    }

    await _speech.listen(
      onResult: (result) {
        onResult(result.recognizedWords);
      },
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(minutes: 1),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        cancelOnError: false,
        listenMode: ListenMode.dictation,
      ),
    );
  }

  /// Stop listening.
  Future<void> stopListening() async {
    await _speech.stop();
  }

  /// Cancel listening.
  Future<void> cancelListening() async {
    await _speech.cancel();
  }
}
