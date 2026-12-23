import 'dart:async';
import 'dart:developer';
import 'dart:math' hide log;
import 'package:anymex_extension_runtime_bridge/anymex_extension_runtime_bridge.dart';
import 'package:azyx/Controllers/services/service_handler.dart';
import 'package:azyx/Controllers/source/source_controller.dart';
import 'package:azyx/Database/isar_models/episode_class.dart';
import 'package:azyx/Models/anime_all_data.dart';
import 'package:azyx/Screens/Anime/Watch/watch_screen.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/Widgets/common/shimmer_effect.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';
class EpisodesList extends StatelessWidget {
  final List<Episode> episodeList;
  final String image;
  final String title;
  final String id;
  EpisodesList({
    super.key,
    required this.episodeList,
    required this.image,
    required this.title,
    required this.id,
  });
  final Rx<String> episodeTitle = ''.obs;
  final Rx<bool> hasError = false.obs;
  final RxList<Video> episodeUrls = <Video>[].obs;
  Future<void> fetchEpisodeLink(
    String url,
    String number,
    String setTitle,
    context,
  ) async {
    try {
      final episode = episodeList.firstWhereOrNull((e) => e.url == url);
      final response = await sourceController.activeSource.value!.methods
          .getVideoList(
            DEpisode(
              episodeNumber: number,
              url: url,
              sortMap: episode?.effectiveSortMap,
            ),
          );
      if (response.isNotEmpty) {
        log('response: ${response.first.quality}');
        episodeUrls.value = response;
        episodeTitle.value = setTitle;
      } else {
        hasError.value = true;
      }
    } catch (e) {
      hasError.value = true;
      log("Error while fetching episode url: $e");
    }
  }
  GestureDetector serverAzyXContainer(
    BuildContext context,
    String name,
    String url,
    String number,
  ) {
    return GestureDetector(
      onTap: () async {
        log("Selected URL: $url");
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => WatchScreen(
              playerData: AnimeAllData(
                url: url,
                episodeTitle: episodeTitle.value,
                title: title,
                number: number,
                image: image,
                id: id,
                episodeUrls: episodeUrls,
                episodeList: episodeList,
              ),
            ),
          ),
        );
        serviceHandler.currentMedia.value.status =
            serviceHandler.currentMedia.value.status;
      },
      child: AzyXContainer(
        margin: const EdgeInsets.all(10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            width: 1,
            color: Theme.of(context).colorScheme.inversePrimary,
          ),
        ),
        child: Center(
          child: AzyXText(
            text: name,
            fontSize: 18,
            fontVariant: FontVariant.bold,
          ),
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    void openEpisode(Episode episode) {
      episodeTitle.value = episode.title ?? '';
      hasError.value = false;
      final scrapeToken =
          'scrape_${DateTime.now().millisecondsSinceEpoch}_${episode.number}_${Random().nextInt(10000)}';
      final sourceEpisode = DEpisode(
        episodeNumber: episode.number,
        url: episode.url,
        sortMap: episode.effectiveSortMap,
      );
      log(
        '[EpisodesList] Tapped EP ${episode.number} url=${episode.url} sortMap=${sourceEpisode.sortMap}',
      );
      final methods = sourceController.activeSource.value!.methods;
      final nativeStream = methods.getVideoListStream(
        sourceEpisode,
        parameters: SourceParams(cancelToken: scrapeToken),
      );
      final stream = nativeStream ??
          () async* {
            try {
              final list = await methods.getVideoList(
                sourceEpisode,
                parameters: SourceParams(cancelToken: scrapeToken),
              );
              for (final video in list) {
                yield video;
              }
            } catch (e) {
              log('[EpisodesList] getVideoList error: $e');
            }
          }();
      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        isScrollControlled: true,
        enableDrag: true,
        elevation: 5,
        barrierColor: Colors.black87.withValues(alpha: 0.5),
        builder: (_) {
          return StreamEpisodeSheet(
            stream: stream,
            number: episode.number,
            title: title,
            image: image,
            id: id,
            episodeList: episodeList,
            episodeTitle: episodeTitle,
            hasError: hasError,
          );
        },
      ).whenComplete(() {
        sourceController.activeSource.value?.cancelRequest(scrapeToken);
      });
    }

    Widget buildEpisodeCard(Episode episode, {required bool isCompact}) {
      final thumbWidth = isCompact ? 114.0 : 132.0;
      return Material(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openEpisode(episode),
          child: SizedBox(
            height: 98,
            child: Row(
              children: [
                SizedBox(
                  width: thumbWidth,
                  height: 98,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(
                        imageUrl: image,
                        fit: BoxFit.cover,
                        placeholder: (context, url) =>
                            ShimmerEffect(height: 98, width: thumbWidth),
                      ),
                      Container(color: Colors.black.withValues(alpha: 0.25)),
                      Center(
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: colorScheme.onPrimary,
                            size: 19,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'EP ${episode.number}',
                            style: TextStyle(
                              color: colorScheme.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          episode.title ?? 'Episode ${episode.number}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.55),
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        if (w < 680) {
          return Column(
            children: [
              for (int i = 0; i < episodeList.length; i++) ...[
                buildEpisodeCard(episodeList[i], isCompact: false),
                if (i < episodeList.length - 1) const SizedBox(height: 8),
              ],
            ],
          );
        }

        final cols = w >= 1080 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            mainAxisExtent: 98,
          ),
          itemCount: episodeList.length,
          itemBuilder: (context, index) =>
              buildEpisodeCard(episodeList[index], isCompact: true),
        );
      },
    );
  }
}
class StreamEpisodeSheet extends StatefulWidget {
  final Stream<Video>? stream;
  final String number;
  final String title;
  final String image;
  final String id;
  final List<Episode> episodeList;
  final Rx<String> episodeTitle;
  final Rx<bool> hasError;
  const StreamEpisodeSheet({
    super.key,
    required this.stream,
    required this.number,
    required this.title,
    required this.image,
    required this.id,
    required this.episodeList,
    required this.episodeTitle,
    required this.hasError,
  });
  @override
  State<StreamEpisodeSheet> createState() => _StreamEpisodeSheetState();
}
class _StreamEpisodeSheetState extends State<StreamEpisodeSheet> {
  final RxList<Video> videos = <Video>[].obs;
  final RxBool isFetching = true.obs;
  final Set<String> seenUrls = {};
  StreamSubscription<Video>? _sub;
  @override
  void initState() {
    super.initState();
    _sub = widget.stream?.listen(
      (video) {
        final key = '${video.url}_${video.quality}';
        if (seenUrls.add(key)) {
          videos.add(video);
        }
      },
      onError: (e) {},
      onDone: () {
        isFetching.value = false;
        if (videos.isEmpty) {
          widget.hasError.value = true;
        }
      },
      cancelOnError: false,
    );
    if (widget.stream == null) {
      isFetching.value = false;
      widget.hasError.value = true;
    }
  }
  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
  String _videoLabel(Video video) {
    final t = video.title;
    if (t != null && t.isNotEmpty && t.toLowerCase() != 'null') return t;
    final q = video.quality;
    if (q.isNotEmpty && q != 'null') return q;
    return 'Stream';
  }
  String _streamFormatLabel(Video video) {
    final lower = video.url.toLowerCase();
    if (lower.contains('.m3u8')) return 'HLS';
    if (lower.contains('.mpd')) return 'DASH';
    if (lower.contains('.mp4')) return 'MP4';
    return 'STREAM';
  }
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: EdgeInsets.fromLTRB(
        18,
        12,
        18,
        16 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.18),
            width: 0.8,
          ),
        ),
      ),
      height: MediaQuery.of(context).size.height * 0.72,
      child: Column(
        children: [
          Container(
            width: 32,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.play_circle_outline_rounded,
                  color: colorScheme.onPrimaryContainer,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Choose Stream',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Obx(
                      () => Text(
                        widget.episodeTitle.value.isEmpty
                            ? 'Episode ${widget.number}'
                            : 'Episode ${widget.number} • ${widget.episodeTitle.value}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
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
          const SizedBox(height: 12),
          Obx(() {
            final fetching = isFetching.value;
            final videoList = videos.toList();
            return Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (fetching)
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 14,
                        color: colorScheme.primary,
                      ),
                    const SizedBox(width: 8),
                    Text(
                      fetching
                          ? (videoList.isEmpty
                                ? 'Searching for servers...'
                                : '${videoList.length} ${videoList.length == 1 ? 'server' : 'servers'} found • Searching...')
                          : '${videoList.length} ${videoList.length == 1 ? 'server' : 'servers'} available',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 14),
          Expanded(
            child: Obx(() {
              final fetching = isFetching.value;
              final hasErr = widget.hasError.value;
              final videoList = videos.toList();
              if (hasErr && videoList.isEmpty) {
                return Center(
                  child: _StreamSheetMessage(
                    icon: Icons.error_outline_rounded,
                    title: 'Unable to load stream links',
                    subtitle:
                        'This source did not return any playable links for this episode.',
                    color: colorScheme.error,
                  ),
                );
              }
              if (videoList.isEmpty && fetching) {
                return const Center(
                  child: SizedBox(
                    width: 32,
                    height: 32,
                    child: LoadingIndicatorM3E(),
                  ),
                );
              }
              return ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: videoList.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final video = videoList[index];
                  final format = _streamFormatLabel(video);
                  final subtitleCount = video.subtitles?.length ?? 0;
                  return Material(
                    color: colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.32),
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () async {
                        final navigator = Navigator.of(
                          context,
                          rootNavigator: true,
                        );
                        final data = AnimeAllData(
                          url: video.url,
                          episodeTitle: widget.episodeTitle.value,
                          title: widget.title,
                          number: widget.number,
                          image: widget.image,
                          id: widget.id,
                          source: sourceController.activeSource.value?.name,
                          episodeUrls: List<Video>.from(videos),
                          episodeList: widget.episodeList,
                        );
                        Navigator.pop(context);
                        await navigator.push(
                          MaterialPageRoute(
                            builder: (_) => WatchScreen(playerData: data),
                          ),
                        );
                        serviceHandler.currentMedia.value.status =
                            serviceHandler.currentMedia.value.status;
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(
                                Icons.play_arrow_rounded,
                                color: colorScheme.onPrimaryContainer,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _videoLabel(video),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colorScheme
                                              .surfaceContainerHighest,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          format,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: colorScheme.primary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (subtitleCount > 0) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colorScheme
                                                .surfaceContainerHighest,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            '$subtitleCount SUB',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _StreamSheetMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  const _StreamSheetMessage({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withOpacity(0.28),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 12),
          AzyXText(
            text: title,
            fontSize: 15,
            fontVariant: FontVariant.bold,
            color: colorScheme.onSurface,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          AzyXText(
            text: subtitle,
            fontSize: 12,
            color: colorScheme.onSurfaceVariant.withOpacity(0.75),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
