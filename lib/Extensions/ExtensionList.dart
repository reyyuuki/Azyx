import 'dart:io';
import 'package:anymex_extension_runtime_bridge/anymex_extension_runtime_bridge.dart'
    hide isar, Extension;
import 'package:anymex_extension_runtime_bridge/anymex_extension_runtime_bridge.dart'
    as bridge show Extension;
import 'package:azyx/Controllers/source/source_controller.dart';
import 'package:azyx/Extensions/extension_item.dart';
import 'package:azyx/Widgets/language.dart';
import 'package:azyx/utils/utils.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';

class Extension extends StatefulWidget {
  final bool installed;
  final String query;
  final ItemType itemType;
  const Extension({
    required this.installed,
    required this.query,
    required this.itemType,
    super.key,
  });
  @override
  State<Extension> createState() => _ExtensionScreenState();
}

class _ExtensionScreenState extends State<Extension> {
  late final ScrollController _scrollController;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  bool _isUpdatingAll = false;
  String _currentSearchQuery = '';
  String _selectedManagerId = 'all';

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _searchController = TextEditingController(text: widget.query);
    _searchFocusNode = FocusNode();
    _currentSearchQuery = widget.query;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _refreshData() async {
    await sourceController.fetchRepos();
    if (mounted) setState(() {});
    Utils.log('get extensions: ${_installedExtensions.length}');
  }

  void _onSearchChanged(String value) {
    setState(() {
      _currentSearchQuery = value;
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _searchFocusNode.unfocus();
    setState(() {
      _currentSearchQuery = '';
    });
  }

  bool _matchesFilter(Source source) {
    if (_selectedManagerId != 'all') {
      final mid = (source.managerId ?? '').toLowerCase();
      final target = _selectedManagerId.toLowerCase();
      final matchesManager =
          mid.isNotEmpty &&
          (mid == target || mid.contains(target) || target.contains(mid));
      if (!matchesManager) return false;
    }
    if (_currentSearchQuery.isNotEmpty) {
      final q = _currentSearchQuery.toLowerCase();
      if (!(source.name ?? '').toLowerCase().contains(q)) return false;
    }
    return true;
  }

  List<Source> get _allAvailableExtensions {
    final extensions = sourceController.getAvailableExtensions(widget.itemType);
    return extensions.where(_matchesFilter).toList();
  }

  List<Source> get _installedExtensions {
    final extensions = sourceController.getInstalledExtensions(widget.itemType);
    return extensions.where(_matchesFilter).toList();
  }

  List<bridge.Extension> get _supportedManagers {
    if (!sourceController.isExtensionManagerInitialized.value) return const [];
    return sourceController.extensionManager.managers.where((m) {
      if (!Platform.isAndroid && (m.id == 'aniyomi' || m.id == 'cloudstream')) {
        return false;
      }
      return switch (widget.itemType) {
        ItemType.anime => m.supportsAnime,
        ItemType.manga => m.supportsManga,
        ItemType.novel => m.supportsNovel,
      };
    }).toList();
  }

  String _managerLabel(bridge.Extension m) => switch (m.id) {
        'mangayomi' => 'MangaYomi',
        'aniyomi' => 'Aniyomi',
        'aniyomi-desktop' => 'Aniyomi',
        'sora' => 'Sora',
        'cloudstream' => 'CloudStream',
        'kotatsu' => 'Kotatsu',
        'kotatsu-desktop' => 'Kotatsu',
        _ => m.name,
      };

  String _managerIconUrl(bridge.Extension m) {
    final id = m.id.toLowerCase();
    if (id.contains('mangayomi')) {
      return 'https://raw.githubusercontent.com/kodjodevf/mangayomi/main/assets/app_icons/icon-red.png';
    }
    if (m.icon.isNotEmpty) return m.icon;
    if (id.contains('aniyomi')) {
      return 'https://aniyomi.org/img/logo-128px.png';
    }
    if (id.contains('cloudstream')) {
      return 'https://static.everythingmoe.com/icons/cloudstream.png';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1180 ? 3 : (width >= 720 ? 2 : 1);

    return RefreshIndicator.adaptive(
      onRefresh: _refreshData,
      backgroundColor: cs.primaryContainer,
      color: cs.onPrimaryContainer,
      child: Column(
        children: [
          _buildSearchBar(cs),
          _buildSourceTypeChips(cs),
          Expanded(
            child: Scrollbar(
              interactive: true,
              controller: _scrollController,
              child: Obx(() {
                final slivers = <Widget>[
                  const SliverToBoxAdapter(child: SizedBox(height: 6)),
                ];

                if (widget.installed) {
                  final installed = _installedExtensions;
                  final updateEntries = installed
                      .where((s) => sourceController.extensionHasUpdate(s))
                      .toList()
                    ..sort((a, b) => (a.name ?? '').compareTo(b.name ?? ''));
                  final upToDateEntries = installed
                      .where((s) => !sourceController.extensionHasUpdate(s))
                      .toList()
                    ..sort((a, b) => (a.name ?? '').compareTo(b.name ?? ''));

                  if (updateEntries.isEmpty && upToDateEntries.isEmpty) {
                    slivers.add(_buildEmptyState(cs));
                  } else {
                    if (updateEntries.isNotEmpty) {
                      slivers.addAll(
                        _buildSectionSlivers(
                          title: 'Updates Available',
                          items: updateEntries,
                          columns: columns,
                          action: _buildUpdateAllButton(updateEntries, cs),
                        ),
                      );
                    }
                    if (upToDateEntries.isNotEmpty) {
                      slivers.addAll(
                        _buildSectionSlivers(
                          title: 'Installed',
                          items: upToDateEntries,
                          columns: columns,
                        ),
                      );
                    }
                  }
                } else {
                  final available = _allAvailableExtensions;
                  if (available.isEmpty) {
                    slivers.add(_buildEmptyState(cs));
                  } else {
                    final grouped = <String, List<Source>>{};
                    for (final item in available) {
                      final lang = completeLanguageName(
                        (item.lang ?? 'en').toLowerCase(),
                      );
                      grouped.putIfAbsent(lang, () => []).add(item);
                    }
                    final sortedKeys = grouped.keys.toList()..sort();
                    for (final key in sortedKeys) {
                      final list = grouped[key]!
                        ..sort(
                          (a, b) => (a.name ?? '').compareTo(b.name ?? ''),
                        );
                      slivers.addAll(
                        _buildSectionSlivers(
                          title: key,
                          items: list,
                          columns: columns,
                        ),
                      );
                    }
                  }
                }

                slivers.add(
                  const SliverToBoxAdapter(child: SizedBox(height: 80)),
                );

                return CustomScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: slivers,
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSourceTypeChips(ColorScheme cs) {
    return Obx(() {
      final managers = _supportedManagers;
      if (managers.isEmpty) return const SizedBox.shrink();
      return SizedBox(
        height: 40,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          physics: const BouncingScrollPhysics(),
          children: [
            _SourceFilterChip(
              label: 'All',
              icon: Icons.extension_rounded,
              isSelected: _selectedManagerId == 'all',
              onTap: () => setState(() => _selectedManagerId = 'all'),
            ),
            ...managers.map((m) {
              final id = m.id;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: _SourceFilterChip(
                  label: _managerLabel(m),
                  iconUrl: _managerIconUrl(m),
                  isSelected: _selectedManagerId == id,
                  onTap: () => setState(() => _selectedManagerId = id),
                ),
              );
            }),
          ],
        ),
      );
    });
  }

  List<Widget> _buildSectionSlivers({
    required String title,
    required List<Source> items,
    required int columns,
    Widget? action,
  }) {
    return [
      SliverToBoxAdapter(
        child: _buildSectionHeader(
          title: title,
          count: items.length,
          action: action,
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: columns == 1
            ? SliverList.builder(
                itemCount: items.length,
                itemBuilder: (context, index) => ExtensionListTileWidget(
                  source: items[index],
                  mediaType: widget.itemType,
                ),
              )
            : SliverGrid.builder(
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 4,
                  mainAxisExtent: 80,
                ),
                itemBuilder: (context, index) => ExtensionListTileWidget(
                  source: items[index],
                  mediaType: widget.itemType,
                ),
              ),
      ),
    ];
  }

  Widget _buildEmptyState(ColorScheme cs) {
    final isFiltered =
        _currentSearchQuery.isNotEmpty || _selectedManagerId != 'all';
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 360),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.14),
                width: 0.8,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    isFiltered
                        ? Icons.search_off_rounded
                        : Icons.extension_off_rounded,
                    color: cs.primary,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  isFiltered
                      ? 'No matching extensions'
                      : widget.installed
                          ? 'No extensions installed'
                          : 'No extensions available',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isFiltered
                      ? 'Try a different source type or clear the search filter.'
                      : widget.installed
                          ? 'Switch to the Available tab to install sources.'
                          : 'Add a repository in Extension Manager or pull to refresh.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: cs.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(ColorScheme cs) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.16),
          width: 0.8,
        ),
      ),
      child: TextField(
        controller: _searchController,
        focusNode: _searchFocusNode,
        onChanged: _onSearchChanged,
        style: TextStyle(
          color: cs.onSurface,
          fontSize: 14.5,
          fontFamily: 'Poppins',
        ),
        decoration: InputDecoration(
          hintText: 'Search extensions...',
          hintStyle: TextStyle(
            color: cs.onSurfaceVariant.withValues(alpha: 0.7),
            fontSize: 14.5,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 14, right: 10),
            child: Icon(Icons.search_rounded, color: cs.primary, size: 21),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 40,
            minHeight: 40,
          ),
          suffixIcon: _currentSearchQuery.isNotEmpty
              ? IconButton(
                  onPressed: _clearSearch,
                  icon: Icon(
                    Icons.close_rounded,
                    color: cs.onSurfaceVariant,
                    size: 19,
                  ),
                )
              : null,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    Widget? action,
    int? count,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 16, 6),
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: cs.onSurfaceVariant,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w700,
              fontSize: 11,
              letterSpacing: 1.1,
            ),
          ),
          if (count != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: cs.secondaryContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                count.toString(),
                style: TextStyle(
                  color: cs.onSecondaryContainer,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Poppins',
                  fontSize: 10,
                ),
              ),
            ),
          ],
          const Spacer(),
          if (action != null) action,
        ],
      ),
    );
  }

  Widget _buildUpdateAllButton(List<Source> updateEntries, ColorScheme cs) {
    return InkWell(
      onTap: _isUpdatingAll ? null : () => _updateAllSources(updateEntries),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: cs.primary.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: cs.primary.withValues(alpha: 0.35),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isUpdatingAll)
              SizedBox(
                width: 13,
                height: 13,
                child: LoadingIndicatorM3E(color: cs.primary),
              )
            else
              Icon(Icons.system_update_rounded, size: 14, color: cs.primary),
            const SizedBox(width: 6),
            Text(
              'Update All',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
                color: cs.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateAllSources(List<Source> sources) async {
    if (_isUpdatingAll || sources.isEmpty) return;
    setState(() => _isUpdatingAll = true);
    try {
      for (final source in sources) {
        try {
          await source.update();
        } catch (e) {
          Utils.log('Failed to update ${source.name}: $e');
        }
      }
      await sourceController.fetchRepos();
    } finally {
      if (mounted) setState(() => _isUpdatingAll = false);
    }
  }
}

class _SourceFilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final String? iconUrl;
  final bool isSelected;
  final VoidCallback onTap;

  const _SourceFilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
    this.iconUrl,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? cs.primary.withValues(alpha: 0.16)
              : cs.surfaceContainerHighest.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? cs.primary.withValues(alpha: 0.55)
                : cs.outlineVariant.withValues(alpha: 0.14),
            width: isSelected ? 1.0 : 0.7,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (iconUrl != null && iconUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: CachedNetworkImage(
                  imageUrl: iconUrl!,
                  width: 16,
                  height: 16,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => Icon(
                    Icons.extension_rounded,
                    size: 15,
                    color: isSelected ? cs.primary : cs.onSurfaceVariant,
                  ),
                ),
              )
            else if (icon != null)
              Icon(
                icon,
                size: 15,
                color: isSelected ? cs.primary : cs.onSurfaceVariant,
              ),
            const SizedBox(width: 6),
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
