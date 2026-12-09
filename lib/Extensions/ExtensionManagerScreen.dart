import 'dart:io';
import 'package:anymex_extension_runtime_bridge/anymex_extension_runtime_bridge.dart'
    hide isar, SourceExecution;
import 'package:azyx/Controllers/source/download_run_time_apk.dart';
import 'package:azyx/Controllers/source/source_controller.dart';
import 'package:azyx/Extensions/plugin_manager.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_dialog.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';

class ExtensionManagerScreen extends StatefulWidget {
  const ExtensionManagerScreen({super.key});
  @override
  State<ExtensionManagerScreen> createState() => _ExtensionManagerScreenState();
}

class _ExtensionManagerScreenState extends State<ExtensionManagerScreen>
    with TickerProviderStateMixin {
  bool _isRefreshing = false;
  final RxBool _isRuntimeLoaded = true.obs;
  TabController? _tabController;
  List<Extension> _managers = [];
  int _activeTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _isRuntimeLoaded.value = AnymeXRuntimeBridge.controller.isReady.value;
    ever(AnymeXRuntimeBridge.controller.isReady, (val) {
      _isRuntimeLoaded.value = val;
    });
    ever(sourceController.isExtensionManagerInitialized, (val) {
      if (val) _rebuildTabController();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _checkRuntime();
      if (sourceController.isExtensionManagerInitialized.value) {
        _rebuildTabController();
      }
      if (mounted) {
        await PluginManager().ensurePluginLoaded(context);
        await _checkRuntime();
        if (_isRuntimeLoaded.value) {
          await _refresh();
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  void _rebuildTabController() {
    final all = sourceController.extensionManager.managers.toList();
    final filtered = _filterManagers(all);
    if (_managers.length == filtered.length &&
        _managers.map((m) => m.id).join() == filtered.map((m) => m.id).join()) {
      return;
    }
    setState(() {
      _managers = filtered;
      _tabController?.dispose();
      _tabController = TabController(length: filtered.length, vsync: this);
      _activeTabIndex = 0;
      _tabController!.addListener(() {
        if (_tabController != null &&
            !_tabController!.indexIsChanging &&
            _activeTabIndex != _tabController!.index &&
            mounted) {
          setState(() => _activeTabIndex = _tabController!.index);
        }
      });
    });
  }

  Future<void> _checkRuntime() async {
    final loaded = await AnymeXRuntimeBridge.isLoaded();
    _isRuntimeLoaded.value =
        loaded || AnymeXRuntimeBridge.controller.isReady.value;
  }

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    await sourceController.fetchRepos();
    if (mounted) setState(() => _isRefreshing = false);
  }

  List<Extension> _filterManagers(List<Extension> all) {
    return all.where((m) {
      if (!Platform.isAndroid && (m.id == 'aniyomi' || m.id == 'cloudstream')) {
        return false;
      }
      return true;
    }).toList();
  }

  String _managerLabel(String id) => switch (id) {
    'mangayomi' => 'MangaYomi',
    'aniyomi' => 'Aniyomi',
    'aniyomi-desktop' => 'Aniyomi',
    'sora' => 'Sora',
    'cloudstream' => 'CloudStream',
    'kotatsu' => 'Kotatsu',
    'kotatsu-desktop' => 'Kotatsu',
    _ => id,
  };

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
            child: Obx(() {
              if (!sourceController.isExtensionManagerInitialized.value) {
                return const Center(child: LoadingIndicatorM3E());
              }
              final tc = _tabController;
              if (tc == null || _managers.isEmpty) {
                return const Center(child: LoadingIndicatorM3E());
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(cs),
                  _buildTabStrip(tc, cs),
                  const SizedBox(height: 8),
                  if (!_isRuntimeLoaded.value && Platform.isAndroid)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: _buildRuntimeWarning(cs),
                    ),
                  Expanded(
                    child: TabBarView(
                      controller: tc,
                      children: _managers
                          .map((m) => _ManagerPage(manager: m))
                          .toList(),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          _HeaderActionBtn(
            icon: Broken.arrow_left_2,
            tooltip: 'Back',
            onTap: () => Navigator.pop(context),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'REPOSITORIES & RUNTIME',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: cs.primary.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Extension Manager',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          _HeaderActionBtn(
            icon: Icons.tune_rounded,
            tooltip: 'Runtime Options',
            onTap: () => PluginManager().showRuntimeSettingsSheet(context),
          ),
          const SizedBox(width: 8),
          _HeaderActionBtn(
            icon: Icons.system_update_alt_rounded,
            tooltip: 'Check Runtime Updates',
            onTap: () =>
                PluginManager().checkForUpdates(context, showIfUpToDate: true),
          ),
          const SizedBox(width: 8),
          _isRefreshing
              ? Container(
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
                  child: const SizedBox(
                    width: 18,
                    height: 18,
                    child: LoadingIndicatorM3E(),
                  ),
                )
              : _HeaderActionBtn(
                  icon: Icons.refresh_rounded,
                  tooltip: 'Refresh Repositories',
                  onTap: _refresh,
                ),
        ],
      ),
    );
  }

  Widget _buildTabStrip(TabController tc, ColorScheme cs) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const BouncingScrollPhysics(),
        itemCount: _managers.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isSelected = _activeTabIndex == index;
          final label = _managerLabel(_managers[index].id);
          return InkWell(
            onTap: () {
              setState(() => _activeTabIndex = index);
              tc.animateTo(index);
            },
            borderRadius: BorderRadius.circular(13),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
              decoration: BoxDecoration(
                color: isSelected
                    ? cs.primary.withValues(alpha: 0.16)
                    : cs.surfaceContainerHighest.withValues(alpha: 0.34),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: isSelected
                      ? cs.primary.withValues(alpha: 0.55)
                      : cs.outlineVariant.withValues(alpha: 0.14),
                  width: isSelected ? 1.1 : 0.8,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? cs.primary : cs.onSurfaceVariant,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRuntimeWarning(ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: cs.errorContainer.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.error.withValues(alpha: 0.25), width: 0.9),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: cs.error, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: AzyXText(
              text: 'AnymeX runtime is not loaded',
              fontSize: 12.5,
              color: cs.onSurface.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () async {
              final loaded = await DownloadRunTimeApk.showDownloadDialog(
                context,
              );
              if (!mounted) return;
              _isRuntimeLoaded.value =
                  AnymeXRuntimeBridge.controller.isReady.value || loaded;
              if (_isRuntimeLoaded.value) await _refresh();
            },
            style: TextButton.styleFrom(
              foregroundColor: cs.error,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
            child: const Text(
              'Load',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
          TextButton(
            onPressed: () async {
              await PluginManager().forceReDownload(context);
              if (!mounted) return;
              await _checkRuntime();
              if (_isRuntimeLoaded.value) await _refresh();
            },
            style: TextButton.styleFrom(
              foregroundColor: cs.error,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
            child: const Text(
              'Force Fix',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderActionBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderActionBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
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
          child: Icon(icon, color: cs.onSurface, size: 20),
        ),
      ),
    );
  }
}

class _ManagerPage extends StatelessWidget {
  final Extension manager;
  const _ManagerPage({required this.manager});

  List<ItemType> get _supportedTypes {
    final types = <ItemType>[];
    if (manager.supportsAnime) types.add(ItemType.anime);
    if (manager.supportsManga) types.add(ItemType.manga);
    return types;
  }

  @override
  Widget build(BuildContext context) {
    final types = _supportedTypes;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
      physics: const BouncingScrollPhysics(),
      itemCount: types.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (_, index) =>
          _RepoSection(manager: manager, itemType: types[index]),
    );
  }
}

class _RepoSection extends StatefulWidget {
  final Extension manager;
  final ItemType itemType;
  const _RepoSection({required this.manager, required this.itemType});
  @override
  State<_RepoSection> createState() => _RepoSectionState();
}

class _RepoSectionState extends State<_RepoSection> {
  final _urlController = TextEditingController();
  bool _adding = false;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _addRepo() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;
    setState(() => _adding = true);
    await sourceController.addRepo(url, widget.itemType, widget.manager.id);
    _urlController.clear();
    if (mounted) setState(() => _adding = false);
  }

  IconData get _typeIcon => switch (widget.itemType) {
    ItemType.anime => Icons.movie_creation_rounded,
    ItemType.manga => Broken.book,
    ItemType.novel => Broken.document,
  };

  String get _typeLabel => switch (widget.itemType) {
    ItemType.anime => 'Anime',
    ItemType.manga => 'Manga',
    ItemType.novel => 'Novel',
  };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.14),
          width: 0.8,
        ),
      ),
      child: Obx(() {
        final repos = widget.manager.getReposRx(widget.itemType).value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(_typeIcon, size: 17, color: cs.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '$_typeLabel Repositories',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                      color: cs.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: cs.secondaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${repos.length}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: cs.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (repos.isEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: cs.surface.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.12),
                    width: 0.7,
                  ),
                ),
                child: Text(
                  'No repositories added yet. Paste a repository JSON URL below.',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              )
            else
              Column(
                children: repos
                    .map(
                      (repo) => _RepoTile(
                        repo: repo,
                        itemType: widget.itemType,
                        managerId: widget.manager.id,
                      ),
                    )
                    .toList(),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _urlController,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      color: cs.onSurface,
                    ),
                    onSubmitted: (_) => _addRepo(),
                    decoration: InputDecoration(
                      hintText: 'Paste repository URL...',
                      hintStyle: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        color: cs.onSurfaceVariant.withValues(alpha: 0.65),
                      ),
                      filled: true,
                      fillColor: cs.surface.withValues(alpha: 0.45),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: cs.outlineVariant.withValues(alpha: 0.18),
                          width: 0.8,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: cs.outlineVariant.withValues(alpha: 0.18),
                          width: 0.8,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: cs.primary.withValues(alpha: 0.6),
                          width: 1.3,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 46,
                  height: 46,
                  child: FilledButton(
                    onPressed: _adding ? null : _addRepo,
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _adding
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: LoadingIndicatorM3E(color: Colors.white),
                          )
                        : const Icon(Icons.add_rounded, size: 22),
                  ),
                ),
              ],
            ),
          ],
        );
      }),
    );
  }
}

class _RepoTile extends StatefulWidget {
  final Repo repo;
  final ItemType itemType;
  final String managerId;
  const _RepoTile({
    required this.repo,
    required this.itemType,
    required this.managerId,
  });
  @override
  State<_RepoTile> createState() => _RepoTileState();
}

class _RepoTileState extends State<_RepoTile> {
  bool _removing = false;
  bool _editing = false;

  Future<void> _remove() async {
    setState(() => _removing = true);
    await sourceController.removeRepo(widget.repo, widget.itemType);
    if (mounted) setState(() => _removing = false);
  }

  Future<void> _copyUrl() async {
    await Clipboard.setData(ClipboardData(text: widget.repo.url));
    azyxSnackBar('Repository URL copied');
  }

  Future<void> _editUrl() async {
    final controller = TextEditingController(text: widget.repo.url);
    final cs = Theme.of(context).colorScheme;
    final updated = await AzyxDialog.show<String>(
      context,
      title: 'Edit Repository URL',
      icon: Icons.edit_rounded,
      child: TextField(
        controller: controller,
        autofocus: true,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          color: cs.onSurface,
        ),
        decoration: InputDecoration(
          hintText: 'Repository URL...',
          filled: true,
          fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.45),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
        onSubmitted: (val) => Navigator.of(context).pop(val.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
    controller.dispose();
    if (updated == null || updated.isEmpty || updated == widget.repo.url) {
      return;
    }
    if (mounted) setState(() => _editing = true);
    await sourceController.removeRepo(widget.repo, widget.itemType);
    await sourceController.addRepo(updated, widget.itemType, widget.managerId);
    if (mounted) setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final url = widget.repo.url;
    final name = widget.repo.name;
    return Dismissible(
      key: ValueKey('${widget.repo.url}_${widget.itemType}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: cs.errorContainer.withValues(alpha: 0.6),
        ),
        child: Icon(Broken.trash, color: cs.onErrorContainer, size: 20),
      ),
      onDismissed: (_) => _remove(),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: cs.surface.withValues(alpha: 0.42),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.14),
            width: 0.7,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child:
                  widget.repo.iconUrl != null && widget.repo.iconUrl!.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: CachedNetworkImage(
                        imageUrl: widget.repo.iconUrl!,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Icon(
                          Broken.folder_open,
                          size: 16,
                          color: cs.primary,
                        ),
                      ),
                    )
                  : Icon(Broken.folder_open, size: 16, color: cs.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (name != null && name.isNotEmpty) ...[
                    Text(
                      name,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: cs.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    url,
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurfaceVariant,
                      fontFamily: 'Poppins',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              tooltip: 'Copy link',
              icon: Icon(
                Icons.copy_rounded,
                color: cs.onSurfaceVariant,
                size: 17,
              ),
              onPressed: _copyUrl,
            ),
            _editing
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: LoadingIndicatorM3E(color: cs.primary),
                  )
                : IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    tooltip: 'Edit link',
                    icon: Icon(
                      Icons.edit_rounded,
                      color: cs.primary.withValues(alpha: 0.85),
                      size: 17,
                    ),
                    onPressed: _editUrl,
                  ),
            _removing
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: LoadingIndicatorM3E(color: cs.error),
                  )
                : IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    tooltip: 'Remove',
                    icon: Icon(
                      Icons.remove_circle_outline_rounded,
                      color: cs.error.withValues(alpha: 0.78),
                      size: 19,
                    ),
                    onPressed: _remove,
                  ),
          ],
        ),
      ),
    );
  }
}
