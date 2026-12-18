import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:flutter/material.dart';

class AzyxDialog {
  static Future<T?> show<T>(
    BuildContext context, {
    required Widget child,
    String? title,
    IconData? icon,
    Color? iconColor,
    List<Widget>? actions,
    double maxWidth = 440,
    EdgeInsetsGeometry padding = const EdgeInsets.all(22),
    bool barrierDismissible = true,
  }) {
    final cs = Theme.of(context).colorScheme;
    final resolvedIconColor = iconColor ?? cs.primary;
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: Colors.black.withValues(alpha: 0.68),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.18),
                  width: 0.9,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.48),
                    blurRadius: 32,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null) ...[
                    Row(
                      children: [
                        if (icon != null) ...[
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: resolvedIconColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: resolvedIconColor.withValues(
                                  alpha: 0.24,
                                ),
                                width: 0.8,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              icon,
                              color: resolvedIconColor,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: AzyXText(
                            text: title,
                            fontSize: 17,
                            fontVariant: FontVariant.bold,
                            color: cs.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],
                  Flexible(child: child),
                  if (actions != null && actions.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        for (int i = 0; i < actions.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          actions[i],
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    IconData? icon,
    bool isDestructive = false,
  }) async {
    final cs = Theme.of(context).colorScheme;
    final result = await show<bool>(
      context,
      title: title,
      icon: icon ?? (isDestructive ? Icons.warning_amber_rounded : null),
      iconColor: isDestructive ? cs.error : cs.primary,
      child: Text(
        message,
        style: TextStyle(
          fontSize: 14,
          color: cs.onSurfaceVariant,
          height: 1.45,
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: cs.onSurfaceVariant,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: isDestructive ? cs.error : cs.primary,
            foregroundColor: isDestructive ? cs.onError : cs.onPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    );
    return result ?? false;
  }
}
