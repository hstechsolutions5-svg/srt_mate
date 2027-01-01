import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class HistoryEntry {
  final String filename;
  final String filePath;
  final String date;

  const HistoryEntry({
    required this.filename,
    required this.filePath,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'filename': filename,
    'filePath': filePath,
    'date': date,
  };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
    filename: json['filename'] as String? ?? 'Unknown',
    filePath: json['filePath'] as String? ?? '',
    date: json['date'] as String? ?? '',
  );
}

class HistoryService {
  static const String _historyFileName = 'srt_mate_history_v1.json';
  static const int _maxEntries = 50;

  static Future<File> _getHistoryFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/$_historyFileName');
  }

  static Future<void> addToHistory(String filePath, String filename) async {
    try {
      final entries = await getHistory();
      entries.removeWhere((entry) => entry.filePath == filePath);

      final newEntry = HistoryEntry(
        filename: filename,
        filePath: filePath,
        date: DateTime.now().toIso8601String().split('T').first,
      );

      entries.insert(0, newEntry);
      if (entries.length > _maxEntries) {
        entries.removeRange(_maxEntries, entries.length);
      }

      final file = await _getHistoryFile();
      await file.writeAsString(
        jsonEncode(entries.map((e) => e.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('History save error: $e');
    }
  }

  static Future<List<HistoryEntry>> getHistory() async {
    try {
      final file = await _getHistoryFile();
      if (!await file.exists()) return [];

      final content = await file.readAsString();
      final List<dynamic> data = jsonDecode(content);
      return data.map((e) => HistoryEntry.fromJson(e)).toList();

    } catch (e) {
      debugPrint('History load error: $e');
      return [];
    }
  }

  static Future<void> deleteEntry(String filePath) async {
    try {
      final entries = await getHistory();
      entries.removeWhere((e) => e.filePath == filePath);
      final file = await _getHistoryFile();
      await file.writeAsString(
        jsonEncode(entries.map((e) => e.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('History delete error: $e');
    }
  }

  static Future<void> clearHistory() async {
    try {
      final file = await _getHistoryFile();
      if (await file.exists()) await file.delete();
    } catch (e) {
      debugPrint('History clear error: $e');
    }
  }
}