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
    switch (language.trim().toLowerCase()) {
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

  /// Native sample test sentence for each supported language so "Test Phone Speaker Voice"
  /// always speaks in the currently selected language instead of hardcoded Hindi.
  static String sampleVoiceTestPhrase(String language) {
    switch (language.trim().toLowerCase()) {
      case 'tamil':
        return 'வணக்கம் பையா, உங்கள் தொலைபேசி குரல் ஒலிபெருக்கி தமிழ் மொழியில் சரியாக வேலை செய்கிறது.';
      case 'english':
        return 'Hello Baiya, your phone speaker voice is working properly in English.';
      case 'telugu':
        return 'నమస్తే భయ్యా, మీ ఫోన్ వాయిస్ స్పీకర్ తెలుగు భాషలో సరిగ్గా పనిచేస్తోంది.';
      case 'kannada':
        return 'ನಮಸ್ಕಾರ ಭಯ್ಯಾ, ನಿಮ್ಮ ಫೋನ್ ಧ್ವನಿ ಸ್ಪೀಕರ್ ಕನ್ನಡ ಭಾಷೆಯಲ್ಲಿ ಸರಿಯಾಗಿ ಕೆಲಸ ಮಾಡುತ್ತಿದೆ.';
      case 'malayalam':
        return 'നമസ്കാരം ഭയ്യ, നിങ്ങളുടെ ഫോൺ വോയ്‌സ് സ്പീക്കർ മലയാളത്തിൽ ശരിയായി പ്രവർത്തിക്കുന്നു.';
      case 'hindi':
      default:
        return 'नमस्ते भैया, आपका वॉयस स्पीकर हिंदी भाषा में सही काम कर रहा है।';
    }
  }

  /// Never include English ('en_IN' / 'en-IN') in non-English language candidate lists,
  /// so speaking in Tamil ('ta-IN') or Hindi ('hi-IN') always passes the native locale
  /// directly to Android's SpeechRecognizer and returns native script (e.g., தமிழ்).
  static List<String> resolveSttCandidates(String language) {
    switch (language.trim().toLowerCase()) {
      case 'hindi':
        return ['hi-IN', 'hi_IN', 'hi'];
      case 'tamil':
        return ['ta-IN', 'ta_IN', 'ta'];
      case 'telugu':
        return ['te-IN', 'te_IN', 'te'];
      case 'kannada':
        return ['kn-IN', 'kn_IN', 'kn'];
      case 'malayalam':
        return ['ml-IN', 'ml_IN', 'ml'];
      case 'english':
      default:
        return ['en-IN', 'en_IN', 'en-US', 'en_US'];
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

  String _pickBestSttLocale(String language) {
    final candidates = resolveSttCandidates(language);
    final primaryPrefix = candidates.first.toLowerCase().split(RegExp(r'[-_]')).first;

    for (final candidate in candidates) {
      final normCandidate = candidate.toLowerCase().replaceAll('-', '_');
      for (final loc in _availableLocales) {
        final normLoc = loc.localeId.toLowerCase().replaceAll('-', '_');
        if (normLoc == normCandidate) {
          return loc.localeId;
        }
      }
    }

    for (final loc in _availableLocales) {
      final normLoc = loc.localeId.toLowerCase().replaceAll('-', '_');
      if (normLoc.startsWith('${primaryPrefix}_') || normLoc == primaryPrefix) {
        return loc.localeId;
      }
    }

    // Always pass explicit BCP-47 locale (e.g., 'ta-IN') to Android SpeechRecognizer
    // even if offline locales list didn't enumerate it.
    return resolveTtsLocale(language);
  }

  /// Starts real microphone speech recognition in the requested language (e.g. Tamil 'ta-IN')
  /// and streams recognized words live.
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
    debugPrint('Starting SpeechToText with localeId: $localeId for language: $language');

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

  Future<void> _configureTtsLanguage(String language) async {
    final candidates = resolveSttCandidates(language);
    final primaryLocale = resolveTtsLocale(language);
    final langPrefix =
        primaryLocale.toLowerCase().split(RegExp(r'[-_]')).first;

    try {
      final dynamic rawLangs = await _tts.getLanguages;
      if (rawLangs is Iterable) {
        final engineLangs = rawLangs.map((e) => e.toString()).toList();
        for (final cand in candidates) {
          final normCand = cand.toLowerCase().replaceAll('_', '-');
          for (final eng in engineLangs) {
            if (eng.toLowerCase().replaceAll('_', '-') == normCand) {
              await _tts.setLanguage(eng);
              return;
            }
          }
        }
        for (final eng in engineLangs) {
          final normEng = eng.toLowerCase().replaceAll('_', '-');
          if (normEng == langPrefix || normEng.startsWith('$langPrefix-')) {
            await _tts.setLanguage(eng);
            return;
          }
        }
      }
    } catch (_) {}

    for (final cand in candidates) {
      try {
        final dynamic available = await _tts.isLanguageAvailable(cand);
        if (available == true ||
            available == 1 ||
            available?.toString() == 'true' ||
            available?.toString() == '1') {
          await _tts.setLanguage(cand);
          return;
        }
      } catch (_) {}
    }

    try {
      await _tts.setLanguage(primaryLocale);
    } catch (_) {}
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
      await _configureTtsLanguage(language);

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
