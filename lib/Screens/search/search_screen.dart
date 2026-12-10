import 'dart:async';
import 'package:azyx/Screens/search/controller/search_controller.dart' as show;
import 'package:azyx/Screens/search/widgets/filter_bottom_sheet.dart';
import 'package:azyx/Screens/search/widgets/gridview_list.dart';
import 'package:azyx/Screens/search/widgets/search_list.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_bottom_sheet.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';

class SearchScreen extends StatefulWidget {
  final bool isManga;
  final String? initialTag;

  const SearchScreen({super.key, required this.isManga, this.initialTag});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final show.SearchController controller;
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearchFocused = false;
  Timer? _debounce;

  String get _mediaLabel => widget.isManga ? 'Manga' : 'Anime';

  @override
  void initState() {
    super.initState();
    controller = Get.put(show.SearchController(isManga: widget.isManga));
    if (widget.initialTag != null && widget.initialTag!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          controller.updateFilters({'tags': [widget.initialTag!.trim()]});
        }
      });
    }
    _searchFocusNode.addListener(() {
      if (mounted) {
        setState(() => _isSearchFocused = _searchFocusNode.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchFocusNode.dispose();
    Get.delete<show.SearchController>();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 480), () {
      if (mounted) {
        controller.onQuery();
      }
    });
  }

  void _openFilterSheet() {
    HapticFeedback.lightImpact();
    AzyxBottomSheet.show(
      context,
      title: 'Filter $_mediaLabel',
      subtitle: 'Refine results with AniList filters',
      child: FilterBottomSheet(
        isManga: widget.isManga,
        initialFilters: Map<String, dynamic>.from(controller.activeFilters),
        onApplyFilters: (filters) {
          controller.updateFilters(filters);
        },
      ),
    );
  }

  void _applyQuickPreset(Map<String, dynamic> preset) {
    HapticFeedback.selectionClick();
    controller.updateFilters(preset);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final topInset = AzyxTitleBar.isDesktop ? 42.0 : 0.0;
    return Scaffold(
      backgroundColor: cs.surface,
      resizeToAvoidBottomInset: false,
      body: AzyXGradientContainer(
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.only(top: topInset),
            child: Column(
              children: [
                _buildHeader(cs),
                const SizedBox(height: 10),
                _buildSearchBar(cs),
                const SizedBox(height: 10),
                _buildQuickFilterStrip(cs),
                _buildActiveFilterChips(cs),
                const SizedBox(height: 6),
                Expanded(child: _buildResultsArea(cs)),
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
          _HeaderIconButton(
            icon: Broken.arrow_left_2,
            tooltip: 'Back',
            onTap: () => Get.back(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DISCOVER',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: cs.primary,
                  ),
                ),
                Text(
                  'Search $_mediaLabel',
                  style: TextStyle(
                    fontFamily: 'Poppins-Bold',
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
          Obx(() {
            final isGrid = controller.isGrid.value;
            return _HeaderIconButton(
              icon: isGrid ? Icons.view_list_rounded : Icons.grid_view_rounded,
              tooltip: isGrid ? 'List view' : 'Grid view',
              onTap: controller.onListStyleChanged,
            );
          }),
          const SizedBox(width: 8),
          Obx(() {
            final count = controller.activeFilterCount.value;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                _HeaderIconButton(
                  icon: Broken.setting_4,
                  tooltip: 'Filters',
                  isAccent: count > 0,
                  onTap: _openFilterSheet,
                ),
                if (count > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: cs.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: cs.onPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSearchBar(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 48,
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.42),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _isSearchFocused
                ? cs.primary.withValues(alpha: 0.6)
                : cs.outlineVariant.withValues(alpha: 0.22),
            width: _isSearchFocused ? 1.2 : 0.85,
          ),
        ),
        child: Row(
          children: [
            const SizedBox(width: 14),
            Icon(
              Broken.search_normal,
              size: 18,
              color: _isSearchFocused ? cs.primary : cs.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller.textController,
                focusNode: _searchFocusNode,
                textInputAction: TextInputAction.search,
                onChanged: _onQueryChanged,
                onSubmitted: (_) {
                  _debounce?.cancel();
                  controller.onQuery();
                },
                style: TextStyle(
                  fontSize: 14,
                  color: cs.onSurface,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText:
                      'Search ${_mediaLabel.toLowerCase()}, genres, tags...',
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: cs.onSurfaceVariant.withValues(alpha: 0.65),
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (controller.textController.text.isNotEmpty)
              IconButton(
                onPressed: () {
                  controller.clearSearch();
                  setState(() {});
                },
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: cs.onSurfaceVariant,
                ),
                tooltip: 'Clear',
              ),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: InkWell(
                onTap: () {
                  _debounce?.cancel();
                  _searchFocusNode.unfocus();
                  controller.onQuery();
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: cs.onPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickFilterStrip(ColorScheme cs) {
    return Obx(() {
      final filters = controller.activeFilters;
      final sort = (filters['sort'] as List?)?.first?.toString();
      final hasFormat = filters['format'] != null;
      final hasStatus = filters['status'] != null;
      final hasSeason =
          filters['season'] != null || filters['seasonYear'] != null;
      final hasGenres =
          filters['genres'] != null && (filters['genres'] as List).isNotEmpty;

      return SizedBox(
        height: 36,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          physics: const BouncingScrollPhysics(),
          children: [
            _QuickChip(
              label: 'All Filters',
              icon: Broken.setting_4,
              isSelected: controller.activeFilterCount.value > 0,
              onTap: _openFilterSheet,
            ),
            const SizedBox(width: 8),
            _QuickChip(
              label: sort == 'SCORE_DESC'
                  ? 'Top Rated'
                  : sort == 'TRENDING_DESC'
                      ? 'Trending'
                      : 'Sort',
              icon: Icons.swap_vert_rounded,
              isSelected: sort != null && sort != 'POPULARITY_DESC',
              onTap: _openFilterSheet,
            ),
            const SizedBox(width: 8),
            _QuickChip(
              label: hasFormat
                  ? filters['format'].toString().replaceAll('_', ' ')
                  : 'Format',
              isSelected: hasFormat,
              onTap: _openFilterSheet,
            ),
            const SizedBox(width: 8),
            _QuickChip(
              label: hasStatus
                  ? filters['status'].toString().replaceAll('_', ' ')
                  : 'Status',
              isSelected: hasStatus,
              onTap: _openFilterSheet,
            ),
            if (!widget.isManga) ...[
              const SizedBox(width: 8),
              _QuickChip(
                label: hasSeason
                    ? [
                        if (filters['season'] != null) filters['season'],
                        if (filters['seasonYear'] != null)
                          filters['seasonYear'],
                      ].join(' ')
                    : 'Season',
                isSelected: hasSeason,
                onTap: _openFilterSheet,
              ),
            ],
            const SizedBox(width: 8),
            _QuickChip(
              label: hasGenres
                  ? 'Genres (${(filters['genres'] as List).length})'
                  : 'Genres',
              isSelected: hasGenres,
              onTap: _openFilterSheet,
            ),
          ],
        ),
      );
    });
  }

  Widget _buildActiveFilterChips(ColorScheme cs) {
    return Obx(() {
      if (controller.activeFilterCount.value == 0) {
        return const SizedBox.shrink();
      }
      final filters = controller.activeFilters;
      final chips = <Widget>[];

      void addRemovable(String label, VoidCallback onRemove) {
        chips.add(
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: InkWell(
              onTap: onRemove,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: cs.primary.withValues(alpha: 0.4),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.close_rounded, size: 13, color: cs.primary),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      if (filters['format'] != null) {
        addRemovable(
          filters['format'].toString().replaceAll('_', ' '),
          () => controller.removeFilter('format'),
        );
      }
      if (filters['status'] != null) {
        addRemovable(
          filters['status'].toString().replaceAll('_', ' '),
          () => controller.removeFilter('status'),
        );
      }
      if (filters['season'] != null) {
        addRemovable(
          filters['season'].toString(),
          () => controller.removeFilter('season'),
        );
      }
      if (filters['seasonYear'] != null) {
        addRemovable(
          '${filters['seasonYear']}',
          () => controller.removeFilter('seasonYear'),
        );
      }
      if (filters['country'] != null) {
        addRemovable(
          filters['country'].toString(),
          () => controller.removeFilter('country'),
        );
      }
      if (filters['source'] != null) {
        addRemovable(
          filters['source'].toString().replaceAll('_', ' '),
          () => controller.removeFilter('source'),
        );
      }
      if (filters['minScore'] != null) {
        addRemovable(
          '${filters['minScore']}%+',
          () => controller.removeFilter('minScore'),
        );
      }
      if (filters['isAdult'] == true) {
        addRemovable('18+', () => controller.removeFilter('isAdult'));
      }
      if (filters['genres'] != null) {
        for (final g in (filters['genres'] as List)) {
          addRemovable(g.toString(), () => controller.removeGenre(g.toString()));
        }
      }
      if (filters['tags'] != null) {
        for (final t in (filters['tags'] as List)) {
          addRemovable('#$t', () => controller.removeTag(t.toString()));
        }
      }

      if (chips.isEmpty) return const SizedBox.shrink();

      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: SizedBox(
          height: 30,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            physics: const BouncingScrollPhysics(),
            children: [
              ...chips,
              InkWell(
                onTap: controller.clearFilters,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: cs.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Clear all',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: cs.error,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildResultsArea(ColorScheme cs) {
    return Obx(() {
      if (controller.isLoading.value) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const LoadingIndicatorM3E(),
              const SizedBox(height: 14),
              Text(
                'Searching ${_mediaLabel.toLowerCase()}...',
                style: TextStyle(
                  fontSize: 13.5,
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }

      if (controller.errorMessage.value.isNotEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline_rounded, size: 42, color: cs.error),
                const SizedBox(height: 12),
                Text(
                  controller.errorMessage.value,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: controller.onQuery,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        );
      }

      if (!controller.hasSearched.value && controller.searchItemList.isEmpty) {
        return _buildInitialDiscoveryState(cs);
      }

      if (controller.searchItemList.isEmpty) {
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
                    color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Broken.search_normal,
                    size: 28,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'No ${_mediaLabel.toLowerCase()} found',
                  style: TextStyle(
                    fontFamily: 'Poppins-Bold',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Try adjusting your search keywords or clearing active filters.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                ),
                if (controller.activeFilterCount.value > 0) ...[
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: controller.clearFilters,
                    child: const Text('Clear filters'),
                  ),
                ],
              ],
            ),
          ),
        );
      }

      return controller.isGrid.value
          ? GridviewList(
              data: controller.searchItemList,
              isManga: widget.isManga,
            )
          : SearchList(
              data: controller.searchItemList,
              isManga: widget.isManga,
            );
    });
  }

  Widget _buildInitialDiscoveryState(ColorScheme cs) {
    final presets = <(String, IconData, Map<String, dynamic>)>[
      ('Trending Now', Icons.local_fire_department_rounded, {
        'sort': ['TRENDING_DESC'],
      }),
      ('Top Rated', Icons.star_rounded, {
        'sort': ['SCORE_DESC'],
      }),
      (
        widget.isManga ? 'Releasing' : 'Airing Now',
        Icons.live_tv_rounded,
        {'status': 'RELEASING', 'sort': ['POPULARITY_DESC']},
      ),
      ('Action', Icons.flash_on_rounded, {
        'genres': ['Action'],
      }),
      ('Romance', Icons.favorite_rounded, {
        'genres': ['Romance'],
      }),
      ('Fantasy', Icons.auto_awesome_rounded, {
        'genres': ['Fantasy'],
      }),
      ('Comedy', Icons.sentiment_satisfied_alt_rounded, {
        'genres': ['Comedy'],
      }),
      ('Sci-Fi', Icons.rocket_launch_rounded, {
        'genres': ['Sci-Fi'],
      }),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'QUICK DISCOVERY',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: cs.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Browse ${_mediaLabel.toLowerCase()} by mood or filter',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: presets.map((p) {
              return InkWell(
                onTap: () => _applyQuickPreset(p.$3),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest.withValues(alpha: 0.34),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: cs.outlineVariant.withValues(alpha: 0.18),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(p.$2, size: 16, color: cs.primary),
                      const SizedBox(width: 8),
                      Text(
                        p.$1,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool isAccent;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isAccent = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isAccent
                ? cs.primary.withValues(alpha: 0.16)
                : cs.surfaceContainerHighest.withValues(alpha: 0.38),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isAccent
                  ? cs.primary.withValues(alpha: 0.5)
                  : cs.outlineVariant.withValues(alpha: 0.18),
              width: 0.85,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 19,
            color: isAccent ? cs.primary : cs.onSurface,
          ),
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _QuickChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? cs.primary.withValues(alpha: 0.16)
              : cs.surfaceContainerHighest.withValues(alpha: 0.32),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? cs.primary.withValues(alpha: 0.55)
                : cs.outlineVariant.withValues(alpha: 0.15),
            width: isSelected ? 1.0 : 0.75,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: isSelected ? cs.primary : cs.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? cs.primary : cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
