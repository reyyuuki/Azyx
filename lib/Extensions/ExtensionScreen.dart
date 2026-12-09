import 'package:anymex_extension_runtime_bridge/Models/Source.dart';
import 'package:azyx/Controllers/source/source_controller.dart';
import 'package:azyx/Extensions/ExtensionList.dart';
import 'package:azyx/Extensions/ExtensionManagerScreen.dart';
import 'package:azyx/Extensions/plugin_manager.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/ScrollConfig.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:flutter/material.dart';
import '../../main.dart';
import '../storage_provider.dart';

class ExtensionScreen extends StatefulWidget {
  const ExtensionScreen({super.key});
  @override
  State<ExtensionScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<ExtensionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabBarController;
  int _activeTabIndex = 0;

  void _initTabController({int initialIndex = 0}) {
    _tabBarController = TabController(
      length: _tabs.length,
      initialIndex: initialIndex.clamp(0, _tabs.length - 1),
      vsync: this,
    );
    _tabBarController.addListener(() {
      if (!_tabBarController.indexIsChanging &&
          _activeTabIndex != _tabBarController.index &&
          mounted) {
        setState(() => _activeTabIndex = _tabBarController.index);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _checkPermission();
    _initTabController();
    sourceController.checkRuntimeHost();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        PluginManager().ensurePluginLoaded(context);
      }
    });
  }

  @override
  void reassemble() {
    super.reassemble();
    if (_tabBarController.length != _tabs.length) {
      final oldIndex = _activeTabIndex;
      _tabBarController.dispose();
      _initTabController(initialIndex: oldIndex);
      _activeTabIndex = _tabBarController.index;
    }
  }

  @override
  void dispose() {
    _tabBarController.dispose();
    super.dispose();
  }

  Future<void> _checkPermission() async {
    await StorageProvider().requestPermission();
  }

  static const _tabs = [
    ('Installed Anime', Icons.play_circle_outline_rounded),
    ('Available Anime', Icons.explore_outlined),
    ('Installed Manga', Icons.menu_book_rounded),
    ('Available Manga', Icons.auto_stories_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final topInset = AzyxTitleBar.isDesktop ? 42.0 : 0.0;
    return ScrollConfig(
      context,
      child: Scaffold(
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
                  const SizedBox(height: 6),
                  Expanded(
                    child: TabBarView(
                      controller: _tabBarController,
                      children: const [
                        Extension(
                          installed: true,
                          query: '',
                          itemType: ItemType.anime,
                        ),
                        Extension(
                          installed: false,
                          query: '',
                          itemType: ItemType.anime,
                        ),
                        Extension(
                          installed: true,
                          query: '',
                          itemType: ItemType.manga,
                        ),
                        Extension(
                          installed: false,
                          query: '',
                          itemType: ItemType.manga,
                        ),
                      ],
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

  Widget _buildHeader(BuildContext context, ColorScheme cs) {
    final isWide = MediaQuery.sizeOf(context).width >= 680;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          _HeaderIconButton(
            icon: Broken.arrow_left_2,
            tooltip: 'Back',
            onTap: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => HomePage()),
                );
              }
            },
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SOURCES & PLUGINS',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: cs.primary.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Extensions',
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
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ExtensionManagerScreen(),
                ),
              );
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isWide ? 14 : 11,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.42),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.18),
                  width: 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Broken.setting_2, color: cs.primary, size: 19),
                  if (isWide) ...[
                    const SizedBox(width: 8),
                    Text(
                      'Repositories',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabStrip(ColorScheme cs) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const BouncingScrollPhysics(),
        itemCount: _tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isSelected = _activeTabIndex == index;
          final (label, icon) = _tabs[index];
          return InkWell(
            onTap: () {
              setState(() => _activeTabIndex = index);
              _tabBarController.animateTo(index);
            },
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: isSelected
                    ? cs.primary.withValues(alpha: 0.16)
                    : cs.surfaceContainerHighest.withValues(alpha: 0.34),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? cs.primary.withValues(alpha: 0.55)
                      : cs.outlineVariant.withValues(alpha: 0.14),
                  width: isSelected ? 1.1 : 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: isSelected ? cs.primary : cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? cs.primary : cs.onSurfaceVariant,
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
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderIconButton({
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
