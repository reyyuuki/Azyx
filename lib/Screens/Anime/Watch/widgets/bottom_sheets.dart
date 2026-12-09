import 'dart:math' as math;
import 'package:anymex_extension_runtime_bridge/anymex_extension_runtime_bridge.dart'
    show Video;
import 'package:azyx/Controllers/source/source_controller.dart';
import 'package:azyx/Models/anime_all_data.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:media_kit/media_kit.dart';

String _formatStreamType(String url) {
  final lower = url.toLowerCase();
  if (lower.contains('.m3u8')) return 'HLS';
  if (lower.contains('.mpd')) return 'DASH';
  if (lower.contains('.mp4')) return 'MP4';
  return 'STREAM';
}

String _extractHost(String url) {
  final uri = Uri.tryParse(url);
  if (uri != null && uri.host.isNotEmpty) {
    return uri.host;
  }
  return 'Direct Stream';
}

String? _extractResolutionBadge(String text) {
  final match = RegExp(
    r'(2160p|4K|1440p|1080p|720p|480p|360p|240p)',
    caseSensitive: false,
  ).firstMatch(text);
  return match?.group(1)?.toUpperCase();
}

void showQualitySheet(
  BuildContext context,
  Rx<AnimeAllData> animeData,
  Player? player,
  Rx<Duration> position,
  Rx<bool> isPotraitOrientaion, {
  VoidCallback? onLinkSelected,
  Future<void> Function(Video item, Map<String, String> headers)? onSelectVideo,
}) {
  final cs = Theme.of(context).colorScheme;
  final urls = animeData.value.episodeUrls;
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Stream Links & Quality',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      final mediaQuery = MediaQuery.of(dialogContext);
      final drawerWidth = math.min(440.0, mediaQuery.size.width * 0.9);
      return Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: drawerWidth,
            height: mediaQuery.size.height,
            padding: EdgeInsets.fromLTRB(
              16,
              14 + mediaQuery.padding.top,
              16 + mediaQuery.padding.right,
              16 + mediaQuery.padding.bottom,
            ),
            decoration: BoxDecoration(
              color: cs.surface.withValues(alpha: 0.96),
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(24),
              ),
              border: Border(
                left: BorderSide(
                  color: cs.outlineVariant.withValues(alpha: 0.25),
                  width: 0.9,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 28,
                  offset: const Offset(-6, 0),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: cs.primary.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Icon(Icons.hd_rounded, color: cs.primary, size: 21),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AzyXText(
                            text: 'Stream Links & Quality',
                            fontSize: 16,
                            fontVariant: FontVariant.bold,
                            color: cs.onSurface,
                          ),
                          Text(
                            '${urls.length} ${urls.length == 1 ? 'server' : 'servers'} available',
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(
                  height: 1,
                  color: cs.outlineVariant.withValues(alpha: 0.18),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: urls.isEmpty
                      ? Center(
                          child: Text(
                            'No stream links available',
                            style: TextStyle(color: cs.onSurfaceVariant),
                          ),
                        )
                      : ListView.separated(
                          physics: const BouncingScrollPhysics(),
                          itemCount: urls.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = urls[index];
                            final isSelected = item.url == animeData.value.url;
                            final rawTitle = item.title?.trim() ?? '';
                            final rawQuality = item.quality.trim();
                            final title =
                                (rawTitle.isNotEmpty &&
                                    rawTitle.toLowerCase() != 'null')
                                ? rawTitle
                                : (rawQuality.isNotEmpty &&
                                      rawQuality.toLowerCase() != 'null')
                                ? rawQuality
                                : 'Server ${index + 1}';
                            final format = _formatStreamType(item.url);
                            final host = _extractHost(item.url);
                            final resBadge = _extractResolutionBadge(
                              '$rawTitle $rawQuality',
                            );
                            final subCount = item.subtitles?.length ?? 0;
                            final subLangs = (item.subtitles ?? [])
                                .map((s) => (s.label ?? '').trim())
                                .where((s) => s.isNotEmpty)
                                .take(3)
                                .join(', ');
                            final audioCount = item.audios?.length ?? 0;
                            final headerKeys = (item.headers ?? {}).keys
                                .where((k) => k.trim().isNotEmpty)
                                .toList();
                            final lowerMeta = '$rawTitle $rawQuality'
                                .toLowerCase();
                            final isDub = lowerMeta.contains('dub');
                            final isSub = lowerMeta.contains('sub');
                            return Material(
                              color: isSelected
                                  ? cs.primary.withValues(alpha: 0.14)
                                  : cs.surfaceContainerHighest.withValues(
                                      alpha: 0.32,
                                    ),
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  onLinkSelected?.call();
                                  animeData.value.url = item.url;
                                  final baseUrl =
                                      sourceController
                                          .activeSource
                                          .value
                                          ?.baseUrl ??
                                      '';
                                  final headers = <String, String>{
                                    'Referer':
                                        item.headers?['referer'] ??
                                        item.headers?['Referer'] ??
                                        baseUrl,
                                    'Origin':
                                        item.headers?['origin'] ??
                                        item.headers?['Origin'] ??
                                        baseUrl,
                                    'User-Agent':
                                        item.headers?['user-agent'] ??
                                        item.headers?['User-Agent'] ??
                                        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
                                  };
                                  if (onSelectVideo != null) {
                                    onSelectVideo(item, headers);
                                  } else {
                                    player?.open(
                                      Media(
                                        item.url,
                                        start: position.value,
                                        httpHeaders: headers,
                                      ),
                                    );
                                  }
                                  Navigator.pop(dialogContext);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(13),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected
                                          ? cs.primary.withValues(alpha: 0.55)
                                          : cs.outlineVariant.withValues(
                                              alpha: 0.2,
                                            ),
                                      width: isSelected ? 1.3 : 0.7,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 34,
                                            height: 34,
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? cs.primary
                                                  : cs.surfaceContainerHighest
                                                        .withValues(
                                                          alpha: 0.75,
                                                        ),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            alignment: Alignment.center,
                                            child: Icon(
                                              isSelected
                                                  ? Icons.check_rounded
                                                  : Icons.play_arrow_rounded,
                                              color: isSelected
                                                  ? cs.onPrimary
                                                  : cs.onSurfaceVariant,
                                              size: 19,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  title,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: isSelected
                                                        ? cs.primary
                                                        : cs.onSurface,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  host,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: cs.onSurfaceVariant,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Copy link',
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(
                                              minWidth: 30,
                                              minHeight: 30,
                                            ),
                                            icon: Icon(
                                              Icons.copy_rounded,
                                              size: 16,
                                              color: cs.onSurfaceVariant,
                                            ),
                                            onPressed: () {
                                              Clipboard.setData(
                                                ClipboardData(text: item.url),
                                              );
                                              azyxSnackBar(
                                                'Stream URL copied',
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          _LinkMetaChip(
                                            label: format,
                                            color: cs.primary,
                                            bgColor: cs.primary.withValues(
                                              alpha: 0.14,
                                            ),
                                          ),
                                          if (resBadge != null)
                                            _LinkMetaChip(
                                              label: resBadge,
                                              color: cs.tertiary,
                                              bgColor: cs.tertiary.withValues(
                                                alpha: 0.14,
                                              ),
                                            ),
                                          if (rawQuality.isNotEmpty &&
                                              rawQuality.toLowerCase() !=
                                                  'null' &&
                                              rawQuality != title &&
                                              rawQuality.toUpperCase() !=
                                                  resBadge)
                                            _LinkMetaChip(
                                              label: rawQuality,
                                              color: cs.onSurface,
                                              bgColor: cs
                                                  .surfaceContainerHighest,
                                            ),
                                          if (isDub || isSub)
                                            _LinkMetaChip(
                                              label: isDub ? 'DUB' : 'SUB',
                                              color: cs.secondary,
                                              bgColor: cs.secondary.withValues(
                                                alpha: 0.14,
                                              ),
                                            ),
                                          if (subCount > 0)
                                            _LinkMetaChip(
                                              label: subLangs.isNotEmpty
                                                  ? '$subCount sub ($subLangs)'
                                                  : '$subCount sub',
                                              color: cs.onSurfaceVariant,
                                              bgColor: cs
                                                  .surfaceContainerHighest,
                                            ),
                                          if (audioCount > 0)
                                            _LinkMetaChip(
                                              label: '$audioCount audio',
                                              color: cs.onSurfaceVariant,
                                              bgColor: cs
                                                  .surfaceContainerHighest,
                                            ),
                                          if (headerKeys.isNotEmpty)
                                            _LinkMetaChip(
                                              label:
                                                  'Headers: ${headerKeys.join(', ')}',
                                              color: cs.onSurfaceVariant,
                                              bgColor: cs
                                                  .surfaceContainerHighest,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: cs.surface.withValues(
                                            alpha: 0.55,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: cs.outlineVariant.withValues(
                                              alpha: 0.14,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          item.url,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontFamily: 'monospace',
                                            color: cs.onSurfaceVariant
                                                .withValues(alpha: 0.85),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}

class _LinkMetaChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;

  const _LinkMetaChip({
    required this.label,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

void showSpeedBottomList(
  BuildContext context,
  List<double> speedList,
  Rx<double> selectedSpeed,
  Player player,
  Rx<bool> isPotraitOrientaion,
) {
  final cs = Theme.of(context).colorScheme;
  showModalBottomSheet(
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, speedState) {
          return Container(
            constraints: BoxConstraints(
              maxWidth: 460,
              maxHeight: isPotraitOrientaion.value
                  ? MediaQuery.of(context).size.height * 0.56
                  : MediaQuery.of(context).size.height * 0.85,
            ),
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              16 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border(
                top: BorderSide(
                  color: cs.outlineVariant.withValues(alpha: 0.2),
                  width: 0.8,
                ),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: cs.onSurfaceVariant.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.speed_rounded,
                        color: cs.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AzyXText(
                            text: 'Playback Speed',
                            fontVariant: FontVariant.bold,
                            fontSize: 17,
                            color: cs.onSurface,
                          ),
                          Text(
                            'Current: ${selectedSpeed.value}x',
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    itemCount: speedList.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final speed = speedList[index];
                      final isSelected = speed == selectedSpeed.value;
                      return Material(
                        color: isSelected
                            ? cs.primary.withValues(alpha: 0.14)
                            : cs.surfaceContainerHighest.withValues(
                                alpha: 0.35,
                              ),
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            speedState(() {
                              selectedSpeed.value = speed;
                              player.setRate(speed);
                            });
                            Navigator.pop(context);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected
                                    ? cs.primary.withValues(alpha: 0.5)
                                    : cs.outlineVariant.withValues(alpha: 0.18),
                                width: isSelected ? 1.2 : 0.6,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.speed_rounded,
                                  size: 19,
                                  color: isSelected
                                      ? cs.primary
                                      : cs.onSurfaceVariant,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    '${speed}x',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? cs.primary
                                          : cs.onSurface,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: cs.primary,
                                    size: 20,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
