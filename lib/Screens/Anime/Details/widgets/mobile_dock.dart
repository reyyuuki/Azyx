import 'package:azyx/Screens/Anime/Details/tokens/az_tokens.dart';
import 'package:azyx/Screens/Anime/Details/tokens/az_tones.dart';
import 'package:azyx/Screens/Anime/Details/widgets/az_button.dart';
import 'package:flutter/material.dart';

class MobileDock extends StatelessWidget {
  final String primaryLabel;
  final VoidCallback onWatchTap;
  final VoidCallback? onListTap;
  final VoidCallback onFavTap;
  final VoidCallback? onLibraryTap;
  final bool isFavourite;
  final bool isListOn;
  final bool isInLibrary;

  const MobileDock({
    super.key,
    required this.primaryLabel,
    required this.onWatchTap,
    this.onListTap,
    required this.onFavTap,
    this.onLibraryTap,
    required this.isFavourite,
    this.isListOn = false,
    this.isInLibrary = false,
  });

  @override
  Widget build(BuildContext context) {
    final tones = AzTonesProvider.of(context);
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return RepaintBoundary(
      child: Container(
        margin: EdgeInsets.fromLTRB(
          12.0,
          0.0,
          12.0,
          bottomInset > 0 ? bottomInset : 12.0,
        ),
        padding: const EdgeInsets.all(10.0),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AzTokens.radiusDock),
          border: Border.all(
            color: Theme.of(
              context,
            ).colorScheme.outlineVariant.withValues(alpha: 0.28),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: AzButton.primary(
                width: double.infinity,
                label: primaryLabel,
                icon: const Icon(Icons.play_arrow_rounded),
                onTap: onWatchTap,
              ),
            ),
            if (onListTap != null) ...[
              const SizedBox(width: 6.0),
              AzButton.square(
                icon: const Icon(Icons.playlist_add_rounded),
                isOn: isListOn,
                onTap: onListTap!,
                semanticsLabel: 'Add to list',
              ),
            ],
            const SizedBox(width: 6.0),
            AzButton.square(
              icon: Icon(
                isFavourite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: isFavourite ? tones.accent : null,
              ),
              isOn: isFavourite,
              onTap: onFavTap,
              semanticsLabel: 'Favourite',
            ),
            if (onLibraryTap != null) ...[
              const SizedBox(width: 6.0),
              AzButton.square(
                icon: Icon(
                  isInLibrary
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: isInLibrary ? tones.accent : null,
                ),
                isOn: isInLibrary,
                onTap: onLibraryTap!,
                semanticsLabel: 'Add to library',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
