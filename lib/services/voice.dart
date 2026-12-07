import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

enum VoiceError { noPermission, notAvailable, notUnderstood, noInternet }

// Speech to text on the phone itself. The voice is never saved.
// shortcut: no cloud fallback yet, it needs a paid Google account (Gate B).
class Voice {
  final _speech = SpeechToText();
  void Function(VoiceError error)? _onError;

  Future<void> listen({
    required bool english,
    required void Function(String words, bool done) onWords,
    required void Function(VoiceError error) onError,
    void Function(double level)? onLevel,
  }) async {
    _onError = onError;
    final ready =
        _speech.isAvailable ||
        await _speech.initialize(
          onError: (error) => _onError?.call(_voiceError(error.errorMsg)),
        );
    if (!ready) {
      onError(
        await _speech.hasPermission
            ? VoiceError.notAvailable
            : VoiceError.noPermission,
      );
      return;
    }
    await _speech.listen(
      onResult: (result) => onWords(result.recognizedWords, result.finalResult),
      onSoundLevelChange: onLevel,
      listenOptions: SpeechListenOptions(
        localeId: english ? 'en_US' : 'ur_PK',
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 4),
        cancelOnError: true,
      ),
    );
  }

  Future<void> stop() => _speech.stop();

  Future<void> cancel() => _speech.cancel();
}

VoiceError _voiceError(String code) {
  return switch (code) {
    'error_network' ||
    'error_network_timeout' ||
    'error_server' ||
    'error_server_disconnected' => VoiceError.noInternet,
    'error_permission' ||
    'error_insufficient_permissions' => VoiceError.noPermission,
    'error_language_not_supported' ||
    'error_language_unavailable' => VoiceError.notAvailable,
    _ => VoiceError.notUnderstood,
  };
}

final voiceProvider = Provider<Voice>((ref) => Voice());
