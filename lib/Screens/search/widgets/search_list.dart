import 'package:azyx/Models/carousale_data.dart';
import 'package:azyx/Models/media.dart';
import 'package:azyx/Screens/Anime/Details/anime_details_screen.dart';
import 'package:azyx/Screens/Manga/Details/manga_details_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class SearchList extends StatelessWidget {
  final List<Media> data;
  final bool isManga;

  const SearchList({super.key, required this.data, required this.isManga});

  void _openDetails(BuildContext context, Media item, String tagg) {
    HapticFeedback.lightImpact();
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
    final crossAxisCount = width >= 1220 ? 3 : (width >= 720 ? 2 : 1);

    if (crossAxisCount == 1) {
      return ListView.separated(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        itemCount: data.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = data[index];
          final tagg = '${item.id}_search_list_$index';
          return _SearchListCard(
            item: item,
            isManga: isManga,
            tagg: tagg,
            onTap: () => _openDetails(context, item, tagg),
          );
        },
      );
    }

    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisExtent: 142,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: data.length,
      itemBuilder: (context, index) {
        final item = data[index];
        final tagg = '${item.id}_search_list_$index';
        return _SearchListCard(
          item: item,
          isManga: isManga,
          tagg: tagg,
          onTap: () => _openDetails(context, item, tagg),
        );
      },
    );
  }
}

class _SearchListCard extends StatelessWidget {
  final Media item;
  final bool isManga;
  final String tagg;
  final VoidCallback onTap;

  const _SearchListCard({
    required this.item,
    required this.isManga,
    required this.tagg,
    required this.onTap,
  });

  String _formatStatus(String raw) {
    final clean = raw.replaceAll('_', ' ').trim();
    if (clean.isEmpty) return '';
    return clean[0].toUpperCase() + clean.substring(1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rating = (item.rating ?? '').trim();
    final hasRating = rating.isNotEmpty && rating != '0' && rating != '0.0';
    final count = item.episodes;
    final unit = isManga ? 'ch' : 'eps';
    final status = _formatStatus(item.status ?? '');
    final genres = (item.genres ?? const <String>[]).take(3).toList();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 142,
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest.withValues(alpha: 0.34),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: cs.outlineVariant.withValues(alpha: 0.18),
              width: 0.85,
            ),
          ),
          child: Row(
            children: [
              Hero(
                tag: tagg,
                child: Container(
                  width: 86,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: cs.surfaceContainerHigh,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: item.image != null && item.image!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: item.image!,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Icon(
                              Icons.broken_image_rounded,
                              color: cs.onSurfaceVariant,
                              size: 26,
                            ),
                          )
                        : Icon(
                            Icons.image_rounded,
                            color: cs.onSurfaceVariant,
                            size: 26,
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.title ?? 'Unknown Title',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: cs.onSurface,
                              height: 1.22,
                            ),
                          ),
                        ),
                        if (hasRating) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: cs.primary.withValues(alpha: 0.32),
                                width: 0.7,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.star_rounded,
                                  size: 12.5,
                                  color: cs.primary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  rating,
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
                      ],
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (count != null && count > 0)
                          _MetaBadge(
                            label: '$count $unit',
                            icon: isManga
                                ? Icons.menu_book_rounded
                                : Icons.play_circle_outline_rounded,
                            cs: cs,
                          ),
                        if (status.isNotEmpty)
                          _MetaBadge(
                            label: status,
                            cs: cs,
                            isAccent: status.toLowerCase() == 'releasing',
                          ),
                      ],
                    ),
                    if (genres.isNotEmpty)
                      SizedBox(
                        height: 24,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: genres.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 5),
                          itemBuilder: (_, idx) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHigh.withValues(
                                alpha: 0.65,
                              ),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              genres[idx],
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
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
}

class _MetaBadge extends StatelessWidget {
  final String label;
  final IconData? icon;
  final ColorScheme cs;
  final bool isAccent;

  const _MetaBadge({
    required this.label,
    required this.cs,
    this.icon,
    this.isAccent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: isAccent
            ? cs.primary.withValues(alpha: 0.14)
            : cs.surfaceContainerHigh.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 12,
              color: isAccent ? cs.primary : cs.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isAccent ? cs.primary : cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
