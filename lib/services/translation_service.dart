import 'package:translator/translator.dart';

class TranslationService {
  static final _translator = GoogleTranslator();
  static const int _batchSize = 10;
  static const String _delimiter = '[[[HT_SEP]]]';

  static Future<String> translateText(String text, String toLang) async {
    try {
      final translation = await _translator.translate(text, to: toLang);
      return translation.text;
    } catch (_) {
      return text;
    }
  }

  static Future<List<String>> translateBatch(
      List<String> texts,
      String toLang, {
        void Function(double progress)? onProgress,
      }) async {
    if (texts.isEmpty) return [];

    final results = <String>[];
    for (int i = 0; i < texts.length; i += _batchSize) {
      final end = (i + _batchSize < texts.length) ? i + _batchSize : texts.length;
      final chunk = texts.sublist(i, end);
      final combined = chunk.join('\n$_delimiter\n');

      try {
        final translation = await _translator.translate(combined, to: toLang);
        final parts = translation.text
            .split(RegExp(r'\s*\[\[\[HT_SEP\]\]\]\s*'))
            .map((e) => e.trim())
            .toList();

        if (parts.length == chunk.length) {
          results.addAll(parts);
        } else {
          for (final line in chunk) {
            results.add(await translateText(line, toLang));
          }
        }
      } catch (_) {
        for (final line in chunk) {
          results.add(await translateText(line, toLang));
        }
      }

      onProgress?.call(end / texts.length);
    }

    return results;
  }
}