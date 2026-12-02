import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';

class BeforeAfterWidget extends StatefulWidget {
  final File originalImage;
  final Uint8List enhancedImageBytes;

  const BeforeAfterWidget({
    super.key,
    required this.originalImage,
    required this.enhancedImageBytes,
  });

  @override
  State<BeforeAfterWidget> createState() => _BeforeAfterWidgetState();
}

class _BeforeAfterWidgetState extends State<BeforeAfterWidget> {
  double _sliderPosition = 0.5;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height = constraints.maxHeight;

                return GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    setState(() {
                      _sliderPosition =
                          (details.localPosition.dx / width).clamp(0.0, 1.0);
                    });
                  },
                  child: Stack(
                    children: [
                      // Enhanced (full, behind)
                      SizedBox(
                        width: width,
                        height: height,
                        child: Image.memory(
                          widget.enhancedImageBytes,
                          fit: BoxFit.cover,
                        ),
                      ),
                      // Original (clipped)
                      ClipRect(
                        clipper: _LeftClipper(_sliderPosition),
                        child: SizedBox(
                          width: width,
                          height: height,
                          child: Image.file(
                            widget.originalImage,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      // Divider line
                      Positioned(
                        left: width * _sliderPosition - 1.5,
                        top: 0,
                        bottom: 0,
                        child: Container(
                          width: 3,
                          color: Colors.white,
                        ),
                      ),
                      // Handle
                      Positioned(
                        left: width * _sliderPosition - 20,
                        top: height / 2 - 20,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.swap_horiz,
                            color: Colors.black87,
                            size: 24,
                          ),
                        ),
                      ),
                      // Labels
                      Positioned(
                        left: 12,
                        top: 12,
                        child: _Label('Before'),
                      ),
                      Positioned(
                        right: 12,
                        top: 12,
                        child: _Label('After'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Drag to compare',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

class _LeftClipper extends CustomClipper<Rect> {
  final double position;

  _LeftClipper(this.position);

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(0, 0, size.width * position, size.height);
  }

  @override
  bool shouldReclip(_LeftClipper oldClipper) => position != oldClipper.position;
}

class _Label extends StatelessWidget {
  final String text;

  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
