import 'package:azyx/Controllers/local_history_controller.dart';
import 'package:azyx/Database/isar_models/local_history_item.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_dialog.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:azyx/Widgets/common_cards.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final LocalHistoryController _controller;
  final RxInt _selectedTab = 0.obs;
  final RxString _searchQuery = ''.obs;
  final RxString _selectedFilter = 'All'.obs;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = Get.find<LocalHistoryController>();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<LocalHistoryItem> _getFilteredItems(
    List<LocalHistoryItem> originalItems,
  ) {
    var items = originalItems.toList();
    if (_selectedFilter.value == 'In progress') {
      items = items.where((e) => historyProgressRatio(e) < 0.9).toList();
    } else if (_selectedFilter.value == 'Finished') {
      items = items.where((e) => historyProgressRatio(e) >= 0.9).toList();
    }
    if (_searchQuery.value.isNotEmpty) {
      final query = _searchQuery.value.toLowerCase();
      items = items
          .where((e) => e.title?.toLowerCase().contains(query) ?? false)
          .toList();
    }
    return items;
  }

  Map<String, List<LocalHistoryItem>> _groupByDate(
    List<LocalHistoryItem> items,
  ) {
    final now = DateTime.now().toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final groups = <String, List<LocalHistoryItem>>{
      'TODAY': [],
      'YESTERDAY': [],
      'EARLIER': [],
    };

    for (final item in items) {
      final dt = item.lastWatched?.toLocal();
      if (dt == null) {
        groups['EARLIER']!.add(item);
        continue;
      }
      final day = DateTime(dt.year, dt.month, dt.day);
      if (day == today) {
        groups['TODAY']!.add(item);
      } else if (day == yesterday) {
        groups['YESTERDAY']!.add(item);
      } else {
        groups['EARLIER']!.add(item);
      }
    }

    groups.removeWhere((_, list) => list.isEmpty);
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: cs.surface,
      body: AzyXGradientContainer(
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.only(top: AzyxTitleBar.isDesktop ? 42.0 : 0.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(cs),
                const SizedBox(height: 12),
                _buildTypePills(cs),
                const SizedBox(height: 12),
                _buildSearchPill(cs),
                const SizedBox(height: 10),
                _buildFilterChips(cs),
                const SizedBox(height: 8),
                Expanded(
                  child: Obx(() {
                    final isAnime = _selectedTab.value == 0;
                    final raw = isAnime
                        ? _controller.animeWatchingHistory
                        : _controller.mangaReadingHistory;
                    final items = _getFilteredItems(raw);
                    if (items.isEmpty) {
                      return _buildEmptyState(
                        context,
                        isAnime ? 'Anime' : 'Manga',
                      );
                    }
                    final grouped = _groupByDate(items);
                    final entries = grouped.entries.toList();
                    return ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(16, 4, 16, bottomInset + 24),
                      itemCount: entries.length,
                      itemBuilder: (context, sectionIdx) {
                        final section = entries[sectionIdx];
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                4,
                                sectionIdx == 0 ? 6 : 18,
                                4,
                                10,
                              ),
                              child: Text(
                                section.key,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.1,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                            for (final item in section.value)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _buildDismissibleRow(
                                  context,
                                  cs,
                                  item,
                                  isAnime,
                                ),
                              ),
                          ],
                        );
                      },
                    );
                  }),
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
      child: Row(
        children: [
          IconButton(
            icon: Icon(Broken.arrow_left_2, color: cs.onSurface, size: 24),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              'History',
              style: TextStyle(
                fontFamily: 'Poppins-Bold',
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: cs.onSurface,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Clear all',
            icon: Icon(Broken.trash, color: cs.error, size: 21),
            onPressed: () => _showClearHistoryDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildTypePills(ColorScheme cs) {
    return Obx(() {
      final tab = _selectedTab.value;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _typePill(
              cs: cs,
              label: 'Anime',
              selected: tab == 0,
              onTap: () => _selectedTab.value = 0,
            ),
            const SizedBox(width: 10),
            _typePill(
              cs: cs,
              label: 'Manga',
              selected: tab == 1,
              onTap: () => _selectedTab.value = 1,
            ),
          ],
        ),
      );
    });
  }

  Widget _typePill({
    required ColorScheme cs,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? cs.primary.withValues(alpha: 0.14)
              : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? cs.primary.withValues(alpha: 0.45)
                : cs.outlineVariant.withValues(alpha: 0.16),
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? cs.primary : cs.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchPill(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.18),
            width: 0.9,
          ),
        ),
        child: Obx(() {
          final hasText = _searchQuery.value.isNotEmpty;
          return TextField(
            controller: _searchController,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13.5,
              color: cs.onSurface,
            ),
            onChanged: (val) => _searchQuery.value = val,
            decoration: InputDecoration(
              prefixIcon: Icon(
                Icons.search_rounded,
                color: cs.onSurfaceVariant,
                size: 19,
              ),
              suffixIcon: hasText
                  ? IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        color: cs.onSurfaceVariant,
                        size: 18,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        _searchQuery.value = '';
                      },
                    )
                  : null,
              hintText: 'Search history...',
              hintStyle: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: cs.onSurfaceVariant.withValues(alpha: 0.7),
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 11),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildFilterChips(ColorScheme cs) {
    const filterOptions = ['All', 'In progress', 'Finished'];
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filterOptions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final option = filterOptions[index];
          return Obx(() {
            final isSelected = _selectedFilter.value == option;
            return InkWell(
              onTap: () => _selectedFilter.value = option,
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? cs.primary.withValues(alpha: 0.14)
                      : cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isSelected
                        ? cs.primary.withValues(alpha: 0.45)
                        : cs.outlineVariant.withValues(alpha: 0.16),
                    width: 0.9,
                  ),
                ),
                child: Text(
                  option,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? cs.primary : cs.onSurfaceVariant,
                  ),
                ),
              ),
            );
          });
        },
      ),
    );
  }

  Widget _buildDismissibleRow(
    BuildContext context,
    ColorScheme cs,
    LocalHistoryItem item,
    bool isAnime,
  ) {
    return Dismissible(
      key: ValueKey('hist_${item.mediaType?.name}_${item.mediaId}_${item.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        decoration: BoxDecoration(
          color: cs.errorContainer,
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(
          Icons.delete_outline_rounded,
          color: cs.onErrorContainer,
          size: 22,
        ),
      ),
      onDismissed: (_) => removeHistoryItemWithUndo(item),
      child: ContinueItemCard(
        item: item,
        trailing: InkWell(
          onTap: () => resumeHistoryItem(context, item),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(
                color: cs.primary.withValues(alpha: 0.25),
                width: 0.8,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(
              isAnime ? Icons.play_arrow_rounded : Icons.menu_book_rounded,
              color: cs.primary,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String type) {
    final cs = Theme.of(context).colorScheme;
    final hasFilter =
        _searchQuery.value.isNotEmpty || _selectedFilter.value != 'All';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.16),
                ),
              ),
              alignment: Alignment.center,
              child: Icon(Icons.history_rounded, size: 30, color: cs.primary),
            ),
            const SizedBox(height: 14),
            Text(
              hasFilter ? 'No matching $type history' : 'No $type history yet',
              style: TextStyle(
                fontFamily: 'Poppins-Bold',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasFilter
                  ? 'Try clearing your search or switching the filter.'
                  : 'Items you watch or read will show up here for quick resuming.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.5,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showClearHistoryDialog(BuildContext context) async {
    final isAnime = _selectedTab.value == 0;
    final confirmed = await AzyxDialog.confirm(
      context,
      title: isAnime ? 'Clear Anime History' : 'Clear Manga History',
      message:
          'Are you sure you want to clear your entire ${isAnime ? 'anime' : 'manga'} history? This action cannot be undone.',
      confirmLabel: 'Clear All',
      icon: Broken.warning_2,
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    if (isAnime) {
      _controller.clearAnimeHistory();
    } else {
      _controller.clearMangaHistory();
    }
    azyxSnackBar('${isAnime ? 'Anime' : 'Manga'} history cleared');
  }
}
