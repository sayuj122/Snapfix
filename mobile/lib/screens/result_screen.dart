import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/enhance_result.dart';
import '../widgets/before_after.dart';
import '../widgets/quality_card.dart';
import '../widgets/speed_chart.dart';

class ResultScreen extends StatelessWidget {
  final File originalImage;
  final EnhanceResult result;

  const ResultScreen({
    super.key,
    required this.originalImage,
    required this.result,
  });

  Uint8List get _enhancedBytes => base64Decode(result.enhancedImageBase64);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Results'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BeforeAfterWidget(
              originalImage: originalImage,
              enhancedImageBytes: _enhancedBytes,
            ),
            const SizedBox(height: 24),
            Text(
              'Quality Scores',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: QualityCard(
                    title: 'Before',
                    scores: result.beforeScores,
                    isPrimary: false,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: QualityCard(
                    title: 'After',
                    scores: result.afterScores,
                    isPrimary: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Applied Fixes',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: result.appliedFixes.map((fix) {
                return Chip(
                  avatar: const Icon(Icons.check_circle, size: 18),
                  label: Text(_fixLabel(fix)),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            Text(
              'Speed: Python vs Rust',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            SpeedChart(speed: result.speed),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  String _fixLabel(String fix) {
    switch (fix) {
      case 'clahe':
        return 'Contrast (CLAHE)';
      case 'white_balance':
        return 'White Balance';
      case 'gamma':
        return 'Exposure';
      case 'denoise':
        return 'Denoise';
      case 'sharpen':
        return 'Sharpen';
      default:
        return fix;
    }
  }
}
