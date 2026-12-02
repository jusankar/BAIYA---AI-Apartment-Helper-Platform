import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

class VoiceAudioService {
  static final VoiceAudioService _instance = VoiceAudioService._internal();
  factory VoiceAudioService() => _instance;
  VoiceAudioService._internal();

  final FlutterTts _tts = FlutterTts();
  final SpeechToText _speech = SpeechToText();

  bool _ttsInitialized = false;
  bool _speechInitialized = false;
  List<LocaleName> _availableLocales = [];

  static String resolveTtsLocale(String language) {
    switch (language.toLowerCase()) {
      case 'hindi':
        return 'hi-IN';
      case 'tamil':
        return 'ta-IN';
      case 'telugu':
        return 'te-IN';
      case 'kannada':
        return 'kn-IN';
      case 'malayalam':
        return 'ml-IN';
      case 'english':
      default:
        return 'en-IN';
    }
  }

  static List<String> resolveSttCandidates(String language) {
    switch (language.toLowerCase()) {
      case 'hindi':
        return ['hi_IN', 'hi-IN', 'en_IN', 'en-IN'];
      case 'tamil':
        return ['ta_IN', 'ta-IN', 'en_IN', 'en-IN'];
      case 'telugu':
        return ['te_IN', 'te-IN', 'en_IN', 'en-IN'];
      case 'kannada':
        return ['kn_IN', 'kn-IN', 'en_IN', 'en-IN'];
      case 'malayalam':
        return ['ml_IN', 'ml-IN', 'en_IN', 'en-IN'];
      case 'english':
      default:
        return ['en_IN', 'en-IN', 'en_US', 'en-US'];
    }
  }

  bool get isListening => _speech.isListening;

  Future<bool> ensureSpeechInitialized({
    void Function(String status)? onStatus,
    void Function(String errorMsg)? onError,
  }) async {
    try {
      if (!_speechInitialized) {
        _speechInitialized = await _speech.initialize(
          onStatus: (status) {
            debugPrint('Speech status: $status');
            onStatus?.call(status);
          },
          onError: (errorNotification) {
            debugPrint('Speech error: ${errorNotification.errorMsg}');
            onError?.call(errorNotification.errorMsg);
          },
        );
        if (_speechInitialized) {
          _availableLocales = await _speech.locales();
        }
      }
      return _speechInitialized;
    } catch (e) {
      debugPrint('Speech initialize exception: $e');
      onError?.call(e.toString());
      return false;
    }
  }

  String? _pickBestSttLocale(String language) {
    if (_availableLocales.isEmpty) return null;
    final candidates = resolveSttCandidates(language);
    for (final candidate in candidates) {
      final normCandidate = candidate.toLowerCase().replaceAll('-', '_');
      for (final loc in _availableLocales) {
        final normLoc = loc.localeId.toLowerCase().replaceAll('-', '_');
        if (normLoc == normCandidate || normLoc.startsWith(normCandidate.split('_').first)) {
          return loc.localeId;
        }
      }
    }
    return null;
  }

  /// Starts real microphone speech recognition and streams recognized words live.
  Future<bool> startListening({
    required String language,
    required void Function(String recognizedWords, bool isFinal) onResult,
    void Function(String errorMsg)? onError,
    VoidCallback? onListeningStopped,
  }) async {
    await stop(); // Stop any active TTS playback before opening microphone

    final ready = await ensureSpeechInitialized(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          onListeningStopped?.call();
        }
      },
      onError: onError,
    );

    if (!ready) {
      return false;
    }

    if (_speech.isListening) {
      await _speech.stop();
    }

    final localeId = _pickBestSttLocale(language);

    await _speech.listen(
      localeId: localeId,
      listenFor: const Duration(seconds: 45),
      pauseFor: const Duration(seconds: 6),
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: false,
        listenMode: ListenMode.dictation,
      ),
      onResult: (SpeechRecognitionResult result) {
        onResult(result.recognizedWords, result.finalResult);
      },
    );

    return true;
  }

  Future<void> stopListening() async {
    try {
      if (_speech.isListening) {
        await _speech.stop();
      }
    } catch (e) {
      debugPrint('stopListening error: $e');
    }
  }

  Future<void> _ensureTtsInitialized() async {
    if (_ttsInitialized) return;
    try {
      await _tts.setVolume(1.0);
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
      _ttsInitialized = true;
    } catch (e) {
      debugPrint('TTS init notice: $e');
    }
  }

  Future<void> speak({
    required String text,
    required String language,
    VoidCallback? onComplete,
  }) async {
    if (_speech.isListening) {
      await stopListening();
    }
    await _ensureTtsInitialized();
    try {
      await _tts.stop();
      final locale = resolveTtsLocale(language);
      final isAvailable = await _tts.isLanguageAvailable(locale);
      if (isAvailable == true) {
        await _tts.setLanguage(locale);
      } else {
        await _tts.setLanguage('en-IN');
      }
      _tts.setCompletionHandler(() {
        onComplete?.call();
      });
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS speak error: $e');
      onComplete?.call();
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
