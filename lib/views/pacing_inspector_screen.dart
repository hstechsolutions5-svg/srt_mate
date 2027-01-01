import 'package:flutter/material.dart';
import '../models/subtitle_model.dart';
import '../theme/huzentra_theme.dart';

class _CueMetric {
  final Subtitle cue;
  final int startMs;
  final int endMs;
  final double durationSec;
  final int wordCount;
  final double wps;
  final bool hasSpeakerDash;

  const _CueMetric({
    required this.cue,
    required this.startMs,
    required this.endMs,
    required this.durationSec,
    required this.wordCount,
    required this.wps,
    required this.hasSpeakerDash,
  });

  String get speedLabel {
    if (wps > 3.5) return 'Fast';
    if (wps < 1.6) return 'Slow';
    return 'Ideal';
  }
}

class _SilenceGap {
  final Subtitle before;
  final Subtitle after;
  final double gapSeconds;

  const _SilenceGap({
    required this.before,
    required this.after,
    required this.gapSeconds,
  });
}

class PacingInspectorScreen extends StatefulWidget {
  final List<Subtitle> subtitles;
  final String? filename;

  const PacingInspectorScreen({
    super.key,
    required this.subtitles,
    this.filename,
  });

  @override
  State<PacingInspectorScreen> createState() => _PacingInspectorScreenState();
}

class _PacingInspectorScreenState extends State<PacingInspectorScreen> {
  double _gapThresholdSec = 2.0;
  String _selectedTab = 'Gaps';

  static int _parseSrtTimeMs(String raw) {
    final cleaned = raw.trim().replaceAll('.', ',');
    final parts = cleaned.split(',');
    if (parts.isEmpty) return 0;
    final hms = parts[0].split(':');
    if (hms.length != 3) return 0;
    final h = int.tryParse(hms[0]) ?? 0;
    final m = int.tryParse(hms[1]) ?? 0;
    final s = int.tryParse(hms[2]) ?? 0;
    final ms = parts.length > 1
        ? int.tryParse(parts[1].padRight(3, '0').substring(0, 3)) ?? 0
        : 0;
    return (((h * 60 + m) * 60 + s) * 1000) + ms;
  }

  static Color _speedColor(double wps) {
    if (wps > 3.5) return const Color(0xFFD93025);
    if (wps < 1.6) return HuzentraColors.horizonBlue;
    return const Color(0xFF0E9F6E);
  }

  List<_CueMetric> _buildMetrics() {
    final wordRegex = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
    return widget.subtitles.map((cue) {
      final startMs = _parseSrtTimeMs(cue.startTime);
      final endMs = _parseSrtTimeMs(cue.endTime);
      final durationSec = ((endMs - startMs).clamp(200, 3600000)) / 1000.0;
      final stripped = cue.text.replaceAll(RegExp(r'<[^>]*>'), '').trim();
      final words = stripped
          .split(wordRegex)
          .where((w) => w.isNotEmpty)
          .length;
      final wps = words / durationSec;
      final hasSpeakerDash =
          stripped.startsWith('-') || stripped.contains('\n-');

      return _CueMetric(
        cue: cue,
        startMs: startMs,
        endMs: endMs,
        durationSec: durationSec,
        wordCount: words,
        wps: wps,
        hasSpeakerDash: hasSpeakerDash,
      );
    }).toList();
  }

  List<_SilenceGap> _findGaps(List<_CueMetric> metrics) {
    final gaps = <_SilenceGap>[];
    for (int i = 0; i < metrics.length - 1; i++) {
      final current = metrics[i];
      final next = metrics[i + 1];
      final gapSec = (next.startMs - current.endMs) / 1000.0;
      if (gapSec >= _gapThresholdSec) {
        gaps.add(
          _SilenceGap(
            before: current.cue,
            after: next.cue,
            gapSeconds: gapSec,
          ),
        );
      }
    }
    return gaps;
  }

  @override
  Widget build(BuildContext context) {
    final metrics = _buildMetrics();
    final gaps = _findGaps(metrics);

    final avgWps = metrics.isEmpty
        ? 0.0
        : metrics.map((m) => m.wps).reduce((a, b) => a + b) / metrics.length;
    final maxWps = metrics.isEmpty
        ? 0.0
        : metrics.map((m) => m.wps).reduce((a, b) => a > b ? a : b);
    final dialogueCues = metrics.where((m) => m.hasSpeakerDash).length;

    final filteredMetrics = metrics.where((m) {
      if (_selectedTab == 'Fast') return m.wps > 3.5;
      if (_selectedTab == 'Slow') return m.wps < 1.6;
      if (_selectedTab == 'Dialogue') return m.hasSpeakerDash;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pacing & Silence Inspector'),
            if (widget.filename != null)
              Text(
                widget.filename!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: HuzentraColors.mutedText,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ),
      body: SafeArea(
        child: widget.subtitles.isEmpty
            ? const Center(
          child: Text(
            'Open an .srt file first to inspect pacing and gaps.',
            style: TextStyle(color: HuzentraColors.mutedText),
          ),
        )
            : Column(
          children: [
            // KPI Strip
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Row(
                children: [
                  _kpiTile(
                    'AVG PACE',
                    '${avgWps.toStringAsFixed(1)} w/s',
                    HuzentraColors.royalBlue,
                  ),
                  const SizedBox(width: 8),
                  _kpiTile(
                    'PEAK PACE',
                    '${maxWps.toStringAsFixed(1)} w/s',
                    maxWps > 3.5
                        ? const Color(0xFFD93025)
                        : const Color(0xFF0E9F6E),
                  ),
                  const SizedBox(width: 8),
                  _kpiTile(
                    'GAPS',
                    '${gaps.length}',
                    const Color(0xFFD97706),
                  ),
                  const SizedBox(width: 8),
                  _kpiTile(
                    'DIALOGUE',
                    '$dialogueCues',
                    HuzentraColors.aquaTeal,
                  ),
                ],
              ),
            ),

            // Pacing Heatmap Strip
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: HuzentraColors.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: HuzentraColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SPEAKING-PACE HEATMAP',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: HuzentraColors.midnightNavy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      height: 16,
                      child: Row(
                        children: metrics
                            .map(
                              (m) => Expanded(
                            child: Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 0.4,
                              ),
                              color: _speedColor(m.wps),
                            ),
                          ),
                        )
                            .toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: const [
                      _LegendDot(color: HuzentraColors.horizonBlue, label: 'Slow (<1.6)'),
                      SizedBox(width: 12),
                      _LegendDot(color: Color(0xFF0E9F6E), label: 'Ideal'),
                      SizedBox(width: 12),
                      _LegendDot(color: Color(0xFFD93025), label: 'Fast (>3.5 w/s)'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        'Silence gap threshold: ${_gapThresholdSec.toStringAsFixed(1)}s',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: HuzentraColors.midnightNavy,
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: _gapThresholdSec,
                          min: 1.0,
                          max: 5.0,
                          divisions: 8,
                          activeColor: HuzentraColors.royalBlue,
                          onChanged: (val) =>
                              setState(() => _gapThresholdSec = val),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // Filter Tabs
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: ['Gaps', 'All', 'Fast', 'Slow', 'Dialogue']
                    .map((tab) {
                  final selected = _selectedTab == tab;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(tab),
                      selected: selected,
                      onSelected: (_) => setState(() => _selectedTab = tab),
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

            // List content
            Expanded(
              child: _selectedTab == 'Gaps'
                  ? (gaps.isEmpty
                  ? Center(
                child: Text(
                  'No silence gaps ≥ ${_gapThresholdSec.toStringAsFixed(1)}s detected.',
                  style: const TextStyle(
                    color: HuzentraColors.mutedText,
                  ),
                ),
              )
                  : ListView.builder(
                padding:
                const EdgeInsets.fromLTRB(16, 4, 16, 28),
                itemCount: gaps.length,
                itemBuilder: (_, i) => _buildGapCard(gaps[i]),
              ))
                  : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                itemCount: filteredMetrics.length,
                itemBuilder: (_, i) =>
                    _buildMetricCard(filteredMetrics[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kpiTile(String label, String value, Color accent) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: HuzentraColors.surfaceWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: HuzentraColors.borderSubtle),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: HuzentraColors.mutedText,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGapCard(_SilenceGap gap) {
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
              const Icon(
                Icons.pause_circle_outline_rounded,
                color: Color(0xFFD97706),
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                '${gap.gapSeconds.toStringAsFixed(1)}s pause',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFD97706),
                ),
              ),
              const Spacer(),
              Text(
                '${gap.before.endTime.split(',').first} → ${gap.after.startTime.split(',').first}',
                style: const TextStyle(
                  fontSize: 10.5,
                  color: HuzentraColors.mutedText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Before (#${gap.before.index}): ${gap.before.cleanText}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: HuzentraColors.mutedText),
          ),
          const SizedBox(height: 3),
          Text(
            'After (#${gap.after.index}): ${gap.after.cleanText}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: HuzentraColors.midnightNavy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(_CueMetric m) {
    final badgeColor = _speedColor(m.wps);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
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
                '#${m.cue.index}  •  ${m.durationSec.toStringAsFixed(1)}s  •  ${m.wordCount} words',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: HuzentraColors.mutedText,
                ),
              ),
              if (m.hasSpeakerDash) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5F8F8),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'DIALOGUE',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      color: HuzentraColors.aquaTeal,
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
                  '${m.wps.toStringAsFixed(1)} w/s • ${m.speedLabel}',
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            m.cue.cleanText,
            style: const TextStyle(
              fontSize: 13,
              color: HuzentraColors.midnightNavy,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: HuzentraColors.mutedText,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}