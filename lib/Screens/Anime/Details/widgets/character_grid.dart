import 'package:cached_network_image/cached_network_image.dart';
import 'package:azyx/Database/isar_models/anime_details_data.dart';
import 'package:azyx/Screens/Anime/Details/tokens/az_tokens.dart';
import 'package:azyx/Screens/Anime/Details/utils/formatters.dart';
import 'package:flutter/material.dart';

class CharacterGrid extends StatelessWidget {
  final List<Character>? characters;

  const CharacterGrid({
    super.key,
    required this.characters,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final list = characters ?? [];

    if (list.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Characters', style: AzTokens.h2(context)),
        const SizedBox(height: 18),
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final character = list[index];
              final role = AzFormatters.capitalize(character.role);
              final vaName = character.voiceActorName;

              return Container(
                width: 256,
                padding: const EdgeInsets.all(14),
                decoration: AzTokens.frostedDecoration(context, radius: 20),
                child: Row(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.18),
                          width: 2,
                        ),
                      ),
                      child: ClipOval(
                        child:
                            character.image != null &&
                                character.image!.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: character.image!,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => Container(
                                  color: theme
                                      .colorScheme
                                      .surfaceContainerHighest,
                                ),
                                errorWidget: (_, __, ___) => Container(
                                  color: theme
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  child: Icon(
                                    Icons.person_rounded,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              )
                            : Container(
                                color:
                                    theme.colorScheme.surfaceContainerHighest,
                                child: Icon(
                                  Icons.person_rounded,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            character.name ?? 'Unknown',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AzTokens.body(
                              color: theme.colorScheme.onSurface,
                              weight: FontWeight.w600,
                              size: 14.5,
                              height: 1.3,
                            ),
                          ),
                          if (role.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              role,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AzTokens.caption(
                                theme.colorScheme.onSurfaceVariant,
                                12.5,
                              ),
                            ),
                          ],
                          if (vaName != null && vaName.isNotEmpty) ...[
                            const SizedBox(height: 1),
                            Text(
                              'Voiced by $vaName',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AzTokens.caption(
                                theme.colorScheme.onSurfaceVariant,
                                12.0,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
