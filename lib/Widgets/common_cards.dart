import 'dart:convert';
import 'dart:io';
import 'package:azyx/Controllers/local_history_controller.dart';
import 'package:azyx/Controllers/services/service_handler.dart';
import 'package:azyx/Controllers/source/source_controller.dart';
import 'package:azyx/Controllers/ui_setting_controller.dart';
import 'package:azyx/Database/isar_models/episode_class.dart';
import 'package:azyx/Database/isar_models/local_history_item.dart';
import 'package:azyx/Models/anilist_user_data.dart';
import 'package:azyx/Models/anime_all_data.dart';
import 'package:azyx/Models/carousale_data.dart';
import 'package:azyx/Screens/AI/ai_recommendations_page.dart';
import 'package:azyx/Screens/Anime/Details/anime_details_screen.dart';
import 'package:azyx/Screens/Anime/Watch/watch_screen.dart';
import 'package:azyx/Screens/History/history_screen.dart' as azyx_history;
import 'package:azyx/Screens/Home/Calender/calender.dart';
import 'package:azyx/Screens/Home/UserLists/user_lists.dart';
import 'package:azyx/Screens/Manga/Details/manga_details_screen.dart';
import 'package:azyx/Screens/Manga/Read/view/read.dart';
import 'package:azyx/Widgets/Animation/animation.dart';
import 'package:azyx/Widgets/Animation/scale_animation.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_bottom_sheet.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/Widgets/AzyXWidgets/m3e_progress_indicator.dart';
import 'package:azyx/Widgets/common/gradient_title.dart';
import 'package:azyx/Widgets/common/shimmer_effect.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:azyx/utils/Functions/multiplier_extension.dart';
import 'package:azyx/utils/local_thumbnail_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:anymex_extension_runtime_bridge/anymex_extension_runtime_bridge.dart';

class CalenderCard extends StatelessWidget {
  const CalenderCard({super.key, required this.userData});
  final Rx<User> userData;
  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Obx(
        () => userData.value.name == null
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: Container(
                  decoration: BoxDecoration(
                    color: context.theme.colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: context.theme.colorScheme.primary.withOpacity(
                        0.15,
                      ),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: context.theme.colorScheme.primary.withOpacity(
                          0.04,
                        ),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: context.theme.colorScheme.primary
                                      .withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                    color: context.theme.colorScheme.primary
                                        .withOpacity(0.2),
                                    width: 1,
                                  ),
                                ),
                                child: AzyXText(
                                  text: "SPRING 2025",
                                  fontSize: 10,
                                  color: context.theme.colorScheme.primary,
                                  fontVariant: FontVariant.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const AzyXText(
                                text: "Season Highlights",
                                fontSize: 20,
                                color: Colors.white,
                                fontVariant: FontVariant.bold,
                              ),
                              const SizedBox(height: 8),
                              AzyXText(
                                text: "Latest releases of the season",
                                fontSize: 14,
                                color:
                                    context.theme.colorScheme.onSurfaceVariant,
                                fontVariant: FontVariant.regular,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          height: 40,
                          decoration: BoxDecoration(
                            color: context.theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: context.theme.colorScheme.primary
                                    .withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () {
                                Get.to(() => const CalenderPage());
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                child: Center(
                                  child: Text(
                                    "View All",
                                    style: TextStyle(
                                      color:
                                          context.theme.colorScheme.onPrimary,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class UserListsCard extends StatelessWidget {
  const UserListsCard({super.key, required this.userData});
  final Rx<User> userData;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SliverToBoxAdapter(
      child: Obx(() {
        if (userData.value.name == null || userData.value.name!.isEmpty) {
          return const SizedBox.shrink();
        }
        final animeList = serviceHandler.userAnimeList;
        final mangaList = serviceHandler.userMangaList;
        final animeWatchingCount = animeList
            .where((e) => (e.status ?? '').toLowerCase().contains('current'))
            .length;
        final mangaReadingCount = mangaList
            .where((e) => (e.status ?? '').toLowerCase().contains('current'))
            .length;
        final animePosters = animeList
            .map((e) => e.image ?? '')
            .where((url) => url.isNotEmpty)
            .take(3)
            .toList();
        final mangaPosters = mangaList
            .map((e) => e.image ?? '')
            .where((url) => url.isNotEmpty)
            .take(3)
            .toList();

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: cs.primary.withValues(alpha: 0.22),
                      ),
                    ),
                    child: AzyXText(
                      text: "MY COLLECTIONS",
                      fontSize: 10,
                      color: cs.primary,
                      fontVariant: FontVariant.bold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    "${animeList.length + mangaList.length} titles synced",
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _MobileCollectionShowcaseCard(
                title: "Anime List",
                subtitle: animeWatchingCount > 0
                    ? "$animeWatchingCount currently watching"
                    : "Explore your watched shows",
                count: animeList.length,
                icon: Icons.movie_filter_rounded,
                accentColor: cs.primary,
                posterUrls: animePosters,
                onTap: () => Get.to(() => const UserListPage(isManga: false)),
              ),
              const SizedBox(height: 12),
              _MobileCollectionShowcaseCard(
                title: "Manga List",
                subtitle: mangaReadingCount > 0
                    ? "$mangaReadingCount currently reading"
                    : "Explore your reading list",
                count: mangaList.length,
                icon: Broken.book,
                accentColor: cs.tertiary,
                posterUrls: mangaPosters,
                onTap: () => Get.to(() => const UserListPage(isManga: true)),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _MobileCollectionShowcaseCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final int count;
  final IconData icon;
  final Color accentColor;
  final List<String> posterUrls;
  final VoidCallback onTap;

  const _MobileCollectionShowcaseCard({
    required this.title,
    required this.subtitle,
    required this.count,
    required this.icon,
    required this.accentColor,
    required this.posterUrls,
    required this.onTap,
  });

  @override
  State<_MobileCollectionShowcaseCard> createState() =>
      _MobileCollectionShowcaseCardState();
}

class _MobileCollectionShowcaseCardState
    extends State<_MobileCollectionShowcaseCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final urls = widget.posterUrls;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Container(
          height: 144,
          decoration: BoxDecoration(
            color: cs.surfaceContainer.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: _pressed
                  ? widget.accentColor.withValues(alpha: 0.55)
                  : cs.outlineVariant.withValues(alpha: 0.18),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.accentColor.withValues(
                  alpha: _pressed ? 0.18 : 0.06,
                ),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                if (urls.isNotEmpty)
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.22,
                      child: CachedNetworkImage(
                        imageUrl: urls.first,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          cs.surface.withValues(alpha: 0.94),
                          cs.surface.withValues(alpha: 0.78),
                          cs.surface.withValues(alpha: 0.42),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 14,
                  top: 16,
                  bottom: 16,
                  width: 132,
                  child: urls.isEmpty
                      ? Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: widget.accentColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(
                              widget.icon,
                              color: widget.accentColor,
                              size: 28,
                            ),
                          ),
                        )
                      : Stack(
                          alignment: Alignment.centerRight,
                          children: List.generate(urls.length, (i) {
                            final reverseIndex = urls.length - 1 - i;
                            final angle = (reverseIndex - 1) * 0.09;
                            final rightOffset = reverseIndex * 22.0;
                            final scale = 1.0 - (reverseIndex * 0.06);
                            return Positioned(
                              right: rightOffset,
                              child: Transform.rotate(
                                angle: angle,
                                child: Transform.scale(
                                  scale: scale,
                                  child: Container(
                                    width: 70,
                                    height: 102,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.22,
                                        ),
                                        width: 1,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.35,
                                          ),
                                          blurRadius: 10,
                                          offset: const Offset(-2, 4),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(11),
                                      child: CachedNetworkImage(
                                        imageUrl: urls[reverseIndex],
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 152, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: widget.accentColor.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(
                              widget.icon,
                              color: widget.accentColor,
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: AzyXText(
                              text: widget.title,
                              fontSize: 15,
                              fontVariant: FontVariant.bold,
                              color: cs.onSurface,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${widget.count}',
                            style: TextStyle(
                              fontFamily: 'Poppins-Bold',
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              height: 1.0,
                              color: cs.onSurface,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'entries',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: widget.accentColor,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                            color: widget.accentColor,
                          ),
                        ],
                      ),
                    ],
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

Widget buildModernButton({
  required BuildContext context,
  required String title,
  required String subtitle,
  required IconData icon,
  required VoidCallback onTap,
}) {
  final colorScheme = context.theme.colorScheme;
  return Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHigh.withOpacity(0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.outlineVariant.withOpacity(0.3),
            width: 0.8,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: colorScheme.primary, size: 24),
            const SizedBox(height: 12),
            AzyXText(
              text: title,
              fontSize: 16,
              fontVariant: FontVariant.bold,
              color: Colors.white,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            AzyXText(
              text: subtitle,
              fontSize: 11,
              fontVariant: FontVariant.regular,
              color: colorScheme.onSurfaceVariant,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    ),
  );
}

class AiSuggestionsCard extends StatelessWidget {
  const AiSuggestionsCard({super.key, required this.userData});
  final Rx<User> userData;
  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Obx(
        () => userData.value.name == null
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Container(
                  height: 220,
                  decoration: BoxDecoration(
                    color: context.theme.colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: context.theme.colorScheme.primary.withOpacity(
                        0.15,
                      ),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: context.theme.colorScheme.primary.withOpacity(
                          0.04,
                        ),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: context.theme.colorScheme.primary
                                      .withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                    color: context.theme.colorScheme.primary
                                        .withOpacity(0.2),
                                    width: 1,
                                  ),
                                ),
                                child: AzyXText(
                                  text: "DISCOVER",
                                  fontSize: 10,
                                  color: context.theme.colorScheme.primary,
                                  fontVariant: FontVariant.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const AzyXText(
                                text: "AI Pics",
                                fontSize: 22,
                                color: Colors.white,
                                fontVariant: FontVariant.bold,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),
                              AzyXText(
                                text:
                                    "Personalized recommendations powered by AI",
                                fontSize: 13,
                                color:
                                    context.theme.colorScheme.onSurfaceVariant,
                                fontVariant: FontVariant.regular,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: _SuggestionButton(
                                      label: "Anime",
                                      onTap: () => Get.to(
                                        () => const AiRecommendationsPage(
                                          isManga: false,
                                        ),
                                      ),
                                    ),
                                  ),
                                  8.width,
                                  Expanded(
                                    child: _SuggestionButton(
                                      label: "Manga",
                                      onTap: () => Get.to(
                                        () => const AiRecommendationsPage(
                                          isManga: true,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _SuggestionButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final IconData icon;
  const _SuggestionButton({
    required this.label,
    required this.onTap,
    this.icon = Icons.arrow_forward_rounded,
  });
  @override
  Widget build(BuildContext context) {
    final colorScheme = context.theme.colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: colorScheme.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: colorScheme.primary.withOpacity(0.25),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.primary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Icon(icon, size: 14, color: colorScheme.primary),
          ],
        ),
      ),
    );
  }
}

class RecentlyWatchedCard extends StatelessWidget {
  const RecentlyWatchedCard({super.key});
  @override
  Widget build(BuildContext context) {
    return const SliverToBoxAdapter(
      child: ContinueWatchingSection(),
    );
  }
}

class ContinueWatchingSection extends StatelessWidget {
  final EdgeInsetsGeometry padding;

  const ContinueWatchingSection({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(16, 18, 16, 0),
  });

  String _formatRemaining(int? currentSec, int? totalSec) {
    if (currentSec == null || totalSec == null || totalSec <= 0) return '';
    final curMin = (currentSec / 60).floor();
    final totMin = (totalSec / 60).floor();
    return '${curMin}m / ${totMin}m';
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop =
        Platform.isWindows || Platform.isLinux || Platform.isMacOS;
    return Obx(() {
      final history = localHistoryController.animeWatchingHistory;
      if (history.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ContinueSectionHeader(
              title: 'Continue Watching',
              count: history.length,
              onSeeAll: () => Get.to(() => const azyx_history.HistoryScreen()),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: isDesktop ? 280 : 210,
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                scrollDirection: Axis.horizontal,
                itemCount: history.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final item = history[index];
                  final cur = item.currentTimeSeconds ?? 0;
                  final tot = item.totalDurationSeconds ?? 0;
                  final ratio = tot > 0 ? (cur / tot).clamp(0.0, 1.0) : 0.0;
                  return _ContinueMediaCard(
                    imageUrl: item.image ?? '',
                    videoPath: item.link,
                    title: item.title ?? 'Unknown',
                    progressLabel: item.progress ?? 'EP 1',
                    subLabel: _formatRemaining(
                      item.currentTimeSeconds,
                      item.totalDurationSeconds,
                    ),
                    sourceLabel: item.sourceName ?? '',
                    progressRatio: ratio,
                    isAnime: true,
                    onTap: () {
                      if ((item.link ?? '').isNotEmpty) {
                        final decodedList = item.episodeUrlsJson != null
                            ? jsonDecode(item.episodeUrlsJson!) as List
                            : [];
                        final List<Video> episodeUrls = decodedList
                            .map(
                              (e) => Video.fromJson(e as Map<String, dynamic>),
                            )
                            .toList();
                        Get.to(
                          () => WatchScreen(
                            playerData: AnimeAllData(
                              id: item.mediaId?.toString() ?? '',
                              image: item.image ?? '',
                              title: item.title ?? 'Unknown',
                              url: item.link ?? '',
                              number:
                                  item.progress?.replaceAll(
                                    RegExp(r'[^0-9.]'),
                                    '',
                                  ) ??
                                  '1',
                              episodeTitle: item.title,
                              source: item.sourceName,
                              episodeList: item.episodeList,
                              episodeUrls: episodeUrls,
                              startFromSeconds: item.currentTimeSeconds,
                            ),
                          ),
                        );
                      } else if (item.mediaId != null) {
                        Navigator.of(context).push(
                          AnimeDetailsScreen.route(
                            id: item.mediaId,
                            tagg: 'continue_anime_${item.mediaId}',
                          ),
                        );
                      }
                    },
                    onDetailsTap: item.mediaId != null
                        ? () => Navigator.of(context).push(
                              AnimeDetailsScreen.route(
                                id: item.mediaId,
                                tagg: 'continue_anime_${item.mediaId}',
                                smallMedia: CarousaleData(
                                  id: item.mediaId.toString(),
                                  title: item.title ?? '',
                                  image: item.image ?? '',
                                ),
                              ),
                            )
                        : null,
                    onRemoveTap: item.mediaId != null
                        ? () => localHistoryController
                              .removeFromWatchingHistory(item.mediaId!)
                        : null,
                  );
                },
              ),
            ),
          ],
        ),
      );
    });
  }
}

class RecentlyReadCard extends StatelessWidget {
  const RecentlyReadCard({super.key});
  @override
  Widget build(BuildContext context) {
    return const SliverToBoxAdapter(
      child: ContinueReadingSection(),
    );
  }
}

class ContinueReadingSection extends StatelessWidget {
  final EdgeInsetsGeometry padding;

  const ContinueReadingSection({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(16, 18, 16, 0),
  });

  String _formatPages(int? currentPage, int? totalPages) {
    if (currentPage == null || totalPages == null || totalPages <= 0) return '';
    return 'Page ${currentPage + 1} / $totalPages';
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop =
        Platform.isWindows || Platform.isLinux || Platform.isMacOS;
    return Obx(() {
      final history = localHistoryController.mangaReadingHistory;
      if (history.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ContinueSectionHeader(
              title: 'Continue Reading',
              count: history.length,
              onSeeAll: () => Get.to(() => const azyx_history.HistoryScreen()),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: isDesktop ? 280 : 210,
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                scrollDirection: Axis.horizontal,
                itemCount: history.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final item = history[index];
                  final cur = item.currentTimeSeconds ?? 0;
                  final tot = item.totalDurationSeconds ?? 0;
                  final ratio = tot > 0 ? (cur / tot).clamp(0.0, 1.0) : 0.0;
                  return _ContinueMediaCard(
                    imageUrl: item.image ?? '',
                    videoPath: item.link,
                    title: item.title ?? 'Unknown',
                    progressLabel: item.progress ?? 'Chapter 1',
                    subLabel: _formatPages(
                      item.currentPage,
                      item.totalDurationSeconds,
                    ),
                    sourceLabel: item.sourceName ?? '',
                    progressRatio: ratio,
                    isAnime: false,
                    onTap: () {
                      final sourceIndex = sourceController
                          .installedMangaExtensions
                          .indexWhere((e) => e.name == item.sourceName);
                      if (sourceIndex != -1 || item.mangaSourceJson != null) {
                        final Source source = sourceIndex != -1
                            ? sourceController
                                  .installedMangaExtensions[sourceIndex]
                            : Source.fromJson(
                                jsonDecode(item.mangaSourceJson!),
                              );
                        Get.to(
                          () => ReadPage(
                            source: source,
                            link: item.link ?? '',
                            chapterList: item.chapterList ?? [],
                            mangaTitle: item.title ?? 'Unknown',
                            mangaImage: item.image ?? '',
                            mediaId: item.mediaId?.toString(),
                            syncId: item.mediaId?.toString(),
                            initialPage: item.currentPage,
                          ),
                        );
                      } else if (item.mediaId != null) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MangaDetailsScreen(
                              tagg: 'continue_manga_${item.mediaId}',
                              smallMedia: CarousaleData(
                                id: item.mediaId.toString(),
                                title: item.title ?? '',
                                image: item.image ?? '',
                              ),
                            ),
                          ),
                        );
                      }
                    },
                    onDetailsTap: item.mediaId != null
                        ? () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => MangaDetailsScreen(
                                  tagg: 'continue_manga_${item.mediaId}',
                                  smallMedia: CarousaleData(
                                    id: item.mediaId.toString(),
                                    title: item.title ?? '',
                                    image: item.image ?? '',
                                  ),
                                ),
                              ),
                            )
                        : null,
                    onRemoveTap: item.mediaId != null
                        ? () => localHistoryController
                              .removeFromReadingHistory(item.mediaId!)
                        : null,
                  );
                },
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _ContinueSectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final VoidCallback onSeeAll;

  const _ContinueSectionHeader({
    required this.title,
    required this.count,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDesktop =
        Platform.isWindows || Platform.isLinux || Platform.isMacOS;
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Poppins-Bold',
                    fontSize: isDesktop ? 21 : 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: cs.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '($count)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onSeeAll,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHigh.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.16),
                width: 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'History',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 15,
                  color: cs.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ContinueMediaCard extends StatefulWidget {
  final String imageUrl;
  final String? videoPath;
  final String title;
  final String progressLabel;
  final String subLabel;
  final String sourceLabel;
  final double progressRatio;
  final bool isAnime;
  final VoidCallback onTap;
  final VoidCallback? onDetailsTap;
  final VoidCallback? onRemoveTap;

  const _ContinueMediaCard({
    required this.imageUrl,
    this.videoPath,
    required this.title,
    required this.progressLabel,
    required this.subLabel,
    required this.sourceLabel,
    required this.progressRatio,
    required this.isAnime,
    required this.onTap,
    this.onDetailsTap,
    this.onRemoveTap,
  });

  @override
  State<_ContinueMediaCard> createState() => _ContinueMediaCardState();
}

class _ContinueMediaCardState extends State<_ContinueMediaCard> {
  bool _hovered = false;

  String _extractBadgeNumber(String raw) {
    final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(raw);
    if (match == null) return '1';
    final val = double.tryParse(match.group(1)!);
    if (val == null) return match.group(1)!;
    return val == val.truncateToDouble() ? val.toInt().toString() : val.toString();
  }

  Widget _overlayIconBtn({
    required IconData icon,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.62),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.16),
              width: 0.7,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 13, color: Colors.white),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isMobile = Platform.isAndroid || Platform.isIOS;
    final cardWidth = isMobile ? 108.0 : 160.0;
    final posterHeight = isMobile ? 152.0 : 224.0;
    final progressValue =
        widget.progressRatio > 0 ? widget.progressRatio : 0.12;
    final badgeNumber = _extractBadgeNumber(widget.progressLabel);
    final circleSize = isMobile ? 36.0 : 42.0;

    return Obx(() {
      final rMult = uiSettingController.radiusMultiplier;
      final cardRadius = (15.0 * rMult).clamp(4.0, 36.0);

      return MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_hovered) setState(() => _hovered = true);
        }),
        onExit: (_) => WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _hovered) setState(() => _hovered = false);
        }),
        child: GestureDetector(
          onTap: widget.onTap,
          child: SizedBox(
            width: cardWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: posterHeight,
                  width: cardWidth,
                  child: Stack(
                    children: [
                      Container(
                        height: posterHeight,
                        width: cardWidth,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(cardRadius),
                          border: Border.all(
                            color: _hovered
                                ? cs.primary.withValues(alpha: 0.6)
                                : cs.outlineVariant.withValues(alpha: 0.14),
                            width: _hovered ? 1.2 : 0.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.42),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(cardRadius),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (widget.imageUrl.isNotEmpty)
                                AnimatedScale(
                                  scale: _hovered ? 1.04 : 1.0,
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  child: CachedNetworkImage(
                                    imageUrl: widget.imageUrl,
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) => ShimmerEffect(
                                      height: posterHeight,
                                      width: cardWidth,
                                    ),
                                    errorWidget: (_, __, ___) => Container(
                                      color: cs.surfaceContainerHigh,
                                      child: Icon(
                                        widget.isAnime
                                            ? Icons.movie_outlined
                                            : Icons.menu_book_outlined,
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                )
                              else if (LocalThumbnailService.isLocalVideoPath(
                                widget.videoPath,
                              ))
                                AnimatedScale(
                                  scale: _hovered ? 1.04 : 1.0,
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  child: LocalVideoThumbnail(
                                    videoPath: widget.videoPath!,
                                    width: cardWidth,
                                    height: posterHeight,
                                  ),
                                )
                              else
                                Container(
                                  color: cs.surfaceContainerHigh,
                                  child: Icon(
                                    widget.isAnime
                                        ? Icons.movie_outlined
                                        : Icons.menu_book_outlined,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                height: 64,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Colors.black.withValues(alpha: 0.72),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (widget.onDetailsTap != null ||
                          widget.onRemoveTap != null)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.onDetailsTap != null)
                                _overlayIconBtn(
                                  icon: Icons.info_outline_rounded,
                                  tooltip: 'Details',
                                  onTap: widget.onDetailsTap!,
                                ),
                              if (widget.onRemoveTap != null) ...[
                                const SizedBox(width: 4),
                                _overlayIconBtn(
                                  icon: Icons.close_rounded,
                                  tooltip: 'Remove',
                                  onTap: widget.onRemoveTap!,
                                ),
                              ],
                            ],
                          ),
                        ),
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          width: circleSize,
                          height: circleSize,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.76),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              M3EProgressIndicator.circularWavy(
                                value: progressValue,
                                size: circleSize,
                                strokeWidth: 2.6,
                                trackStrokeWidth: 2.6,
                                wavelength: 9.0,
                                amplitude: 1.3,
                                color: cs.primary,
                                trackColor: Colors.white.withValues(
                                  alpha: 0.22,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    badgeNumber,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: cardWidth,
                  child: Text(
                    widget.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Poppins-Bold',
                      fontSize: isMobile ? 12 : 13,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      color: cs.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

double historyProgressRatio(LocalHistoryItem item) {
  final cur = item.currentTimeSeconds ?? 0;
  final tot = item.totalDurationSeconds ?? 0;
  if (tot <= 0) return 0.0;
  return (cur / tot).clamp(0.0, 1.0);
}

Episode? _resolveNextEpisode(LocalHistoryItem item) {
  if (item.mediaType != HistoryMediaType.anime) return null;
  if (historyProgressRatio(item) < 0.9) return null;
  final list = item.episodeList;
  if (list == null || list.isEmpty) return null;
  final curNum = RegExp(r'(\d+(?:\.\d+)?)')
      .firstMatch(item.progress ?? '')
      ?.group(1);
  if (curNum == null) return null;
  final idx = list.indexWhere((e) => e.number == curNum);
  if (idx != -1 && idx + 1 < list.length) {
    return list[idx + 1];
  }
  return null;
}

void resumeHistoryItem(BuildContext context, LocalHistoryItem item) {
  if (item.mediaType == HistoryMediaType.anime) {
    final nextEp = _resolveNextEpisode(item);
    if (nextEp != null && (nextEp.url ?? '').isNotEmpty) {
      Get.to(
        () => WatchScreen(
          playerData: AnimeAllData(
            id: item.mediaId?.toString() ?? '',
            image: item.image ?? '',
            title: item.title ?? 'Unknown',
            url: nextEp.url!,
            number: nextEp.number,
            episodeTitle: nextEp.title ?? item.title,
            source: item.sourceName,
            episodeList: item.episodeList,
            episodeUrls: const [],
            startFromSeconds: 0,
          ),
        ),
      );
      return;
    }
    if ((item.link ?? '').isNotEmpty) {
      final decodedList = item.episodeUrlsJson != null
          ? jsonDecode(item.episodeUrlsJson!) as List
          : [];
      final List<Video> episodeUrls = decodedList
          .map((e) => Video.fromJson(e as Map<String, dynamic>))
          .toList();
      Get.to(
        () => WatchScreen(
          playerData: AnimeAllData(
            id: item.mediaId?.toString() ?? '',
            image: item.image ?? '',
            title: item.title ?? 'Unknown',
            url: item.link ?? '',
            number:
                RegExp(r'(\d+(?:\.\d+)?)')
                    .firstMatch(item.progress ?? '')
                    ?.group(1) ??
                '1',
            episodeTitle: item.title,
            source: item.sourceName,
            episodeList: item.episodeList,
            episodeUrls: episodeUrls,
            startFromSeconds: item.currentTimeSeconds,
          ),
        ),
      );
      return;
    }
    openHistoryDetails(context, item);
    return;
  }

  final sourceIndex = sourceController.installedMangaExtensions.indexWhere(
    (e) => e.name == item.sourceName,
  );
  if (sourceIndex != -1 || item.mangaSourceJson != null) {
    final Source source = sourceIndex != -1
        ? sourceController.installedMangaExtensions[sourceIndex]
        : Source.fromJson(jsonDecode(item.mangaSourceJson!));
    Get.to(
      () => ReadPage(
        source: source,
        link: item.link ?? '',
        chapterList: item.chapterList ?? [],
        mangaTitle: item.title ?? 'Unknown',
        mangaImage: item.image ?? '',
        mediaId: item.mediaId?.toString(),
        syncId: item.mediaId?.toString(),
        initialPage: item.currentPage,
      ),
    );
    return;
  }
  openHistoryDetails(context, item);
}

void openHistoryDetails(BuildContext context, LocalHistoryItem item) {
  if (item.mediaId == null) return;
  final preview = CarousaleData(
    id: item.mediaId.toString(),
    title: item.title ?? '',
    image: item.image ?? '',
  );
  if (item.mediaType == HistoryMediaType.anime) {
    Navigator.of(context).push(
      AnimeDetailsScreen.route(
        id: item.mediaId,
        tagg: 'continue_anime_${item.mediaId}',
        smallMedia: preview,
      ),
    );
  } else {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MangaDetailsScreen(
          tagg: 'continue_manga_${item.mediaId}',
          smallMedia: preview,
        ),
      ),
    );
  }
}

void removeHistoryItemWithUndo(LocalHistoryItem item) {
  final snapshot = LocalHistoryItem()
    ..mediaId = item.mediaId
    ..title = item.title
    ..image = item.image
    ..link = item.link
    ..sourceName = item.sourceName
    ..sourceId = item.sourceId
    ..progress = item.progress
    ..currentTimeSeconds = item.currentTimeSeconds
    ..totalDurationSeconds = item.totalDurationSeconds
    ..currentPage = item.currentPage
    ..lastWatched = item.lastWatched
    ..mediaType = item.mediaType
    ..episodeList = item.episodeList
    ..episodeUrlsJson = item.episodeUrlsJson
    ..chapterList = item.chapterList
    ..mangaSourceJson = item.mangaSourceJson;

  if (item.mediaId != null) {
    if (item.mediaType == HistoryMediaType.anime) {
      localHistoryController.removeFromWatchingHistory(item.mediaId!);
    } else {
      localHistoryController.removeFromReadingHistory(item.mediaId!);
    }
  }
  azyxSnackBar(
    'Removed "${item.title ?? 'Item'}"',
    duration: const Duration(seconds: 4),
    actionLabel: 'Undo',
    onAction: () => localHistoryController.restoreItem(snapshot),
  );
}

class ContinueItemCard extends StatefulWidget {
  final LocalHistoryItem item;
  final double? width;
  final Widget? trailing;

  const ContinueItemCard({
    super.key,
    required this.item,
    this.width,
    this.trailing,
  });

  @override
  State<ContinueItemCard> createState() => _ContinueItemCardState();
}

class _ContinueItemCardState extends State<ContinueItemCard> {
  bool _hovered = false;

  String _buildSubtitle() {
    final item = widget.item;
    if (item.mediaType == HistoryMediaType.anime) {
      final nextEp = _resolveNextEpisode(item);
      if (nextEp != null) {
        return 'Anime · Next: Episode ${nextEp.number}';
      }
      final cur = item.currentTimeSeconds ?? 0;
      final tot = item.totalDurationSeconds ?? 0;
      final prog = item.progress ?? 'EP 1';
      if (tot > 0 && cur > 0 && tot > cur) {
        final remMin = ((tot - cur) / 60).ceil();
        return 'Anime · $prog · ${remMin}m left';
      }
      return 'Anime · $prog';
    }

    final prog = item.progress ?? 'Chapter 1';
    final page = item.currentPage;
    if (page != null) {
      return 'Manga · $prog · Page ${page + 1}';
    }
    return 'Manga · $prog';
  }

  void _showActionsSheet() {
    final item = widget.item;
    final cs = Theme.of(context).colorScheme;
    AzyxBottomSheet.show(
      context,
      title: item.title ?? 'Unknown',
      subtitle: _buildSubtitle(),
      icon: item.mediaType == HistoryMediaType.anime
          ? Icons.movie_outlined
          : Icons.menu_book_outlined,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            leading: Icon(Icons.play_arrow_rounded, color: cs.primary),
            title: const Text('Resume'),
            onTap: () {
              Navigator.of(context).pop();
              resumeHistoryItem(context, item);
            },
          ),
          if (item.mediaId != null)
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: Icon(Icons.info_outline_rounded, color: cs.onSurface),
              title: const Text('Details'),
              onTap: () {
                Navigator.of(context).pop();
                openHistoryDetails(context, item);
              },
            ),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            leading: Icon(Icons.delete_outline_rounded, color: cs.error),
            title: Text('Remove', style: TextStyle(color: cs.error)),
            onTap: () {
              Navigator.of(context).pop();
              removeHistoryItemWithUndo(item);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final item = widget.item;
    final ratio = historyProgressRatio(item);
    final isAnime = item.mediaType == HistoryMediaType.anime;

    return Obx(() {
      final rMult = uiSettingController.radiusMultiplier;
      final cardRadius = (18.0 * rMult).clamp(6.0, 32.0);
      final thumbRadius = (14.0 * rMult).clamp(4.0, 26.0);

      return MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_hovered) setState(() => _hovered = true);
        }),
        onExit: (_) => WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _hovered) setState(() => _hovered = false);
        }),
        child: InkWell(
          onTap: () => resumeHistoryItem(context, item),
          onLongPress: _showActionsSheet,
          borderRadius: BorderRadius.circular(cardRadius),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: widget.width,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(cardRadius),
              border: Border.all(
                color: _hovered
                    ? cs.primary.withValues(alpha: 0.45)
                    : cs.outlineVariant.withValues(alpha: 0.16),
                width: _hovered ? 1.1 : 0.85,
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(thumbRadius),
                  child: SizedBox(
                    width: 52,
                    height: 72,
                    child: (item.image != null && item.image!.isNotEmpty)
                        ? CachedNetworkImage(
                            imageUrl: item.image!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) =>
                                const ShimmerEffect(height: 72, width: 52),
                            errorWidget: (_, __, ___) => Container(
                              color: cs.surfaceContainerHigh,
                              child: Icon(
                                isAnime
                                    ? Icons.movie_outlined
                                    : Icons.menu_book_outlined,
                                color: cs.onSurfaceVariant,
                                size: 20,
                              ),
                            ),
                          )
                        : LocalThumbnailService.isLocalVideoPath(item.link)
                        ? LocalVideoThumbnail(
                            videoPath: item.link!,
                            width: 52,
                            height: 72,
                          )
                        : Container(
                            color: cs.surfaceContainerHigh,
                            child: Icon(
                              isAnime
                                  ? Icons.movie_outlined
                                  : Icons.menu_book_outlined,
                              color: cs.onSurfaceVariant,
                              size: 20,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.title ?? 'Unknown',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _buildSubtitle(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      if (ratio > 0) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: SizedBox(
                            height: 4,
                            child: LinearProgressIndicator(
                              value: ratio,
                              backgroundColor: cs.onSurface.withValues(
                                alpha: 0.12,
                              ),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                cs.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (widget.trailing != null) ...[
                  const SizedBox(width: 10),
                  widget.trailing!,
                ],
              ],
            ),
          ),
        ),
      );
    });
  }
}
