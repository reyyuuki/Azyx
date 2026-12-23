import 'package:azyx/Controllers/ui_setting_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AzyxExpressiveGroup extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry? margin;
  final double gap;

  const AzyxExpressiveGroup({
    super.key,
    required this.children,
    this.margin,
    this.gap = 2.0,
  });

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < children.length; i++) ...[
          children[i],
          if (i < children.length - 1) SizedBox(height: gap),
        ],
      ],
    );

    if (margin != null) {
      return Padding(padding: margin!, child: content);
    }
    return content;
  }
}

class AzyxExpressiveTile extends StatefulWidget {
  final bool isFirst;
  final bool isLast;
  final bool isSelected;
  final VoidCallback? onTap;
  final Widget? leading;
  final String? title;
  final Widget? titleWidget;
  final String? subtitle;
  final Widget? subtitleWidget;
  final Widget? trailing;
  final Widget? child;
  final EdgeInsetsGeometry padding;
  final Color? titleColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? accentColor;

  const AzyxExpressiveTile({
    super.key,
    this.isFirst = false,
    this.isLast = false,
    this.isSelected = false,
    this.onTap,
    this.leading,
    this.title,
    this.titleWidget,
    this.subtitle,
    this.subtitleWidget,
    this.trailing,
    this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.titleColor,
    this.backgroundColor,
    this.borderColor,
    this.accentColor,
  });

  static BorderRadius resolveRadius(
    BuildContext context, {
    required bool isFirst,
    required bool isLast,
  }) {
    final rMult = Get.isRegistered<UiSettingController>()
        ? uiSettingController.radiusMultiplier
        : 1.0;
    final outerRadius = (16.0 * rMult).clamp(8.0, 22.0);
    final innerRadius = (4.0 * rMult).clamp(2.0, 8.0);
    return BorderRadius.vertical(
      top: Radius.circular(isFirst ? outerRadius : innerRadius),
      bottom: Radius.circular(isLast ? outerRadius : innerRadius),
    );
  }

  @override
  State<AzyxExpressiveTile> createState() => _AzyxExpressiveTileState();
}

class _AzyxExpressiveTileState extends State<AzyxExpressiveTile> {
  bool _hovered = false;

  void _setHovered(bool value) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _hovered != value) {
        setState(() => _hovered = value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final radius = AzyxExpressiveTile.resolveRadius(
      context,
      isFirst: widget.isFirst,
      isLast: widget.isLast,
    );
    final selectedFill = Color.alphaBlend(
      cs.primary.withValues(alpha: 0.13),
      cs.surfaceContainerHigh,
    );
    final fill = widget.backgroundColor ??
        (widget.isSelected
            ? selectedFill
            : (_hovered ? cs.surfaceContainerHigh : cs.surfaceContainer));
    final stroke = widget.borderColor ??
        (widget.isSelected ? cs.primary.withValues(alpha: 0.42) : null);

    final innerContent = widget.child ??
        Row(
          children: [
            if (widget.leading != null) ...[
              widget.leading!,
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.titleWidget != null)
                    widget.titleWidget!
                  else if (widget.title != null)
                    Text(
                      widget.title!,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                        color: widget.titleColor ?? cs.onSurface,
                      ),
                    ),
                  if (widget.subtitleWidget != null) ...[
                    const SizedBox(height: 2),
                    widget.subtitleWidget!,
                  ] else if (widget.subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      widget.subtitle!,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (widget.trailing != null) ...[
              const SizedBox(width: 10),
              widget.trailing!,
            ],
          ],
        );

    final decorated = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: radius,
        border: stroke != null ? Border.all(color: stroke, width: 1.1) : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: widget.onTap != null
            ? InkWell(
                onTap: widget.onTap,
                borderRadius: radius,
                hoverColor: Colors.transparent,
                child: Padding(
                  padding: widget.padding,
                  child: innerContent,
                ),
              )
            : Padding(
                padding: widget.padding,
                child: innerContent,
              ),
      ),
    );

    if (widget.onTap == null) {
      return decorated;
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: decorated,
    );
  }
}

class AzyxExpressiveIconBadge extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final double size;
  final double iconSize;

  const AzyxExpressiveIconBadge({
    super.key,
    required this.icon,
    this.color,
    this.size = 40,
    this.iconSize = 19,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final effectiveColor = color ?? cs.primary;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: effectiveColor.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        color: effectiveColor,
        size: iconSize,
      ),
    );
  }
}
