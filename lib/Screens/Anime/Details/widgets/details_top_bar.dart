import 'dart:io';
import 'package:azyx/Screens/Anime/Details/tokens/az_tokens.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DetailsTopBar extends StatefulWidget {
  final VoidCallback? onBackTap;
  final VoidCallback? onShareTap;
  final bool showBackButton;
  final String? title;
  final String categoryLabel;

  const DetailsTopBar({
    super.key,
    this.onBackTap,
    this.onShareTap,
    this.showBackButton = true,
    this.title,
    this.categoryLabel = 'Anime',
  });

  @override
  State<DetailsTopBar> createState() => _DetailsTopBarState();
}

class _DetailsTopBarState extends State<DetailsTopBar> {
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final topPadding = MediaQuery.of(context).padding.top;
    final isNarrow = MediaQuery.of(context).size.width < 680;
    final btnSize = isNarrow ? 44.0 : 46.0;

    if (!widget.showBackButton) {
      return const SizedBox.shrink();
    }

    final isDesktopPlatform =
        Platform.isWindows || Platform.isLinux || Platform.isMacOS;
    final topOffset = topPadding + (isDesktopPlatform ? 42.0 : 12.0);

    return RepaintBoundary(
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: AzTokens.contentMaxWidth),
          padding: EdgeInsets.fromLTRB(
            AzTokens.pageHorizontalPadding(context),
            topOffset,
            AzTokens.pageHorizontalPadding(context),
            12.0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CircleFrostedButton(
                size: btnSize,
                icon: Icons.arrow_back_ios_new_rounded,
                iconSize: 18,
                color: colorScheme.onSurface,
                onTap:
                    widget.onBackTap ?? () => Navigator.of(context).maybePop(),
              ),
              if (isNarrow)
                _CircleFrostedButton(
                  size: btnSize,
                  icon: Icons.ios_share_rounded,
                  iconSize: 18,
                  color: colorScheme.onSurface,
                  onTap:
                      widget.onShareTap ??
                      () {
                        final shareText = widget.title?.trim();
                        if (shareText != null && shareText.isNotEmpty) {
                          Clipboard.setData(ClipboardData(text: shareText));
                          azyxSnackBar('Copied title to clipboard');
                        }
                      },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleFrostedButton extends StatefulWidget {
  final double size;
  final IconData icon;
  final double iconSize;
  final Color color;
  final VoidCallback onTap;

  const _CircleFrostedButton({
    required this.size,
    required this.icon,
    required this.iconSize,
    required this.color,
    required this.onTap,
  });

  @override
  State<_CircleFrostedButton> createState() => _CircleFrostedButtonState();
}

class _CircleFrostedButtonState extends State<_CircleFrostedButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _isPressed ? 0.94 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          borderRadius: BorderRadius.circular(widget.size / 2),
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: AzTokens.frostedDecoration(
              context,
              radius: widget.size / 2,
            ),
            alignment: Alignment.center,
            child: Icon(widget.icon, size: widget.iconSize, color: widget.color),
          ),
        ),
      ),
    );
  }
}
