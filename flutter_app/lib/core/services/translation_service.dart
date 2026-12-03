import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

class TranslationService {
  static final TranslationService _instance = TranslationService._internal();
  factory TranslationService() => _instance;
  TranslationService._internal();

  final Map<String, String> _cache = {};

  static String languageToCode(String language) {
    switch (language.trim().toLowerCase()) {
      case 'tamil':
        return 'ta';
      case 'hindi':
        return 'hi';
      case 'telugu':
        return 'te';
      case 'kannada':
        return 'kn';
      case 'malayalam':
        return 'ml';
      case 'english':
      default:
        return 'en';
    }
  }

  static bool isAsciiOnly(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return false;
    return RegExp(r'^[\x00-\x7F]+$').hasMatch(clean);
  }

  /// Translates [text] from [sourceLanguage] into [targetLanguage] using
  /// Google Translate's mobile endpoint so Baiya hears ONLY the translated
  /// request in their language.
  Future<String> translateText({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty) return '';

    final targetCode = languageToCode(targetLanguage);
    final sourceCode = sourceLanguage.toLowerCase() == 'auto'
        ? 'auto'
        : languageToCode(sourceLanguage);

    if (sourceCode == targetCode &&
        (targetCode == 'en' || !isAsciiOnly(cleanText))) {
      return cleanText;
    }

    final cacheKey = '$sourceCode->$targetCode::$cleanText';
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 6);
    try {
      final uri = Uri.https(
        'translate.googleapis.com',
        '/translate_a/single',
        {
          'client': 'gtx',
          'sl': 'auto',
          'tl': targetCode,
          'dt': 't',
          'q': cleanText,
        },
      );

      final request = await client.getUrl(uri);
      final response = await request.close();
      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final decoded = jsonDecode(body);
        if (decoded is List && decoded.isNotEmpty && decoded[0] is List) {
          final segments = decoded[0] as List;
          final buffer = StringBuffer();
          for (final seg in segments) {
            if (seg is List && seg.isNotEmpty && seg[0] != null) {
              buffer.write(seg[0].toString());
            }
          }
          final result = buffer.toString().trim();
          if (result.isNotEmpty) {
            _cache[cacheKey] = result;
            return result;
          }
        }
      }
    } catch (e) {
      debugPrint('TranslationService error: $e');
    } finally {
      client.close();
    }

    return cleanText;
  }

  /// Ensures that when an Owner speaks in Tamil (or another Indian language),
  /// if the phone's speech recognizer returned Latin/ASCII characters, it is
  /// converted into native script (e.g. Tamil தமிழ்).
  Future<String> ensureNativeScript({
    required String recognizedText,
    required String language,
  }) async {
    final clean = recognizedText.trim();
    if (clean.isEmpty) return '';
    final langCode = languageToCode(language);
    if (langCode == 'en') return clean;

    // If already in Tamil / Devanagari / Telugu / Kannada / Malayalam Unicode script, return as-is
    if (!isAsciiOnly(clean)) {
      return clean;
    }

    // Otherwise convert to native script (e.g. Tamil)
    return translateText(
      text: clean,
      sourceLanguage: 'auto',
      targetLanguage: language,
    );
  }
}
