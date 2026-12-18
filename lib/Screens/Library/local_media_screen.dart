import 'dart:io';
import 'package:azyx/Database/isar_models/episode_class.dart';
import 'package:azyx/Models/anime_all_data.dart';
import 'package:azyx/Screens/Anime/Watch/watch_screen.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:azyx/utils/local_thumbnail_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:path/path.dart' as p;

class LocalMediaScreen extends StatefulWidget {
  const LocalMediaScreen({super.key});

  @override
  State<LocalMediaScreen> createState() => _LocalMediaScreenState();
}

class _LocalMediaScreenState extends State<LocalMediaScreen> {
  static const String _dirKey = 'local_media_dir';
  static const Set<String> _videoExts = {
    '.mp4',
    '.mkv',
    '.webm',
    '.avi',
    '.mov',
    '.m4v',
    '.flv',
    '.m3u8',
  };

  String? _currentDir;
  List<FileSystemEntity> _entries = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (Hive.isBoxOpen('offline-data')) {
      final saved = Hive.box('offline-data').get(_dirKey)?.toString();
      if (saved != null && saved.isNotEmpty && Directory(saved).existsSync()) {
        _loadDirectory(saved);
      }
    }
  }

  Future<void> _pickFolder() async {
    final selected = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Select Local Media Folder',
    );
    if (selected == null || selected.trim().isEmpty) return;
    if (Hive.isBoxOpen('offline-data')) {
      Hive.box('offline-data').put(_dirKey, selected);
    }
    await _loadDirectory(selected);
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: _videoExts.map((e) => e.substring(1)).toList(),
    );
    if (result == null || result.files.isEmpty) return;

    final files = result.files
        .where((f) => f.path != null && f.path!.isNotEmpty)
        .map((f) => File(f.path!))
        .toList();
    if (files.isEmpty) return;
    _playFiles(files, 0);
  }

  Future<void> _loadDirectory(String dirPath) async {
    setState(() {
      _isLoading = true;
      _currentDir = dirPath;
    });
    try {
      final dir = Directory(dirPath);
      final items = await dir.list(followLinks: false).toList();
      final filtered = items.where((entity) {
        if (entity is Directory) return true;
        if (entity is File) {
          return _videoExts.contains(p.extension(entity.path).toLowerCase());
        }
        return false;
      }).toList();

      filtered.sort((a, b) {
        if (a is Directory && b is! Directory) return -1;
        if (a is! Directory && b is Directory) return 1;
        return p.basename(a.path).toLowerCase().compareTo(
              p.basename(b.path).toLowerCase(),
            );
      });

      if (mounted) {
        setState(() {
          _entries = filtered;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      azyxSnackBar('Unable to read folder: $e');
    }
  }

  void _playFiles(List<File> files, int startIndex) {
    final episodes = <Episode>[];
    for (int i = 0; i < files.length; i++) {
      final file = files[i];
      episodes.add(
        Episode(
          number: '${i + 1}',
          url: file.path,
          title: p.basenameWithoutExtension(file.path),
        ),
      );
    }

    final target = files[startIndex];
    final folderName = p.basename(target.parent.path);
    final playerData = AnimeAllData(
      id: 'local_${target.parent.path.hashCode}',
      title: folderName.isNotEmpty
          ? folderName
          : p.basenameWithoutExtension(target.path),
      episodeTitle: p.basenameWithoutExtension(target.path),
      number: '${startIndex + 1}',
      url: target.path,
      episodeList: episodes,
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => WatchScreen(playerData: playerData)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final topInset = AzyxTitleBar.isDesktop ? 42.0 : 0.0;
    final videoFiles = _entries.whereType<File>().toList();

    return Scaffold(
      backgroundColor: cs.surface,
      body: AzyXGradientContainer(
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.only(top: topInset),
            child: Column(
              children: [
                _buildHeader(cs),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildActionsRow(cs),
                ),
                if (_currentDir != null) ...[
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildPathBar(cs),
                  ),
                ],
                const SizedBox(height: 10),
                Expanded(child: _buildBody(cs, videoFiles)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          InkWell(
            onTap: () => Get.back(),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.36),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.18),
                  width: 0.85,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(Broken.arrow_left_2, size: 18, color: cs.onSurface),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'OFFLINE PLAYER',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: cs.primary,
                  ),
                ),
                Text(
                  'Local Media',
                  style: TextStyle(
                    fontFamily: 'Poppins-Bold',
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionsRow(ColorScheme cs) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _pickFiles,
            icon: const Icon(Icons.video_file_rounded, size: 18),
            label: const Text(
              'Open Video File',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: cs.primary,
              foregroundColor: cs.onPrimary,
              elevation: 0,
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _pickFolder,
            icon: const Icon(Icons.folder_open_rounded, size: 18),
            label: const Text(
              'Browse Folder',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: cs.onSurface,
              side: BorderSide(
                color: cs.outlineVariant.withValues(alpha: 0.28),
                width: 0.9,
              ),
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPathBar(ColorScheme cs) {
    final parent = Directory(_currentDir!).parent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.16),
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => _loadDirectory(parent.path),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                Icons.arrow_upward_rounded,
                size: 16,
                color: cs.primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _currentDir!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(ColorScheme cs, List<File> videoFiles) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_currentDir == null || _entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(20),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.movie_filter_rounded,
                  size: 30,
                  color: cs.primary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _currentDir == null
                    ? 'Play local videos & episodes'
                    : 'No video files in this folder',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Supports MP4, MKV, WEBM, AVI, MOV, and M3U8 with full AzyX player controls & seek previews.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: _entries.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final entity = _entries[index];
        final isDir = entity is Directory;
        final name = p.basename(entity.path);

        return InkWell(
          onTap: () {
            if (isDir) {
              _loadDirectory(entity.path);
            } else if (entity is File) {
              final vidIndex = videoFiles.indexWhere(
                (f) => f.path == entity.path,
              );
              _playFiles(videoFiles, vidIndex >= 0 ? vidIndex : 0);
            }
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.32),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.16),
                width: 0.8,
              ),
            ),
            child: Row(
              children: [
                if (isDir)
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cs.secondary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.folder_rounded,
                      color: cs.secondary,
                      size: 20,
                    ),
                  )
                else
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 64,
                      height: 44,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          LocalVideoThumbnail(
                            videoPath: entity.path,
                            width: 64,
                            height: 44,
                            fallback: Container(
                              color: cs.primary.withValues(alpha: 0.14),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.play_arrow_rounded,
                                color: cs.primary,
                                size: 20,
                              ),
                            ),
                          ),
                          Container(
                            color: Colors.black.withValues(alpha: 0.2),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: cs.onSurfaceVariant,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
