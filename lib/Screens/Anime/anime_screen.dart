import 'package:azyx/Controllers/services/service_handler.dart';
import 'package:azyx/Controllers/source/source_mapper.dart';
import 'package:azyx/Widgets/Animation/drop_animation.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/Widgets/common/community_scrollable_list.dart';
import 'package:azyx/Widgets/header.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
class AnimeScreen extends StatelessWidget {
  const AnimeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return AzyXGradientContainer(
      child: BouncePageAnimation(
        child: ListView(
          children: [
            const Header(),
            Obx(() => serviceHandler.animeWidgets(context).value),
            const CommunityScrollableList(
              title: "Community Recommendations",
              mediaType: MediaType.anime,
              category: "anime",
            ),
          ],
        ),
      ),
    );
  }
}
Widget buildSearchButton(BuildContext context, Function() ontap, String title) {
  final cs = Theme.of(context).colorScheme;
  return Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: ontap,
      borderRadius: BorderRadius.circular(18),
      splashColor: cs.primary.withValues(alpha: 0.1),
      highlightColor: cs.primary.withValues(alpha: 0.05),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.42),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            width: 0.9,
            color: cs.outlineVariant.withValues(alpha: 0.24),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Broken.search_normal,
              size: 18,
              color: cs.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Search $title, genres, tags...',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  color: cs.onSurfaceVariant.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: cs.primary.withValues(alpha: 0.28),
                  width: 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Broken.setting_4,
                    size: 13,
                    color: cs.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Filters',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
