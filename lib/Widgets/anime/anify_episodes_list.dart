import 'dart:async';
import 'dart:developer';
import 'dart:math' hide log;
import 'package:anymex_extension_runtime_bridge/anymex_extension_runtime_bridge.dart';
import 'package:azyx/Controllers/services/service_handler.dart';
import 'package:azyx/Controllers/source/source_controller.dart';
import 'package:azyx/Database/isar_models/anime_details_data.dart';
import 'package:azyx/Database/isar_models/episode_class.dart';
import 'package:azyx/Models/anime_all_data.dart';
import 'package:azyx/Screens/Anime/Watch/watch_screen.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/Widgets/anime/episode_bottom_sheet.dart';
import 'package:azyx/Widgets/anime/episodes_list.dart';
import 'package:azyx/Widgets/common/shimmer_effect.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
class AnifyEpisodesWidget extends StatelessWidget {
  final RxList<Episode> anifyEpisodes;
  final String title;
  final String id;
  final String image;
  final AnilistMediaData data;
  AnifyEpisodesWidget({
    super.key,
    required this.title,
    required this.id,
    required this.anifyEpisodes,
    required this.image,
    required this.data,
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
      final episode = anifyEpisodes.firstWhereOrNull((e) => e.url == url);
      final response = await sourceController.activeSource.value!.methods
          .getVideoList(
            DEpisode(
              episodeNumber: number,
              url: url,
              sortMap: episode?.effectiveSortMap,
            ),
          );
      if (response.isNotEmpty) {
        log('response: ${response.first.title}');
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
                episodeList: anifyEpisodes,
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

    void openEpisode(Episode entry) {
      episodeTitle.value = entry.title ?? '';
      hasError.value = false;
      final scrapeToken =
          'scrape_${DateTime.now().millisecondsSinceEpoch}_${entry.number}_${Random().nextInt(10000)}';
      final sourceEpisode = DEpisode(
        episodeNumber: entry.number,
        url: entry.url,
        sortMap: entry.effectiveSortMap,
      );
      log(
        '[AnifyEpisodesList] Tapped EP ${entry.number} url=${entry.url} sortMap=${sourceEpisode.sortMap}',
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
              log('[AnifyEpisodesList] getVideoList error: $e');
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
            number: entry.number,
            title: title,
            image: image,
            id: id,
            episodeList: anifyEpisodes,
            episodeTitle: episodeTitle,
            hasError: hasError,
          );
        },
      ).whenComplete(() {
        sourceController.activeSource.value?.cancelRequest(scrapeToken);
      });
    }

    Widget buildEpisodeCard(Episode entry, {required bool isGrid}) {
      return Material(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openEpisode(entry),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: isGrid ? 140 : 160,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: entry.thumbnail ?? image,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.high,
                      placeholder: (context, url) => ShimmerEffect(
                        height: isGrid ? 140 : 160,
                        width: MediaQuery.of(context).size.width,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.55),
                          ],
                          stops: const [0.4, 1.0],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'EP ${entry.number}',
                          style: TextStyle(
                            color: colorScheme.onPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.42),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title ?? 'Episode ${entry.number}',
                      maxLines: isGrid ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    if (entry.desc.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        entry.desc,
                        maxLines: isGrid ? 2 : 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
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
              for (int i = 0; i < anifyEpisodes.length; i++) ...[
                buildEpisodeCard(anifyEpisodes[i], isGrid: false),
                if (i < anifyEpisodes.length - 1) const SizedBox(height: 12),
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
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 238,
          ),
          itemCount: anifyEpisodes.length,
          itemBuilder: (context, index) =>
              buildEpisodeCard(anifyEpisodes[index], isGrid: true),
        );
      },
    );
  }
}
