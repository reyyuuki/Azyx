import 'package:azyx/Screens/Anime/Details/controller/anime_details_controller.dart';
import 'package:azyx/Screens/Anime/Details/tokens/az_tokens.dart';
import 'package:azyx/Screens/Anime/Details/tokens/az_tones.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SectionTabs extends StatelessWidget {
  final AnimeDetailsController? controller;
  final RxString? activeTab;
  final ValueChanged<String>? onTabSelected;
  final String secondTabKey;
  final String secondTabLabel;
  final int? secondTabCount;
  final bool showSecondTab;

  const SectionTabs({
    super.key,
    this.controller,
    this.activeTab,
    this.onTabSelected,
    this.secondTabKey = 'ep',
    this.secondTabLabel = 'Episodes',
    this.secondTabCount,
    this.showSecondTab = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AzTonesProvider.of(context);

    return Obx(() {
      final count = controller != null
          ? controller!.episodesList.length
          : (secondTabCount ?? 0);
      final tabs = <({String key, String label, int? count})>[
        (key: 'ov', label: 'Details', count: null),
        if (controller != null || showSecondTab)
          (
            key: secondTabKey,
            label: secondTabLabel,
            count: count > 0 ? count : null,
          ),
        (key: 'cm', label: 'Comments', count: null),
      ];

      final currentTab =
          controller?.activeTab.value ?? activeTab?.value ?? 'ov';
      final hPad = AzTokens.pageHorizontalPadding(context);
      final isCompact = MediaQuery.of(context).size.width < 680;

      final tabChildren = tabs.map((tab) {
        final isSelected = currentTab == tab.key;
        final tabItem = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: InkWell(
            borderRadius: BorderRadius.circular(21),
            onTap: () {
              if (controller != null) {
                controller!.scrollToSection(tab.key);
              } else {
                onTabSelected?.call(tab.key);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              height: 42,
              padding: isCompact
                  ? EdgeInsets.zero
                  : const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(
                color: isSelected ? tones.soft : Colors.transparent,
                borderRadius: BorderRadius.circular(21),
                border: isSelected
                    ? Border.all(
                        color: tones.accent.withValues(alpha: 0.28),
                        width: 1.0,
                      )
                    : null,
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tab.label,
                    style: AzTokens.body(
                      color: isSelected
                          ? tones.accent
                          : theme.colorScheme.onSurfaceVariant,
                      weight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      size: 14,
                    ),
                  ),
                  if (tab.count != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        '${tab.count}',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
        return isCompact ? Expanded(child: tabItem) : tabItem;
      }).toList();

      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AzTokens.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            child: Align(
              alignment: isCompact ? Alignment.center : Alignment.centerLeft,
              child: Container(
                height: 52,
                width: isCompact ? double.infinity : null,
                padding: const EdgeInsets.all(5),
                decoration: AzTokens.frostedDecoration(context, radius: 26),
                child: Row(
                  mainAxisSize: isCompact ? MainAxisSize.max : MainAxisSize.min,
                  children: tabChildren,
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}
