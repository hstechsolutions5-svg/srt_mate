import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/subtitle_model.dart';
import 'file_parser_service.dart';
import 'summarizer_service.dart';
import 'tone_service.dart';

class ExportService {
  // Official Huzentra Technologies brand palette
  static const PdfColor _navy = PdfColor.fromInt(0xFF0B1F4D);
  static const PdfColor _royalBlue = PdfColor.fromInt(0xFF114DCE);
  static const PdfColor _horizonBlue = PdfColor.fromInt(0xFF1E88FF);
  static const PdfColor _aquaTeal = PdfColor.fromInt(0xFF18C6C8);
  static const PdfColor _brightCyan = PdfColor.fromInt(0xFF35D7E7);
  static const PdfColor _softIce = PdfColor.fromInt(0xFFF5F8FC);
  static const PdfColor _borderLight = PdfColor.fromInt(0xFFDCE6F4);
  static const PdfColor _mutedText = PdfColor.fromInt(0xFF4F6080);

  /// Exports [subtitles] as a clean standard `.srt` file using FilePicker.saveFile().
  /// Returns the saved URI string, or `null` if canceled.
  static Future<String?> exportSubtitlesAsSrt(
      List<Subtitle> subtitles, {
        String baseName = 'subtitles',
      }) async {
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final cleanBase =
    baseName.replaceAll(RegExp(r'\.srt$', caseSensitive: false), '').trim();
    final fileName =
        '${cleanBase.isEmpty ? 'subtitles' : cleanBase}_exported_$stamp.srt';

    final srtContent = FileParserService.toSrt(subtitles);
    final srtBytes = Uint8List.fromList(utf8.encode(srtContent));

    final savedUri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: srtBytes,
      mimeType: 'application/x-subrip',
    );
    return savedUri?.toString();
  }

  /// Exports [subtitles] as a redesigned Huzentra-branded A4 executive PDF report.
  /// Returns the saved URI string, or `null` if canceled.
  static Future<String?> exportSubtitlesAsPdf(
      List<Subtitle> subtitles, {
        String title = 'Subtitle Transcript',
      }) async {
    final pdf = pw.Document();
    final now = DateTime.now();
    final dateStr = DateFormat('MMMM dd, yyyy').format(now);
    final fileStamp = DateFormat('yyyyMMdd_HHmm').format(now);
    final fileName = 'Huzentra SRT Report $fileStamp.pdf';

    // Precompute analytics & tone breakdown
    final toneCounts = <String, int>{};
    final cueTones = <String>[];
    int totalWords = 0;

    for (final cue in subtitles) {
      final cleanText = _stripHtml(cue.text);
      final tone = ToneService.detectTone(cleanText);
      cueTones.add(tone);
      toneCounts[tone] = (toneCounts[tone] ?? 0) + 1;

      final words = cleanText
          .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
          .where((w) => w.isNotEmpty);
      totalWords += words.length;
    }

    final dominantTone = toneCounts.isEmpty
        ? 'Neutral'
        : (toneCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value)))
        .first
        .key;

    final sortedTones = toneCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final durationSpan = subtitles.isEmpty
        ? '00:00:00'
        : _formatSpan(subtitles.first.startTime, subtitles.last.endTime);

    final summaryRaw = SummarizerService.summarizeSubtitles(
      subtitles.map((s) => _stripHtml(s.text)).toList(),
      maxHighlights: 5,
    );
    final highlightLines = summaryRaw
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'^[•\-\*]\s*'), '').trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final cleanTitle =
    title.replaceAll(RegExp(r'\.srt$', caseSensitive: false), '').trim();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 30, 32, 30),
        header: (context) {
          if (context.pageNumber == 1) return pw.SizedBox();
          return pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 7),
            margin: const pw.EdgeInsets.only(bottom: 14),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: _aquaTeal, width: 1.2),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'HUZENTRA TECHNOLOGIES  |  SRT MATE REPORT',
                  style: pw.TextStyle(
                    color: _navy,
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    letterSpacing: 0.9,
                  ),
                ),
                pw.Text(
                  dateStr,
                  style: const pw.TextStyle(color: _mutedText, fontSize: 8.5),
                ),
              ],
            ),
          );
        },
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 12),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: _borderLight, width: 0.8),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Building Technology. Creating Possibilities.',
                style: pw.TextStyle(
                  color: _royalBlue,
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: const pw.TextStyle(color: _mutedText, fontSize: 8),
              ),
            ],
          ),
        ),
        build: (context) => [

          // 1. Hero Banner
          pw.ClipRRect(
            horizontalRadius: 10,
            verticalRadius: 10,
            child: pw.Container(
              width: double.infinity,
              color: _navy,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(20),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'HUZENTRA TECHNOLOGIES  |  SRT MATE',
                          style: pw.TextStyle(
                            color: _brightCyan,
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                            letterSpacing: 1.4,
                          ),
                        ),
                        pw.SizedBox(height: 8),
                        pw.Text(
                          cleanTitle.isEmpty ? 'Subtitle Transcript' : cleanTitle,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 20,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Executive Transcript & Tone Analysis Report  |  Generated $dateStr',
                          style: const pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 9.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Container(width: double.infinity, height: 3, color: _aquaTeal),
                ],
              ),
            ),
          ),

          pw.SizedBox(height: 14),

          // 2. 4-Card KPI Strip
          pw.Row(
            children: [
              _kpiCard('TOTAL CUES', '${subtitles.length}', _royalBlue),
              pw.SizedBox(width: 8),
              _kpiCard('TIME SPAN', durationSpan, _horizonBlue),
              pw.SizedBox(width: 8),
              _kpiCard('WORD COUNT', '$totalWords', _aquaTeal),
              pw.SizedBox(width: 8),
              _kpiCard('TOP TONE', dominantTone.toUpperCase(), _toneColor(dominantTone)),
            ],
          ),

          pw.SizedBox(height: 14),

          // 3. Tone Distribution Section
          if (sortedTones.isNotEmpty) ...[
            _sectionLabel('TONE DISTRIBUTION'),
            pw.SizedBox(height: 6),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                border: pw.Border.all(color: _borderLight, width: 0.8),
              ),
              child: pw.Column(
                children: sortedTones.map((entry) {
                  final ratio = subtitles.isEmpty
                      ? 0.0
                      : (entry.value / subtitles.length).clamp(0.0, 1.0);
                  final percent = (ratio * 100).round();
                  final barColor = _toneColor(entry.key);
                  final filledFlex = (ratio * 100).round().clamp(2, 100);
                  final remainingFlex = 100 - filledFlex;

                  return pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 7),
                    child: pw.Row(
                      children: [
                        pw.SizedBox(
                          width: 78,
                          child: pw.Text(
                            entry.key,
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: _navy,
                            ),
                          ),
                        ),
                        pw.Expanded(
                          child: pw.Container(
                            height: 8,
                            decoration: const pw.BoxDecoration(
                              color: _softIce,
                              borderRadius:
                              pw.BorderRadius.all(pw.Radius.circular(4)),
                            ),
                            child: pw.Row(
                              children: [
                                pw.Expanded(
                                  flex: filledFlex,
                                  child: pw.Container(
                                    height: 8,
                                    decoration: pw.BoxDecoration(
                                      color: barColor,
                                      borderRadius: const pw.BorderRadius.all(
                                        pw.Radius.circular(4),
                                      ),
                                    ),
                                  ),
                                ),
                                if (remainingFlex > 0)
                                  pw.Expanded(
                                    flex: remainingFlex,
                                    child: pw.SizedBox(height: 8),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        pw.SizedBox(width: 10),
                        pw.SizedBox(
                          width: 56,
                          child: pw.Text(
                            '${entry.value} ($percent%)',
                            textAlign: pw.TextAlign.right,
                            style: const pw.TextStyle(
                              fontSize: 8.5,
                              color: _mutedText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            pw.SizedBox(height: 14),
          ],

          // 4. Key Highlights Card
          if (highlightLines.isNotEmpty) ...[
            _sectionLabel('KEY HIGHLIGHTS'),
            pw.SizedBox(height: 6),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: _softIce,
                border: const pw.Border(
                  left: pw.BorderSide(color: _aquaTeal, width: 3),
                ),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: highlightLines.map((line) {
                  return pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 5),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(
                          width: 5,
                          height: 5,
                          margin: const pw.EdgeInsets.only(top: 4, right: 7),
                          decoration: const pw.BoxDecoration(
                            color: _royalBlue,
                            shape: pw.BoxShape.circle,
                          ),
                        ),
                        pw.Expanded(
                          child: pw.Text(
                            line,
                            style: const pw.TextStyle(
                              fontSize: 9.5,
                              color: _navy,
                              lineSpacing: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            pw.SizedBox(height: 16),
          ],

          // 5. Subtitle Cue Transcript
          _sectionLabel('SUBTITLE TRANSCRIPT (${subtitles.length} CUES)'),
          pw.SizedBox(height: 6),
          ...subtitles.asMap().entries.map((entry) {
            final idx = entry.key;
            final cue = entry.value;
            return _buildSubtitleCard(idx, cue, cueTones[idx]);
          }),
        ],
      ),
    );

    final pdfBytes = await pdf.save();
    final savedUri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: pdfBytes,
      mimeType: 'application/pdf',
    );
    return savedUri?.toString();
  }

  static pw.Widget _kpiCard(String label, String value, PdfColor accent) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
          border: pw.Border.all(color: _borderLight, width: 0.8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: const pw.TextStyle(
                fontSize: 7,
                color: _mutedText,
                letterSpacing: 0.6,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              value,
              maxLines: 1,
              style: pw.TextStyle(
                fontSize: 12.5,
                fontWeight: pw.FontWeight.bold,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _sectionLabel(String text) {
    return pw.Text(
      text,
      style: pw.TextStyle(
        fontSize: 8.5,
        fontWeight: pw.FontWeight.bold,
        letterSpacing: 1.1,
        color: _navy,
      ),
    );
  }

  static pw.Widget _buildSubtitleCard(int index, Subtitle cue, String tone) {
    final toneColor = _toneColor(tone);
    final bgColor = index.isEven ? PdfColors.white : _softIce;

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 6),
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        color: bgColor,
        border: pw.Border(
          left: pw.BorderSide(color: toneColor, width: 3),
          top: const pw.BorderSide(color: _borderLight, width: 0.5),
          right: const pw.BorderSide(color: _borderLight, width: 0.5),
          bottom: const pw.BorderSide(color: _borderLight, width: 0.5),
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '#${cue.index}   ${cue.startTime}  ->  ${cue.endTime}',
                style: pw.TextStyle(
                  fontSize: 8,
                  color: _mutedText,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: pw.BoxDecoration(
                  color: toneColor,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Text(
                  tone.toUpperCase(),
                  style: pw.TextStyle(
                    fontSize: 6.5,
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            _stripHtml(cue.text),
            style: const pw.TextStyle(
              fontSize: 9.8,
              color: _navy,
              lineSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  static PdfColor _toneColor(String tone) {
    switch (tone) {
      case 'Positive':
        return const PdfColor.fromInt(0xFF0E9F6E);
      case 'Angry':
        return const PdfColor.fromInt(0xFFD93025);
      case 'Sad':
        return const PdfColor.fromInt(0xFF114DCE);
      case 'Fear':
        return const PdfColor.fromInt(0xFF7C3AED);
      case 'Questioning':
        return const PdfColor.fromInt(0xFFD97706);
      default:
        return const PdfColor.fromInt(0xFF4F6080);
    }
  }

  static String _stripHtml(String input) {
    return input.replaceAll(RegExp(r'<[^>]*>'), '').trim();
  }

  static String _formatSpan(String start, String end) {
    String trimMs(String t) => t.split(',').first.trim();
    final s = trimMs(start);
    final e = trimMs(end);
    return '$s - $e';
  }
}