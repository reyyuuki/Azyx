import 'package:azyx/Controllers/services/service_handler.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_bottom_sheet.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/utils/assets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ServiceBottomSheet {
  static void showServiceBottomSheet(BuildContext context) {
    AzyxBottomSheet.show(
      context,
      title: 'Select Service',
      subtitle: 'Choose your active tracker & metadata provider',
      icon: Icons.hub_rounded,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildServiceTile(
              context,
              name: 'AniList',
              subtitle: 'Anime & Manga tracking, stats, and community lists',
              image: Assets.anilistLogo,
              serviceType: ServicesType.anilist,
              isConnected: serviceHandler.anilistService.isLoggedIn.value,
            ),
            const SizedBox(height: 10),
            _buildServiceTile(
              context,
              name: 'MyAnimeList',
              subtitle: 'Classic MAL database and list synchronization',
              image: Assets.malLogo,
              serviceType: ServicesType.mal,
              isConnected: serviceHandler.malService.isLoggedIn.value,
            ),
            const SizedBox(height: 10),
            _buildServiceTile(
              context,
              name: 'SIMKL',
              subtitle: 'Anime, movies & TV tracking across devices',
              image: Assets.simklLogo,
              serviceType: ServicesType.simkl,
              isConnected: serviceHandler.simklService.isLoggedIn.value,
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  static Widget _buildServiceTile(
    BuildContext context, {
    required String name,
    required String subtitle,
    required String image,
    required ServicesType serviceType,
    required bool isConnected,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Obx(() {
      final isSelected = serviceHandler.serviceType.value == serviceType;
      return Material(
        color: isSelected
            ? cs.primary.withValues(alpha: 0.14)
            : cs.surfaceContainerHigh.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            if (!isSelected) {
              serviceHandler.changeService(serviceType);
              Navigator.of(context).pop();
              azyxSnackBar('Switched to $name');
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isSelected
                    ? cs.primary.withValues(alpha: 0.55)
                    : cs.outlineVariant.withValues(alpha: 0.2),
                width: isSelected ? 1.4 : 0.8,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? cs.primary.withValues(alpha: 0.18)
                        : cs.surfaceContainerHighest.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Image.asset(
                    image,
                    color: isSelected
                        ? cs.primary
                        : cs.onSurface.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AzyXText(
                            text: name,
                            fontSize: 15,
                            fontVariant: FontVariant.bold,
                            color: isSelected ? cs.primary : cs.onSurface,
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isConnected
                                  ? Colors.green.withValues(alpha: 0.16)
                                  : cs.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isConnected ? 'Connected' : 'Guest',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isConnected
                                    ? Colors.greenAccent
                                    : cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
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
          ),
        ),
      );
    });
  }
}
