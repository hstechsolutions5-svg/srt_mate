import '../models/subtitle_model.dart';

class FileParserService {
  /// Parses raw SRT content into a list of [Subtitle] cues.
  /// Handles UTF-8 BOM, mixed OS line endings, and basic HTML tags.
  static List<Subtitle> parseSrt(String content) {
    if (content.trim().isEmpty) return [];

    final sanitized = content.replaceFirst(RegExp(r'^\uFEFF'), '').trim();
    final blocks = sanitized.split(RegExp(r'(\r?\n){2,}'));
    final subtitles = <Subtitle>[];

    for (final block in blocks) {
      final lines = block.trim().split(RegExp(r'\r?\n'));
      if (lines.length < 2) continue;

      int lineCursor = 0;
      int index = subtitles.length + 1;

      final maybeIndex = int.tryParse(lines[0].trim());
      if (maybeIndex != null) {
        index = maybeIndex;
        lineCursor = 1;
      }

      if (lineCursor >= lines.length) continue;
      final timeLine = lines[lineCursor].trim();
      final arrowMatch = RegExp(r'^(.+?)\s*-->\s*(.+?)$').firstMatch(timeLine);
      if (arrowMatch == null) continue;

      final startTime = arrowMatch.group(1)!.trim();
      final endTime = arrowMatch.group(2)!.trim();
      final rawText = lines.sublist(lineCursor + 1).join(' ').trim();
      final cleanedText = _stripHtmlTags(rawText);

      if (cleanedText.isEmpty) continue;

      subtitles.add(
        Subtitle(
          index: index,
          startTime: startTime,
          endTime: endTime,
          text: cleanedText,
        ),
      );
    }

    return subtitles;
  }

  /// Serializes [subtitles] back into standard `.srt` file text.
  static String toSrt(List<Subtitle> subtitles) {
    final buffer = StringBuffer();
    for (int i = 0; i < subtitles.length; i++) {
      final cue = subtitles[i].copyWith(index: i + 1);
      buffer.writeln(cue.toSrtBlock());
      if (i < subtitles.length - 1) {
        buffer.writeln();
      }
    }
    return buffer.toString();
  }

  static String _stripHtmlTags(String input) {
    return input
        .replaceAll(RegExp(r'<[^>]*>|&[a-zA-Z0-9#]+;'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}