import 'package:flutter_test/flutter_test.dart';
import 'package:srt_mate/services/file_parser_service.dart';
import 'package:srt_mate/services/summarizer_service.dart';
import 'package:srt_mate/services/tone_service.dart';

void main() {
  group('FileParserService', () {
    test('parses standard SRT with UTF-8 BOM and HTML tags', () {
      const sample = '\uFEFF1\r\n00:00:01,000 --> 00:00:03,000\r\n<i>Hello</i> world!\r\n\r\n'
          '2\n00:00:04,000 --> 00:00:06,500\nAre you ready?\n';

      final cues = FileParserService.parseSrt(sample);
      expect(cues.length, 2);
      expect(cues[0].index, 1);
      expect(cues[0].text, 'Hello world!');
      expect(cues[1].startTime, '00:00:04,000');

      final serialized = FileParserService.toSrt(cues);
      expect(serialized, contains('1\n00:00:01,000 --> 00:00:03,000\nHello world!'));
    });
  });

  group('ToneService', () {
    test('detects questioning via question mark punctuation', () {
      expect(ToneService.detectTone('Is it time yet?'), 'Questioning');
    });

    test('detects sad and positive cues accurately', () {
      expect(ToneService.detectTone('I am sorry, I miss home.'), 'Sad');
      expect(ToneService.detectTone('That is awesome, thank you!'), 'Positive');
    });
  });

  group('SummarizerService', () {
    test('returns highlights for non-empty dialogue', () {
      final result = SummarizerService.summarizeSubtitles([
        'Flutter makes cross-platform apps fast.',
        'Building Flutter apps with clean architecture scales well.',
        'Shipping Flutter utilities creates real value.',
      ]);
      expect(result, isNot('No content to summarize.'));
      expect(result, contains('Flutter'));
    });
  });
}