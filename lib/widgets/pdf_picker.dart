import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../theme.dart';
import 'glass_container.dart';
import 'dart:ui' as ui;

class PdfPicker extends StatelessWidget {
  final PlatformFile? selectedFile;
  final VoidCallback onPickFile;
  final VoidCallback onRemoveFile;

  const PdfPicker({
    super.key,
    required this.selectedFile,
    required this.onPickFile,
    required this.onRemoveFile,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: selectedFile == null ? onPickFile : null,
      child: CustomPaint(
        painter: _DottedBorderPainter(
          color: AppTheme.accentCyan.withValues(
            alpha: 0.5,
          ), // Softer, glowing border
          strokeWidth: 2.0, // Thicker border
          gap: 6,
          radius: 20,
        ),
        child: GlassContainer(
          radius: 20,
          opacity: 0.3, // Ignored now as we use glassBackground in widget
          child: SizedBox(
            width: double.infinity,
            height: 200,
            child: selectedFile == null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.accentCyan.withValues(alpha: 0.1),
                        ),
                        child: const Icon(
                          Icons.cloud_upload_rounded,
                          size: 40,
                          color: AppTheme.accentCyan,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Click to upload PDF',
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Max size: 10MB',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.green.withValues(alpha: 0.1),
                        ),
                        child: const Icon(
                          Icons.check_circle_rounded,
                          size: 40,
                          color: Colors.greenAccent,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Text(
                          selectedFile!.name,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: onRemoveFile,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Change File'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.accentCyan,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _DottedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;
  final double radius;

  _DottedBorderPainter({
    required this.color,
    this.strokeWidth = 1.0,
    this.gap = 5.0,
    this.radius = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );

    final Path path = Path()..addRRect(rrect);
    final ui.PathMetric metric = path.computeMetrics().first;

    double distance = 0.0;
    while (distance < metric.length) {
      final double len = distance + gap;
      if (len < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + gap), paint);
      } else {
        canvas.drawPath(metric.extractPath(distance, metric.length), paint);
      }
      distance += gap * 2;
    }
  }

  @override
  bool shouldRepaint(_DottedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.gap != gap ||
        oldDelegate.radius != radius;
  }
}
