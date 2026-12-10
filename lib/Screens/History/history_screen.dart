import 'dart:convert';
import 'dart:developer';
import 'dart:math' as math;
import 'package:anymex_extension_runtime_bridge/anymex_extension_runtime_bridge.dart';
import 'package:azyx/Controllers/source/source_controller.dart';
import 'package:azyx/Controllers/local_history_controller.dart';
import 'package:azyx/Controllers/settings_controller.dart';
import 'package:azyx/Database/isar_models/local_history_item.dart';
import 'package:azyx/Models/anime_all_data.dart';
import 'package:azyx/Screens/Anime/Watch/watch_screen.dart';
import 'package:azyx/Screens/Manga/Read/view/read.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_dialog.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late final LocalHistoryController _controller;
  late final TabController _tabController;
  final RxString _searchQuery = ''.obs;
  final RxString _selectedFilter = 'All'.obs;
  final RxBool _isSearching = false.obs;
  final TextEditingController _searchController = TextEditingController();
  void handleTap(LocalHistoryItem item, bool isAnime) {
    if (item.mediaId != null) {
      if (isAnime) {
        final decodedList = item.episodeUrlsJson != null
            ? jsonDecode(item.episodeUrlsJson!) as List
            : [];
        final List<Video> episodeUrls = decodedList
            .map((e) => Video.fromJson(e as Map<String, dynamic>))
            .toList();
        Get.to(
          () => WatchScreen(
            playerData: AnimeAllData(
              id: item.mediaId.toString(),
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
      } else {
        final sourceIndex = sourceController.installedMangaExtensions
            .indexWhere((e) => e.name == item.sourceName);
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
        }
      }
    } else {
      log('no media id: ${item.mediaId}');
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = Get.find<LocalHistoryController>();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String _formatDuration(int seconds) {
    if (seconds <= 0) return '0:00';
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '$minutes:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  String _formatLastWatched(DateTime? dateTime) {
    if (dateTime == null) return '';
    final difference = DateTime.now().difference(dateTime);
    if (difference.inDays > 0) return '${difference.inDays}d ago';
    if (difference.inHours > 0) return '${difference.inHours}h ago';
    if (difference.inMinutes > 0) return '${difference.inMinutes}m ago';
    return 'Just now';
  }

  List<LocalHistoryItem> _getFilteredItems(
    List<LocalHistoryItem> originalItems,
  ) {
    var items = originalItems.toList();
    if (_selectedFilter.value != 'All') {
      final now = DateTime.now();
      items = items.where((e) {
        if (e.lastWatched == null) return false;
        final localLastWatched = e.lastWatched!.toLocal();
        final localNow = now.toLocal();
        switch (_selectedFilter.value) {
          case 'Today':
            return localLastWatched.year == localNow.year &&
                localLastWatched.month == localNow.month &&
                localLastWatched.day == localNow.day;
          case 'This Week':
            final difference = now.difference(e.lastWatched!);
            return difference.inDays <= 7;
          case 'This Month':
            final difference = now.difference(e.lastWatched!);
            return difference.inDays <= 30;
          default:
            return true;
        }
      }).toList();
    }
    if (_searchQuery.value.isNotEmpty) {
      final query = _searchQuery.value.toLowerCase();
      items = items
          .where((e) => e.title?.toLowerCase().contains(query) ?? false)
          .toList();
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: cs.surface,
      body: AzyXGradientContainer(
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.only(top: AzyxTitleBar.isDesktop ? 42.0 : 0.0),
            child: Column(
            children: [
              _buildTopBar(cs),
              _buildTabBar(cs),
              _buildFilterChips(cs),
              const SizedBox(height: 8),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    Obx(() {
                      final originalItems = _controller.animeWatchingHistory;
                      final items = _getFilteredItems(originalItems);
                      if (items.isEmpty) {
                        return _buildEmptyState(context, "Anime");
                      }
                      return _buildHistoryList(context, items, true);
                    }),
                    Obx(() {
                      final originalItems = _controller.mangaReadingHistory;
                      final items = _getFilteredItems(originalItems);
                      if (items.isEmpty) {
                        return _buildEmptyState(context, "Manga");
                      }
                      return _buildHistoryList(context, items, false);
                    }),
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

  Widget _buildTopBar(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Obx(() {
        final isSearching = _isSearching.value;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: isSearching
              ? Container(
                  key: const ValueKey('searchBar'),
                  height: 48,
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHigh.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: cs.outlineVariant.withOpacity(0.2),
                    ),
                  ),
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 14),
                    onChanged: (val) => _searchQuery.value = val,
                    decoration: InputDecoration(
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: cs.primary,
                        size: 20,
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          color: cs.onSurfaceVariant,
                          size: 20,
                        ),
                        onPressed: () {
                          _isSearching.value = false;
                          _searchQuery.value = '';
                          _searchController.clear();
                        },
                      ),
                      hintText: _tabController.index == 0
                          ? 'Search anime history...'
                          : 'Search manga history...',
                      hintStyle: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        color: cs.onSurfaceVariant.withOpacity(0.6),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                )
              : Row(
                  key: const ValueKey('titleBar'),
                  children: [
                    IconButton(
                      icon: Icon(
                        Broken.arrow_left_2,
                        color: cs.onSurface,
                        size: 28,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'HISTORY',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2.5,
                              color: cs.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _tabController.index == 0
                                ? 'Anime Watched'
                                : 'Manga Read',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: cs.onSurface,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.search_rounded,
                        color: cs.onSurface,
                        size: 24,
                      ),
                      onPressed: () => _isSearching.value = true,
                    ),
                    IconButton(
                      icon: Icon(Broken.trash, color: cs.error, size: 22),
                      onPressed: () => _showClearHistoryDialog(context),
                    ),
                  ],
                ),
        );
      }),
    );
  }

  Widget _buildTabBar(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          dividerColor: Colors.transparent,
          indicatorColor: cs.primary,
          indicatorSize: TabBarIndicatorSize.tab,
          labelColor: cs.primary,
          unselectedLabelColor: cs.onSurfaceVariant,
          labelStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 16,
          ),
          unselectedLabelStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
          tabs: const [
            Tab(text: "Anime"),
            Tab(text: "Manga"),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips(ColorScheme cs) {
    final filterOptions = ['All', 'Today', 'This Week', 'This Month'];
    return Container(
      height: 38,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filterOptions.length,
        itemBuilder: (context, index) {
          final option = filterOptions[index];
          return Obx(() {
            final isSelected = _selectedFilter.value == option;
            return Container(
              margin: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: () => _selectedFilter.value = option,
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? cs.primary
                        : cs.surfaceContainerHigh.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? cs.primary
                          : cs.outlineVariant.withOpacity(0.15),
                      width: 1,
                    ),
                  ),
                  child: Center(
                    child: AzyXText(
                      text: option,
                      fontSize: 12,
                      fontVariant: isSelected
                          ? FontVariant.bold
                          : FontVariant.regular,
                      color: isSelected ? cs.onPrimary : cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            );
          });
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String type) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    cs.primary.withOpacity(0.15),
                    cs.secondary.withOpacity(0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(50),
                border: Border.all(
                  color: cs.primary.withOpacity(0.1),
                  width: 1.5,
                ),
              ),
              child: Icon(
                type == "Anime" ? Broken.video_play : Broken.book,
                size: 40,
                color: cs.primary,
              ),
            ),
            const SizedBox(height: 20),
            AzyXText(
              text: "No $type History",
              fontSize: 18,
              fontVariant: FontVariant.bold,
              color: cs.onSurface,
            ),
            const SizedBox(height: 8),
            Obx(
              () => AzyXText(
                text: _searchQuery.value.isNotEmpty
                    ? "Try searching for something else"
                    : "Start exploring to build your history!",
                fontSize: 13,
                color: cs.onSurfaceVariant.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryList(
    BuildContext context,
    List<LocalHistoryItem> items,
    bool isAnime,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: items.length,
      itemBuilder: (context, index) {
        return _buildHistoryCard(context, items[index], isAnime);
      },
    );
  }

  Widget _buildHistoryCard(
    BuildContext context,
    LocalHistoryItem item,
    bool isAnime,
  ) {
    final cs = Theme.of(context).colorScheme;
    final currentSecs =
        item.currentTimeSeconds ??
        (item.currentPage != null ? item.currentPage! + 1 : 0);
    final totalSecs = item.totalDurationSeconds ?? 0;
    final watchProgress = totalSecs > 0
        ? (currentSecs / totalSecs).clamp(0.0, 1.0)
        : 0.0;
    final progressPercent = (watchProgress * 100).round();
    final progressLabel = (item.progress != null && item.progress!.isNotEmpty)
        ? item.progress!
        : (isAnime ? 'Watching' : 'Reading');
    final detailLabel = isAnime
        ? (totalSecs > 0
              ? '${_formatDuration(currentSecs)} / ${_formatDuration(totalSecs)}'
              : '')
        : () {
            final current =
                item.currentTimeSeconds ??
                (item.currentPage != null ? item.currentPage! + 1 : null);
            final total = item.totalDurationSeconds;
            if (current != null && total != null && total > 0) {
              return 'Page $current / $total';
            } else if (current != null) {
              return 'Page $current';
            }
            return '';
          }();

    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          gradient: settingsController.isGradient.value
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    cs.surfaceContainerHigh.withValues(alpha: 0.72),
                    cs.surfaceContainerLow.withValues(alpha: 0.5),
                  ],
                )
              : null,
          color: settingsController.isGradient.value
              ? null
              : cs.surfaceContainerHigh.withValues(alpha: 0.58),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.2),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => handleTap(item, isAnime),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.28),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: CachedNetworkImage(
                          imageUrl: item.image ?? '',
                          width: 86,
                          height: 122,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            width: 86,
                            height: 122,
                            color: cs.surfaceContainerHighest.withValues(
                              alpha: 0.35,
                            ),
                          ),
                          errorWidget: (context, url, err) => Container(
                            width: 86,
                            height: 122,
                            color: cs.surfaceContainerHighest,
                            child: Icon(Broken.image, color: cs.outline),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 6,
                      right: 6,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: cs.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: cs.primary.withValues(alpha: 0.4),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Icon(
                          isAnime
                              ? Icons.play_arrow_rounded
                              : Icons.menu_book_rounded,
                          size: 16,
                          color: cs.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AzyXText(
                              text: item.title ?? 'Unknown',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              fontSize: 15,
                              fontVariant: FontVariant.bold,
                              color: cs.onSurface,
                            ),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              if (item.mediaId != null) {
                                if (isAnime) {
                                  _controller.removeFromWatchingHistory(
                                    item.mediaId!,
                                  );
                                } else {
                                  _controller.removeFromReadingHistory(
                                    item.mediaId!,
                                  );
                                }
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: cs.errorContainer.withValues(
                                  alpha: 0.16,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Broken.trash,
                                size: 16,
                                color: cs.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: cs.primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                progressLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: cs.primary,
                                ),
                              ),
                            ),
                          ),
                          if (totalSecs > 0) ...[
                            const SizedBox(width: 8),
                            Text(
                              '$progressPercent%',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      _WavyProgressLoader(
                        progress: watchProgress,
                        activeColor: cs.primary,
                        trackColor: cs.outlineVariant.withValues(alpha: 0.25),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (detailLabel.isNotEmpty) ...[
                            Text(
                              detailLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            const Spacer(),
                          ],
                          if (item.sourceName != null &&
                              item.sourceName!.isNotEmpty) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerHighest.withValues(
                                  alpha: 0.7,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                item.sourceName!,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Icon(
                            Broken.clock,
                            size: 11,
                            color: cs.onSurfaceVariant.withValues(alpha: 0.65),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatLastWatched(item.lastWatched),
                            style: TextStyle(
                              fontSize: 10.5,
                              color: cs.onSurfaceVariant.withValues(
                                alpha: 0.65,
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
    );
  }

  void _showClearHistoryDialog(BuildContext context) async {
    final cs = Theme.of(context).colorScheme;
    final isAnime = _tabController.index == 0;
    final confirmed = await AzyxDialog.confirm(
      context,
      title: isAnime ? "Clear Anime History" : "Clear Manga History",
      message:
          "Are you sure you want to clear your entire ${isAnime ? 'anime' : 'manga'} history? This action cannot be undone.",
      confirmLabel: "Clear All",
      icon: Broken.warning_2,
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    if (isAnime) {
      _controller.clearAnimeHistory();
    } else {
      _controller.clearMangaHistory();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("${isAnime ? 'Anime' : 'Manga'} history cleared"),
        backgroundColor: cs.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}

class _WavyProgressLoader extends StatefulWidget {
  final double progress;
  final Color activeColor;
  final Color trackColor;

  const _WavyProgressLoader({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  State<_WavyProgressLoader> createState() => _WavyProgressLoaderState();
}

class _WavyProgressLoaderState extends State<_WavyProgressLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 12,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _WavyProgressPainter(
              progress: widget.progress.clamp(0.0, 1.0),
              phase: _controller.value * 2 * math.pi,
              activeColor: widget.activeColor,
              trackColor: widget.trackColor,
            ),
          );
        },
      ),
    );
  }
}

class _WavyProgressPainter extends CustomPainter {
  final double progress;
  final double phase;
  final Color activeColor;
  final Color trackColor;

  _WavyProgressPainter({
    required this.progress,
    required this.phase,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerY = size.height / 2;
    final activeWidth = size.width * progress;

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    if (activeWidth < size.width) {
      canvas.drawLine(
        Offset(activeWidth, centerY),
        Offset(size.width, centerY),
        trackPaint,
      );
    }

    if (activeWidth <= 0) return;

    final wavePath = Path();
    const amplitude = 2.4;
    const wavelength = 18.0;

    for (double x = 0; x <= activeWidth; x += 2.0) {
      final y =
          centerY + math.sin((x / wavelength) * 2 * math.pi + phase) * amplitude;
      if (x == 0) {
        wavePath.moveTo(x, y);
      } else {
        wavePath.lineTo(x, y);
      }
    }

    final wavePaint = Paint()
      ..color = activeColor
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    canvas.drawPath(wavePath, wavePaint);

    final endY =
        centerY +
        math.sin((activeWidth / wavelength) * 2 * math.pi + phase) * amplitude;
    final dotPaint = Paint()..color = activeColor;
    canvas.drawCircle(Offset(activeWidth, endY), 3.6, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _WavyProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.phase != phase ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}
