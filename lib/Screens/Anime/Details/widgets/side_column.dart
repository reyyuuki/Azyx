import 'package:azyx/Database/isar_models/anime_details_data.dart';
import 'package:azyx/Screens/Anime/Details/tokens/az_tokens.dart';
import 'package:azyx/Screens/Anime/Details/tokens/az_tones.dart';
import 'package:azyx/Screens/Anime/Details/utils/formatters.dart';
import 'package:azyx/Screens/Anime/Details/widgets/az_chip.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher_string.dart';

class SideColumn extends StatelessWidget {
  final AnilistMediaData media;

  const SideColumn({super.key, required this.media});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = AzTonesProvider.of(context);

    final airedStr = AzFormatters.dateRange(
      startYear: media.startYear,
      startMonth: media.startMonth,
      startDay: media.startDay,
      endYear: media.endYear,
      endMonth: media.endMonth,
      endDay: media.endDay,
    );

    final seasonStr = (media.season != null && media.season!.isNotEmpty)
        ? (media.season!.contains(RegExp(r'\d{4}'))
              ? AzFormatters.capitalize(media.season)
              : '${AzFormatters.capitalize(media.season)} ${media.seasonYear ?? ''}'
                    .trim())
        : '–';

    final detailsRows = <MapEntry<String, String>>[
      MapEntry('Format', AzFormatters.formatLabel(media.format ?? media.type)),
      MapEntry('Status', AzFormatters.capitalize(media.status)),
      MapEntry(
        'Episodes',
        media.episodes != null && media.episodes! > 0
            ? media.episodes.toString()
            : 'Ongoing',
      ),
      MapEntry(
        'Duration',
        media.duration != null && media.duration! > 0
            ? '${media.duration} min'
            : '–',
      ),
      MapEntry('Aired', airedStr.isNotEmpty ? airedStr : '–'),
      MapEntry('Season', seasonStr.isNotEmpty ? seasonStr : '–'),
      MapEntry(
        'Studio',
        media.studios != null && media.studios!.isNotEmpty
            ? media.studios!.first
            : '–',
      ),
      MapEntry(
        'Source',
        media.source != null && media.source!.isNotEmpty
            ? AzFormatters.capitalize(media.source)
            : '–',
      ),
      MapEntry('Country', media.countryOfOrigin ?? '–'),
    ];

    final tags = (media.tagsList ?? [])
        .where((t) => !t.isMediaSpoiler)
        .take(7)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Details', style: AzTokens.h2(context)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(AzTokens.radiusCards),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.2),
              width: 0.5,
            ),
          ),
          child: Column(
            children: detailsRows.asMap().entries.map((entry) {
              final index = entry.key;
              final row = entry.value;

              return Container(
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: BoxDecoration(
                  border: index > 0
                      ? Border(
                          top: BorderSide(
                            color: theme.colorScheme.outlineVariant.withValues(
                              alpha: 0.15,
                            ),
                            width: 0.5,
                          ),
                        )
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      row.key,
                      style: AzTokens.body(
                        color: theme.colorScheme.onSurfaceVariant,
                        size: 14,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Flexible(
                      child: Text(
                        row.value,
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: AzTokens.body(
                          color: theme.colorScheme.onSurface,
                          weight: FontWeight.w500,
                          size: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(AzTokens.radiusCards),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.2),
                width: 0.5,
              ),
            ),
            child: Column(
              children: tags.map((tag) {
                final rankPercent = (tag.rank / 100).clamp(0.0, 1.0);

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              tag.name,
                              overflow: TextOverflow.ellipsis,
                              style: AzTokens.body(
                                color: theme.colorScheme.onSurface,
                                size: 13.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${tag.rank}%',
                            style: AzTokens.caption(
                              theme.colorScheme.onSurfaceVariant,
                              12.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: Container(
                          height: 5,
                          width: double.infinity,
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: rankPercent,
                            child: Container(
                              decoration: BoxDecoration(
                                color: tones.accent,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        if (media.siteUrl != null && media.siteUrl!.isNotEmpty) ...[
          const SizedBox(height: 20),
          AzChip(
            label: 'View on AniList',
            icon: Icons.open_in_new_rounded,
            onTap: () {
              launchUrlString(
                media.siteUrl!,
                mode: LaunchMode.externalApplication,
              );
            },
          ),
        ],
      ],
    );
  }
}

class FactsCard extends StatelessWidget {
  final AnilistMediaData media;

  const FactsCard({super.key, required this.media});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final airedStr = AzFormatters.dateRange(
      startYear: media.startYear,
      startMonth: media.startMonth,
      startDay: media.startDay,
      endYear: media.endYear,
      endMonth: media.endMonth,
      endDay: media.endDay,
    );

    final durationMin = media.duration;
    final eps = media.episodes;
    String durationText = '–';
    if (durationMin != null && durationMin > 0) {
      if (eps != null && eps > 0) {
        final totalHours = ((durationMin * eps) / 60.0).round();
        durationText = totalHours > 0
            ? '$durationMin min · $totalHours h total'
            : '$durationMin min';
      } else {
        durationText = '$durationMin min';
      }
    }

    final tiles =
        <MapEntry<String, String>>[
              MapEntry(
                'Format',
                AzFormatters.formatLabel(media.format ?? media.type),
              ),
              MapEntry('Status', AzFormatters.capitalize(media.status)),
              MapEntry('Duration', durationText),
              MapEntry(
                'Studio',
                media.studios != null && media.studios!.isNotEmpty
                    ? media.studios!.first
                    : '–',
              ),
              MapEntry('Aired', airedStr.isNotEmpty ? airedStr : '–'),
              MapEntry(
                'Source',
                media.source != null && media.source!.isNotEmpty
                    ? AzFormatters.capitalize(media.source)
                    : '–',
              ),
            ]
            .where(
              (e) =>
                  e.value.trim().isNotEmpty &&
                  e.value.trim() != '–' &&
                  e.value.trim() != '-',
            )
            .toList();

    if (tiles.isEmpty) return const SizedBox.shrink();

    final cols = AzTokens.isExpanded(context) ? 3 : 2;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AzTokens.frostedDecoration(context, radius: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('The facts', style: AzTokens.h2(context)),
          const SizedBox(height: 14),
          for (int i = 0; i < tiles.length; i += cols) ...[
            if (i > 0) const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int c = 0; c < cols; c++) ...[
                    if (c > 0) const SizedBox(width: 10),
                    Expanded(
                      child: i + c < tiles.length
                          ? _buildFactTile(
                              context,
                              theme,
                              tiles[i + c],
                              vertical: cols == 3,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _iconForFact(String key) {
    switch (key) {
      case 'Format':
        return Icons.tv_rounded;
      case 'Status':
        return Icons.check_circle_outline_rounded;
      case 'Duration':
        return Icons.schedule_rounded;
      case 'Studio':
        return Icons.apartment_rounded;
      case 'Aired':
        return Icons.calendar_today_rounded;
      case 'Source':
        return Icons.menu_book_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  Widget _buildFactTile(
    BuildContext context,
    ThemeData theme,
    MapEntry<String, String> item, {
    bool vertical = false,
  }) {
    final tones = AzTonesProvider.of(context);
    final iconBox = Container(
      width: vertical ? 32 : 38,
      height: vertical ? 32 : 38,
      decoration: BoxDecoration(
        color: tones.soft,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Icon(
        _iconForFact(item.key),
        size: vertical ? 16 : 18,
        color: tones.accent,
      ),
    );
    final textCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          item.key,
          style: AzTokens.caption(theme.colorScheme.onSurfaceVariant, 12),
        ),
        const SizedBox(height: 2),
        Text(
          item.value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AzTokens.body(
            color: theme.colorScheme.onSurface,
            weight: FontWeight.w600,
            size: 13.5,
            height: 1.3,
          ),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 0.8,
        ),
      ),
      child: vertical
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [iconBox, const SizedBox(height: 10), textCol],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                iconBox,
                const SizedBox(width: 11),
                Expanded(child: textCol),
              ],
            ),
    );
  }
}
