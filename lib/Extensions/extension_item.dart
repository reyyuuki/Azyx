import 'package:anymex_extension_runtime_bridge/Services/CloudStream/CloudStreamSourceMethods.dart';
import 'package:anymex_extension_runtime_bridge/anymex_extension_runtime_bridge.dart'
    hide isar;
import 'package:azyx/Controllers/source/source_controller.dart';
import 'package:azyx/Extensions/ExtensionSettings/ExtensionSettings.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_dialog.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';

class ExtensionListTileWidget extends StatefulWidget {
  final Source source;
  final ItemType mediaType;
  const ExtensionListTileWidget({
    super.key,
    required this.source,
    required this.mediaType,
  });
  @override
  State<ExtensionListTileWidget> createState() =>
      _ExtensionListTileWidgetState();
}

class _ExtensionListTileWidgetState extends State<ExtensionListTileWidget>
    with SingleTickerProviderStateMixin {
  bool _isLoading = false;
  double _installProgress = 0.0;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _handleSourceAction() async {
    setState(() {
      _isLoading = true;
      _installProgress = 0.0;
    });
    try {
      for (int i = 0; i <= 90; i += 15) {
        await Future.delayed(const Duration(milliseconds: 80));
        if (mounted) setState(() => _installProgress = i / 100);
      }
      await widget.source.install();
      if (mounted) {
        setState(() => _installProgress = 1.0);
        await Future.delayed(const Duration(milliseconds: 150));
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _installProgress = 0.0;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _installProgress = 0.0;
        });
        azyxSnackBar(e.toString());
      }
    }
  }

  List<Source> get _installedExtensions {
    switch (widget.mediaType) {
      case ItemType.manga:
        return sourceController.installedMangaExtensions;
      case ItemType.anime:
        return sourceController.installedExtensions;
      case ItemType.novel:
        return sourceController.installedNovelExtensions;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final updateAvailable = sourceController.extensionHasUpdate(widget.source);
    final isInstalled = _installedExtensions.any(
      (e) => e.id == widget.source.id,
    );
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: updateAvailable
            ? cs.primary.withValues(alpha: 0.09)
            : cs.surfaceContainerHighest.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: updateAvailable
              ? cs.primary.withValues(alpha: 0.36)
              : cs.outlineVariant.withValues(alpha: 0.14),
          width: updateAvailable ? 1.0 : 0.8,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            if (_isLoading)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(
                  value: _installProgress > 0 ? _installProgress : null,
                  minHeight: 2.5,
                  backgroundColor: cs.surfaceContainerHighest,
                  color: cs.primary,
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  _buildIcon(cs, updateAvailable),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.source.name ?? 'Unknown',
                          style: TextStyle(
                            color: cs.onSurface,
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 5),
                        _buildMeta(cs, updateAvailable),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _buildActions(isInstalled, updateAvailable, cs),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIcon(ColorScheme cs, bool updateAvailable) {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, _) {
        return Transform.scale(
          scale: updateAvailable ? _pulseAnimation.value : 1.0,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.16),
                    width: 0.7,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: widget.source.iconUrl?.isNotEmpty == true
                      ? CachedNetworkImage(
                          imageUrl: widget.source.iconUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Icon(
                            Icons.extension_rounded,
                            color: cs.primary,
                            size: 21,
                          ),
                          errorWidget: (_, __, ___) => Icon(
                            Icons.extension_rounded,
                            color: cs.primary,
                            size: 21,
                          ),
                        )
                      : Icon(
                          Icons.extension_rounded,
                          color: cs.primary,
                          size: 21,
                        ),
                ),
              ),
              if (updateAvailable)
                Positioned(
                  top: -3,
                  right: -3,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: cs.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: cs.surface, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMeta(ColorScheme cs, bool updateAvailable) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: cs.secondaryContainer.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            'v${widget.source.version ?? '1.0'}',
            style: TextStyle(
              color: cs.onSecondaryContainer,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w700,
              fontSize: 10,
            ),
          ),
        ),
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            color: cs.surfaceContainerHighest.withValues(alpha: 0.65),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: CachedNetworkImage(
              imageUrl: widget.source.managerIcon,
              fit: BoxFit.cover,
              placeholder: (_, __) => Icon(
                Icons.extension,
                color: cs.onSurface.withValues(alpha: 0.5),
                size: 12,
              ),
              errorWidget: (_, __, ___) => Icon(
                Icons.extension,
                color: cs.onSurface.withValues(alpha: 0.5),
                size: 12,
              ),
            ),
          ),
        ),
        if (updateAvailable)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'Update',
              style: TextStyle(
                color: cs.primary,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                fontSize: 9.5,
              ),
            ),
          ),
        if (widget.source.isNsfw ?? false)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: cs.errorContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '18+',
              style: TextStyle(
                color: cs.onErrorContainer,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                fontSize: 9.5,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildActions(bool isInstalled, bool updateAvailable, ColorScheme cs) {
    if (_isLoading) {
      return SizedBox(
        width: 36,
        height: 36,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: LoadingIndicatorM3E(color: cs.primary),
          ),
        ),
      );
    }
    if (!isInstalled) {
      return Tooltip(
        message: 'Install',
        child: InkWell(
          onTap: _handleSourceAction,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: cs.primary.withValues(alpha: 0.35),
                width: 0.8,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(Icons.download_rounded, color: cs.primary, size: 20),
          ),
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: 'Settings',
          child: InkWell(
            onTap: _openSettings,
            borderRadius: BorderRadius.circular(11),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.18),
                  width: 0.8,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(
                Broken.setting_2,
                color: cs.onSurfaceVariant,
                size: 17,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: updateAvailable ? 'Update' : 'Remove',
          child: InkWell(
            onTap: () => _onInstalledTap(updateAvailable),
            borderRadius: BorderRadius.circular(11),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: updateAvailable
                    ? cs.primary.withValues(alpha: 0.14)
                    : cs.errorContainer.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: updateAvailable
                      ? cs.primary.withValues(alpha: 0.35)
                      : cs.error.withValues(alpha: 0.25),
                  width: 0.8,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(
                updateAvailable
                    ? Icons.system_update_alt_rounded
                    : Broken.trash,
                color: updateAvailable ? cs.primary : cs.error,
                size: 17,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openSettings() async {
    final source = widget.source;
    if (source is CloudStreamSource && source.hasSettings) {
      await CloudStreamSourceMethods(source).openNativeSettings();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SourcePreferenceScreen(source: source),
        ),
      );
    }
  }

  Future<void> _onInstalledTap(bool updateAvailable) async {
    if (updateAvailable) {
      setState(() => _isLoading = true);
      try {
        await widget.source.update();
        await sourceController.fetchRepos();
      } catch (e) {
        azyxSnackBar(e.toString());
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
      return;
    }

    final confirmed = await AzyxDialog.confirm(
      context,
      title: 'Remove Extension',
      message: 'Remove ${widget.source.name ?? 'this extension'}?',
      icon: Broken.trash,
      confirmLabel: 'Remove',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _isLoading = true);
    try {
      await widget.source.uninstall();
    } catch (e) {
      azyxSnackBar('$e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}
