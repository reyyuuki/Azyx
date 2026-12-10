import 'dart:async';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:azyx/utils/logger.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class SettingsLogs extends StatefulWidget {
  const SettingsLogs({super.key});

  @override
  State<SettingsLogs> createState() => _SettingsLogsState();
}

class _SettingsLogsState extends State<SettingsLogs> {
  final List<AzyxLogEntry> _logs = [];
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final Set<int> _expandedIds = <int>{};

  StreamSubscription<AzyxLogEntry>? _logSub;
  StreamSubscription<void>? _clearSub;
  AzyxLogLevel? _selectedLevel;
  String _searchQuery = '';
  bool _isEnabled = AzyxLogger.isEnabled;
  bool _autoScroll = true;
  String _resolvedDir = '';

  @override
  void initState() {
    super.initState();
    _logs.addAll(AzyxLogger.recentLogs);
    _loadDir();
    _logSub = AzyxLogger.liveStream.listen((entry) {
      if (!mounted) return;
      setState(() => _logs.add(entry));
      if (_autoScroll) _scrollToBottom();
    });
    _clearSub = AzyxLogger.onClear.listen((_) {
      if (!mounted) return;
      setState(() {
        _logs.clear();
        _expandedIds.clear();
      });
    });
  }

  Future<void> _loadDir() async {
    final dir = await AzyxLogger.getResolvedLogDirectory();
    if (mounted) setState(() => _resolvedDir = dir);
  }

  @override
  void dispose() {
    _logSub?.cancel();
    _clearSub?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  List<AzyxLogEntry> get _filteredLogs {
    return _logs.where((entry) {
      if (_selectedLevel != null && entry.level != _selectedLevel) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        return entry.message.toLowerCase().contains(q) ||
            entry.tag.toLowerCase().contains(q) ||
            (entry.error?.toString().toLowerCase().contains(q) ?? false);
      }
      return true;
    }).toList();
  }

  Color _levelColor(AzyxLogLevel level, ColorScheme cs) => switch (level) {
        AzyxLogLevel.debug => cs.onSurfaceVariant,
        AzyxLogLevel.info => cs.primary,
        AzyxLogLevel.warning => Colors.amber,
        AzyxLogLevel.error => cs.error,
      };

  Future<void> _pickDirectory() async {
    final picked = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Select Log Directory',
    );
    if (picked == null || picked.trim().isEmpty) return;
    await AzyxLogger.setCustomDirectory(picked);
    await _loadDir();
    azyxSnackBar('Log directory updated');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final topInset = AzyxTitleBar.isDesktop ? 42.0 : 0.0;
    final visible = _filteredLogs;

    return Scaffold(
      backgroundColor: cs.surface,
      body: AzyXGradientContainer(
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.only(top: topInset),
            child: Column(
              children: [
                _buildHeader(cs),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildConfigCard(cs),
                ),
                const SizedBox(height: 12),
                _buildFilterStrip(cs),
                const SizedBox(height: 10),
                Expanded(child: _buildConsole(cs, visible)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          _ActionPill(
            icon: Broken.arrow_left_2,
            tooltip: 'Back',
            onTap: () => Get.back(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DIAGNOSTICS',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: cs.primary,
                  ),
                ),
                Text(
                  'Logs & Diagnostics',
                  style: TextStyle(
                    fontFamily: 'Poppins-Bold',
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
          _ActionPill(
            icon: Icons.copy_rounded,
            tooltip: 'Copy all logs',
            onTap: AzyxLogger.copyAllLogs,
          ),
          const SizedBox(width: 8),
          _ActionPill(
            icon: Icons.ios_share_rounded,
            tooltip: 'Export / Share logs',
            isAccent: true,
            onTap: AzyxLogger.exportLogs,
          ),
          const SizedBox(width: 8),
          _ActionPill(
            icon: Broken.trash,
            tooltip: 'Clear logs',
            onTap: AzyxLogger.clearLogs,
          ),
        ],
      ),
    );
  }

  Widget _buildConfigCard(ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.18),
          width: 0.85,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.receipt_long_rounded,
                  size: 19,
                  color: cs.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enable App Logger',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                    Text(
                      'Capture app events & write rotating log files (off by default)',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: _isEnabled,
                activeTrackColor: cs.primary,
                onChanged: (val) async {
                  HapticFeedback.lightImpact();
                  await AzyxLogger.setEnabled(val);
                  if (mounted) {
                    setState(() {
                      _isEnabled = AzyxLogger.isEnabled;
                      _logs
                        ..clear()
                        ..addAll(AzyxLogger.recentLogs);
                    });
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: _pickDirectory,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: cs.surface.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.14),
                  width: 0.7,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.folder_outlined,
                    size: 16,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _resolvedDir.isNotEmpty
                          ? _resolvedDir
                          : 'Default log folder',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Change',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterStrip(ColorScheme cs) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            height: 42,
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.34),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.18),
                width: 0.8,
              ),
            ),
            child: Row(
              children: [
                const SizedBox(width: 12),
                Icon(Broken.search_normal, size: 16, color: cs.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    style: TextStyle(fontSize: 13, color: cs.onSurface),
                    decoration: InputDecoration(
                      hintText: 'Filter logs...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: cs.onSurfaceVariant.withValues(alpha: 0.6),
                      ),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                if (_searchQuery.isNotEmpty)
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: cs.onSurfaceVariant,
                    ),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  ),
                IconButton(
                  tooltip: _autoScroll ? 'Auto-scroll on' : 'Auto-scroll off',
                  icon: Icon(
                    Icons.vertical_align_bottom_rounded,
                    size: 18,
                    color: _autoScroll ? cs.primary : cs.onSurfaceVariant,
                  ),
                  onPressed: () => setState(() => _autoScroll = !_autoScroll),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 32,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _LevelChip(
                label: 'All (${_logs.length})',
                isSelected: _selectedLevel == null,
                onTap: () => setState(() => _selectedLevel = null),
              ),
              const SizedBox(width: 6),
              ...AzyxLogLevel.values.map((lvl) {
                final name = lvl.name[0].toUpperCase() + lvl.name.substring(1);
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _LevelChip(
                    label: name,
                    isSelected: _selectedLevel == lvl,
                    onTap: () => setState(() => _selectedLevel = lvl),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildConsole(ColorScheme cs, List<AzyxLogEntry> visible) {
    if (visible.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.terminal_rounded,
                size: 40,
                color: cs.primary.withValues(alpha: 0.7),
              ),
              const SizedBox(height: 12),
              Text(
                _isEnabled ? 'No logs recorded yet' : 'Logger is turned off',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _isEnabled
                    ? 'App events and errors will appear here automatically.'
                    : 'Enable the toggle above to start capturing & sharing logs.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: visible.length,
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final entry = visible[index];
        final isExpanded = _expandedIds.contains(entry.sequenceId);
        final color = _levelColor(entry.level, cs);
        return InkWell(
          onTap: () {
            setState(() {
              if (isExpanded) {
                _expandedIds.remove(entry.sequenceId);
              } else {
                _expandedIds.add(entry.sequenceId);
              }
            });
          },
          onLongPress: () {
            Clipboard.setData(ClipboardData(text: entry.toFormattedString()));
            azyxSnackBar('Log entry copied');
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: color.withValues(alpha: 0.24),
                width: 0.7,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        entry.levelPrefix,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      entry.tag,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      entry.formattedTimestamp,
                      style: TextStyle(
                        fontSize: 10,
                        color: cs.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  entry.message,
                  maxLines: isExpanded ? null : 3,
                  overflow: isExpanded ? null : TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurface,
                    height: 1.35,
                  ),
                ),
                if (isExpanded &&
                    (entry.error != null || entry.stackTrace != null)) ...[
                  const SizedBox(height: 6),
                  Text(
                    [
                      if (entry.error != null) 'Error: ${entry.error}',
                      if (entry.stackTrace != null) '${entry.stackTrace}',
                    ].join('\n'),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: cs.error,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ActionPill extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool isAccent;

  const _ActionPill({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isAccent = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: isAccent
                ? cs.primary.withValues(alpha: 0.16)
                : cs.surfaceContainerHighest.withValues(alpha: 0.36),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isAccent
                  ? cs.primary.withValues(alpha: 0.5)
                  : cs.outlineVariant.withValues(alpha: 0.18),
              width: 0.85,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 18,
            color: isAccent ? cs.primary : cs.onSurface,
          ),
        ),
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _LevelChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? cs.primary.withValues(alpha: 0.16)
              : cs.surfaceContainerHighest.withValues(alpha: 0.32),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? cs.primary.withValues(alpha: 0.55)
                : cs.outlineVariant.withValues(alpha: 0.15),
            width: isSelected ? 1.0 : 0.75,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? cs.primary : cs.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
