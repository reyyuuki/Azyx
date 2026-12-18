import 'dart:convert';
import 'package:anymex_extension_runtime_bridge/anymex_extension_runtime_bridge.dart';
import 'package:azyx/Controllers/local_history_controller.dart';
import 'package:azyx/Controllers/services/service_handler.dart';
import 'package:azyx/Database/isar_models/local_history_item.dart';
import 'package:azyx/Models/anime_all_data.dart';
import 'package:azyx/Models/user_media.dart';
import 'package:azyx/Screens/Anime/Details/anime_details_screen.dart';
import 'package:azyx/Screens/Anime/Watch/watch_screen.dart';
import 'package:azyx/Screens/Settings/setting_screen.dart';
import 'package:azyx/Screens/search/search_screen.dart';
import 'package:azyx/Widgets/header.dart';
import 'package:azyx/utils/local_thumbnail_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SidebarDestination {
  final int index;
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const SidebarDestination({
    required this.index,
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

class SidebarListEntry {
  final String label;
  final IconData icon;
  final int count;

  const SidebarListEntry({
    required this.label,
    required this.icon,
    required this.count,
  });
}

class SidebarContinueInfo {
  final String title;
  final String episodeLabel;
  final String? imageUrl;
  final String? videoPath;
  final double progress;

  const SidebarContinueInfo({
    required this.title,
    required this.episodeLabel,
    this.imageUrl,
    this.videoPath,
    this.progress = 0,
  });
}

class DesktopSidebar extends StatelessWidget {
  static const List<SidebarDestination> defaultDestinations = [
    SidebarDestination(
      index: 0,
      label: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    SidebarDestination(
      index: 1,
      label: 'Library',
      icon: Icons.grid_view_outlined,
      activeIcon: Icons.grid_view_rounded,
    ),
    SidebarDestination(
      index: 2,
      label: 'Anime',
      icon: Icons.movie_outlined,
      activeIcon: Icons.movie_rounded,
    ),
    SidebarDestination(
      index: 3,
      label: 'Manga',
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
    ),
  ];

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const DesktopSidebar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  void _resumeOrOpen(
    BuildContext context,
    LocalHistoryItem? historyItem,
    UserMedia? onlineItem,
  ) {
    if (historyItem != null) {
      if (historyItem.episodeUrlsJson != null &&
          historyItem.episodeUrlsJson!.isNotEmpty) {
        try {
          final decodedList = jsonDecode(historyItem.episodeUrlsJson!) as List;
          final List<Video> episodeUrls = decodedList
              .map((e) => Video.fromJson(e as Map<String, dynamic>))
              .toList();
          Get.to(
            () => WatchScreen(
              playerData: AnimeAllData(
                id: historyItem.mediaId?.toString() ?? '',
                image: historyItem.image ?? '',
                title: historyItem.title ?? 'Unknown',
                url: historyItem.link ?? '',
                number:
                    RegExp(r'(\d+(?:\.\d+)?)')
                        .firstMatch(historyItem.progress ?? '')
                        ?.group(1) ??
                    '1',
                episodeTitle: historyItem.title,
                source: historyItem.sourceName,
                episodeList: historyItem.episodeList,
                episodeUrls: episodeUrls,
                startFromSeconds: historyItem.currentTimeSeconds,
              ),
            ),
          );
          return;
        } catch (_) {}
      }
      if (historyItem.mediaId != null) {
        Navigator.of(context).push(
          AnimeDetailsScreen.route(
            id: historyItem.mediaId,
            tagg: 'nav_continue_${historyItem.mediaId}',
          ),
        );
        return;
      }
    }

    if (onlineItem != null && onlineItem.id != null) {
      final parsedId = int.tryParse(onlineItem.id!);
      if (parsedId != null) {
        Navigator.of(context).push(
          AnimeDetailsScreen.route(
            id: parsedId,
            tagg: 'nav_continue_$parsedId',
          ),
        );
      }
    }
  }

  String _serviceLabel(ServicesType type) {
    return switch (type) {
      ServicesType.anilist => 'AniList',
      ServicesType.mal => 'MAL',
      ServicesType.simkl => 'SIMKL',
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final screenWidth = MediaQuery.of(context).size.width;
    final isExpanded = screenWidth >= 1250;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
      child: SizedBox(
        width: isExpanded ? 256 : 76,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.18),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              isExpanded ? 14 : 10,
              18,
              isExpanded ? 14 : 10,
              12,
            ),
            child: Column(
              crossAxisAlignment: isExpanded
                  ? CrossAxisAlignment.stretch
                  : CrossAxisAlignment.center,
              children: [
                _SidebarBrand(isExpanded: isExpanded),
                const SizedBox(height: 18),
                _SearchTrigger(
                  isExpanded: isExpanded,
                  onTap: () => Get.to(() => const SearchScreen(isManga: false)),
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    physics: const ClampingScrollPhysics(),
                    children: [
                      for (final destination in defaultDestinations)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: _SidebarNavItem(
                            destination: destination,
                            selected: destination.index == selectedIndex,
                            isExpanded: isExpanded,
                            onTap: () =>
                                onDestinationSelected(destination.index),
                          ),
                        ),
                      if (isExpanded) ...[
                        const SizedBox(height: 14),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                          child: Text(
                            'YOUR LISTS',
                            style: TextStyle(
                              fontSize: 10.5,
                              letterSpacing: 1.4,
                              fontWeight: FontWeight.w600,
                              color: colors.onSurfaceVariant.withValues(
                                alpha: 0.85,
                              ),
                            ),
                          ),
                        ),
                        Obx(
                          () => Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: _SidebarListItem(
                              entry: SidebarListEntry(
                                label: 'Watching',
                                icon: Icons.play_circle_outline_rounded,
                                count: serviceHandler
                                    .userAnimeList
                                    .currentlyWatching
                                    .length,
                              ),
                              onTap: () => onDestinationSelected(1),
                            ),
                          ),
                        ),
                        Obx(
                          () => Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: _SidebarListItem(
                              entry: SidebarListEntry(
                                label: 'Planning',
                                icon: Icons.bookmark_border_rounded,
                                count: serviceHandler
                                    .userAnimeList
                                    .planning
                                    .length,
                              ),
                              onTap: () => onDestinationSelected(1),
                            ),
                          ),
                        ),
                        Obx(
                          () => Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: _SidebarListItem(
                              entry: SidebarListEntry(
                                label: 'Favourites',
                                icon: Icons.favorite_border_rounded,
                                count: serviceHandler
                                    .userAnimeList
                                    .completed
                                    .length,
                              ),
                              onTap: () => onDestinationSelected(1),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Obx(() {
                  final history = localHistoryController.animeWatchingHistory;
                  final userWatching =
                      serviceHandler.userAnimeList.currentlyWatching;
                  if (history.isEmpty && userWatching.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  final hasLocal = history.isNotEmpty;
                  final historyItem = hasLocal ? history.first : null;
                  final onlineItem = !hasLocal && userWatching.isNotEmpty
                      ? userWatching.first
                      : null;

                  final title = hasLocal
                      ? (history.first.title ?? 'Unknown')
                      : (userWatching.first.title ?? 'Unknown');
                  final image = hasLocal
                      ? (history.first.image ?? '')
                      : (userWatching.first.image ?? '');
                  final progressStr = hasLocal
                      ? (history.first.progress ?? 'EP 1')
                      : 'Episode ${userWatching.first.progress ?? 1}';

                  double progressPercent = 0.35;
                  if (hasLocal &&
                      history.first.currentTimeSeconds != null &&
                      history.first.totalDurationSeconds != null &&
                      history.first.totalDurationSeconds! > 0) {
                    progressPercent =
                        (history.first.currentTimeSeconds! /
                                history.first.totalDurationSeconds!)
                            .clamp(0.0, 1.0);
                  } else if (onlineItem != null &&
                      onlineItem.progress != null &&
                      onlineItem.episodes != null &&
                      onlineItem.episodes! > 0) {
                    progressPercent =
                        (onlineItem.progress! / onlineItem.episodes!).clamp(
                          0.0,
                          1.0,
                        );
                  }

                  if (!isExpanded) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () =>
                            _resumeOrOpen(context, historyItem, onlineItem),
                        child: _SidebarThumb(
                          url: image,
                          videoPath: historyItem?.link,
                        ),
                      ),
                    );
                  }

                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _SidebarContinueCard(
                      info: SidebarContinueInfo(
                        title: title,
                        episodeLabel: progressStr,
                        imageUrl: image,
                        videoPath: historyItem?.link,
                        progress: progressPercent,
                      ),
                      onTap: () =>
                          _resumeOrOpen(context, historyItem, onlineItem),
                    ),
                  );
                }),
                const SizedBox(height: 10),
                Obx(() {
                  final user = serviceHandler.userData.value;
                  final name = user.name ?? 'Guest';
                  final avatar = user.avatar;
                  final serviceName =
                      _serviceLabel(serviceHandler.serviceType.value);
                  final connected = serviceHandler.isLoggedIn.value;

                  if (!isExpanded) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () =>
                              const Header().showBottomSheet(context),
                          child: _SidebarAvatar(url: avatar, size: 36),
                        ),
                        const SizedBox(height: 6),
                        IconButton(
                          onPressed: () =>
                              Get.to(() => const SettingScreen()),
                          tooltip: 'Settings',
                          icon: Icon(
                            Icons.settings_outlined,
                            size: 18,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    );
                  }

                  return _SidebarProfileCard(
                    userName: name,
                    avatarUrl: avatar,
                    serviceName: serviceName,
                    serviceConnected: connected,
                    onTap: () => const Header().showBottomSheet(context),
                    onSettingsTap: () => Get.to(() => const SettingScreen()),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarBrand extends StatelessWidget {
  final bool isExpanded;

  const _SidebarBrand({this.isExpanded = true});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final logo = ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: Image.asset(
        'assets/images/icon.jpg',
        width: 34,
        height: 34,
        fit: BoxFit.cover,
      ),
    );

    if (!isExpanded) {
      return Center(child: logo);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          logo,
          const SizedBox(width: 10),
          Text(
            'Azyx',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              color: colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchTrigger extends StatefulWidget {
  final VoidCallback onTap;
  final bool isExpanded;

  const _SearchTrigger({required this.onTap, this.isExpanded = true});

  @override
  State<_SearchTrigger> createState() => _SearchTriggerState();
}

class _SearchTriggerState extends State<_SearchTrigger> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 40,
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: _hovered
                ? colors.primary.withValues(alpha: 0.4)
                : colors.outlineVariant.withValues(alpha: 0.18),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: widget.onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.isExpanded ? 12 : 0,
              ),
              child: Row(
                mainAxisAlignment: widget.isExpanded
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                  if (widget.isExpanded) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Search',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const _KbdHint(label: 'Ctrl K'),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KbdHint extends StatelessWidget {
  final String label;

  const _KbdHint({required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.18)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
          color: colors.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  final SidebarDestination destination;
  final bool selected;
  final bool isExpanded;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.destination,
    required this.selected,
    this.isExpanded = true,
    required this.onTap,
  });

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selected = widget.selected;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 40,
        decoration: BoxDecoration(
          color: selected
              ? colors.primary.withValues(alpha: 0.14)
              : _hovered
              ? colors.surfaceContainerHigh
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: widget.onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.isExpanded ? 10 : 0,
              ),
              child: Row(
                mainAxisAlignment: widget.isExpanded
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  Icon(
                    selected
                        ? widget.destination.activeIcon
                        : widget.destination.icon,
                    size: 18,
                    color: selected ? colors.primary : colors.onSurfaceVariant,
                  ),
                  if (widget.isExpanded) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.destination.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: selected
                              ? colors.onSurface
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarListItem extends StatefulWidget {
  final SidebarListEntry entry;
  final VoidCallback onTap;

  const _SidebarListItem({required this.entry, required this.onTap});

  @override
  State<_SidebarListItem> createState() => _SidebarListItemState();
}

class _SidebarListItemState extends State<_SidebarListItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 36,
        decoration: BoxDecoration(
          color: _hovered ? colors.surfaceContainerHigh : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  Icon(
                    widget.entry.icon,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.entry.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurface.withValues(alpha: 0.92),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${widget.entry.count}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurfaceVariant,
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

class _SidebarContinueCard extends StatefulWidget {
  final SidebarContinueInfo info;
  final VoidCallback? onTap;

  const _SidebarContinueCard({required this.info, this.onTap});

  @override
  State<_SidebarContinueCard> createState() => _SidebarContinueCardState();
}

class _SidebarContinueCardState extends State<_SidebarContinueCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final info = widget.info;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _hovered
                  ? colors.primary.withValues(alpha: 0.35)
                  : colors.outlineVariant.withValues(alpha: 0.18),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'CONTINUE',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                  color: colors.onSurfaceVariant.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _SidebarThumb(url: info.imageUrl, videoPath: info.videoPath),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          info.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          info.episodeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.play_arrow_rounded,
                      size: 16,
                      color: colors.onPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _ProgressLine(progress: info.progress),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarThumb extends StatelessWidget {
  final String? url;
  final String? videoPath;

  const _SidebarThumb({this.url, this.videoPath});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final placeholder = Container(
      color: colors.surfaceContainer,
      alignment: Alignment.center,
      child: Icon(
        Icons.movie_outlined,
        size: 18,
        color: colors.onSurfaceVariant.withValues(alpha: 0.6),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: SizedBox(
        width: 44,
        height: 44,
        child: (url != null && url!.isNotEmpty)
            ? CachedNetworkImage(
                imageUrl: url!,
                fit: BoxFit.cover,
                errorWidget: (context, error, stackTrace) => placeholder,
              )
            : LocalThumbnailService.isLocalVideoPath(videoPath)
            ? LocalVideoThumbnail(
                videoPath: videoPath!,
                width: 44,
                height: 44,
                fallback: placeholder,
              )
            : placeholder,
      ),
    );
  }
}

class _ProgressLine extends StatelessWidget {
  final double progress;

  const _ProgressLine({required this.progress});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final value = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 3.5,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: colors.outlineVariant.withValues(alpha: 0.25),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: constraints.maxWidth * value,
                    height: 3.5,
                    child: ColoredBox(color: colors.primary),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SidebarProfileCard extends StatefulWidget {
  final String userName;
  final String? avatarUrl;
  final String serviceName;
  final bool serviceConnected;
  final VoidCallback? onTap;
  final VoidCallback? onSettingsTap;

  const _SidebarProfileCard({
    required this.userName,
    this.avatarUrl,
    required this.serviceName,
    required this.serviceConnected,
    this.onTap,
    this.onSettingsTap,
  });

  @override
  State<_SidebarProfileCard> createState() => _SidebarProfileCardState();
}

class _SidebarProfileCardState extends State<_SidebarProfileCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final statusLabel = widget.serviceName.isEmpty
        ? (widget.serviceConnected ? 'Connected' : 'Not connected')
        : '${widget.serviceName} · ${widget.serviceConnected ? 'Connected' : 'Not connected'}';
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
        decoration: BoxDecoration(
          color: _hovered ? colors.surfaceContainerHigh : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: _SidebarAvatar(url: widget.avatarUrl, size: 34),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onTap,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.userName.isEmpty ? 'Guest' : widget.userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: widget.serviceConnected
                                ? colors.primary
                                : colors.outlineVariant,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            statusLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (widget.onSettingsTap != null)
              IconButton(
                onPressed: widget.onSettingsTap,
                tooltip: 'Settings',
                padding: const EdgeInsets.all(6),
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                icon: Icon(
                  Icons.settings_outlined,
                  size: 17,
                  color: colors.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SidebarAvatar extends StatelessWidget {
  final String? url;
  final double size;

  const _SidebarAvatar({this.url, required this.size});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fallback = Container(
      color: colors.surfaceContainerHigh,
      alignment: Alignment.center,
      child: Icon(
        Icons.person_rounded,
        size: size * 0.55,
        color: colors.onSurfaceVariant,
      ),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: colors.primary.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null || url!.isEmpty
          ? fallback
          : CachedNetworkImage(
              imageUrl: url!,
              fit: BoxFit.cover,
              errorWidget: (context, error, stackTrace) => fallback,
            ),
    );
  }
}
