import 'package:azyx/Database/isar_models/anime_details_data.dart';
import 'package:azyx/Screens/Anime/Details/tokens/az_tokens.dart';
import 'package:azyx/Screens/Anime/Details/tokens/az_tones.dart';
import 'package:azyx/Screens/Anime/Details/utils/formatters.dart';
import 'package:azyx/Screens/Anime/Details/widgets/az_button.dart';
import 'package:azyx/Screens/Anime/Details/widgets/score_ring.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher_string.dart';

class HeroSection extends StatelessWidget {
  final AnilistMediaData media;
  final String primaryLabel;
  final String listButtonLabel;
  final bool isListOn;
  final bool isFavourite;
  final bool isInLibrary;
  final VoidCallback onWatchTap;
  final VoidCallback? onListTap;
  final VoidCallback onFavTap;
  final VoidCallback? onLibraryTap;
  final String? heroTag;
  final bool isLoading;

  const HeroSection({
    super.key,
    required this.media,
    required this.primaryLabel,
    required this.listButtonLabel,
    required this.isListOn,
    required this.isFavourite,
    this.isInLibrary = false,
    required this.onWatchTap,
    this.onListTap,
    required this.onFavTap,
    this.onLibraryTap,
    this.heroTag,
    this.isLoading = false,
  });

  Widget _buildDivider(ColorScheme colorScheme, {double height = 24.0}) {
    return Container(
      width: 1.0,
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 4.0),
      color: colorScheme.outlineVariant.withValues(alpha: 0.22),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final width = MediaQuery.of(context).size.width;
    final isDesktop = AzTokens.isExpanded(context);
    final isNarrow = width < 680;
    final coverW = AzTokens.coverWidth(width);

    final title = media.title ?? media.titleRomaji ?? '??';
    final nativeTitle = media.titleNative ?? media.titleRomaji ?? '';

    int? resolvedScore;
    if (media.rating != null && media.rating!.trim().isNotEmpty) {
      final parsedDouble = double.tryParse(media.rating!.trim());
      if (parsedDouble != null && parsedDouble > 0) {
        resolvedScore = parsedDouble <= 10.0
            ? (parsedDouble * 10).round()
            : parsedDouble.round();
      }
    }
    if (resolvedScore == null &&
        media.meanScore != null &&
        media.meanScore! > 0) {
      resolvedScore = media.meanScore! <= 10
          ? media.meanScore! * 10
          : media.meanScore;
    }

    final favCount = AzFormatters.compactNumber(
      media.favourites ?? media.popularity,
    );

    final allTimeRankings = (media.rankingsList ?? [])
        .where((r) => r.allTime && r.rank != null)
        .take(2)
        .toList();

    final hasStatsData =
        allTimeRankings.isNotEmpty ||
        (media.favourites != null && media.favourites! > 0) ||
        (media.popularity != null && media.popularity! > 0);

    final hasStatus = media.status != null;
    final hasType = media.type != null;
    final hasSeason = media.season != null && media.season!.isNotEmpty;
    final hasEpisodes = media.episodes != null && media.episodes! > 0;
    final hasAnyMeta = hasStatus || hasType || hasSeason || hasEpisodes;

    final hPad = AzTokens.pageHorizontalPadding(context);
    final desktopTitleBarOffset = AzyxTitleBar.isDesktop ? 36.0 : 0.0;
    final topPad = isNarrow
        ? (MediaQuery.of(context).padding.top + desktopTitleBarOffset + 72.0)
        : (MediaQuery.of(context).padding.top + desktopTitleBarOffset + 88.0);
    final tones = AzTonesProvider.of(context);

    final metaParts = <String>[
      if (hasType) AzFormatters.formatFormat(media.type),
      if (hasSeason) media.season!,
      if (hasEpisodes) '${media.episodes} episodes',
    ];
    final metaLine = metaParts.join(' · ');
    final genresLine = (media.genres ?? const <String>[])
        .where((g) => g.trim().isNotEmpty)
        .take(4)
        .join(' · ');

    AzRanking? ratedRanking;
    AzRanking? popularRanking;
    for (final r in allTimeRankings) {
      final type = r.type?.toUpperCase() ?? '';
      if (type == 'RATED' && ratedRanking == null) {
        ratedRanking = r;
      } else if (popularRanking == null) {
        popularRanking = r;
      }
    }
    ratedRanking ??= allTimeRankings.isNotEmpty ? allTimeRankings.first : null;
    if (popularRanking == ratedRanking && allTimeRankings.length > 1) {
      popularRanking = allTimeRankings[1];
    }

    final favLabel =
        (media.favourites != null && media.favourites! > 0) ||
            (media.popularity != null && media.popularity! > 0)
        ? (favCount.isNotEmpty ? favCount : '—')
        : '—';

    final statsRow = isLoading && !hasStatsData
        ? const _PlaceholderStatsRow()
        : Row(
            mainAxisAlignment: isNarrow
                ? MainAxisAlignment.spaceEvenly
                : MainAxisAlignment.start,
            children: [
              _StatValueColumn(
                value: ratedRanking?.rank != null
                    ? '#${ratedRanking!.rank}'
                    : '—',
                label: 'Rated',
                isCompact: isNarrow,
              ),
              SizedBox(width: isNarrow ? 10.0 : 20.0),
              _buildDivider(colorScheme, height: isNarrow ? 32.0 : 38.0),
              SizedBox(width: isNarrow ? 10.0 : 20.0),
              _StatValueColumn(
                value: popularRanking?.rank != null
                    ? '#${popularRanking!.rank}'
                    : '—',
                label: 'Popular',
                isCompact: isNarrow,
              ),
              SizedBox(width: isNarrow ? 10.0 : 20.0),
              _buildDivider(colorScheme, height: isNarrow ? 32.0 : 38.0),
              SizedBox(width: isNarrow ? 10.0 : 20.0),
              _StatValueColumn(
                value: favLabel,
                label: 'Favourites',
                isCompact: isNarrow,
              ),
            ],
          );

    final infoColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasStatus || metaLine.isNotEmpty)
          Wrap(
            spacing: 14.0,
            runSpacing: 8.0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (hasStatus)
                _StatusPill(
                  label: AzFormatters.formatStatus(media.status),
                  accent: tones.accent,
                  bg: tones.soft,
                ),
              if (metaLine.isNotEmpty)
                Text(
                  metaLine,
                  style: AzTokens.body(
                    color: colorScheme.onSurfaceVariant,
                    size: 14.0,
                  ),
                ),
            ],
          )
        else if (isLoading)
          const Row(
            children: [
              _PlaceholderChip(width: 72.0, height: 28.0),
              SizedBox(width: 10.0),
              _PlaceholderLine(width: 140.0, height: 14.0),
            ],
          ),
        const SizedBox(height: 14.0),
        Text(title, style: AzTokens.titleStyle(context)),
        if (genresLine.isNotEmpty) ...[
          const SizedBox(height: 8.0),
          Text(
            genresLine,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AzTokens.body(
              color: colorScheme.onSurfaceVariant,
              size: 15.5,
            ),
          ),
        ] else if (isLoading) ...[
          const SizedBox(height: 8.0),
          const _PlaceholderLine(width: 200.0, height: 14.0),
        ],
        const SizedBox(height: 26.0),
        statsRow,
        if (isDesktop) ...[
          const SizedBox(height: 26.0),
          Wrap(
            spacing: 12.0,
            runSpacing: 10.0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AzButton.primary(
                label: primaryLabel,
                icon: const Icon(Icons.play_arrow_rounded),
                onTap: onWatchTap,
              ),
              if (onListTap != null)
                _CircleActionButton(
                  icon: isListOn
                      ? Icons.check_rounded
                      : Icons.playlist_add_rounded,
                  color: tones.accent,
                  onTap: onListTap!,
                  tooltip: listButtonLabel,
                ),
              _CircleActionButton(
                icon: isFavourite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: tones.accent,
                onTap: onFavTap,
                tooltip: 'Favourite',
              ),
              if (onLibraryTap != null)
                _CircleActionButton(
                  icon: isInLibrary
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: tones.accent,
                  onTap: onLibraryTap!,
                  tooltip: isInLibrary ? 'In Library' : 'Add to Library',
                ),
              if (media.trailerUrl != null && media.trailerUrl!.isNotEmpty)
                _CircleActionButton(
                  icon: Icons.smart_display_outlined,
                  color: tones.accent,
                  onTap: () {
                    launchUrlString(
                      media.trailerUrl!,
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  tooltip: 'Watch trailer',
                ),
            ],
          ),
        ],
      ],
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AzTokens.contentMaxWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            hPad,
            topPad,
            hPad,
            isNarrow ? 22.0 : 34.0,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (!isNarrow && nativeTitle.isNotEmpty)
                Positioned(
                  right: 0,
                  top: -24,
                  child: IgnorePointer(
                    child: RotatedBox(
                      quarterTurns: 1,
                      child: Text(
                        nativeTitle,
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: TextStyle(
                          fontFamily: 'Poppins-Bold',
                          fontSize: 96,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 4,
                          height: 1.0,
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                    ),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: isNarrow
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _CoverWithScore(
                                imageUrl: media.image ?? media.coverImage ?? '',
                                width: 124.0,
                                altTitle: title,
                                heroTag: heroTag,
                                score: resolvedScore,
                                ringContainerSize: 54.0,
                                ringSize: 38.0,
                                ringStrokeWidth: 3.0,
                                ringOffset: 6.0,
                              ),
                              const SizedBox(width: 14.0),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 4.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (hasStatus)
                                        _StatusPill(
                                          label: AzFormatters.formatStatus(
                                            media.status,
                                          ),
                                          accent: tones.accent,
                                          bg: tones.soft,
                                        )
                                      else if (isLoading)
                                        const _PlaceholderChip(
                                          width: 72.0,
                                          height: 26.0,
                                        ),
                                      const SizedBox(height: 10.0),
                                      Text(
                                        title,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontFamily: 'Poppins-Bold',
                                          fontSize: 26.0,
                                          fontWeight: FontWeight.w700,
                                          height: 1.08,
                                          letterSpacing: -0.7,
                                        ),
                                      ),
                                      if (metaLine.isNotEmpty) ...[
                                        const SizedBox(height: 6.0),
                                        Text(
                                          metaLine,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: AzTokens.body(
                                            color: colorScheme.onSurfaceVariant,
                                            size: 12.5,
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                      if (genresLine.isNotEmpty) ...[
                                        const SizedBox(height: 2.0),
                                        Text(
                                          genresLine,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: AzTokens.body(
                                            color: colorScheme.onSurfaceVariant,
                                            size: 12.5,
                                            height: 1.35,
                                          ),
                                        ),
                                      ] else if (isLoading) ...[
                                        const SizedBox(height: 8.0),
                                        const _PlaceholderLine(
                                          width: 120.0,
                                          height: 12.0,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 28.0),
                          statsRow,
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _CoverWithScore(
                            imageUrl: media.image ?? media.coverImage ?? '',
                            width: coverW.clamp(200.0, 236.0),
                            altTitle: title,
                            heroTag: heroTag,
                            score: resolvedScore,
                            ringContainerSize: 68.0,
                            ringSize: 48.0,
                            ringStrokeWidth: 3.5,
                            ringOffset: -16.0,
                          ),
                          const SizedBox(width: 44.0),
                          Expanded(child: infoColumn),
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

class _StatusPill extends StatelessWidget {
  final String label;
  final Color accent;
  final Color bg;

  const _StatusPill({
    required this.label,
    required this.accent,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: accent.withValues(alpha: 0.25), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String tooltip;

  const _CircleActionButton({
    required this.icon,
    required this.color,
    required this.onTap,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(25),
          child: Container(
            width: 50,
            height: 50,
            decoration: AzTokens.frostedDecoration(context, radius: 25),
            alignment: Alignment.center,
            child: Icon(icon, size: 22, color: color),
          ),
        ),
      ),
    );
  }
}

class _CoverWithScore extends StatelessWidget {
  final String imageUrl;
  final double width;
  final String altTitle;
  final String? heroTag;
  final int? score;
  final double ringContainerSize;
  final double ringSize;
  final double ringStrokeWidth;
  final double ringOffset;

  const _CoverWithScore({
    required this.imageUrl,
    required this.width,
    required this.altTitle,
    this.heroTag,
    this.score,
    required this.ringContainerSize,
    required this.ringSize,
    required this.ringStrokeWidth,
    required this.ringOffset,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _CoverArt(
          imageUrl: imageUrl,
          width: width,
          altTitle: altTitle,
          heroTag: heroTag,
        ),
        if (score != null && score! > 0)
          Positioned(
            right: ringOffset,
            bottom: ringOffset,
            child: Container(
              width: ringContainerSize,
              height: ringContainerSize,
              decoration: AzTokens.frostedDecoration(
                context,
                radius: ringContainerSize / 2,
                darker: true,
              ),
              alignment: Alignment.center,
              child: ScoreRing(
                score: score,
                size: ringSize,
                strokeWidth: ringStrokeWidth,
              ),
            ),
          ),
      ],
    );
  }
}

class _CoverArt extends StatelessWidget {
  final String imageUrl;
  final double width;
  final String altTitle;
  final String? heroTag;

  const _CoverArt({
    required this.imageUrl,
    required this.width,
    required this.altTitle,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final height = width * 1.48;
    final theme = Theme.of(context);

    Widget art = ClipRRect(
      borderRadius: BorderRadius.circular(AzTokens.radiusCover),
      child: imageUrl.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: imageUrl,
              fit: BoxFit.cover,
              memCacheWidth: (width * 2.0).toInt(),
              fadeInDuration: Duration.zero,
              fadeOutDuration: Duration.zero,
              placeholder: (_, __) =>
                  Container(color: theme.colorScheme.surfaceContainerHighest),
              errorWidget: (_, __, ___) =>
                  Container(color: theme.colorScheme.surfaceContainerHighest),
            )
          : Container(color: theme.colorScheme.surfaceContainerHighest),
    );

    if (heroTag != null && heroTag!.isNotEmpty) {
      art = Hero(
        tag: heroTag!,
        flightShuttleBuilder:
            (
              flightContext,
              animation,
              flightDirection,
              fromHeroContext,
              toHeroContext,
            ) {
              return Material(
                color: Colors.transparent,
                child: toHeroContext.widget,
              );
            },
        child: art,
      );
    }

    return Semantics(
      label: 'Cover of $altTitle',
      image: true,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AzTokens.radiusCover),
          color: theme.colorScheme.surfaceContainerHighest,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.6),
              blurRadius: 36.0,
              spreadRadius: -10.0,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: art,
      ),
    );
  }
}

class _StatValueColumn extends StatelessWidget {
  final String value;
  final String label;
  final bool isCompact;

  const _StatValueColumn({
    required this.value,
    required this.label,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: isCompact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: isCompact
              ? const TextStyle(
                  fontFamily: 'Poppins-Bold',
                  fontSize: 20.0,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                )
              : AzTokens.statNumber(context).copyWith(fontSize: 26.0),
        ),
        Text(
          label,
          style: AzTokens.statCaption(context).copyWith(fontSize: 12.0),
        ),
      ],
    );
  }
}

class _PlaceholderChip extends StatelessWidget {
  final double width;
  final double height;

  const _PlaceholderChip({required this.width, this.height = 26.0});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(AzTokens.radiusChips),
      ),
    );
  }
}

class _PlaceholderLine extends StatelessWidget {
  final double width;
  final double height;

  const _PlaceholderLine({required this.width, this.height = 14.0});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );
  }
}

class _PlaceholderStatsRow extends StatelessWidget {
  const _PlaceholderStatsRow();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.12),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Container(
            width: 44.0,
            height: 44.0,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.2),
                width: 3.0,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42.0,
                height: 16.0,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.35,
                  ),
                  borderRadius: BorderRadius.circular(4.0),
                ),
              ),
              const SizedBox(height: 4.0),
              Container(
                width: 58.0,
                height: 11.0,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.2,
                  ),
                  borderRadius: BorderRadius.circular(4.0),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42.0,
                height: 16.0,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.35,
                  ),
                  borderRadius: BorderRadius.circular(4.0),
                ),
              ),
              const SizedBox(height: 4.0),
              Container(
                width: 58.0,
                height: 11.0,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.2,
                  ),
                  borderRadius: BorderRadius.circular(4.0),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42.0,
                height: 16.0,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.35,
                  ),
                  borderRadius: BorderRadius.circular(4.0),
                ),
              ),
              const SizedBox(height: 4.0),
              Container(
                width: 58.0,
                height: 11.0,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.2,
                  ),
                  borderRadius: BorderRadius.circular(4.0),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
