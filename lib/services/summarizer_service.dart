class SummarizerService {
  // Unicode-aware separator: preserves English, Urdu, Hindi, Spanish, French, German scripts
  static final RegExp _nonWordUnicode = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  static const Set<String> _stopWords = {
    // English
    'this', 'that', 'with', 'from', 'they', 'have', 'would', 'there', 'their',
    'what', 'about', 'which', 'when', 'make', 'like', 'just', 'know', 'think',
    'your', 'will', 'into', 'been', 'more', 'some', 'than', 'then', 'them',
    'could', 'should', 'because', 'were', 'also', 'only', 'very', 'here',
    // Urdu
    'ہے', 'ہیں', 'تھا', 'تھی', 'تھے', 'ہوگا', 'ہوگی', 'ہوں', 'اور', 'کے', 'کی',
    'کا', 'کو', 'میں', 'سے', 'پر', 'نے', 'یہ', 'وہ', 'اس', 'ان', 'جو', 'تو',
    'بھی', 'ہی', 'کر', 'رہا', 'رہی', 'رہے', 'گیا', 'گئی', 'لیے', 'ساتھ', 'نہیں',
    // Hindi
    'है', 'हैं', 'था', 'थी', 'थे', 'होगा', 'होगी', 'और', 'के', 'की', 'का',
    'को', 'में', 'से', 'पर', 'ने', 'यह', 'वह', 'इस', 'उस', 'जो', 'तो', 'भी',
    'ही', 'कर', 'रहा', 'रही', 'रहे', 'गया', 'गई', 'लिए', 'साथ', 'नहीं', 'एक',
    // Spanish
    'para', 'como', 'pero', 'esta', 'este', 'todo', 'muy', 'más', 'sin', 'sobre',
    'entre', 'cuando', 'donde', 'porque', 'solo', 'también', 'tiene', 'esto',
    // French
    'pour', 'dans', 'avec', 'plus', 'mais', 'elle', 'nous', 'vous', 'tout',
    'bien', 'être', 'avoir', 'faire', 'comme', 'très', 'sans', 'sur', 'cette',
    // German
    'und', 'der', 'die', 'das', 'ein', 'eine', 'mit', 'für', 'von', 'auf',
    'nicht', 'auch', 'wie', 'aber', 'oder', 'sind', 'wird', 'noch', 'wenn',
  };

  /// Detects if a word contains non-Latin script characters (e.g., Urdu/Hindi).
  static bool _hasNonLatinScript(String word) {
    return word.codeUnits.any((c) => c > 0x024F);
  }

  /// Produces keyword-based highlights that work across English, Urdu, Hindi, ES, FR, and DE.
  static String summarizeSubtitles(List<String> lines, {int maxHighlights = 4}) {
    final cleanLines = lines.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (cleanLines.isEmpty) return 'No content to summarize.';

    final freq = <String, int>{};
    for (final line in cleanLines) {
      final words = line.toLowerCase().split(_nonWordUnicode);
      for (final word in words) {
        if (word.isEmpty || _stopWords.contains(word)) continue;
        final minLen = _hasNonLatinScript(word) ? 2 : 4;
        if (word.length >= minLen) {
          freq[word] = (freq[word] ?? 0) + 1;
        }
      }
    }

    if (freq.isEmpty) return 'Could not identify key highlights.';

    final topKeywords = (freq.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value)))
        .take(6)
        .map((e) => e.key)
        .toSet();

    final seen = <String>{};
    final scored = <MapEntry<String, int>>[];

    for (final line in cleanLines) {
      final normalized = line.toLowerCase();
      if (!seen.add(normalized)) continue;

      int score = 0;
      for (final word in normalized.split(_nonWordUnicode)) {
        if (topKeywords.contains(word)) score++;
      }
      if (score > 0) {
        scored.add(MapEntry(line, score));
      }
    }

    scored.sort((a, b) => b.value.compareTo(a.value));
    final highlights = scored.take(maxHighlights).map((e) => '• ${e.key}').toList();

    return highlights.isNotEmpty
        ? highlights.join('\n')
        : 'Could not identify key highlights.';
  }
}