import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../models/enhance_result.dart';
import '../widgets/before_after.dart';
import '../widgets/quality_card.dart';
import '../widgets/speed_chart.dart';

class ResultScreen extends StatefulWidget {
  final File originalImage;
  final EnhanceResult result;

  const ResultScreen({
    super.key,
    required this.originalImage,
    required this.result,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _saved = false;
  bool _saving = false;

  Uint8List get _enhancedBytes => base64Decode(widget.result.enhancedImageBase64);

  Future<void> _saveImage() async {
    setState(() => _saving = true);
    try {
      final dir = await getExternalStorageDirectory();
      if (dir == null) throw Exception('Storage not available');

      final picturesDir = Directory('${dir.parent.parent.parent.parent.path}/Pictures/SnapFix');
      if (!await picturesDir.exists()) {
        await picturesDir.create(recursive: true);
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${picturesDir.path}/snapfix_$timestamp.jpg');
      await file.writeAsBytes(_enhancedBytes);

      if (!mounted) return;
      setState(() => _saved = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved to ${file.path}'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Save failed: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Results'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _saved || _saving ? null : _saveImage,
            icon: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(_saved ? Icons.check_circle : Icons.download),
            tooltip: _saved ? 'Saved' : 'Save to gallery',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BeforeAfterWidget(
              originalImage: widget.originalImage,
              enhancedImageBytes: _enhancedBytes,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saved || _saving ? null : _saveImage,
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(_saved ? Icons.check_circle : Icons.download),
              label: Text(_saved ? 'Saved to Gallery' : 'Save Enhanced Photo'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                backgroundColor: _saved ? colorScheme.tertiary : null,
              ),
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
                    scores: widget.result.beforeScores,
                    isPrimary: false,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: QualityCard(
                    title: 'After',
                    scores: widget.result.afterScores,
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
              children: widget.result.appliedFixes.map((fix) {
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
            SpeedChart(speed: widget.result.speed),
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
