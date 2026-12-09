import 'dart:math';
import 'package:azyx/Models/carousale_data.dart';
import 'package:azyx/Models/user_media.dart';
import 'package:azyx/Screens/Anime/Details/anime_details_screen.dart';
import 'package:azyx/Screens/Manga/Details/manga_details_screen.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';

enum UserCardStyle { poster, cover, compact }

class UserGridList extends StatelessWidget {
  final List<UserMedia> data;
  final bool isManga;
  final UserCardStyle cardStyle;

  const UserGridList({
    super.key,
    required this.data,
    required this.isManga,
    this.cardStyle = UserCardStyle.poster,
  });

  void _openDetails(BuildContext context, UserMedia item) {
    final tagg = item.id ?? '';
    if (isManga) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MangaDetailsScreen(
            smallMedia: CarousaleData(
              id: tagg,
              image: item.image ?? '',
              title: item.title ?? '',
            ),
            tagg: tagg,
            isOffline: false,
          ),
        ),
      );
    } else {
      Navigator.push(
        context,
        AnimeDetailsScreen.route(
          smallMedia: CarousaleData(
            id: tagg,
            image: item.image ?? '',
            title: item.title ?? '',
          ),
          tagg: tagg,
          isOffline: false,
        ),
      );
    }
  }

  double _progressRatio(UserMedia item) {
    final p = item.progress ?? 0;
    final total = item.episodes ?? 0;
    if (total <= 0) return p > 0 ? 0.45 : 0.0;
    return (p / total).clamp(0.0, 1.0);
  }

  bool _hasRating(UserMedia item) {
    final r = item.rating?.trim() ?? '';
    return r.isNotEmpty && r != 'N/A' && r != '0' && r != '0.0';
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (cardStyle == UserCardStyle.compact) {
      final columns = width >= 1180 ? 3 : (width >= 720 ? 2 : 1);
      return GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        physics: const BouncingScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: 118,
        ),
        itemCount: data.length,
        itemBuilder: (context, index) => _buildCompactCard(context, data[index]),
      );
    }

    final targetWidth = width >= 900 ? 156.0 : 128.0;
    final crossAxisCount = max((width / targetWidth).floor(), 3);
    const horizontalPadding = 16.0;
    final gridWidth =
        (width - (horizontalPadding * 2) - ((crossAxisCount - 1) * 12)) /
        crossAxisCount;
    final gridHeight = cardStyle == UserCardStyle.cover
        ? (gridWidth * 1.48)
        : (gridWidth * 1.48) + 60;

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(
        horizontalPadding,
        8,
        horizontalPadding,
        40,
      ),
      physics: const BouncingScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: gridWidth / gridHeight,
        crossAxisSpacing: 12,
        mainAxisSpacing: 14,
      ),
      itemCount: data.length,
      itemBuilder: (context, index) {
        final item = data[index];
        return cardStyle == UserCardStyle.cover
            ? _buildCoverCard(context, item)
            : _buildPosterCard(context, item);
      },
    );
  }

  Widget _buildPosterCard(BuildContext context, UserMedia item) {
    final cs = Theme.of(context).colorScheme;
    final ratio = _progressRatio(item);
    final progressText = '${item.progress ?? 0} / ${item.episodes ?? '?'}';
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _openDetails(context, item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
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
                      tag: item.id.toString(),
                      child: _buildPosterImage(item.image),
                    ),
                    if (_hasRating(item))
                      Positioned(
                        top: 6,
                        right: 6,
                        child: _RatingPill(rating: item.rating!),
                      ),
                    Positioned(
                      left: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          progressText,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 3,
              backgroundColor: cs.surfaceContainerHighest.withValues(
                alpha: 0.45,
              ),
              color: cs.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.title ?? 'Unknown',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverCard(BuildContext context, UserMedia item) {
    final cs = Theme.of(context).colorScheme;
    final ratio = _progressRatio(item);
    final progressText = '${item.progress ?? 0} / ${item.episodes ?? '?'}';
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _openDetails(context, item),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.16),
            width: 0.8,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Hero(
                tag: item.id.toString(),
                child: _buildPosterImage(item.image),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Color(0x55000000),
                      Color(0xE0000000),
                    ],
                    stops: [0.35, 0.68, 1.0],
                  ),
                ),
              ),
              if (_hasRating(item))
                Positioned(
                  top: 8,
                  right: 8,
                  child: _RatingPill(rating: item.rating!),
                ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.title ?? 'Unknown',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Text(
                          progressText,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 3,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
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

  Widget _buildCompactCard(BuildContext context, UserMedia item) {
    final cs = Theme.of(context).colorScheme;
    final ratio = _progressRatio(item);
    final unit = isManga ? 'ch' : 'eps';
    final progressText = '${item.progress ?? 0} / ${item.episodes ?? '?'} $unit';
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => _openDetails(context, item),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.32),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.14),
            width: 0.8,
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 68,
                height: 96,
                child: Hero(
                  tag: item.id.toString(),
                  child: _buildPosterImage(item.image),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    item.title ?? 'Unknown',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                      height: 1.22,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (item.status != null && item.status!.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: cs.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item.status!,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: cs.primary,
                            ),
                          ),
                        ),
                      if (_hasRating(item)) ...[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.star_rounded,
                          size: 13,
                          color: Colors.amber.shade400,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          item.rating!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 4,
                            backgroundColor: cs.surface.withValues(alpha: 0.55),
                            color: cs.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        progressText,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPosterImage(String? url) {
    if (url == null || url.isEmpty) {
      return const Center(child: Icon(Broken.image, size: 26));
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      progressIndicatorBuilder: (context, url, downloadProgress) =>
          const Center(child: LoadingIndicatorM3E()),
      errorWidget: (context, url, error) =>
          const Center(child: Icon(Broken.image, size: 26)),
    );
  }
}

class _RatingPill extends StatelessWidget {
  final String rating;
  const _RatingPill({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 11, color: Colors.amber),
          const SizedBox(width: 2),
          Text(
            rating,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
