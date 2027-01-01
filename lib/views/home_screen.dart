import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/subtitle_model.dart';
import '../services/export_service.dart';
import '../services/file_parser_service.dart';
import '../services/history_service.dart';
import '../services/summarizer_service.dart';
import '../services/tone_service.dart';
import '../services/translation_service.dart';
import '../theme/huzentra_theme.dart';
import '../widgets/subtitle_card.dart';
import '../widgets/tone_arc_timeline.dart';
import 'compare_srt_screen.dart';
import 'history_screen.dart';
import 'pacing_inspector_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Subtitle> _originalSubtitles = [];
  List<Subtitle> _subtitles = [];
  bool _hasTranslation = false;
  bool _showingOriginal = false;

  String _selectedLang = 'ur';
  String _searchQuery = '';
  String _selectedTone = 'All';
  String _summaryResult = '';

  bool _isLoading = false;
  double _processingProgress = 0.0;
  String? _currentFilename;

  final _searchController = TextEditingController();
  final Map<String, String> _languages = const {
    'en': 'English',
    'ur': 'Urdu',
    'es': 'Spanish',
    'fr': 'French',
    'de': 'German',
    'hi': 'Hindi',
  };

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Subtitle> get _filteredSubtitles {
    final query = _searchQuery.trim().toLowerCase();
    return _subtitles.where((cue) {
      final matchesQuery = query.isEmpty ||
          cue.text.toLowerCase().contains(query) ||
          cue.index.toString().contains(query);
      if (!matchesQuery) return false;
      if (_selectedTone == 'All') return true;
      return ToneService.detectTone(cue.text) == _selectedTone;
    }).toList();
  }

  Future<void> _handleFileSelection() async {
    try {
      final PlatformFile? picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['srt'],
      );
      if (picked == null) return;

      setState(() => _isLoading = true);

      final bytes = await picked.readAsBytes();
      final content = utf8.decode(bytes, allowMalformed: true);
      final parsed = FileParserService.parseSrt(content);
      final filename = picked.name;

      final filePath = picked.path;
      if (filePath != null && filePath.isNotEmpty) {
        await HistoryService.addToHistory(filePath, filename);
      }
      if (!mounted) return;

      setState(() {
        _originalSubtitles = List<Subtitle>.from(parsed);
        _subtitles = List<Subtitle>.from(parsed);
        _currentFilename = filename;
        _summaryResult = '';
        _hasTranslation = false;
        _showingOriginal = false;
        _searchQuery = '';
        _searchController.clear();
        _selectedTone = 'All';
      });

      _showSnackBar('Loaded ${parsed.length} subtitle cues from $filename');
    } catch (e) {
      if (mounted) _showSnackBar('Failed to load SRT: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _translateAll() async {
    if (_subtitles.isEmpty) return;

    setState(() {
      _isLoading = true;
      _processingProgress = 0.0;
    });

    try {
      final sourceLines = _originalSubtitles.map((s) => s.text).toList();
      final translated = await TranslationService.translateBatch(
        sourceLines,
        _selectedLang,
        onProgress: (p) {
          if (mounted) setState(() => _processingProgress = p);
        },
      );

      final updated = <Subtitle>[
        for (int i = 0; i < _originalSubtitles.length; i++)
          _originalSubtitles[i].copyWith(text: translated[i]),
      ];

      if (!mounted) return;
      setState(() {
        _subtitles = updated;
        _hasTranslation = true;
        _showingOriginal = false;
        _processingProgress = 1.0;
        _selectedTone = 'All';
      });
      _showSnackBar(
        'Translated ${_subtitles.length} cues to ${_languages[_selectedLang]}',
      );
    } catch (e) {
      if (mounted) _showSnackBar('Translation error: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _processingProgress = 0.0;
        });
      }
    }
  }

  void _toggleOriginalView() {
    if (!_hasTranslation) return;
    setState(() {
      _showingOriginal = !_showingOriginal;
      final swap = _subtitles;
      _subtitles = _originalSubtitles;
      _originalSubtitles = swap;
      _selectedTone = 'All';
    });
  }

  void _generateSummary() {
    final lines = _subtitles.map((e) => e.text).toList();
    setState(() => _summaryResult = SummarizerService.summarizeSubtitles(lines));
  }

  Future<void> _openHistory() async {
    final entry = await Navigator.push<HistoryEntry>(
      context,
      MaterialPageRoute(builder: (_) => const HistoryScreen()),
    );
    if (entry == null) return;

    final file = File(entry.filePath);
    if (!await file.exists()) {
      if (mounted) {
        _showSnackBar('Original file is no longer available', isError: true);
      }
      return;
    }

    final content = await file.readAsString();
    final parsed = FileParserService.parseSrt(content);
    if (!mounted) return;

    setState(() {
      _originalSubtitles = List<Subtitle>.from(parsed);
      _subtitles = List<Subtitle>.from(parsed);
      _currentFilename = entry.filename;
      _summaryResult = '';
      _hasTranslation = false;
      _showingOriginal = false;
      _searchQuery = '';
      _searchController.clear();
      _selectedTone = 'All';
    });
  }

  void _openCompare() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CompareSrtScreen(
          initialOriginal: _subtitles,
          initialOriginalName: _currentFilename,
        ),
      ),
    );
  }

  void _openPacingInspector() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PacingInspectorScreen(
          subtitles: _subtitles,
          filename: _currentFilename,
        ),
      ),
    );
  }

  Future<void> _handleExport(String format) async {
    if (_subtitles.isEmpty) return;
    try {
      String? savedPath;
      if (format == 'pdf') {
        savedPath = await ExportService.exportSubtitlesAsPdf(
          _subtitles,
          title: _currentFilename ?? 'Subtitle Transcript',
        );
      } else {
        savedPath = await ExportService.exportSubtitlesAsSrt(
          _subtitles,
          baseName: _currentFilename ?? 'subtitles',
        );
      }
      if (!mounted) return;
      if (savedPath != null) {
        _showSnackBar('Saved ${format.toUpperCase()} successfully');
      }
    } catch (e) {
      if (mounted) _showSnackBar('Export failed: $e', isError: true);
    }
  }

  void _updateCueText(int cueIndex, String newText) {
    final pos = _subtitles.indexWhere((c) => c.index == cueIndex);
    if (pos == -1) return;
    setState(() {
      _subtitles[pos] = _subtitles[pos].copyWith(text: newText);
    });
    _showSnackBar('Updated cue #$cueIndex');
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
        isError ? const Color(0xFFD93025) : HuzentraColors.midnightNavy,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredSubtitles;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _currentFilename != null ? 'HUZENTRA  •  SRT MATE' : 'SRT MATE',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: HuzentraColors.royalBlue,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              _currentFilename ?? 'Subtitle Viewer & Editor',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: HuzentraColors.midnightNavy,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Compare Two SRTs',
            icon: const Icon(Icons.difference_outlined),
            onPressed: _openCompare,
          ),
          if (_subtitles.isNotEmpty)
            IconButton(
              tooltip: 'Pacing & Silence Gaps',
              icon: const Icon(Icons.speed_rounded),
              onPressed: _openPacingInspector,
            ),
          IconButton(
            onPressed: _openHistory,
            tooltip: 'Recent Files',
            icon: const Icon(Icons.history_rounded),
          ),
          if (_subtitles.isNotEmpty)
            PopupMenuButton<String>(
              tooltip: 'Export',
              icon: const Icon(Icons.file_download_outlined),
              onSelected: _handleExport,
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'srt', child: Text('Export as .SRT')),
                PopupMenuItem(
                  value: 'pdf',
                  child: Text('Export as PDF Report'),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildControlPanel()),
            if (_isLoading)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: LinearProgressIndicator(
                    value: _processingProgress > 0 ? _processingProgress : null,
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(8),
                    color: HuzentraColors.royalBlue,
                    backgroundColor: const Color(0x3318C6C8),
                  ),
                ),
              ),
            if (_summaryResult.isNotEmpty)
              SliverToBoxAdapter(child: _buildSummaryCard()),
            if (_subtitles.isNotEmpty)
              SliverToBoxAdapter(
                child: ToneArcTimeline(
                  subtitles: _subtitles,
                  selectedTone: _selectedTone,
                  onToneSelected: (tone) =>
                      setState(() => _selectedTone = tone),
                ),
              ),
            if (_subtitles.isNotEmpty)
              SliverToBoxAdapter(
                child: _buildSearchAndFilters(filtered.length),
              ),
            _subtitles.isEmpty
                ? SliverFillRemaining(
              hasScrollBody: false,
              child: _buildEmptyState(),
            )
                : filtered.isEmpty
                ? SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No cues match "$_searchQuery" ($_selectedTone)',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: HuzentraColors.mutedText,
                    ),
                  ),
                ),
              ),
            )
                : SliverPadding(
              padding: const EdgeInsets.only(bottom: 36, top: 4),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, i) {
                    final cue = filtered[i];
                    return SubtitleCard(
                      subtitle: cue,
                      targetLanguage: _selectedLang,
                      onTextUpdated: (text) =>
                          _updateCueText(cue.index, text),
                    );
                  },
                  childCount: filtered.length,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlPanel() {
    final hasData = _subtitles.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _actionTile(
                  icon: Icons.folder_open_rounded,
                  label: 'Open .SRT',
                  onTap: _handleFileSelection,
                  isPrimary: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _actionTile(
                  icon: Icons.auto_awesome_outlined,
                  label: 'Summary',
                  onTap: hasData ? _generateSummary : null,
                ),
              ),
              if (_hasTranslation) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: _actionTile(
                    icon: Icons.compare_arrows_rounded,
                    label: _showingOriginal ? 'Translated' : 'Original',
                    onTap: _toggleOriginalView,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: HuzentraColors.surfaceWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: HuzentraColors.borderSubtle),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.translate_rounded,
                  size: 20,
                  color: HuzentraColors.royalBlue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _selectedLang,
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedLang = val);
                      },
                      items: _languages.entries
                          .map(
                            (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(
                            '${e.value} (${e.key.toUpperCase()})',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                              color: HuzentraColors.midnightNavy,
                            ),
                          ),
                        ),
                      )
                          .toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: hasData && !_isLoading ? _translateAll : null,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                  ),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Translate All'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
    bool isPrimary = false,
  }) {
    final enabled = onTap != null;
    return Material(
      color: isPrimary
          ? HuzentraColors.midnightNavy
          : (enabled ? HuzentraColors.surfaceWhite : const Color(0xFFEDF2F8)),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: isPrimary
                ? null
                : Border.all(color: HuzentraColors.borderSubtle),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isPrimary
                    ? HuzentraColors.brightCyan
                    : (enabled
                    ? HuzentraColors.royalBlue
                    : HuzentraColors.mutedText),
              ),
              const SizedBox(height: 5),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isPrimary
                        ? Colors.white
                        : (enabled
                        ? HuzentraColors.midnightNavy
                        : HuzentraColors.mutedText),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Search cues or cue number...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                icon: const Icon(Icons.clear_rounded, size: 18),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              )
                  : null,
              filled: true,
              fillColor: HuzentraColors.surfaceWhite,
              contentPadding:
              const EdgeInsets.symmetric(vertical: 0, horizontal: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                const BorderSide(color: HuzentraColors.borderSubtle),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                const BorderSide(color: HuzentraColors.borderSubtle),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: ToneService.allTones.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, i) {
                final tone = ToneService.allTones[i];
                final selected = _selectedTone == tone;
                return ChoiceChip(
                  label: Text(tone),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedTone = tone),
                  selectedColor: HuzentraColors.midnightNavy,
                  labelStyle: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? Colors.white
                        : HuzentraColors.midnightNavy,
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 2),
            child: Text(
              'Showing $count of ${_subtitles.length} cues',
              style: const TextStyle(
                fontSize: 11.5,
                color: HuzentraColors.mutedText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HuzentraColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x9918C6C8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                color: HuzentraColors.aquaTeal,
                size: 18,
              ),
              const SizedBox(width: 8),
              const Text(
                'KEY HIGHLIGHTS',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                  letterSpacing: 1.2,
                  color: HuzentraColors.midnightNavy,
                ),
              ),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () => setState(() => _summaryResult = ''),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _summaryResult,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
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
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/images/app_icon.jpeg',
                width: 76,
                height: 76,
                errorBuilder: (_, __, ___) => Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: HuzentraColors.midnightNavy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.subtitles_rounded,
                    color: HuzentraColors.brightCyan,
                    size: 38,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Ready to inspect subtitles',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: HuzentraColors.midnightNavy,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Open any .srt file to search, edit, translate, summarize, compare versions, inspect pacing, and export.',
              textAlign: TextAlign.center,
              style: TextStyle(color: HuzentraColors.mutedText),
            ),
            const SizedBox(height: 22),
            const Text(
              'Building Technology. Creating Possibilities.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: HuzentraColors.royalBlue,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}