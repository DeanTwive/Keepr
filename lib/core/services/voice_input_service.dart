import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Callback fired as the on-device speech recognizer produces partial or final
/// transcription text.
typedef VoiceResultCallback = void Function(String words, bool isFinal);

/// Callback fired when the microphone listening state changes.
typedef VoiceStatusCallback = void Function(bool isListening);

/// Callback fired if speech recognition fails or is unavailable.
typedef VoiceErrorCallback = void Function(String message);

/// Abstract contract for on-device speech-to-text so presentation widgets stay
/// decoupled from platform plugins and remain deterministically testable.
abstract class VoiceInputService {
  bool get isListening;

  Future<bool> startListening({
    required VoiceResultCallback onResult,
    VoiceStatusCallback? onStatusChanged,
    VoiceErrorCallback? onError,
  });

  Future<void> stopListening();

  Future<void> cancel();
}

/// On-device speech recognizer backed by `package:speech_to_text` (uses the
/// platform's built-in Android / iOS speech service with zero API keys).
class DeviceVoiceInputService implements VoiceInputService {
  DeviceVoiceInputService({SpeechToText? speech})
      : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;
  VoiceStatusCallback? _onStatusChanged;
  VoiceErrorCallback? _onError;

  @override
  bool get isListening => _speech.isListening;

  @override
  Future<bool> startListening({
    required VoiceResultCallback onResult,
    VoiceStatusCallback? onStatusChanged,
    VoiceErrorCallback? onError,
  }) async {
    _onStatusChanged = onStatusChanged;
    _onError = onError;

    try {
      if (!_initialized) {
        _initialized = await _speech.initialize(
          onStatus: (status) {
            final listening = status == SpeechToText.listeningStatus;
            _onStatusChanged?.call(listening);
          },
          onError: (error) {
            _onStatusChanged?.call(false);
            _onError?.call(_friendlyError(error.errorMsg));
          },
        );
      }

      if (!_initialized) {
        _onError?.call(
          'Microphone permission or speech recognition is unavailable.',
        );
        return false;
      }

      await _speech.listen(
        onResult: (result) {
          onResult(result.recognizedWords, result.finalResult);
        },
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
          listenFor: const Duration(seconds: 25),
          pauseFor: const Duration(seconds: 3),
        ),
      );
      _onStatusChanged?.call(true);
      return true;
    } catch (_) {
      _onStatusChanged?.call(false);
      _onError?.call(
        'Could not start voice input right now. You can still type below.',
      );
      return false;
    }
  }

  @override
  Future<void> stopListening() async {
    if (_speech.isListening) {
      await _speech.stop();
    }
    _onStatusChanged?.call(false);
  }

  @override
  Future<void> cancel() async {
    if (_speech.isListening) {
      await _speech.cancel();
    }
    _onStatusChanged?.call(false);
  }

  String _friendlyError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('permission')) {
      return 'Allow microphone access in Settings to use voice entry.';
    }
    if (lower.contains('no_match') || lower.contains('timeout')) {
      return 'Didn\'t catch that — tap Speak again or type it in.';
    }
    if (lower.contains('network')) {
      return 'Speech recognizer needs a moment or offline voice pack — you can still type here.';
    }
    return 'Couldn\'t hear clearly — tap Speak again or type your entry.';
  }
}

/// Riverpod provider for on-device voice recognition.
final voiceInputServiceProvider = Provider<VoiceInputService>((ref) {
  final service = DeviceVoiceInputService();
  ref.onDispose(() {
    service.cancel();
  });
  return service;
});
