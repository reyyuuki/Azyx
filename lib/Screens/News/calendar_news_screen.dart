import 'package:azyx/Controllers/anilist_data_controller.dart';
import 'package:azyx/Screens/Anime/Details/anime_details_screen.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';
import 'package:url_launcher/url_launcher.dart';

class NewsArticle {
  final String title;
  final String url;
  final String summary;
  final String category;
  final String publishedLabel;

  const NewsArticle({
    required this.title,
    required this.url,
    required this.summary,
    required this.category,
    required this.publishedLabel,
  });
}

class CalendarNewsScreen extends StatefulWidget {
  final int initialTab;
  const CalendarNewsScreen({super.key, this.initialTab = 0});

  @override
  State<CalendarNewsScreen> createState() => _CalendarNewsScreenState();
}

class _CalendarNewsScreenState extends State<CalendarNewsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _activeTab = 0;
  int _selectedDay = 0;
  String _newsFilter = 'All';
  bool _loadingNews = true;
  String? _newsError;
  List<NewsArticle> _articles = const [];

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab.clamp(0, 1);
    _tabController = TabController(
      length: 2,
      initialIndex: _activeTab,
      vsync: this,
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging &&
          _activeTab != _tabController.index &&
          mounted) {
        setState(() => _activeTab = _tabController.index);
      }
    });
    _fetchNews();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchNews() async {
    if (mounted) {
      setState(() {
        _loadingNews = true;
        _newsError = null;
      });
    }
    try {
      final res = await http
          .get(
            Uri.parse('https://www.animenewsnetwork.com/all/rss.xml'),
            headers: const {'User-Agent': 'AzyX/1.0'},
          )
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode}');
      }
      final parsed = _parseRssItems(res.body);
      if (mounted) {
        setState(() {
          _articles = parsed;
          _loadingNews = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingNews = false;
          _newsError = 'Could not load news feed right now.';
        });
      }
    }
  }

  List<NewsArticle> _parseRssItems(String xml) {
    final itemRegex = RegExp(r'<item>([\s\S]*?)<\/item>');
    final items = <NewsArticle>[];
    for (final match in itemRegex.allMatches(xml).take(45)) {
      final block = match.group(1) ?? '';
      final title = _cleanText(_extractTag(block, 'title'));
      final link = _extractTag(block, 'link').trim();
      final desc = _cleanText(_extractTag(block, 'description'));
      final pubDate = _formatPubDate(_extractTag(block, 'pubDate'));
      final category = _cleanText(_extractTag(block, 'category'));
      if (title.isNotEmpty && link.isNotEmpty) {
        items.add(
          NewsArticle(
            title: title,
            url: link,
            summary: desc,
            category: category.isEmpty ? 'General' : category,
            publishedLabel: pubDate,
          ),
        );
      }
    }
    return items;
  }

  String _extractTag(String block, String tag) {
    final cdataMatch = RegExp(
      '<$tag[^>]*><!\\[CDATA\\[([\\s\\S]*?)\\]\\]><\\/$tag>',
    ).firstMatch(block);
    if (cdataMatch != null) return cdataMatch.group(1) ?? '';
    final plainMatch = RegExp(
      '<$tag[^>]*>([\\s\\S]*?)<\\/$tag>',
    ).firstMatch(block);
    return plainMatch?.group(1) ?? '';
  }

  String _cleanText(String raw) {
    return raw
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _formatPubDate(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) return '';
    final parts = clean.split(' ');
    if (parts.length >= 4) {
      return '${parts[0]} ${parts[1]} ${parts[2]}';
    }
    return clean;
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final topInset = AzyxTitleBar.isDesktop ? 42.0 : 0.0;
    return Scaffold(
      backgroundColor: cs.surface,
      body: AzyXGradientContainer(
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.only(top: topInset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context, cs),
                _buildTabStrip(cs),
                const SizedBox(height: 8),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [_buildCalendarTab(cs), _buildNewsTab(cs)],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.42),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.18),
                  width: 0.8,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(Broken.arrow_left_2, color: cs.onSurface, size: 20),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SCHEDULE & UPDATES',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: cs.primary.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Calendar & News',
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
          if (_activeTab == 1)
            InkWell(
              onTap: _fetchNews,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.18),
                    width: 0.8,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.refresh_rounded,
                  color: cs.onSurface,
                  size: 20,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTabStrip(ColorScheme cs) {
    const tabs = [
      ('Airing Calendar', Icons.calendar_today_rounded),
      ('Anime & Manga News', Icons.newspaper_rounded),
    ];
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const BouncingScrollPhysics(),
        itemCount: tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final selected = _activeTab == index;
          final (label, icon) = tabs[index];
          return InkWell(
            onTap: () {
              setState(() => _activeTab = index);
              _tabController.animateTo(index);
            },
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: selected
                    ? cs.primary.withValues(alpha: 0.16)
                    : cs.surfaceContainerHighest.withValues(alpha: 0.34),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected
                      ? cs.primary.withValues(alpha: 0.55)
                      : cs.outlineVariant.withValues(alpha: 0.14),
                  width: selected ? 1.1 : 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? cs.primary : cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? cs.primary : cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCalendarTab(ColorScheme cs) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1180 ? 3 : (width >= 720 ? 2 : 1);
    return Obx(() {
      final schedules = anilistDataController.anilistSchedules.toList();
      if (schedules.isEmpty) {
        return Center(
          child: Text(
            'No schedule loaded yet.',
            style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant),
          ),
        );
      }
      final dayIndex = _selectedDay.clamp(0, schedules.length - 1);
      final list = schedules[dayIndex].animeList;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              physics: const BouncingScrollPhysics(),
              itemCount: schedules.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final selected = dayIndex == idx;
                final sched = schedules[idx];
                return InkWell(
                  onTap: () => setState(() => _selectedDay = idx),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? cs.primary.withValues(alpha: 0.16)
                          : cs.surfaceContainerHighest.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? cs.primary.withValues(alpha: 0.55)
                            : cs.outlineVariant.withValues(alpha: 0.14),
                        width: selected ? 1.0 : 0.7,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          sched.date,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: selected ? cs.primary : cs.onSurface,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${sched.animeList.length}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: selected ? cs.primary : cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Text(
                      'No airing anime scheduled for this day.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
                    physics: const BouncingScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 138,
                    ),
                    itemCount: list.length,
                    itemBuilder: (_, idx) {
                      final anime = list[idx];
                      final backdrop =
                          (anime.bannerImage != null &&
                              anime.bannerImage!.isNotEmpty)
                          ? anime.bannerImage!
                          : (anime.image ?? '');
                      final hasRating =
                          anime.rating != null &&
                          anime.rating!.isNotEmpty &&
                          anime.rating != 'N/A' &&
                          anime.rating != '0.0';
                      final genres = (anime.genres ?? const <String>[])
                          .where((g) => g.trim().isNotEmpty)
                          .take(3)
                          .join(' · ');

                      return InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          final id = int.tryParse(anime.id ?? '');
                          if (id != null) {
                            Navigator.of(context).push(
                              AnimeDetailsScreen.route(
                                id: id,
                                tagg: 'cal_${anime.id}',
                              ),
                            );
                          }
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest.withValues(
                              alpha: 0.34,
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: cs.outlineVariant.withValues(alpha: 0.16),
                              width: 0.8,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Stack(
                              children: [
                                if (backdrop.isNotEmpty)
                                  Positioned.fill(
                                    child: Opacity(
                                      opacity: 0.11,
                                      child: CachedNetworkImage(
                                        imageUrl: backdrop,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, __, ___) =>
                                            const SizedBox.shrink(),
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
                                          cs.surface.withValues(alpha: 0.45),
                                          cs.surfaceContainerHighest.withValues(
                                            alpha: 0.25,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(11),
                                  child: Row(
                                    children: [
                                      Stack(
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            child: SizedBox(
                                              width: 80,
                                              height: 114,
                                              child:
                                                  anime.image != null &&
                                                      anime.image!.isNotEmpty
                                                  ? CachedNetworkImage(
                                                      imageUrl: anime.image!,
                                                      fit: BoxFit.cover,
                                                      errorWidget:
                                                          (_, __, ___) =>
                                                              const Icon(
                                                                Broken.image,
                                                                size: 24,
                                                              ),
                                                    )
                                                  : const Icon(
                                                      Broken.image,
                                                      size: 24,
                                                    ),
                                            ),
                                          ),
                                          if (hasRating)
                                            Positioned(
                                              left: 5,
                                              bottom: 5,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.72),
                                                  borderRadius:
                                                      BorderRadius.circular(7),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons.star_rounded,
                                                      size: 11,
                                                      color: Colors.amber,
                                                    ),
                                                    const SizedBox(width: 2),
                                                    Text(
                                                      anime.rating!,
                                                      style: const TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              anime.title ?? 'Unknown',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                                color: cs.onSurface,
                                                height: 1.25,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                _CalendarPill(
                                                  label: anime.type ?? 'TV',
                                                  bg: cs.primary.withValues(
                                                    alpha: 0.16,
                                                  ),
                                                  fg: cs.primary,
                                                ),
                                                if (anime.episodes != null)
                                                  _CalendarPill(
                                                    label:
                                                        '${anime.episodes} eps',
                                                    bg: cs.secondaryContainer
                                                        .withValues(
                                                          alpha: 0.55,
                                                        ),
                                                    fg: cs.onSecondaryContainer,
                                                  ),
                                                if (anime.status != null &&
                                                    anime.status!.isNotEmpty)
                                                  _CalendarPill(
                                                    label: anime.status!,
                                                    bg: cs
                                                        .surfaceContainerHighest
                                                        .withValues(alpha: 0.6),
                                                    fg: cs.onSurfaceVariant,
                                                  ),
                                              ],
                                            ),
                                            if (genres.isNotEmpty) ...[
                                              const SizedBox(height: 7),
                                              Text(
                                                genres,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: cs.onSurfaceVariant,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 20,
                                        color: cs.onSurfaceVariant.withValues(
                                          alpha: 0.6,
                                        ),
                                      ),
                                    ],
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
      );
    });
  }

  Widget _buildNewsTab(ColorScheme cs) {
    if (_loadingNews) {
      return const Center(child: LoadingIndicatorM3E());
    }
    if (_newsError != null && _articles.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wifi_off_rounded,
                size: 36,
                color: cs.onSurfaceVariant,
              ),
              const SizedBox(height: 10),
              Text(
                _newsError!,
                style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _fetchNews,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    const filters = ['All', 'Anime', 'Manga', 'Industry'];
    final filtered = _newsFilter == 'All'
        ? _articles
        : _articles.where((a) {
            final hay = '${a.category} ${a.title}'.toLowerCase();
            return hay.contains(_newsFilter.toLowerCase());
          }).toList();

    return RefreshIndicator.adaptive(
      onRefresh: _fetchNews,
      child: Column(
        children: [
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              physics: const BouncingScrollPhysics(),
              itemCount: filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final label = filters[i];
                final selected = _newsFilter == label;
                return InkWell(
                  onTap: () => setState(() => _newsFilter = label),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? cs.primary.withValues(alpha: 0.16)
                          : cs.surfaceContainerHighest.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? cs.primary.withValues(alpha: 0.55)
                            : cs.outlineVariant.withValues(alpha: 0.14),
                        width: selected ? 1.0 : 0.7,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected ? cs.primary : cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, idx) {
                final item = filtered[idx];
                return InkWell(
                  onTap: () => _openUrl(item.url),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.32),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: cs.outlineVariant.withValues(alpha: 0.14),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: cs.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.article_rounded,
                            color: cs.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: cs.onSurface,
                                  height: 1.3,
                                ),
                              ),
                              if (item.summary.isNotEmpty) ...[
                                const SizedBox(height: 5),
                                Text(
                                  item.summary,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: cs.onSurfaceVariant,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cs.secondaryContainer.withValues(
                                        alpha: 0.5,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      item.category,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: cs.onSecondaryContainer,
                                      ),
                                    ),
                                  ),
                                  if (item.publishedLabel.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    Icon(
                                      Icons.access_time_rounded,
                                      size: 12,
                                      color: cs.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      item.publishedLabel,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  Icon(
                                    Icons.open_in_new_rounded,
                                    size: 14,
                                    color: cs.primary,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarPill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const _CalendarPill({
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
