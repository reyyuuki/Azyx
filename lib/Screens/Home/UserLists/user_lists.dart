import 'package:azyx/Controllers/services/service_handler.dart';
import 'package:azyx/Models/user_media.dart';
import 'package:azyx/Screens/Home/UserLists/widgets/grid_list.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_bottom_sheet.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:azyx/utils/assets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

class UserListPage extends StatefulWidget {
  final bool isManga;
  const UserListPage({super.key, required this.isManga});
  @override
  State<UserListPage> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListPage>
    with TickerProviderStateMixin {
  TabController? tabController;
  RxList<Map<String, dynamic>> filterCategories = RxList();
  Set<String> statusList = {'All'};
  RxList<UserMedia> list = RxList();
  int _activeTabIndex = 0;
  bool _reversed = false;
  bool _showSearch = false;
  String _searchQuery = '';
  UserCardStyle _cardStyle = UserCardStyle.poster;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    list = widget.isManga
        ? serviceHandler.userMangaList
        : serviceHandler.userAnimeList;
    _initializeTabController();
    initializeList();
  }

  void _initializeTabController() {
    statusList = {
      'All',
      ...list.map((e) => e.status ?? 'Other').where((s) => s.isNotEmpty),
    };
    tabController = TabController(length: statusList.length, vsync: this);
    tabController!.addListener(() {
      if (tabController != null &&
          !tabController!.indexIsChanging &&
          _activeTabIndex != tabController!.index &&
          mounted) {
        setState(() => _activeTabIndex = tabController!.index);
      }
    });
  }

  void initializeList() {
    filterCategories.clear();
    for (var status in statusList) {
      final data = list.where((item) => item.status == status).toList();
      filterCategories.add({
        'name': status,
        'data': status == 'All' ? list.toList() : data,
      });
    }
  }

  @override
  void dispose() {
    tabController?.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<UserMedia> _filterItems(List<UserMedia> raw) {
    var items = _reversed ? raw.reversed.toList() : raw.toList();
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      items = items
          .where((e) => (e.title ?? '').toLowerCase().contains(q))
          .toList();
    }
    return items;
  }

  void _showCardStyleSheet(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    AzyxBottomSheet.show(
      context,
      maxWidth: 440,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
      child: Builder(
        builder: (sheetCtx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Card Layout',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            _CardStyleOption(
              title: 'Poster Grid',
              subtitle: 'Classic 2:3 cover grid with title below',
              icon: Icons.grid_view_rounded,
              selected: _cardStyle == UserCardStyle.poster,
              onTap: () {
                setState(() => _cardStyle = UserCardStyle.poster);
                Navigator.maybeOf(sheetCtx)?.pop();
              },
            ),
            const SizedBox(height: 8),
            _CardStyleOption(
              title: 'Cover Overlay',
              subtitle: 'Full-bleed poster with title & progress inside',
              icon: Icons.style_rounded,
              selected: _cardStyle == UserCardStyle.cover,
              onTap: () {
                setState(() => _cardStyle = UserCardStyle.cover);
                Navigator.maybeOf(sheetCtx)?.pop();
              },
            ),
            const SizedBox(height: 8),
            _CardStyleOption(
              title: 'Compact List',
              subtitle: 'Detailed horizontal cards with status & bar',
              icon: Icons.view_agenda_rounded,
              selected: _cardStyle == UserCardStyle.compact,
              onTap: () {
                setState(() => _cardStyle = UserCardStyle.compact);
                Navigator.maybeOf(sheetCtx)?.pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset(
              Assets.notFound,
              width: 220,
              height: 220,
              fit: BoxFit.contain,
            ),
            Text(
              _searchQuery.isNotEmpty ? 'No matches found' : 'Nothing here yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Try a different search keyword.'
                  : 'Add titles to your list to see them here.',
              style: TextStyle(fontSize: 13.5, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final topInset = AzyxTitleBar.isDesktop ? 42.0 : 0.0;
    final userName = serviceHandler.userData.value.name ?? 'User';
    final mediaLabel = widget.isManga ? 'Manga List' : 'Anime List';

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
                _buildHeader(context, cs, userName, mediaLabel),
                if (_showSearch) _buildSearchField(cs),
                _buildStatusTabs(cs),
                const SizedBox(height: 6),
                Expanded(
                  child: Obx(() {
                    if (tabController == null) {
                      return const SizedBox.shrink();
                    }
                    final effectiveIsManga =
                        serviceHandler.serviceType.value == ServicesType.simkl
                        ? true
                        : widget.isManga;
                    return TabBarView(
                      controller: tabController,
                      children: filterCategories.map((cat) {
                        final raw = (cat['data'] as List<UserMedia>);
                        final items = _filterItems(raw);
                        if (items.isEmpty) return _buildEmpty(context);
                        return UserGridList(
                          data: items,
                          isManga: effectiveIsManga,
                          cardStyle: _cardStyle,
                        );
                      }).toList(),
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

  Widget _buildHeader(
    BuildContext context,
    ColorScheme cs,
    String userName,
    String mediaLabel,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          _HeaderIconBtn(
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
                  userName.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: cs.primary.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  mediaLabel,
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
          _HeaderIconBtn(
            icon: _showSearch ? Icons.search_off_rounded : Icons.search_rounded,
            tooltip: 'Search list',
            onTap: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _searchQuery = '';
                  _searchController.clear();
                }
              });
            },
          ),
          const SizedBox(width: 8),
          _HeaderIconBtn(
            icon: switch (_cardStyle) {
              UserCardStyle.poster => Icons.grid_view_rounded,
              UserCardStyle.cover => Icons.style_rounded,
              UserCardStyle.compact => Icons.view_agenda_rounded,
            },
            tooltip: 'Card layout',
            onTap: () => _showCardStyleSheet(context),
          ),
          const SizedBox(width: 8),
          _HeaderIconBtn(
            icon: Broken.arrow_2,
            tooltip: 'Reverse order',
            onTap: () => setState(() => _reversed = !_reversed),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField(ColorScheme cs) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.16),
          width: 0.8,
        ),
      ),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        onChanged: (v) => setState(() => _searchQuery = v),
        style: TextStyle(color: cs.onSurface, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Filter by title...',
          hintStyle: TextStyle(
            color: cs.onSurfaceVariant.withValues(alpha: 0.7),
            fontSize: 14,
          ),
          prefixIcon: Icon(Icons.search_rounded, color: cs.primary, size: 20),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                  icon: Icon(
                    Icons.close_rounded,
                    color: cs.onSurfaceVariant,
                    size: 18,
                  ),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusTabs(ColorScheme cs) {
    return Obx(() {
      final cats = filterCategories;
      return SizedBox(
        height: 42,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          physics: const BouncingScrollPhysics(),
          itemCount: cats.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, index) {
            final selected = _activeTabIndex == index;
            final name = cats[index]['name'] as String;
            final count = (cats[index]['data'] as List<UserMedia>).length;
            return InkWell(
              onTap: () {
                setState(() => _activeTabIndex = index);
                tabController?.animateTo(index);
              },
              borderRadius: BorderRadius.circular(13),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 170),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? cs.primary.withValues(alpha: 0.16)
                      : cs.surfaceContainerHighest.withValues(alpha: 0.34),
                  borderRadius: BorderRadius.circular(13),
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
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? cs.primary : cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? cs.primary
                            : cs.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    });
  }
}

class _HeaderIconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderIconBtn({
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

class _CardStyleOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _CardStyleOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? cs.primary.withValues(alpha: 0.14)
              : cs.surface.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected
                ? cs.primary.withValues(alpha: 0.55)
                : cs.outlineVariant.withValues(alpha: 0.18),
            width: selected ? 1.2 : 0.8,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? cs.primary : cs.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: selected ? cs.primary : cs.onSurface,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 20,
              color: selected
                  ? cs.primary
                  : cs.onSurfaceVariant.withValues(alpha: 0.45),
            ),
          ],
        ),
      ),
    );
  }
}

class ListAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String subtitle;
  final VoidCallback ontap;
  const ListAppBar({
    super.key,
    required this.title,
    required this.ontap,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(top: AzyxTitleBar.isDesktop ? 42.0 : 0.0),
      child: AppBar(
      backgroundColor: Colors.transparent,
      leading: GestureDetector(
        onTap: () => Get.back(),
        child: const Icon(Broken.arrow_left_2),
      ),
      titleSpacing: 0,
      actions: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: IconButton(
            onPressed: ontap,
            style: ButtonStyle(
              backgroundColor: WidgetStatePropertyAll(cs.surfaceContainerHigh),
              padding: const WidgetStatePropertyAll(EdgeInsets.all(10)),
            ),
            icon: const Icon(Broken.arrow_2),
          ),
        ),
      ],
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(
              color: cs.primary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(
    kToolbarHeight + (AzyxTitleBar.isDesktop ? 42.0 : 0.0),
  );
}
