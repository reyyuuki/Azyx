import 'dart:io';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

class AzyxTitleBar {
  static final ValueNotifier<bool> isFullScreen = ValueNotifier(false);
  static final ValueNotifier<bool> isMaximized = ValueNotifier(false);
  static final ValueNotifier<bool> isHiddenInPlayer = ValueNotifier(false);

  static bool get isDesktop =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  static Future<void> initialize() async {
    if (!isDesktop) return;
    await windowManager.ensureInitialized();
    const windowOptions = WindowOptions(
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.hidden,
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
      isMaximized.value = await windowManager.isMaximized();
      windowManager.addListener(_AzyxWindowListener());
    });
  }

  static Future<void> setFullScreen(bool enable) async {
    if (!isDesktop) return;
    await windowManager.setFullScreen(enable);
    isFullScreen.value = enable;
  }

  static Widget buildWrapper(BuildContext context, Widget? child) {
    if (!isDesktop || child == null) return child ?? const SizedBox.shrink();
    return ValueListenableBuilder<bool>(
      valueListenable: isFullScreen,
      builder: (_, fullscreen, __) {
        if (fullscreen) return child;
        return _DesktopTitleBarShell(child: child);
      },
    );
  }
}

class _AzyxWindowListener extends WindowListener {
  Future<void> _sync() async {
    AzyxTitleBar.isMaximized.value = await windowManager.isMaximized();
  }

  @override
  void onWindowMaximize() => _sync();

  @override
  void onWindowUnmaximize() => _sync();
}

class _DesktopTitleBarShell extends StatefulWidget {
  final Widget child;

  const _DesktopTitleBarShell({required this.child});

  @override
  State<_DesktopTitleBarShell> createState() => _DesktopTitleBarShellState();
}

class _DesktopTitleBarShellState extends State<_DesktopTitleBarShell> {
  bool _isVisible = true;

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    final pixels = notification.metrics.pixels;
    if (pixels <= 8) {
      if (!_isVisible) setState(() => _isVisible = true);
      return false;
    }
    if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta ?? 0.0;
      if (delta > 4.0 && _isVisible) {
        setState(() => _isVisible = false);
      } else if (delta < -4.0 && !_isVisible) {
        setState(() => _isVisible = true);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScrollNotification,
      child: Stack(
        children: [
          Positioned.fill(child: widget.child),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ValueListenableBuilder<bool>(
              valueListenable: AzyxTitleBar.isHiddenInPlayer,
              builder: (context, hiddenInPlayer, child) {
                final effectiveVisible = !hiddenInPlayer && _isVisible;
                return MouseRegion(
                  opaque: false,
                  onEnter: (_) {
                    if (!_isVisible) setState(() => _isVisible = true);
                  },
                  child: RepaintBoundary(
                    child: AnimatedSlide(
                      offset: effectiveVisible
                          ? Offset.zero
                          : const Offset(0, -1.15),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: AnimatedOpacity(
                        opacity: effectiveVisible ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        child: IgnorePointer(
                          ignoring: !effectiveVisible,
                          child: child,
                        ),
                      ),
                    ),
                  ),
                );
              },
              child: const _CleanHeaderBar(),
            ),
          ),
        ],
      ),
    );
  }
}

class _CleanHeaderBar extends StatefulWidget {
  const _CleanHeaderBar();

  @override
  State<_CleanHeaderBar> createState() => _CleanHeaderBarState();
}

class _CleanHeaderBarState extends State<_CleanHeaderBar> {
  bool _lightsHovered = false;

  Future<void> _toggleMaximize() async {
    final maximized = await windowManager.isMaximized();
    if (maximized) {
      await windowManager.unmaximize();
    } else {
      await windowManager.maximize();
    }
    AzyxTitleBar.isMaximized.value = await windowManager.isMaximized();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          color: cs.surfaceContainer.withValues(alpha: isDark ? 0.58 : 0.78),
          border: Border(
            bottom: BorderSide(
              color: cs.onSurface.withValues(alpha: 0.10),
              width: 0.7,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.asset(
                  'assets/images/icon.jpg',
                  width: 20,
                  height: 20,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Azyx',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface.withValues(alpha: 0.90),
                  letterSpacing: 0.2,
                ),
              ),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onPanStart: (_) => windowManager.startDragging(),
                  onDoubleTap: _toggleMaximize,
                  child: const SizedBox.expand(),
                ),
              ),
              MouseRegion(
                onEnter: (_) => setState(() => _lightsHovered = true),
                onExit: (_) => setState(() => _lightsHovered = false),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TrafficLightDot(
                      color: const Color(0xFFFFBD2E),
                      icon: Icons.remove_rounded,
                      showIcon: _lightsHovered,
                      onTap: () => windowManager.minimize(),
                    ),
                    const SizedBox(width: 7),
                    _TrafficLightDot(
                      color: const Color(0xFF27C93F),
                      icon: Icons.open_in_full_rounded,
                      showIcon: _lightsHovered,
                      onTap: _toggleMaximize,
                    ),
                    const SizedBox(width: 7),
                    _TrafficLightDot(
                      color: const Color(0xFFFF5F56),
                      icon: Icons.close_rounded,
                      showIcon: _lightsHovered,
                      onTap: () => windowManager.close(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrafficLightDot extends StatelessWidget {
  final Color color;
  final IconData icon;
  final bool showIcon;
  final VoidCallback onTap;

  const _TrafficLightDot({
    required this.color,
    required this.icon,
    required this.showIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: showIcon
              ? Icon(
                  icon,
                  size: 8.5,
                  color: Colors.black.withValues(alpha: 0.72),
                )
              : null,
        ),
      ),
    );
  }
}
