import 'dart:io';
import 'package:flutter/material.dart';
import '../services/history_service.dart';
import '../theme/huzentra_theme.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<HistoryEntry> _history = [];
  Map<String, bool> _fileExists = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshHistory();
  }

  /// Checks file existence asynchronously once instead of blocking ListView scroll rebuilds.
  Future<void> _refreshHistory() async {
    final entries = await HistoryService.getHistory();
    final existsMap = <String, bool>{};
    for (final entry in entries) {
      existsMap[entry.filePath] = await File(entry.filePath).exists();
    }
    if (!mounted) return;
    setState(() {
      _history = entries;
      _fileExists = existsMap;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recent Files'),
        actions: [
          if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Clear History',
              onPressed: _confirmClearHistory,
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _history.isEmpty
            ? _buildEmptyState()
            : Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: _buildHistoryList(),
          ),
        ),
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
            Icon(
              Icons.history_toggle_off_rounded,
              size: 64,
              color: HuzentraColors.midnightNavy.withValues(alpha: 0.2),
            ),
            const SizedBox(height: 16),
            const Text(
              'No recent files yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: HuzentraColors.midnightNavy,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Files you open will appear here for quick access.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryList() {
    return ListView.builder(
      itemCount: _history.length,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
      itemBuilder: (context, index) {
        final entry = _history[index];
        final exists = _fileExists[entry.filePath] ?? false;

        return Dismissible(
          key: Key(entry.filePath),
          direction: DismissDirection.endToStart,
          background: Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: Colors.redAccent,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            child: const Icon(Icons.delete_outline, color: Colors.white),
          ),
          onDismissed: (_) async {
            await HistoryService.deleteEntry(entry.filePath);
            if (!mounted) return;
            setState(() {
              _history.removeWhere((e) => e.filePath == entry.filePath);
              _fileExists.remove(entry.filePath);
            });
          },
          child: Card(
            elevation: 0,
            color: HuzentraColors.surfaceWhite,
            margin: const EdgeInsets.symmetric(vertical: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: HuzentraColors.borderSubtle),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: exists
                    ? HuzentraColors.royalBlue.withValues(alpha: 0.1)
                    : Colors.redAccent.withValues(alpha: 0.12),
                child: Icon(
                  exists ? Icons.subtitles_outlined : Icons.error_outline,
                  color: exists ? HuzentraColors.royalBlue : Colors.redAccent,
                ),
              ),
              title: Text(
                entry.filename,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: exists ? HuzentraColors.midnightNavy : HuzentraColors.mutedText,
                ),
              ),
              subtitle: Text(
                '${entry.date}  •  ${exists ? 'Available' : 'File Missing'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: exists
                  ? const Icon(Icons.chevron_right_rounded, color: HuzentraColors.mutedText)
                  : null,
              onTap: exists ? () => Navigator.pop(context, entry) : null,
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear History?'),
        content: const Text('This removes all recent file shortcuts from SRT Mate.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear All', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await HistoryService.clearHistory();
      if (!mounted) return;
      _refreshHistory();
    }
  }
}