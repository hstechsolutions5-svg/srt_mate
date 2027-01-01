import 'package:flutter/material.dart';
import '../models/subtitle_model.dart';
import '../services/tone_service.dart';
import '../theme/huzentra_theme.dart';

class ToneArcTimeline extends StatelessWidget {
  final List<Subtitle> subtitles;
  final String selectedTone;
  final ValueChanged<String> onToneSelected;
  final ValueChanged<Subtitle>? onCueTapped;

  const ToneArcTimeline({
    super.key,
    required this.subtitles,
    required this.selectedTone,
    required this.onToneSelected,
    this.onCueTapped,
  });

  static Color toneColor(String tone) {
    switch (tone) {
      case 'Positive':
        return const Color(0xFF0E9F6E);
      case 'Angry':
        return const Color(0xFFD93025);
      case 'Sad':
        return HuzentraColors.royalBlue;
      case 'Fear':
        return const Color(0xFF7C3AED);
      case 'Questioning':
        return const Color(0xFFD97706);
      default:
        return const Color(0xFF8A9AB5);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (subtitles.isEmpty) return const SizedBox.shrink();

    final tones = subtitles.map((c) => ToneService.detectTone(c.text)).toList();
    final counts = <String, int>{};
    for (final t in tones) {
      counts[t] = (counts[t] ?? 0) + 1;
    }

    final sortedCounts = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HuzentraColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HuzentraColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.show_chart_rounded,
                size: 17,
                color: HuzentraColors.royalBlue,
              ),
              const SizedBox(width: 6),
              const Text(
                'TONE-ARC TIMELINE',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: HuzentraColors.midnightNavy,
                ),
              ),
              const Spacer(),
              Text(
                'Tap segment to filter',
                style: const TextStyle(
                  fontSize: 10.5,
                  color: HuzentraColors.mutedText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Proportional sequential timeline strip
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 22,
              child: Row(
                children: List.generate(subtitles.length, (i) {
                  final cue = subtitles[i];
                  final tone = tones[i];
                  final color = toneColor(tone);
                  final isDimmed =
                      selectedTone != 'All' && selectedTone != tone;

                  return Expanded(
                    child: Tooltip(
                      message: '#${cue.index} (${cue.startTime.split(',').first}) • $tone',
                      child: InkWell(
                        onTap: () {
                          onToneSelected(
                            selectedTone == tone ? 'All' : tone,
                          );
                          onCueTapped?.call(cue);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.symmetric(horizontal: 0.4),
                          color: isDimmed ? color.withOpacity(0.22) : color,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),

          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                subtitles.first.startTime.split(',').first,
                style: const TextStyle(
                  fontSize: 10,
                  color: HuzentraColors.mutedText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitles.last.endTime.split(',').first,
                style: const TextStyle(
                  fontSize: 10,
                  color: HuzentraColors.mutedText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),
          // Compact interactive legend
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: sortedCounts.map((entry) {
              final tone = entry.key;
              final count = entry.value;
              final pct = ((count / subtitles.length) * 100).round();
              final active = selectedTone == tone;
              final color = toneColor(tone);

              return InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => onToneSelected(active ? 'All' : tone),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: active ? color : HuzentraColors.softIce,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: active ? color : HuzentraColors.borderSubtle,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: active ? Colors.white : color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$tone $count ($pct%)',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: active
                              ? Colors.white
                              : HuzentraColors.midnightNavy,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}