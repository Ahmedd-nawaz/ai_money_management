import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'gemini_service.dart';

/// Voice input boundary so the Quick Add screen can be widget-tested
/// with a fake and so a denied/unavailable microphone degrades to
/// typing instead of an error wall.
abstract interface class VoiceInputService {
  /// Starts listening; [onWords] receives partial + final text.
  /// Returns false when speech recognition is unavailable or the
  /// microphone permission was denied.
  Future<bool> start({
    required void Function(String words, bool isFinal) onWords,
    void Function(String message)? onError,
  });

  Future<void> stop();
  bool get isListening;
}

class SpeechVoiceInputService implements VoiceInputService {
  SpeechVoiceInputService([SpeechToText? speech])
    : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;

  @override
  bool get isListening => _speech.isListening;

  @override
  Future<bool> start({
    required void Function(String words, bool isFinal) onWords,
    void Function(String message)? onError,
  }) async {
    if (!_initialized) {
      _initialized = await _speech.initialize(
        onError: (SpeechRecognitionError error) =>
            onError?.call(_friendlyError(error)),
      );
      if (!_initialized) return false;
    }
    // Prefer Urdu (Pakistan) so Roman/Urdu speech is recognized;
    // fall back to the device default locale when unavailable.
    String? localeId;
    try {
      final locales = await _speech.locales();
      for (final locale in locales) {
        final id = locale.localeId.replaceAll('-', '_').toLowerCase();
        if (id == 'ur_pk' || id.startsWith('ur_')) {
          localeId = locale.localeId;
          break;
        }
      }
    } catch (_) {
      localeId = null;
    }
    await _speech.listen(
      onResult: (result) => onWords(result.recognizedWords, result.finalResult),
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
      ),
    );
    return true;
  }

  @override
  Future<void> stop() => _speech.stop();

  String _friendlyError(SpeechRecognitionError error) {
    if (error.errorMsg.contains('permission')) {
      return 'Microphone permission was denied. You can type '
          'instead, or allow the microphone in system settings.';
    }
    return 'Voice input stopped (${error.errorMsg}). '
        'You can type instead.';
  }
}

/// Providers (overridable in tests with fakes).
final aiServiceProvider = Provider<AiService>((ref) => GeminiAiService());

final voiceInputProvider = Provider<VoiceInputService>(
  (ref) => SpeechVoiceInputService(),
);
