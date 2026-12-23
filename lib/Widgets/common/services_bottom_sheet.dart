import 'package:azyx/Controllers/services/service_handler.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_bottom_sheet.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/utils/assets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ServiceBottomSheet {
  static void showServiceBottomSheet(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    AzyxBottomSheet.show(
      context,
      maxWidth: 460,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
      child: Builder(
        builder: (sheetContext) => SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.sync_rounded,
                      color: cs.onPrimaryContainer,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AzyXText(
                        text: 'Tracking Service',
                        fontSize: 18,
                        fontVariant: FontVariant.bold,
                        color: cs.onSurface,
                      ),
                      Text(
                        'Choose your active catalog & sync provider',
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _buildServiceTile(
                sheetContext,
                name: 'AniList',
                subtitle: 'Anime & Manga · GraphQL',
                image: Assets.anilistLogo,
                iconColor: const Color(0xFF02A9FF),
                brandBg: const Color(0xFF0B1622),
                serviceType: ServicesType.anilist,
                isFirst: true,
              ),
              const SizedBox(height: 4),
              _buildServiceTile(
                sheetContext,
                name: 'MyAnimeList',
                subtitle: 'Anime & Manga · Official API',
                image: Assets.malLogo,
                iconColor: Colors.white,
                brandBg: const Color(0xFF2E51A2),
                serviceType: ServicesType.mal,
              ),
              const SizedBox(height: 4),
              _buildServiceTile(
                sheetContext,
                name: 'SIMKL',
                subtitle: 'Anime, Movies & TV Shows',
                image: Assets.simklLogo,
                iconColor: Colors.white,
                brandBg: const Color(0xFF14161B),
                serviceType: ServicesType.simkl,
              ),
              const SizedBox(height: 4),
              _buildServiceTile(
                sheetContext,
                name: 'Kitsu',
                subtitle: 'Anime & Manga · Community',
                image: Assets.kitsuLogo,
                fullBleedImage: true,
                brandBg: const Color(0xFF312631),
                serviceType: ServicesType.kitsu,
                isLast: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _buildServiceTile(
    BuildContext context, {
    required String name,
    required String subtitle,
    String? image,
    Color? iconColor,
    bool fullBleedImage = false,
    required Color brandBg,
    required ServicesType serviceType,
    bool isFirst = false,
    bool isLast = false,
  }) {
    final cs = Theme.of(context).colorScheme;
    final radius = BorderRadius.vertical(
      top: Radius.circular(isFirst ? 22 : 10),
      bottom: Radius.circular(isLast ? 22 : 10),
    );

    return Obx(() {
      final isSelected = serviceHandler.serviceType.value == serviceType;
      return Material(
        color: isSelected
            ? cs.primaryContainer.withValues(alpha: 0.55)
            : cs.surfaceContainerHigh,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () {
            if (!isSelected) {
              Navigator.maybeOf(context)?.pop();
              serviceHandler.changeService(serviceType);
              azyxSnackBar('Switched to $name');
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: isSelected
                    ? cs.primary
                    : cs.outlineVariant.withValues(alpha: 0.16),
                width: isSelected ? 1.5 : 0.8,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  padding: fullBleedImage
                      ? EdgeInsets.zero
                      : const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: brandBg,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: brandBg.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      fullBleedImage ? 14 : 6,
                    ),
                    child: image != null
                        ? Image.asset(
                            image,
                            color: iconColor,
                            fit: fullBleedImage ? BoxFit.cover : BoxFit.contain,
                          )
                        : const Icon(
                            Icons.track_changes_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? cs.onPrimaryContainer
                              : cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: isSelected
                              ? cs.onPrimaryContainer.withValues(alpha: 0.78)
                              : cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: isSelected
                      ? Container(
                          key: const ValueKey('selected'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: cs.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_rounded,
                                color: cs.onPrimary,
                                size: 15,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Active',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: cs.onPrimary,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Icon(
                          Icons.radio_button_unchecked_rounded,
                          key: const ValueKey('unselected'),
                          color: cs.onSurfaceVariant.withValues(alpha: 0.45),
                          size: 22,
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
