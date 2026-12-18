import 'package:azyx/Controllers/offline_controller.dart';
import 'package:azyx/Controllers/services/service_handler.dart';
import 'package:azyx/Database/isar_models/anime_details_data.dart';
import 'package:azyx/Database/isar_models/category.dart';
import 'package:azyx/Database/isar_models/offline_item.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_bottom_sheet.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_dialog.dart';
import 'package:azyx/Models/carousale_data.dart';
import 'package:azyx/Screens/Anime/Details/controller/anime_details_controller.dart';
import 'package:azyx/Screens/Anime/Details/tokens/az_tokens.dart';
import 'package:azyx/Screens/Anime/Details/tokens/az_tones.dart';
import 'package:azyx/Screens/Anime/Details/widgets/az_chip.dart';
import 'package:azyx/Screens/Anime/Details/widgets/az_toast.dart';
import 'package:azyx/Screens/Anime/Details/widgets/character_grid.dart';
import 'package:azyx/Screens/Anime/Details/widgets/community_charts.dart';
import 'package:azyx/Screens/Anime/Details/widgets/details_error.dart';
import 'package:azyx/Screens/Anime/Details/widgets/details_skeleton.dart';
import 'package:azyx/Screens/Anime/Details/widgets/details_top_bar.dart';
import 'package:azyx/Screens/Anime/Details/widgets/episode_grid.dart';
import 'package:azyx/Screens/Anime/Details/widgets/hero_backdrop.dart';
import 'package:azyx/Screens/Anime/Details/widgets/hero_section.dart';
import 'package:azyx/Screens/Anime/Details/widgets/list_sheet.dart';
import 'package:azyx/Screens/Anime/Details/widgets/mobile_dock.dart';
import 'package:azyx/Screens/Anime/Details/widgets/poster_row.dart';
import 'package:azyx/Screens/Anime/Details/widgets/section_tabs.dart';
import 'package:azyx/Screens/Anime/Details/widgets/side_column.dart';
import 'package:azyx/Screens/Anime/Details/widgets/synopsis_block.dart';
import 'package:azyx/Screens/Anime/Details/widgets/tags_section.dart';
import 'package:azyx/Screens/Manga/Details/manga_details_screen.dart';
import 'package:azyx/Screens/Anime/Details/widgets/up_next_strip.dart';
import 'package:azyx/Widgets/common/comments_section.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher_string.dart';

class AnimeDetailsScreen extends StatefulWidget {
  final String? tagg;
  final CarousaleData? smallMedia;
  final OfflineItem? allData;
  final bool isOffline;
  final int? id;

  const AnimeDetailsScreen({
    super.key,
    this.tagg,
    this.isOffline = false,
    this.smallMedia,
    this.allData,
    this.id,
  });

  static Route<void> route({
    String? tagg,
    CarousaleData? smallMedia,
    OfflineItem? allData,
    bool isOffline = false,
    int? id,
  }) {
    return PageRouteBuilder<void>(
      settings: RouteSettings(
        name:
            '/anime_details_' +
            (id != null
                ? id.toString()
                : (smallMedia != null ? smallMedia.id : (tagg ?? ''))),
      ),
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (context, animation, secondaryAnimation) =>
          AnimeDetailsScreen(
            tagg: tagg,
            smallMedia: smallMedia,
            allData: allData,
            isOffline: isOffline,
            id: id,
          ),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return child;
      },
    );
  }

  @override
  State<AnimeDetailsScreen> createState() => _AnimeDetailsScreenState();
}

class _AnimeDetailsScreenState extends State<AnimeDetailsScreen> {
  late final String _controllerTag;
  late final AnimeDetailsController _controller;
  final ValueNotifier<bool> _showBackButton = ValueNotifier<bool>(true);
  final RxBool _isInLibrary = false.obs;
  double _lastScrollOffset = 0.0;

  @override
  void initState() {
    super.initState();
    final animeId = _resolveAnimeId();
    _controllerTag =
        widget.tagg ??
        'anime_${animeId ?? DateTime.now().millisecondsSinceEpoch}';

    _controller = Get.put(AnimeDetailsController(), tag: _controllerTag);

    if (widget.smallMedia != null) {
      _controller.mediaData.value = AnilistMediaData(
        id: widget.smallMedia!.id,
        title: widget.smallMedia!.title,
        image: widget.smallMedia!.image,
        coverImage: widget.smallMedia!.image,
      );
    }

    _controller.initialize(
      animeId: animeId ?? 0,
      offlineData: widget.allData,
      isOffline: widget.isOffline,
    );

    _controller.scrollController.addListener(_handleTopBarScroll);
    _refreshLibraryState();
  }

  Future<void> _refreshLibraryState() async {
    final idStr = _resolveAnimeId()?.toString();
    if (idStr == null || idStr.isEmpty) return;
    try {
      final cats = await offlineController.getAnimeCategoriesList();
      final inLib = cats.any((c) => c.anilistIds?.contains(idStr) ?? false);
      if (mounted) _isInLibrary.value = inLib;
    } catch (_) {}
  }

  Future<void> _openLibrarySheet(BuildContext context) async {
    final media = _controller.mediaData.value;
    final idStr = (media.id ?? _resolveAnimeId()?.toString() ?? '').trim();
    if (idStr.isEmpty) return;

    final cs = Theme.of(context).colorScheme;
    await AzyxBottomSheet.show(
      context,
      title: 'Add to Library',
      icon: Icons.bookmark_add_rounded,
      child: StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          return FutureBuilder<List<Category>>(
            future: offlineController.getAnimeCategoriesList(),
            builder: (ctx, snapshot) {
              final cats = snapshot.data ?? <Category>[];
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (cats.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        'No categories yet. Create one to save this anime to your library.',
                        style: TextStyle(
                          fontSize: 13,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    Flexible(
                      fit: FlexFit.loose,
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: cats.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final cat = cats[i];
                          final inCat =
                              cat.anilistIds?.contains(idStr) ?? false;
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () async {
                              if (inCat) {
                                final items = await offlineController
                                    .getOfflineAnimeList();
                                final match = items.firstWhereOrNull(
                                  (e) => e.mediaData?.id == idStr,
                                );
                                if (match != null) {
                                  offlineController.removeOfflineItem(
                                    match,
                                    cat,
                                  );
                                } else {
                                  offlineController.removeFromCategory(
                                    cat,
                                    idStr,
                                  );
                                }
                              } else {
                                final item = OfflineItem(
                                  number: media.episodes?.toString() ?? '0',
                                  mediaType: 1,
                                  animeTitle:
                                      media.title ?? media.titleRomaji ?? '',
                                  mediaData: media,
                                  episodesList:
                                      _controller.episodesList.toList(),
                                );
                                offlineController.addOfflineItem(item, cat);
                              }
                              await Future.delayed(
                                const Duration(milliseconds: 60),
                              );
                              await _refreshLibraryState();
                              setSheetState(() {});
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: inCat
                                    ? cs.primary.withValues(alpha: 0.14)
                                    : cs.surfaceContainerHigh.withValues(
                                        alpha: 0.32,
                                      ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: inCat
                                      ? cs.primary.withValues(alpha: 0.45)
                                      : cs.outlineVariant.withValues(
                                          alpha: 0.15,
                                        ),
                                  width: inCat ? 1.1 : 0.8,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    inCat
                                        ? Icons.bookmark_rounded
                                        : Icons.bookmark_border_rounded,
                                    color: inCat
                                        ? cs.primary
                                        : cs.onSurfaceVariant,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          cat.name ?? 'Category',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: inCat
                                                ? cs.primary
                                                : cs.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          '${cat.anilistIds?.length ?? 0} titles',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: cs.onSurfaceVariant
                                                .withValues(alpha: 0.78),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    inCat
                                        ? Icons.check_circle_rounded
                                        : Icons.add_circle_outline_rounded,
                                    color: inCat
                                        ? cs.primary
                                        : cs.onSurfaceVariant.withValues(
                                            alpha: 0.55,
                                          ),
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      var categoryName = '';
                      final created = await AzyxDialog.show<String>(
                        sheetCtx,
                        title: 'New Category',
                        icon: Icons.create_new_folder_rounded,
                        child: TextFormField(
                          autofocus: true,
                          style: TextStyle(
                            color: cs.onSurface,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          onChanged: (v) => categoryName = v,
                          decoration: InputDecoration(
                            hintText: 'Category name...',
                            hintStyle: TextStyle(
                              color: cs.onSurfaceVariant.withValues(alpha: 0.6),
                            ),
                            prefixIcon: Icon(
                              Icons.folder_outlined,
                              size: 19,
                              color: cs.onSurfaceVariant,
                            ),
                            filled: true,
                            fillColor: cs.surfaceContainerHigh.withValues(
                              alpha: 0.4,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: cs.outlineVariant.withValues(
                                  alpha: 0.2,
                                ),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: cs.outlineVariant.withValues(
                                  alpha: 0.2,
                                ),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: cs.primary,
                                width: 1.4,
                              ),
                            ),
                          ),
                          onFieldSubmitted: (v) =>
                              Navigator.of(sheetCtx).pop(v.trim()),
                        ),
                        actions: [
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: cs.onSurfaceVariant,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => Navigator.of(sheetCtx).pop(),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => Navigator.of(sheetCtx)
                                .pop(categoryName.trim()),
                            child: const Text('Create'),
                          ),
                        ],
                      );
                      if (created != null && created.isNotEmpty) {
                        offlineController.createCategory(created);
                        await Future.delayed(const Duration(milliseconds: 60));
                        setSheetState(() {});
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: cs.primary.withValues(alpha: 0.28),
                          width: 0.9,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_rounded, size: 18, color: cs.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Create Category',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: cs.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  void _handleTopBarScroll() {
    if (!_controller.scrollController.hasClients) return;
    final offset = _controller.scrollController.offset;
    if (offset <= 24.0) {
      if (!_showBackButton.value) _showBackButton.value = true;
    } else if (offset > _lastScrollOffset + 6.0) {
      if (_showBackButton.value) _showBackButton.value = false;
    } else if (offset < _lastScrollOffset - 6.0) {
      if (!_showBackButton.value) _showBackButton.value = true;
    }
    _lastScrollOffset = offset;
  }

  @override
  void dispose() {
    _controller.scrollController.removeListener(_handleTopBarScroll);
    _showBackButton.dispose();
    Get.delete<AnimeDetailsController>(tag: _controllerTag);
    super.dispose();
  }

  int? _resolveAnimeId() {
    if (widget.id != null) return widget.id;
    if (widget.allData?.mediaData?.id != null) {
      return int.tryParse(widget.allData!.mediaData!.id!);
    }
    if (widget.smallMedia?.id != null) {
      return int.tryParse(widget.smallMedia!.id);
    }
    return null;
  }

  void _openListSheet(BuildContext context) {
    if (!serviceHandler.isLoggedIn.value) {
      _controller.showToast('Sign in to manage your list');
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ListSheet(controller: _controller),
    );
  }

  void _navigateToMedia(int targetId, List<PosterRowItem> pool) {
    final item = pool.firstWhereOrNull((e) => e.id == targetId);
    final isManga = (item?.mediaType ?? '').toUpperCase() == 'MANGA';
    final preview = item != null
        ? CarousaleData(
            id: item.id.toString(),
            title: item.title,
            image: item.coverImage ?? '',
          )
        : null;
    if (isManga) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => MangaDetailsScreen(
            tagg: 'manga_$targetId',
            smallMedia: preview,
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      AnimeDetailsScreen.route(
        id: targetId,
        tagg: 'anime_$targetId',
        smallMedia: preview,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final topPadding = MediaQuery.of(context).padding.top;
    final isDesktop = AzTokens.isExpanded(context);

    return Obx(() {
      final media = _controller.mediaData.value;
      final tones = AzTones.fromScheme(theme.colorScheme);

      final isLoading = _controller.isLoading.value;
      final hasError = _controller.error.value.isNotEmpty;

      final isNotYetReleased =
          media.status?.toUpperCase() == 'NOT_YET_RELEASED';
      final isCurrentlyWatching =
          _controller.listStatus.value == 'Currently watching';

      final primaryLabel = isNotYetReleased
          ? 'Not released yet'
          : (isCurrentlyWatching ? 'Continue watching' : 'Start watching');

      final listButtonLabel = _controller.listStatus.value.isNotEmpty
          ? _controller.listStatus.value
          : 'Add to list';

      final isListOn = _controller.listStatus.value.isNotEmpty;
      final isFav = _controller.isFavourite.value;

      final relations = PosterRow.fromRelations(media.relations);
      final recommendations = PosterRow.fromRecommendations(
        media.recommendations,
      );
      final hasRelationsOrRecs =
          relations.isNotEmpty || recommendations.isNotEmpty;

      final hasInitialData =
          (media.title != null && media.title!.isNotEmpty) ||
          widget.smallMedia != null ||
          widget.allData != null;

      return AzTonesProvider(
        tones: tones,
        child: Scaffold(
          backgroundColor: theme.colorScheme.surface,
          body: Stack(
            children: [
              Positioned.fill(
                child: HeroBackdrop(
                  bannerUrl: media.bannerImage,
                  coverUrl: media.coverImage ?? media.image,
                ),
              ),
              if (isLoading && !hasInitialData)
                const DetailsSkeleton()
              else if (hasError && !hasInitialData)
                DetailsError(
                  errorMessage: _controller.error.value,
                  onRetry: () => _controller.loadData(),
                  onSearch: () => Navigator.of(context).maybePop(),
                )
              else
                CustomScrollView(
                  controller: _controller.scrollController,
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: HeroSection(
                        media: media,
                        primaryLabel: primaryLabel,
                        listButtonLabel: listButtonLabel,
                        isListOn: isListOn,
                        isFavourite: isFav,
                        isInLibrary: _isInLibrary.value,
                        onWatchTap: () => _controller.onPrimaryAction(context),
                        onListTap: serviceHandler.isLoggedIn.value
                            ? () => _openListSheet(context)
                            : null,
                        onFavTap: () => _controller.toggleFavourite(),
                        onLibraryTap: () => _openLibrarySheet(context),
                        heroTag: widget.tagg,
                        isLoading: isLoading,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Center(
                        child: Container(
                          constraints: const BoxConstraints(
                            maxWidth: AzTokens.contentMaxWidth,
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: AzTokens.pageHorizontalPadding(context),
                          ),
                          child: UpNextStrip(
                            controller: _controller,
                            media: media,
                          ),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Center(
                        child: Container(
                          constraints: const BoxConstraints(
                            maxWidth: AzTokens.contentMaxWidth,
                          ),
                          child: SectionTabs(controller: _controller),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Center(
                        child: Container(
                          constraints: const BoxConstraints(
                            maxWidth: AzTokens.contentMaxWidth,
                          ),
                          padding: EdgeInsets.fromLTRB(
                            AzTokens.pageHorizontalPadding(context),
                            isDesktop ? 32.0 : 24.0,
                            AzTokens.pageHorizontalPadding(context),
                            24.0,
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child: switch (_controller.activeTab.value) {
                              'ep' => KeyedSubtree(
                                key: const ValueKey('ep'),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    EpisodeGrid(controller: _controller),
                                    if (!isDesktop) const SizedBox(height: 96),
                                  ],
                                ),
                              ),
                              'cm' => KeyedSubtree(
                                key: const ValueKey('cm'),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (media.id != null &&
                                        media.id!.isNotEmpty)
                                      CommentsSection(
                                        mediaId: media.id!,
                                        mediaTitle:
                                            media.title ??
                                            media.titleRomaji ??
                                            '',
                                        mediaPoster:
                                            media.coverImage ??
                                            media.image ??
                                            '',
                                        isManga: false,
                                        mediaYear: CommentsSection.resolveYear(
                                          year:
                                              media.seasonYear ??
                                              media.startYear,
                                          startDate: media.startDate,
                                        ),
                                      )
                                    else
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 32,
                                        ),
                                        child: Center(
                                          child: Text(
                                            'Comments are unavailable for this title.',
                                            style: AzTokens.caption(
                                              theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (!isDesktop) const SizedBox(height: 96),
                                  ],
                                ),
                              ),
                              _ => KeyedSubtree(
                                key: ValueKey(isLoading ? 'ov_loading' : 'ov'),
                                child: isLoading
                                    ? DetailsOverviewSkeleton(
                                        isDesktop: isDesktop,
                                      )
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (isDesktop)
                                            IntrinsicHeight(
                                              child: Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  Expanded(
                                                    flex: 1,
                                                    child: SynopsisBlock(
                                                      media: media,
                                                      isLoading: isLoading,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 18),
                                                  Expanded(
                                                    flex: 1,
                                                    child: FactsCard(
                                                      media: media,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            )
                                          else ...[
                                            SynopsisBlock(
                                              media: media,
                                              isLoading: isLoading,
                                            ),
                                            const SizedBox(height: 28.0),
                                            FactsCard(media: media),
                                          ],
                                          SizedBox(
                                            height: isDesktop
                                                ? 18.0
                                                : AzTokens.pageSectionGap(
                                                    context,
                                                  ),
                                          ),
                                          CommunityCharts(
                                            media: media,
                                            showHeading: false,
                                            showComments: false,
                                          ),
                                          if (media.tagsList != null &&
                                              media.tagsList!.isNotEmpty) ...[
                                            SizedBox(
                                              height: isDesktop
                                                  ? 18.0
                                                  : AzTokens.pageSectionGap(
                                                      context,
                                                    ),
                                            ),
                                            TagsSection(
                                              tags: media.tagsList!,
                                              onMuteTag: (tagName) =>
                                                  _controller.showToast(
                                                    'Muted "$tagName"',
                                                  ),
                                            ),
                                          ],
                                          if (media.characters != null &&
                                              media.characters!.isNotEmpty) ...[
                                            SizedBox(
                                              height: AzTokens.pageSectionGap(
                                                context,
                                              ),
                                            ),
                                            CharacterGrid(
                                              characters: media.characters,
                                            ),
                                          ],
                                          if (hasRelationsOrRecs) ...[
                                            SizedBox(
                                              height: AzTokens.pageSectionGap(
                                                context,
                                              ),
                                            ),
                                            if (relations.isNotEmpty)
                                              PosterRow(
                                                title: 'Related',
                                                items: relations,
                                                onItemTapped: (id) =>
                                                    _navigateToMedia(
                                                      id,
                                                      relations,
                                                    ),
                                              ),
                                            if (relations.isNotEmpty &&
                                                recommendations.isNotEmpty)
                                              const SizedBox(height: 16),
                                            if (recommendations.isNotEmpty)
                                              PosterRow(
                                                title: 'Fans also liked',
                                                isSubheading: true,
                                                items: recommendations,
                                                onItemTapped: (id) =>
                                                    _navigateToMedia(
                                                      id,
                                                      recommendations,
                                                    ),
                                              ),
                                          ],
                                          if (media.siteUrl != null &&
                                              media.siteUrl!.isNotEmpty) ...[
                                            const SizedBox(height: 24),
                                            AzChip(
                                              label: 'View on AniList',
                                              icon: Icons.open_in_new_rounded,
                                              onTap: () {
                                                launchUrlString(
                                                  media.siteUrl!,
                                                  mode: LaunchMode
                                                      .externalApplication,
                                                );
                                              },
                                            ),
                                          ],
                                          if (!isDesktop)
                                            const SizedBox(height: 96),
                                        ],
                                      ),
                              ),
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ValueListenableBuilder<bool>(
                  valueListenable: _showBackButton,
                  builder: (context, visible, child) {
                    return IgnorePointer(
                      ignoring: !visible,
                      child: AnimatedSlide(
                        offset: visible ? Offset.zero : const Offset(0, -1.2),
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        child: child,
                      ),
                    );
                  },
                  child: DetailsTopBar(
                    showBackButton: Navigator.of(context).canPop(),
                    title: media.title ?? media.titleRomaji,
                  ),
                ),
              ),
              if (!isDesktop &&
                  !isLoading &&
                  !hasError &&
                  _controller.activeTab.value != 'cm')
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: MobileDock(
                    primaryLabel: primaryLabel,
                    onWatchTap: () => _controller.onPrimaryAction(context),
                    onListTap: serviceHandler.isLoggedIn.value
                        ? () => _openListSheet(context)
                        : null,
                    onFavTap: () => _controller.toggleFavourite(),
                    onLibraryTap: () => _openLibrarySheet(context),
                    isFavourite: isFav,
                    isListOn: isListOn,
                    isInLibrary: _isInLibrary.value,
                  ),
                ),
              AzToast(controller: _controller),
            ],
          ),
        ),
      );
    });
  }
}
