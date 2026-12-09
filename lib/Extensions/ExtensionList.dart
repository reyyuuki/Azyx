import 'package:anymex_extension_runtime_bridge/anymex_extension_runtime_bridge.dart'
    hide isar;
import 'package:azyx/Controllers/source/source_controller.dart';
import 'package:azyx/Extensions/extension_item.dart';
import 'package:azyx/Widgets/language.dart';
import 'package:azyx/utils/utils.dart';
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

  List<Source> get _allAvailableExtensions {
    final extensions = sourceController.getAvailableExtensions(widget.itemType);
    if (_currentSearchQuery.isEmpty) return extensions;
    final q = _currentSearchQuery.toLowerCase();
    return extensions
        .where((e) => (e.name ?? '').toLowerCase().contains(q))
        .toList();
  }

  List<Source> get _installedExtensions {
    final extensions = sourceController.getInstalledExtensions(widget.itemType);
    if (_currentSearchQuery.isEmpty) return extensions;
    final q = _currentSearchQuery.toLowerCase();
    return extensions
        .where((e) => (e.name ?? '').toLowerCase().contains(q))
        .toList();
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
    final isSearching = _currentSearchQuery.isNotEmpty;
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
                    isSearching
                        ? Icons.search_off_rounded
                        : Icons.extension_off_rounded,
                    color: cs.primary,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  isSearching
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
                  isSearching
                      ? 'Try a different keyword or clear the search filter.'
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
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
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
