import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/subtitle_model.dart';
import '../services/file_parser_service.dart';
import '../theme/huzentra_theme.dart';

enum _DiffType { unchanged, modified, added, removed }

class _CueDiff {
  final int index;
  final _DiffType type;
  final Subtitle? oldCue;
  final Subtitle? newCue;
  final bool timeChanged;
  final bool textChanged;

  const _CueDiff({
    required this.index,
    required this.type,
    this.oldCue,
    this.newCue,
    this.timeChanged = false,
    this.textChanged = false,
  });
}

class CompareSrtScreen extends StatefulWidget {
  final List<Subtitle> initialOriginal;
  final String? initialOriginalName;

  const CompareSrtScreen({
    super.key,
    this.initialOriginal = const [],
    this.initialOriginalName,
  });

  @override
  State<CompareSrtScreen> createState() => _CompareSrtScreenState();
}

class _CompareSrtScreenState extends State<CompareSrtScreen> {
  List<Subtitle> _versionA = [];
  List<Subtitle> _versionB = [];
  String? _nameA;
  String? _nameB;
  String _filter = 'Changed';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _versionA = List<Subtitle>.from(widget.initialOriginal);
    _nameA = widget.initialOriginalName;
  }

  Future<void> _pickFile({required bool isVersionA}) async {
    try {
      final PlatformFile? picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['srt'],
      );
      if (picked == null) return;

      setState(() => _loading = true);
      final bytes = await picked.readAsBytes();
      final content = utf8.decode(bytes, allowMalformed: true);
      final parsed = FileParserService.parseSrt(content);

      if (!mounted) return;
      setState(() {
        if (isVersionA) {
          _versionA = parsed;
          _nameA = picked.name;
        } else {
          _versionB = parsed;
          _nameB = picked.name;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load SRT: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<_CueDiff> _computeDiff() {
    final mapA = <int, Subtitle>{for (final c in _versionA) c.index: c};
    final mapB = <int, Subtitle>{for (final c in _versionB) c.index: c};
    final allKeys = <int>{...mapA.keys, ...mapB.keys}.toList()..sort();

    final diffs = <_CueDiff>[];
    for (final key in allKeys) {
      final a = mapA[key];
      final b = mapB[key];
      if (a == null && b != null) {
        diffs.add(_CueDiff(index: key, type: _DiffType.added, newCue: b));
      } else if (a != null && b == null) {
        diffs.add(_CueDiff(index: key, type: _DiffType.removed, oldCue: a));
      } else if (a != null && b != null) {
        final timeChanged =
            a.startTime.trim() != b.startTime.trim() ||
                a.endTime.trim() != b.endTime.trim();
        final textChanged = a.cleanText != b.cleanText;
        diffs.add(
          _CueDiff(
            index: key,
            type: (timeChanged || textChanged)
                ? _DiffType.modified
                : _DiffType.unchanged,
            oldCue: a,
            newCue: b,
            timeChanged: timeChanged,
            textChanged: textChanged,
          ),
        );
      }
    }
    return diffs;
  }

  List<_CueDiff> _applyFilter(List<_CueDiff> diffs) {
    switch (_filter) {
      case 'Changed':
        return diffs.where((d) => d.type != _DiffType.unchanged).toList();
      case 'Modified':
        return diffs.where((d) => d.type == _DiffType.modified).toList();
      case 'Added':
        return diffs.where((d) => d.type == _DiffType.added).toList();
      case 'Removed':
        return diffs.where((d) => d.type == _DiffType.removed).toList();
      default:
        return diffs;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _versionA.isNotEmpty && _versionB.isNotEmpty;
    final allDiffs = ready ? _computeDiff() : <_CueDiff>[];
    final visibleDiffs = _applyFilter(allDiffs);

    final addedCount = allDiffs.where((d) => d.type == _DiffType.added).length;
    final removedCount =
        allDiffs.where((d) => d.type == _DiffType.removed).length;
    final modifiedCount =
        allDiffs.where((d) => d.type == _DiffType.modified).length;
    final unchangedCount =
        allDiffs.where((d) => d.type == _DiffType.unchanged).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SRT Version Compare'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_loading)
              const LinearProgressIndicator(
                minHeight: 3,
                color: HuzentraColors.royalBlue,
              ),

            // File A / File B selector bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: _filePickerCard(
                      label: 'VERSION A (OLD)',
                      fileName: _nameA,
                      cueCount: _versionA.length,
                      accent: HuzentraColors.royalBlue,
                      onTap: () => _pickFile(isVersionA: true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _filePickerCard(
                      label: 'VERSION B (NEW)',
                      fileName: _nameB,
                      cueCount: _versionB.length,
                      accent: HuzentraColors.aquaTeal,
                      onTap: () => _pickFile(isVersionA: false),
                    ),
                  ),
                ],
              ),
            ),

            if (ready) ...[
              // KPI diff counts
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _kpiBadge('Modified', modifiedCount, const Color(0xFFD97706)),
                    const SizedBox(width: 6),
                    _kpiBadge('Added', addedCount, const Color(0xFF0E9F6E)),
                    const SizedBox(width: 6),
                    _kpiBadge('Removed', removedCount, const Color(0xFFD93025)),
                    const SizedBox(width: 6),
                    _kpiBadge('Same', unchangedCount, HuzentraColors.mutedText),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Filter chips
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: ['Changed', 'All', 'Modified', 'Added', 'Removed']
                      .map((label) {
                    final selected = _filter == label;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(label),
                        selected: selected,
                        onSelected: (_) => setState(() => _filter = label),
                        selectedColor: HuzentraColors.midnightNavy,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : HuzentraColors.midnightNavy,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
            ],

            // Diff results
            Expanded(
              child: !ready
                  ? _buildEmptyState()
                  : visibleDiffs.isEmpty
                  ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No cues match this filter.',
                    style: TextStyle(color: HuzentraColors.mutedText),
                  ),
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                itemCount: visibleDiffs.length,
                itemBuilder: (_, i) => _buildDiffCard(visibleDiffs[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filePickerCard({
    required String label,
    required String? fileName,
    required int cueCount,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: HuzentraColors.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: fileName != null ? accent : HuzentraColors.borderSubtle,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
                color: accent,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              fileName ?? 'Tap to select .srt',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: HuzentraColors.midnightNavy,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              fileName != null ? '$cueCount cues' : 'No file selected',
              style: const TextStyle(
                fontSize: 11,
                color: HuzentraColors.mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kpiBadge(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: HuzentraColors.surfaceWhite,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: HuzentraColors.borderSubtle),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: HuzentraColors.mutedText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiffCard(_CueDiff diff) {
    Color badgeColor;
    String badgeText;
    switch (diff.type) {
      case _DiffType.added:
        badgeColor = const Color(0xFF0E9F6E);
        badgeText = 'ADDED';
        break;
      case _DiffType.removed:
        badgeColor = const Color(0xFFD93025);
        badgeText = 'REMOVED';
        break;
      case _DiffType.modified:
        badgeColor = const Color(0xFFD97706);
        badgeText = 'MODIFIED';
        break;
      case _DiffType.unchanged:
        badgeColor = HuzentraColors.mutedText;
        badgeText = 'SAME';
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: HuzentraColors.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: HuzentraColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Cue #${diff.index}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: HuzentraColors.midnightNavy,
                ),
              ),
              if (diff.timeChanged) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7EFFD),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'TIME SHIFT',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: HuzentraColors.royalBlue,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeText,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (diff.oldCue != null && diff.type != _DiffType.unchanged)
            _cueLineBlock(
              tag: 'OLD',
              cue: diff.oldCue!,
              bg: const Color(0xFFFDF2F2),
              tagColor: const Color(0xFFD93025),
            ),
          if (diff.type == _DiffType.modified) const SizedBox(height: 6),
          if (diff.newCue != null)
            _cueLineBlock(
              tag: diff.type == _DiffType.unchanged ? 'CUE' : 'NEW',
              cue: diff.newCue!,
              bg: diff.type == _DiffType.unchanged
                  ? HuzentraColors.softIce
                  : const Color(0xFFEDFBF5),
              tagColor: diff.type == _DiffType.unchanged
                  ? HuzentraColors.mutedText
                  : const Color(0xFF0E9F6E),
            ),
        ],
      ),
    );
  }

  Widget _cueLineBlock({
    required String tag,
    required Subtitle cue,
    required Color bg,
    required Color tagColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$tag  •  ${cue.startTime} → ${cue.endTime}',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: tagColor,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            cue.cleanText,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: HuzentraColors.midnightNavy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(
              Icons.difference_outlined,
              size: 56,
              color: HuzentraColors.horizonBlue,
            ),
            SizedBox(height: 14),
            Text(
              'Select two .srt files to compare',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: HuzentraColors.midnightNavy,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Instantly spot modified dialogue, shifted timestamps, added cues, and deleted lines.',
              textAlign: TextAlign.center,
              style: TextStyle(color: HuzentraColors.mutedText),
            ),
          ],
        ),
      ),
    );
  }
}