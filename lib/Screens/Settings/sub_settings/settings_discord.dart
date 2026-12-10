import 'package:azyx/Controllers/discord/discord_login.dart';
import 'package:azyx/Controllers/discord/discord_rpc.dart';
import 'package:azyx/Database/keys/data_keys.dart';
import 'package:azyx/Database/kv_helper.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_dialog.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SettingsDiscord extends StatefulWidget {
  const SettingsDiscord({super.key});

  @override
  State<SettingsDiscord> createState() => _SettingsDiscordState();
}

class _SettingsDiscordState extends State<SettingsDiscord> {
  late bool hideNsfw;
  late bool showTimestamps;
  late String animeWatching;
  late String animeDetails;
  late String mangaReading;
  late String mangaDetails;
  late String idleFormat;

  @override
  void initState() {
    super.initState();
    hideNsfw = DiscordKeys.hideNsfw.get<bool>(false);
    showTimestamps = DiscordKeys.showTimestamps.get<bool>(true);
    animeWatching =
        DiscordKeys.animeWatchingFormat.get<String>('Watching \$anime');
    animeDetails =
        DiscordKeys.animeDetailsFormat.get<String>('Viewing \$anime');
    mangaReading =
        DiscordKeys.mangaReadingFormat.get<String>('Reading \$manga');
    mangaDetails =
        DiscordKeys.mangaDetailsFormat.get<String>('Viewing \$manga');
    idleFormat = DiscordKeys.idleFormat.get<String>('Browsing \$status');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rpc = DiscordRPCController.instance;

    return Scaffold(
      body: AzyXGradientContainer(
        child: Padding(
          padding: EdgeInsets.only(top: AzyxTitleBar.isDesktop ? 42.0 : 0.0),
          child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              title: const AzyXText(
                text: 'Discord Rich Presence',
                fontSize: 19,
                fontVariant: FontVariant.bold,
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildAccountCard(context, rpc, cs),
                  const SizedBox(height: 18),
                  _buildSectionLabel(cs, 'GENERAL & PRIVACY'),
                  const SizedBox(height: 8),
                  _buildCardContainer(
                    cs,
                    children: [
                      Obx(
                        () => _buildSwitchTile(
                          cs: cs,
                          icon: Icons.discord,
                          title: 'Enable Discord RPC',
                          subtitle: 'Broadcast your anime & manga activity',
                          value: rpc.isEnabled,
                          onChanged: (val) => rpc.setEnabled(val),
                        ),
                      ),
                      _divider(cs),
                      _buildSwitchTile(
                        cs: cs,
                        icon: Icons.explicit_rounded,
                        title: 'Hide NSFW Content',
                        subtitle:
                            'Suppress Discord activity for 18+ / adult titles',
                        value: hideNsfw,
                        onChanged: (val) {
                          setState(() {
                            hideNsfw = val;
                            DiscordKeys.hideNsfw.set<bool>(val);
                          });
                        },
                      ),
                      _divider(cs),
                      _buildSwitchTile(
                        cs: cs,
                        icon: Icons.timer_outlined,
                        title: 'Show Timestamps',
                        subtitle:
                            'Display playback or reading progress timers',
                        value: showTimestamps,
                        onChanged: (val) {
                          setState(() {
                            showTimestamps = val;
                            DiscordKeys.showTimestamps.set<bool>(val);
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildSectionLabel(cs, 'ACTIVITY PHRASING'),
                  const SizedBox(height: 8),
                  _buildCardContainer(
                    cs,
                    children: [
                      _buildActionTile(
                        cs: cs,
                        icon: Icons.movie_creation_outlined,
                        title: 'Watching Anime',
                        subtitle: animeWatching,
                        onTap: () => _showEditDialog(
                          title: 'Watching Anime Format',
                          currentVal: animeWatching,
                          defaultVal: 'Watching \$anime',
                          helper: 'Variables: \$anime, \$episode, \$totalEpisodes',
                          onSave: (val) {
                            setState(() {
                              animeWatching = val;
                              DiscordKeys.animeWatchingFormat.set<String>(val);
                            });
                          },
                        ),
                      ),
                      _divider(cs),
                      _buildActionTile(
                        cs: cs,
                        icon: Icons.info_outline_rounded,
                        title: 'Viewing Anime Details',
                        subtitle: animeDetails,
                        onTap: () => _showEditDialog(
                          title: 'Anime Details Format',
                          currentVal: animeDetails,
                          defaultVal: 'Viewing \$anime',
                          helper: 'Variables: \$anime',
                          onSave: (val) {
                            setState(() {
                              animeDetails = val;
                              DiscordKeys.animeDetailsFormat.set<String>(val);
                            });
                          },
                        ),
                      ),
                      _divider(cs),
                      _buildActionTile(
                        cs: cs,
                        icon: Icons.menu_book_outlined,
                        title: 'Reading Manga',
                        subtitle: mangaReading,
                        onTap: () => _showEditDialog(
                          title: 'Reading Manga Format',
                          currentVal: mangaReading,
                          defaultVal: 'Reading \$manga',
                          helper: 'Variables: \$manga, \$chapter',
                          onSave: (val) {
                            setState(() {
                              mangaReading = val;
                              DiscordKeys.mangaReadingFormat.set<String>(val);
                            });
                          },
                        ),
                      ),
                      _divider(cs),
                      _buildActionTile(
                        cs: cs,
                        icon: Icons.book_outlined,
                        title: 'Viewing Manga Details',
                        subtitle: mangaDetails,
                        onTap: () => _showEditDialog(
                          title: 'Manga Details Format',
                          currentVal: mangaDetails,
                          defaultVal: 'Viewing \$manga',
                          helper: 'Variables: \$manga',
                          onSave: (val) {
                            setState(() {
                              mangaDetails = val;
                              DiscordKeys.mangaDetailsFormat.set<String>(val);
                            });
                          },
                        ),
                      ),
                      _divider(cs),
                      _buildActionTile(
                        cs: cs,
                        icon: Icons.explore_outlined,
                        title: 'Idle / Browsing',
                        subtitle: idleFormat,
                        onTap: () => _showEditDialog(
                          title: 'Idle Format',
                          currentVal: idleFormat,
                          defaultVal: 'Browsing \$status',
                          helper: 'Variables: \$status',
                          onSave: (val) {
                            setState(() {
                              idleFormat = val;
                              DiscordKeys.idleFormat.set<String>(val);
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildSectionLabel(cs, 'APPLICATION'),
                  const SizedBox(height: 8),
                  _buildCardContainer(
                    cs,
                    children: [
                      _buildActionTile(
                        cs: cs,
                        icon: Icons.badge_outlined,
                        title: 'Discord Application ID',
                        subtitle: rpc.applicationId,
                        onTap: () => _showEditDialog(
                          title: 'Custom Discord Application ID',
                          currentVal: rpc.applicationId,
                          defaultVal: '1580109329271361548',
                          helper:
                              'Set your own Discord Developer Portal App ID to customize the app name',
                          onSave: (val) async {
                            await rpc.updateApplicationId(val);
                            setState(() {});
                            azyxSnackBar('Discord Application ID updated');
                          },
                        ),
                      ),
                    ],
                  ),
                ]),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildAccountCard(
    BuildContext context,
    DiscordRPCController rpc,
    ColorScheme cs,
  ) {
    return Obx(() {
      final isMobile = rpc.isMobile;
      final connected = rpc.isConnected;
      final loggedIn = rpc.isLoggedIn;
      final user = rpc.userProfile;

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHigh.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          children: [
            if (isMobile && user != null)
              ClipOval(
                child: CachedNetworkImage(
                  imageUrl: user.avatarUrl,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                ),
              )
            else
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF5865F2).withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.discord,
                  color: Color(0xFF5865F2),
                  size: 26,
                ),
              ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AzyXText(
                    text: isMobile
                        ? (user?.displayName ??
                              (loggedIn
                                  ? 'Discord Connected'
                                  : 'Connect Discord'))
                        : 'Desktop Discord IPC',
                    fontSize: 15,
                    fontVariant: FontVariant.bold,
                    color: cs.onSurface,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    connected
                        ? 'Active • Rich Presence running'
                        : (isMobile && !loggedIn
                              ? 'Login to broadcast Rich Presence on mobile'
                              : 'Disconnected • Make sure Discord is running'),
                    style: TextStyle(
                      fontSize: 12,
                      color: connected ? cs.primary : cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (isMobile)
              loggedIn
                  ? TextButton(
                      onPressed: () => rpc.logout(),
                      child: Text(
                        'Logout',
                        style: TextStyle(color: cs.error),
                      ),
                    )
                  : FilledButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => DiscordLoginPage(
                              onTokenExtracted: (token) {
                                rpc.onLoginSuccess(token);
                              },
                            ),
                          ),
                        );
                      },
                      child: const Text('Login'),
                    )
            else
              IconButton.filledTonal(
                tooltip: 'Reconnect',
                onPressed: () async {
                  await rpc.connect();
                  azyxSnackBar(
                    rpc.isConnected
                        ? 'Connected to Discord'
                        : 'Discord client not detected',
                  );
                },
                icon: const Icon(Icons.refresh_rounded, size: 20),
              ),
          ],
        ),
      );
    });
  }

  Widget _buildSectionLabel(ColorScheme cs, String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
          color: cs.primary,
        ),
      ),
    );
  }

  Widget _buildCardContainer(
    ColorScheme cs, {
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.18),
        ),
      ),
      child: Column(children: children),
    );
  }

  Widget _divider(ColorScheme cs) {
    return Divider(
      height: 1,
      indent: 52,
      color: cs.outlineVariant.withValues(alpha: 0.15),
    );
  }

  Widget _buildSwitchTile({
    required ColorScheme cs,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      secondary: Icon(icon, color: cs.primary, size: 22),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
      ),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _buildActionTile({
    required ColorScheme cs,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: cs.primary, size: 22),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: cs.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }

  void _showEditDialog({
    required String title,
    required String currentVal,
    required String defaultVal,
    required String helper,
    required ValueChanged<String> onSave,
  }) {
    final textController = TextEditingController(text: currentVal);
    AzyxDialog.show(
      context,
      title: title,
      icon: Icons.edit_rounded,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: textController,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            helper,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            onSave(defaultVal);
            Navigator.pop(context);
          },
          child: const Text('Reset'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final val = textController.text.trim();
            if (val.isNotEmpty) {
              onSave(val);
            }
            Navigator.pop(context);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
