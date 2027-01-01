import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/subtitle_model.dart';
import '../services/tone_service.dart';
import '../services/translation_service.dart';
import '../theme/huzentra_theme.dart';

class SubtitleCard extends StatefulWidget {
  final Subtitle subtitle;
  final String targetLanguage;
  final ValueChanged<String> onTextUpdated;

  const SubtitleCard({
    super.key,
    required this.subtitle,
    required this.targetLanguage,
    required this.onTextUpdated,
  });

  @override
  State<SubtitleCard> createState() => _SubtitleCardState();
}

class _SubtitleCardState extends State<SubtitleCard> {
  bool _isExpanded = false;
  String? _inlineTranslation;
  bool _isLoadingTranslation = false;

  @override
  void didUpdateWidget(covariant SubtitleCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subtitle.text != widget.subtitle.text ||
        oldWidget.targetLanguage != widget.targetLanguage) {
      _inlineTranslation = null;
    }
  }

  Color _getToneColor(String tone) {
    switch (tone.toLowerCase()) {
      case 'positive':
        return HuzentraColors.aquaTeal;
      case 'angry':
        return const Color(0xFFE53935);
      case 'sad':
        return const Color(0xFF5C6BC0);
      case 'fear':
        return const Color(0xFF8E24AA);
      case 'questioning':
        return const Color(0xFFFB8C00);
      default:
        return HuzentraColors.mutedText;
    }
  }

  Future<void> _translateSingleLine() async {
    setState(() => _isLoadingTranslation = true);
    final result = await TranslationService.translateText(
      widget.subtitle.text,
      widget.targetLanguage,
    );
    if (!mounted) return;
    setState(() {
      _inlineTranslation = result;
      _isLoadingTranslation = false;
    });
  }

  Future<void> _copyText() async {
    await Clipboard.setData(ClipboardData(text: widget.subtitle.text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied cue #${widget.subtitle.index} to clipboard'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _showEditDialog() async {
    final updated = await showDialog<String>(
      context: context,
      builder: (context) => _EditCueDialog(
        cueIndex: widget.subtitle.index,
        initialText: widget.subtitle.text,
      ),
    );

    if (updated != null && updated.isNotEmpty) {
      widget.onTextUpdated(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tone = ToneService.detectTone(widget.subtitle.text);
    final accentColor = _getToneColor(tone);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      decoration: BoxDecoration(
        color: HuzentraColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: HuzentraColors.midnightNavy.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: _isExpanded
              ? accentColor.withValues(alpha: 0.5)
              : HuzentraColors.borderSubtle,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 3.5, color: accentColor),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(tone, accentColor),
                    const SizedBox(height: 10),
                    Text(
                      widget.subtitle.text,
                      style: const TextStyle(
                        fontSize: 15.5,
                        height: 1.48,
                        color: HuzentraColors.midnightNavy,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (_inlineTranslation != null) ...[
                      const Divider(height: 22),
                      Text(
                        _inlineTranslation!,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontStyle: FontStyle.italic,
                          color: HuzentraColors.royalBlue,
                        ),
                      ),
                    ],
                    if (_isExpanded) _buildActionMenu(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String tone, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: HuzentraColors.softIce,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '#${widget.subtitle.index}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: HuzentraColors.midnightNavy,
            ),
          ),
        ),
        const SizedBox(width: 6),
        const Icon(Icons.access_time_rounded, size: 13, color: HuzentraColors.mutedText),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            '${widget.subtitle.startTime} – ${widget.subtitle.endTime}',
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: HuzentraColors.mutedText,
              fontFamily: 'monospace',
            ),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          flex: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              tone.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: color,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionMenu() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Align(
        alignment: Alignment.centerRight,
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _actionIcon(Icons.edit_outlined, 'Edit Cue', _showEditDialog),
            _actionIcon(Icons.copy_rounded, 'Copy', _copyText),
            _actionIcon(
              _isLoadingTranslation ? Icons.hourglass_top_rounded : Icons.translate_rounded,
              'Translate (${widget.targetLanguage.toUpperCase()})',
              _isLoadingTranslation ? null : _translateSingleLine,
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionIcon(IconData icon, String tooltip, VoidCallback? onTap) {
    return IconButton.filledTonal(
      onPressed: onTap,
      icon: Icon(icon, size: 18, color: HuzentraColors.royalBlue),
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: HuzentraColors.softIce,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _EditCueDialog extends StatefulWidget {
  final int cueIndex;
  final String initialText;

  const _EditCueDialog({
    required this.cueIndex,
    required this.initialText,
  });

  @override
  State<_EditCueDialog> createState() => _EditCueDialogState();
}

class _EditCueDialogState extends State<_EditCueDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit Cue #${widget.cueIndex}'),
      content: TextField(
        controller: _controller,
        maxLines: 5,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: 'Enter updated subtitle text',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}