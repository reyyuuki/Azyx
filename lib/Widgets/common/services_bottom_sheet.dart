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
            children: [
              AzyXText(
                text: 'Select Service',
                fontSize: 18,
                fontVariant: FontVariant.bold,
                color: cs.onSurface,
              ),
              const SizedBox(height: 18),
              _buildServiceTile(
                sheetContext,
                name: 'AniList',
                image: Assets.anilistLogo,
                serviceType: ServicesType.anilist,
              ),
              const SizedBox(height: 10),
              _buildServiceTile(
                sheetContext,
                name: 'MAL',
                image: Assets.malLogo,
                serviceType: ServicesType.mal,
              ),
              const SizedBox(height: 10),
              _buildServiceTile(
                sheetContext,
                name: 'SIMKL',
                image: Assets.simklLogo,
                serviceType: ServicesType.simkl,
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
    required String image,
    required ServicesType serviceType,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Obx(() {
      final isSelected = serviceHandler.serviceType.value == serviceType;
      return Material(
        color: isSelected
            ? cs.primary.withValues(alpha: 0.14)
            : cs.surface.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            if (!isSelected) {
              Navigator.maybeOf(context)?.pop();
              serviceHandler.changeService(serviceType);
              azyxSnackBar('Switched to $name');
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected
                    ? cs.primary.withValues(alpha: 0.55)
                    : cs.outlineVariant.withValues(alpha: 0.22),
                width: isSelected ? 1.2 : 0.8,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? cs.primary.withValues(alpha: 0.2)
                        : cs.surfaceContainerHighest.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Image.asset(
                    image,
                    color: isSelected
                        ? cs.primary
                        : cs.onSurface.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: AzyXText(
                    text: name,
                    fontSize: 15,
                    fontVariant: FontVariant.bold,
                    color: isSelected ? cs.primary : cs.onSurface,
                  ),
                ),
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: isSelected
                      ? cs.primary
                      : cs.onSurfaceVariant.withValues(alpha: 0.45),
                  size: 21,
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
