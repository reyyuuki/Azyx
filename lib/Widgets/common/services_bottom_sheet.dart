import 'package:azyx/Controllers/services/service_handler.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_bottom_sheet.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_expressive_tile.dart';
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
                  Expanded(
                    child: AzyXText(
                      text: 'Tracking Service',
                      fontSize: 18,
                      fontVariant: FontVariant.bold,
                      color: cs.onSurface,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.maybeOf(sheetContext)?.pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AzyxExpressiveGroup(
                children: [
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
                  _buildServiceTile(
                    sheetContext,
                    name: 'MyAnimeList',
                    subtitle: 'Anime & Manga · Official API',
                    image: Assets.malLogo,
                    iconColor: Colors.white,
                    brandBg: const Color(0xFF2E51A2),
                    serviceType: ServicesType.mal,
                  ),
                  _buildServiceTile(
                    sheetContext,
                    name: 'SIMKL',
                    subtitle: 'Anime, Movies & TV Shows',
                    image: Assets.simklLogo,
                    iconColor: Colors.white,
                    brandBg: const Color(0xFF14161B),
                    serviceType: ServicesType.simkl,
                  ),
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

    return Obx(() {
      final isSelected = serviceHandler.serviceType.value == serviceType;
      return AzyxExpressiveTile(
        isFirst: isFirst,
        isLast: isLast,
        isSelected: isSelected,
        onTap: () {
          if (!isSelected) {
            Navigator.maybeOf(context)?.pop();
            serviceHandler.changeService(serviceType);
            azyxSnackBar('Switched to $name');
          }
        },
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
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected
                  ? cs.primary
                  : cs.onSurfaceVariant.withValues(alpha: 0.4),
              size: 22,
            ),
          ],
        ),
      );
    });
  }
}
