import 'package:azyx/Models/carousale_data.dart';
import 'package:azyx/Models/media.dart';
import 'package:azyx/Screens/Anime/Details/anime_details_screen.dart';
import 'package:azyx/Screens/Manga/Details/manga_details_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class GridviewList extends StatelessWidget {
  final List<Media> data;
  final bool isManga;

  const GridviewList({super.key, required this.data, required this.isManga});

  void _openDetails(BuildContext context, Media item, String tagg) {
    final smallMedia = CarousaleData(
      id: item.id ?? '1',
      image: item.image ?? '',
      title: item.title ?? 'Unknown',
    );
    if (isManga) {
      Get.to(() => MangaDetailsScreen(tagg: tagg, smallMedia: smallMedia));
    } else {
      Navigator.push(
        context,
        AnimeDetailsScreen.route(tagg: tagg, smallMedia: smallMedia),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 720;

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      physics: const BouncingScrollPhysics(),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: isWide ? 182 : 142,
        childAspectRatio: 0.57,
        crossAxisSpacing: isWide ? 14 : 10,
        mainAxisSpacing: isWide ? 18 : 14,
      ),
      itemCount: data.length,
      itemBuilder: (context, index) {
        final item = data[index];
        final tagg = '${item.id}_search_grid_$index';
        return _SearchGridCard(
          item: item,
          isManga: isManga,
          tagg: tagg,
          onTap: () => _openDetails(context, item, tagg),
        );
      },
    );
  }
}

class _SearchGridCard extends StatelessWidget {
  final Media item;
  final bool isManga;
  final String tagg;
  final VoidCallback onTap;

  const _SearchGridCard({
    required this.item,
    required this.isManga,
    required this.tagg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rating = (item.rating ?? '').trim();
    final hasRating = rating.isNotEmpty && rating != '0' && rating != '0.0';
    final count = item.episodes;
    final unit = isManga ? 'ch' : 'eps';
    final status = (item.status ?? '').replaceAll('_', ' ').trim();
    final metaParts = <String>[
      if (count != null && count > 0) '$count $unit',
      if (status.isNotEmpty)
        status[0].toUpperCase() + status.substring(1).toLowerCase(),
    ];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.16),
                    width: 0.8,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Hero(
                        tag: tagg,
                        child: item.image != null && item.image!.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: item.image!,
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => Center(
                                  child: Icon(
                                    Icons.broken_image_rounded,
                                    color: cs.onSurfaceVariant,
                                    size: 28,
                                  ),
                                ),
                              )
                            : Center(
                                child: Icon(
                                  Icons.image_rounded,
                                  color: cs.onSurfaceVariant,
                                  size: 28,
                                ),
                              ),
                      ),
                      if (hasRating)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xCC100C16),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.14),
                                width: 0.7,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.star_rounded,
                                  size: 12,
                                  color: cs.primary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  rating,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.title ?? 'Unknown',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
                height: 1.25,
              ),
            ),
            if (metaParts.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                metaParts.join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
