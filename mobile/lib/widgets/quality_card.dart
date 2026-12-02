import 'package:flutter/material.dart';
import '../models/enhance_result.dart';

class QualityCard extends StatelessWidget {
  final String title;
  final QualityScores scores;
  final bool isPrimary;

  const QualityCard({
    super.key,
    required this.title,
    required this.scores,
    required this.isPrimary,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: isPrimary ? 2 : 0,
      color: isPrimary ? colorScheme.primaryContainer : colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isPrimary
            ? BorderSide.none
            : BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              '${scores.overall}/100',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: _scoreColor(scores.overall, colorScheme),
                  ),
            ),
            const Divider(height: 20),
            _ScoreRow('Brightness', scores.brightness),
            _ScoreRow('Contrast', scores.contrast),
            _ScoreRow('Noise', scores.noise, inverted: true),
            _ScoreRow('Color Cast', scores.colorCast, inverted: true),
            _ScoreRow('Sharpness', scores.sharpness),
          ],
        ),
      ),
    );
  }

  Color _scoreColor(int score, ColorScheme cs) {
    if (score >= 70) return cs.primary;
    if (score >= 40) return cs.tertiary;
    return cs.error;
  }
}

class _ScoreRow extends StatelessWidget {
  final String label;
  final int value;
  final bool inverted;

  const _ScoreRow(this.label, this.value, {this.inverted = false});

  @override
  Widget build(BuildContext context) {
    final displayValue = inverted ? (100 - value) : value;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '$displayValue',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
