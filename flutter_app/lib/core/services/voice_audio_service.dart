import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class VoiceAudioService {
  static final VoiceAudioService _instance = VoiceAudioService._internal();
  factory VoiceAudioService() => _instance;
  VoiceAudioService._internal();

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;

  static String resolveLocale(String language) {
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

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    try {
      await _tts.setVolume(1.0);
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
      _initialized = true;
    } catch (e) {
      debugPrint('TTS init notice: $e');
    }
  }

  Future<void> speak({
    required String text,
    required String language,
    VoidCallback? onComplete,
  }) async {
    await _ensureInitialized();
    try {
      await _tts.stop();
      final locale = resolveLocale(language);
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
