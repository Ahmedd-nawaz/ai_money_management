import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../app/strings.dart';
import '../auth/auth_providers.dart';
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
      return tr(
        'Microphone permission was denied. You can type instead, or allow the microphone in system settings.',
      );
    }
    return trTemplate('Voice input stopped ({error}). You can type instead.', {
      'error': error.errorMsg,
    });
  }
}

/// Providers (overridable in tests with fakes).
/// Phase 17: full AI is signed-in only (server proxy verifies the
/// JWT). Guests get the on-device parser + sign-in prompt.
final aiServiceProvider = Provider<AiService>((ref) {
  final user = ref.watch(authUserProvider).value;
  return GeminiAiService(signedIn: user != null);
});

final voiceInputProvider = Provider<VoiceInputService>(
  (ref) => SpeechVoiceInputService(),
);
