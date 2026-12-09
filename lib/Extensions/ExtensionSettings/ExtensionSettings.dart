import 'package:anymex_extension_runtime_bridge/anymex_extension_runtime_bridge.dart'
    hide isar;
import 'package:azyx/Widgets/AzyXWidgets/azyx_dialog.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:get/get.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';

class SourcePreferenceScreen extends StatefulWidget {
  final Source source;
  const SourcePreferenceScreen({super.key, required this.source});

  @override
  State<SourcePreferenceScreen> createState() => _SourcePreferenceScreenState();
}

class _SourcePreferenceScreenState extends State<SourcePreferenceScreen> {
  final Rx<List<SourcePreference>?> preference = Rx<List<SourcePreference>?>(
    null,
  );

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      preference.value = await widget.source.methods.getPreference();
    } catch (_) {
      preference.value = <SourcePreference>[];
    }
  }

  Future<void> _savePreference(SourcePreference pref, dynamic value) async {
    await widget.source.methods.setPreference(pref, value);
    final currentPreferences = preference.value;
    if (currentPreferences != null) {
      preference.value = List<SourcePreference>.from(currentPreferences);
    }
    if (mounted) setState(() {});
  }

  String _listPreferenceSubtitle(ListPreference pref) {
    final entry = _listPreferenceSelectedEntry(pref);
    if (entry != null && entry.isNotEmpty) return entry;
    if (pref.summary != null && pref.summary!.isNotEmpty) return pref.summary!;
    return 'Select an option';
  }

  String? _listPreferenceSelectedEntry(ListPreference pref) {
    final entries = pref.entries ?? [];
    if (entries.isEmpty) return null;

    final valueIndex = pref.valueIndex;
    if (valueIndex != null && valueIndex >= 0 && valueIndex < entries.length) {
      return entries[valueIndex];
    }

    final value = pref.value;
    final entryValues = pref.entryValues ?? [];
    final index = value == null ? -1 : entryValues.indexOf(value);
    if (index >= 0 && index < entries.length) return entries[index];
    return null;
  }

  int _initialListPreferenceIndex(ListPreference pref) {
    final entries = pref.entries ?? [];
    final valueIndex = pref.valueIndex;
    if (valueIndex != null && valueIndex >= 0 && valueIndex < entries.length) {
      return valueIndex;
    }

    final value = pref.value;
    final entryValues = pref.entryValues ?? [];
    final index = value == null ? -1 : entryValues.indexOf(value);
    if (index >= 0 && index < entries.length) return index;
    return 0;
  }

  String? _listPreferenceValueAt(ListPreference pref, int index) {
    final entryValues = pref.entryValues ?? [];
    if (index >= 0 && index < entryValues.length) return entryValues[index];
    return null;
  }

  String _multiSelectPreferenceSubtitle(MultiSelectListPreference pref) {
    final selectedEntries = _multiSelectPreferenceSelectedEntries(pref);
    if (selectedEntries.isNotEmpty) return selectedEntries.join(', ');
    if (pref.summary != null && pref.summary!.isNotEmpty) return pref.summary!;
    return 'Select multiple options';
  }

  List<String> _multiSelectPreferenceSelectedEntries(
    MultiSelectListPreference pref,
  ) {
    final selectedValues = (pref.values ?? []).toSet();
    final entries = pref.entries ?? [];
    final entryValues = pref.entryValues ?? [];

    return entries
        .asMap()
        .entries
        .where(
          (entry) =>
              entry.key < entryValues.length &&
              selectedValues.contains(entryValues[entry.key]),
        )
        .map((entry) => entry.value)
        .toList();
  }

  String _multiSelectPreferenceValueAt(
    MultiSelectListPreference pref,
    int index,
  ) {
    final entryValues = pref.entryValues ?? [];
    if (index >= 0 && index < entryValues.length) return entryValues[index];
    return (pref.entries ?? [])[index];
  }

  Future<void> _clearCookiesForSource() async {
    final baseUrl = widget.source.baseUrl ?? '';
    final uri = Uri.tryParse(baseUrl);
    final host = (uri != null && uri.host.isNotEmpty) ? uri.host : '';
    final cleanHost = host.replaceFirst('www.', '');

    if (host.isNotEmpty) {
      try {
        final cookieManager = CookieManager.instance();
        await cookieManager.deleteCookies(url: WebUri('https://$host'));
        if (cleanHost != host) {
          await cookieManager.deleteCookies(url: WebUri('https://$cleanHost'));
        }
      } catch (_) {}
    }

    try {
      if (host.isNotEmpty) {
        AnymeXRuntimeBridge.cookiesMap.remove(host);
        AnymeXRuntimeBridge.cookiesMap.remove(cleanHost);
        AnymeXRuntimeBridge.userAgentMap.remove(host);
        AnymeXRuntimeBridge.userAgentMap.remove(cleanHost);
      }
    } catch (_) {}

    try {
      await const MethodChannel('anymeXBridge')
          .invokeMethod('clearCookies', {'url': baseUrl});
    } catch (_) {}
  }

  Future<void> _clearCacheForSource() async {
    try {
      await InAppWebViewController.clearAllCache();
    } catch (_) {}
    try {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    } catch (_) {}
    try {
      await CachedNetworkImage.evictFromCache(widget.source.iconUrl ?? '');
    } catch (_) {}
    try {
      await const MethodChannel('anymeXBridge').invokeMethod('clearCache');
    } catch (_) {}
  }

  Future<void> _confirmClearCacheAndCookies(BuildContext context) async {
    final confirmed = await AzyxDialog.confirm(
      context,
      title: 'Clear Cache & Cookies',
      message:
          'Delete saved cookies, Cloudflare tokens, and cached data for ${widget.source.name ?? 'this source'}?',
      confirmLabel: 'Clear',
      icon: Icons.cleaning_services_rounded,
      isDestructive: true,
    );
    if (!confirmed) return;
    await _clearCookiesForSource();
    await _clearCacheForSource();
    azyxSnackBar('Cache and cookies cleared for ${widget.source.name ?? ''}');
  }

  Future<void> _confirmClearCookies(BuildContext context) async {
    final confirmed = await AzyxDialog.confirm(
      context,
      title: 'Clear Cookies',
      message:
          'Delete saved cookies and Cloudflare tokens for ${widget.source.name ?? 'this source'}?',
      confirmLabel: 'Clear',
      icon: Icons.cookie_outlined,
      isDestructive: true,
    );
    if (!confirmed) return;
    await _clearCookiesForSource();
    azyxSnackBar('Cookies cleared for ${widget.source.name ?? ''}');
  }

  Future<void> _confirmClearCache(BuildContext context) async {
    final confirmed = await AzyxDialog.confirm(
      context,
      title: 'Clear Cache',
      message:
          'Delete temporary network and image cache for ${widget.source.name ?? 'this source'}?',
      confirmLabel: 'Clear',
      icon: Icons.cached_rounded,
      isDestructive: true,
    );
    if (!confirmed) return;
    await _clearCacheForSource();
    azyxSnackBar('Cache cleared for ${widget.source.name ?? ''}');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final topInset = AzyxTitleBar.isDesktop ? 42.0 : 0.0;
    return Scaffold(
      backgroundColor: cs.surface,
      body: AzyXGradientContainer(
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.only(top: topInset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context, cs),
                Expanded(
                  child: Obx(() {
                    final prefs = preference.value;
                    if (prefs == null) {
                      return const Center(child: LoadingIndicatorM3E());
                    }
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (prefs.isNotEmpty) ...[
                            _SectionCard(
                              title: 'Source Preferences',
                              icon: Icons.tune_rounded,
                              children: prefs
                                  .map(
                                    (pref) => _buildPreferenceTile(
                                      context,
                                      pref,
                                      cs,
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 14),
                          ],
                          _SectionCard(
                            title: 'Data & Cache',
                            icon: Icons.storage_rounded,
                            children: [
                              _SettingsTile(
                                icon: Icons.cleaning_services_rounded,
                                title: 'Clear Cache & Cookies',
                                subtitle:
                                    'Delete saved cookies, Cloudflare tokens, and cache',
                                onTap: () =>
                                    _confirmClearCacheAndCookies(context),
                              ),
                              _SettingsTile(
                                icon: Icons.cookie_outlined,
                                title: 'Clear Cookies',
                                subtitle:
                                    'Delete saved cookies and Cloudflare tokens',
                                onTap: () => _confirmClearCookies(context),
                              ),
                              _SettingsTile(
                                icon: Icons.cached_rounded,
                                title: 'Clear Cache',
                                subtitle:
                                    'Delete temporary network and image cache',
                                onTap: () => _confirmClearCache(context),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.42),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.18),
                  width: 0.8,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(Broken.arrow_left_2, color: cs.onSurface, size: 20),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'EXTENSION SETTINGS',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: cs.primary.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  widget.source.name ?? 'Extension',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreferenceTile(
    BuildContext context,
    SourcePreference pref,
    ColorScheme cs,
  ) {
    switch (pref.type) {
      case 'checkBox':
        final p = pref.checkBoxPreference!;
        return _SettingsToggleTile(
          title: p.title ?? '',
          subtitle: p.summary ?? 'Toggle setting',
          value: p.value ?? false,
          onChanged: (v) {
            p.value = v;
            _savePreference(pref, v);
          },
        );
      case 'switch':
        final p = pref.switchPreferenceCompat!;
        return _SettingsToggleTile(
          title: p.title ?? '',
          subtitle: p.summary ?? 'Toggle setting',
          value: p.value ?? false,
          onChanged: (v) {
            p.value = v;
            _savePreference(pref, v);
          },
        );
      case 'list':
        final p = pref.listPreference!;
        return _SettingsTile(
          icon: Icons.list_alt_rounded,
          title: p.title ?? '',
          subtitle: _listPreferenceSubtitle(p),
          onTap: () async {
            int tempIndex = _initialListPreferenceIndex(p);
            final entries = p.entries ?? [];
            final confirmed = await AzyxDialog.show<bool>(
              context,
              title: p.title ?? 'Select Option',
              icon: Icons.list_alt_rounded,
              child: StatefulBuilder(
                builder: (ctx, setDialogState) => ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.45,
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: entries.length,
                    itemBuilder: (_, i) {
                      final selected = tempIndex == i;
                      return RadioListTile<int>(
                        value: i,
                        groupValue: tempIndex,
                        activeColor: cs.primary,
                        title: Text(
                          entries[i],
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: cs.onSurface,
                          ),
                        ),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => tempIndex = val);
                          }
                        },
                      );
                    },
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Save'),
                ),
              ],
            );
            if (confirmed == true) {
              p.valueIndex = tempIndex;
              final newValue = _listPreferenceValueAt(p, tempIndex);
              p.value = newValue;
              await _savePreference(pref, newValue);
            }
          },
        );
      case 'multi_select':
        final p = pref.multiSelectListPreference!;
        return _SettingsTile(
          icon: Icons.checklist_rounded,
          title: p.title ?? '',
          subtitle: _multiSelectPreferenceSubtitle(p),
          onTap: () async {
            final tempSelectedValues = (p.values ?? []).toSet();
            final entries = p.entries ?? [];
            final confirmed = await AzyxDialog.show<bool>(
              context,
              title: p.title ?? 'Select Options',
              icon: Icons.checklist_rounded,
              child: StatefulBuilder(
                builder: (ctx, setDialogState) => ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.45,
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: entries.length,
                    itemBuilder: (_, i) {
                      final val = _multiSelectPreferenceValueAt(p, i);
                      final selected = tempSelectedValues.contains(val);
                      return CheckboxListTile(
                        value: selected,
                        activeColor: cs.primary,
                        title: Text(
                          entries[i],
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: cs.onSurface,
                          ),
                        ),
                        onChanged: (_) {
                          setDialogState(() {
                            if (selected) {
                              tempSelectedValues.remove(val);
                            } else {
                              tempSelectedValues.add(val);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Save'),
                ),
              ],
            );
            if (confirmed == true) {
              p.values = tempSelectedValues.toList();
              await _savePreference(pref, p.values);
            }
          },
        );
      case 'text':
        final p = pref.editTextPreference!;
        return _SettingsTile(
          icon: Icons.edit_rounded,
          title: p.title ?? '',
          subtitle: p.value ?? p.text ?? 'Tap to edit',
          onTap: () async {
            final controller = TextEditingController(
              text: p.value ?? p.text ?? '',
            );
            final updated = await AzyxDialog.show<String>(
              context,
              title: p.dialogTitle ?? p.title ?? 'Edit Value',
              icon: Icons.edit_rounded,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (p.dialogMessage != null) ...[
                    Text(
                      p.dialogMessage!,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: controller,
                    autofocus: true,
                    maxLines: 3,
                    minLines: 1,
                    style: TextStyle(color: cs.onSurface, fontSize: 13.5),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: cs.surfaceContainerHighest.withValues(
                        alpha: 0.45,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(controller.text),
                  child: const Text('Save'),
                ),
              ],
            );
            controller.dispose();
            if (updated != null) {
              p.value = updated;
              p.text = updated;
              await _savePreference(pref, updated);
            }
          },
        );
      default:
        return _SettingsTile(
          icon: Icons.help_outline_rounded,
          title: pref.key ?? 'Unknown Preference',
          subtitle: 'Unsupported type: ${pref.type}',
          onTap: () {},
        );
    }
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.14),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 10),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 16, color: cs.primary),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: cs.onSurface,
                  ),
                ),
              ],
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: cs.surface.withValues(alpha: 0.42),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: cs.outlineVariant.withValues(alpha: 0.12),
              width: 0.7,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: cs.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: cs.onSurfaceVariant.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsToggleTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsToggleTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: cs.surface.withValues(alpha: 0.42),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: cs.outlineVariant.withValues(alpha: 0.12),
              width: 0.7,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}
