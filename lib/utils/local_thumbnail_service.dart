import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class LocalThumbnailService {
  static final Map<String, Uint8List> _memCache = {};
  static final Map<String, String> _pathCache = {};
  static Future<void> _queue = Future.value();

  static bool isLocalVideoPath(String? path) {
    if (path == null || path.isEmpty) return false;
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return false;
    }
    return true;
  }

  static Future<Uint8List?> getThumbnail(String filePath) async {
    if (!isLocalVideoPath(filePath)) return null;
    final cleanPath = filePath.startsWith('file:')
        ? Uri.parse(filePath).toFilePath()
        : filePath;
    if (!File(cleanPath).existsSync()) return null;

    if (_memCache.containsKey(cleanPath)) {
      return _memCache[cleanPath];
    }

    final completer = Completer<Uint8List?>();
    _queue = _queue.then((_) async {
      try {
        final result = await _extractInternal(cleanPath);
        completer.complete(result);
      } catch (_) {
        completer.complete(null);
      }
    });
    return completer.future;
  }

  static Future<Uint8List?> _extractInternal(String filePath) async {
    if (_memCache.containsKey(filePath)) {
      return _memCache[filePath];
    }

    try {
      final cacheDir = await _getCacheDirectory();
      final hash = sha256.convert(utf8.encode(filePath)).toString();
      final cacheFile = File(p.join(cacheDir, '$hash.jpg'));
      if (await cacheFile.exists()) {
        final bytes = await cacheFile.readAsBytes();
        if (bytes.isNotEmpty) {
          _memCache[filePath] = bytes;
          _pathCache[filePath] = cacheFile.path;
          return bytes;
        }
      }

      final player = Player(
        configuration: const PlayerConfiguration(
          logLevel: MPVLogLevel.error,
          bufferSize: 4 * 1024 * 1024,
          libass: false,
        ),
      );
      try {
        final mpv = player.platform as dynamic;
        await mpv.setProperty('aid', 'no');
        await mpv.setProperty('sid', 'no');
        await mpv.setProperty('ao', 'null');
        await mpv.setProperty('volume', '0');
        await mpv.setProperty('hwdec', 'no');
        await mpv.setProperty('ytdl', 'no');
      } catch (_) {}

      VideoController(player);
      try {
        await player.open(Media(filePath), play: false);
        await player.stream.width
            .firstWhere((w) => w != null && w > 0)
            .timeout(const Duration(seconds: 4));

        final duration = player.state.duration;
        final target = duration > const Duration(seconds: 8)
            ? const Duration(seconds: 5)
            : Duration(milliseconds: (duration.inMilliseconds * 0.25).round());
        if (target > Duration.zero) {
          await player.seek(target);
          await Future.delayed(const Duration(milliseconds: 180));
        }

        final bytes = await player.screenshot(format: 'image/jpeg');
        if (bytes != null && bytes.isNotEmpty) {
          _memCache[filePath] = bytes;
          await cacheFile.writeAsBytes(bytes);
          _pathCache[filePath] = cacheFile.path;
          return bytes;
        }
      } finally {
        await player.dispose();
      }
    } catch (_) {}

    return null;
  }

  static Future<String> _getCacheDirectory() async {
    final tempDir = await getTemporaryDirectory();
    final thumbDir = Directory(p.join(tempDir.path, 'azyx_video_thumbs'));
    if (!await thumbDir.exists()) {
      await thumbDir.create(recursive: true);
    }
    return thumbDir.path;
  }
}

class LocalVideoThumbnail extends StatefulWidget {
  final String videoPath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? fallback;

  const LocalVideoThumbnail({
    super.key,
    required this.videoPath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallback,
  });

  @override
  State<LocalVideoThumbnail> createState() => _LocalVideoThumbnailState();
}

class _LocalVideoThumbnailState extends State<LocalVideoThumbnail> {
  late Future<Uint8List?> _future;

  @override
  void initState() {
    super.initState();
    _future = LocalThumbnailService.getThumbnail(widget.videoPath);
  }

  @override
  void didUpdateWidget(covariant LocalVideoThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoPath != widget.videoPath) {
      _future = LocalThumbnailService.getThumbnail(widget.videoPath);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final placeholder =
        widget.fallback ??
        Container(
          width: widget.width,
          height: widget.height,
          color: cs.surfaceContainerHigh,
          alignment: Alignment.center,
          child: Icon(Icons.movie_outlined, color: cs.onSurfaceVariant),
        );

    return FutureBuilder<Uint8List?>(
      future: _future,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes != null && bytes.isNotEmpty) {
          return Image.memory(
            bytes,
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
            gaplessPlayback: true,
          );
        }
        return placeholder;
      },
    );
  }
}
