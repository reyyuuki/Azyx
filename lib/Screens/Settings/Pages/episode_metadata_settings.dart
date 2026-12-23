import 'package:azyx/Controllers/services/episode_metadata_service.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_expressive_tile.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/Widgets/common/custom_app_bar.dart';
import 'package:flutter/material.dart';

class EpisodeMetadataSettings extends StatefulWidget {
  const EpisodeMetadataSettings({super.key});

  @override
  State<EpisodeMetadataSettings> createState() =>
      _EpisodeMetadataSettingsState();
}

class _EpisodeMetadataSettingsState extends State<EpisodeMetadataSettings> {
  late bool _enabled;
  late EpisodeMetadataProvider _provider;

  @override
  void initState() {
    super.initState();
    _enabled = EpisodeMetadataService.isEnabled;
    _provider = EpisodeMetadataService.selectedProvider;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: AzyXGradientContainer(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          physics: const BouncingScrollPhysics(),
          children: [
            const CustomAppBar(
              title: 'Episode Metadata',
              icon: Icons.movie_filter_rounded,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: AzyXText(
                text: 'EPISODE METADATA',
                fontSize: 12,
                fontVariant: FontVariant.bold,
                color: colorScheme.primary,
              ),
            ),
            AzyxExpressiveGroup(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                AzyxExpressiveTile(
                  isFirst: true,
                  isLast: true,
                  onTap: () {
                    setState(() {
                      _enabled = !_enabled;
                      EpisodeMetadataService.isEnabled = _enabled;
                    });
                  },
                  leading: AzyxExpressiveIconBadge(
                    icon: Icons.auto_awesome_rounded,
                    color: colorScheme.primary,
                  ),
                  title: 'Fetch Episode Metadata',
                  subtitle: 'Load episode titles, descriptions, and thumbnails',
                  trailing: Switch(
                    value: _enabled,
                    onChanged: (val) {
                      setState(() {
                        _enabled = val;
                        EpisodeMetadataService.isEnabled = val;
                      });
                    },
                  ),
                ),
              ],
            ),
            AnimatedOpacity(
              opacity: _enabled ? 1.0 : 0.45,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: !_enabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                      child: AzyXText(
                        text: 'METADATA PROVIDER',
                        fontSize: 12,
                        fontVariant: FontVariant.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                    AzyxExpressiveGroup(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      children: EpisodeMetadataProvider.values
                          .asMap()
                          .entries
                          .map((entry) {
                        final index = entry.key;
                        final p = entry.value;
                        final isSelected = _provider == p;

                        return AzyxExpressiveTile(
                          isFirst: index == 0,
                          isLast:
                              index == EpisodeMetadataProvider.values.length - 1,
                          isSelected: isSelected,
                          onTap: () {
                            setState(() {
                              _provider = p;
                              EpisodeMetadataService.selectedProvider = p;
                            });
                          },
                          title: p.label,
                          subtitle: p.description,
                          trailing: Icon(
                            isSelected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: isSelected
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
