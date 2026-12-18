import 'package:azyx/Screens/Anime/Watch/preview/seek_preview_engine.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:media_kit_video/media_kit_video.dart';

class SeekPreviewCard extends StatelessWidget {
  final SeekPreviewEngine engine;
  final Duration position;

  const SeekPreviewCard({
    super.key,
    required this.engine,
    required this.position,
  });

  String _formatDuration(Duration d) {
    final total = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const cardWidth = 160.0;
    const videoHeight = 90.0;

    return Container(
      width: cardWidth,
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.45),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.48),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: cardWidth,
            height: videoHeight,
            child: Obx(() {
              final ready = engine.hasThumbnail.value;
              final controller = engine.controller;
              if (ready && controller != null) {
                return Video(
                  controller: controller,
                  controls: NoVideoControls,
                  fit: BoxFit.cover,
                );
              }
              return Container(
                color: Colors.black,
                alignment: Alignment.center,
                child: Icon(
                  Icons.play_circle_outline_rounded,
                  color: cs.onSurfaceVariant.withValues(alpha: 0.55),
                  size: 30,
                ),
              );
            }),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Text(
              _formatDuration(position),
              style: TextStyle(
                fontFamily: 'Poppins-Bold',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
