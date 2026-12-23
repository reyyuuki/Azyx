import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:azyx/Controllers/ui_setting_controller.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_bottom_sheet.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_expressive_tile.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/utils/utils.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:get/get.dart';
import "package:http/http.dart" as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

class _ReleaseAsset {
  final String name;
  final String downloadUrl;
  final int sizeBytes;

  const _ReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.sizeBytes,
  });
}

class UpdateNotifier extends GetxController {
  @override
  void onInit() {
    super.onInit();
  }

  String fileName = '';
  String downloadLink = '';

  static Future<void> downloadFile() async {
    if (await Permission.storage.request().isGranted) {
      final directory = await getExternalStorageDirectory();
      Utils.log('permission success: ${directory.toString()}');
    } else {
      Utils.log('no permission');
    }
  }

  static bool _isNewerVersion(String latest, String current) {
    final cleanLatest = latest
        .replaceFirst(RegExp(r'^[vV]'), '')
        .split('-')
        .first;
    final cleanCurrent = current
        .replaceFirst(RegExp(r'^[vV]'), '')
        .split('-')
        .first;
    final latestParts = cleanLatest
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final currentParts = cleanCurrent
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final len = latestParts.length > currentParts.length
        ? latestParts.length
        : currentParts.length;
    for (int i = 0; i < len; i++) {
      final l = i < latestParts.length ? latestParts[i] : 0;
      final c = i < currentParts.length ? currentParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    final latestIsPre = latest.contains('-');
    final currentIsPre = current.contains('-');
    if (!latestIsPre && currentIsPre) return true;
    return false;
  }

  static _ReleaseAsset? _pickAssetForPlatform(dynamic assetsRaw) {
    if (assetsRaw is! List) return null;
    final assets = <_ReleaseAsset>[];
    for (final raw in assetsRaw) {
      if (raw is Map<String, dynamic>) {
        final name = raw['name']?.toString() ?? '';
        final url = raw['browser_download_url']?.toString() ?? '';
        final size = (raw['size'] as num?)?.toInt() ?? 0;
        if (name.isNotEmpty && url.isNotEmpty) {
          assets.add(
            _ReleaseAsset(name: name, downloadUrl: url, sizeBytes: size),
          );
        }
      }
    }
    if (assets.isEmpty) return null;

    _ReleaseAsset? findFirst(List<String> extensions) {
      for (final ext in extensions) {
        for (final asset in assets) {
          if (asset.name.toLowerCase().endsWith(ext)) {
            return asset;
          }
        }
      }
      return null;
    }

    if (Platform.isAndroid) {
      for (final asset in assets) {
        final lower = asset.name.toLowerCase();
        if (lower.endsWith('.apk') && lower.contains('arm64')) {
          return asset;
        }
      }
      for (final asset in assets) {
        final lower = asset.name.toLowerCase();
        if (lower.endsWith('.apk') && lower.contains('universal')) {
          return asset;
        }
      }
      return findFirst(['.apk']);
    }
    if (Platform.isWindows) {
      return findFirst(['.exe', '.msix', '.zip']);
    }
    if (Platform.isLinux) {
      return findFirst(['.appimage', '.deb', '.tar.gz']);
    }
    if (Platform.isMacOS) {
      return findFirst(['.dmg', '.zip']);
    }
    return assets.first;
  }

  static Future<void> checkUpdate({
    bool showFeedback = false,
    bool forceShow = false,
  }) async {
    const url = "https://api.github.com/repos/reyyuuki/AzyX/releases/latest";
    try {
      if (showFeedback) {
        azyxSnackBar("Checking for updates...");
      }
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final latestVersion = data['tag_name'].toString().replaceFirst("v", "");
        final changelog = data['body'] ?? '';
        final releaseTitle = data['name'] ?? '';
        final htmlUrl =
            data['html_url']?.toString() ??
            'https://github.com/reyyuuki/AzyX/releases/latest';
        final asset = _pickAssetForPlatform(data['assets']);
        final packageInfo = await PackageInfo.fromPlatform();
        final currentVersion = packageInfo.version;
        Utils.log("$latestVersion == $currentVersion");
        if (forceShow || _isNewerVersion(latestVersion, currentVersion)) {
          if (Get.context != null) {
            _showUpdateBottomSheet(
              Get.context!,
              changelog,
              releaseTitle,
              currentVersion: currentVersion,
              latestVersion: latestVersion,
              releaseUrl: htmlUrl,
              asset: asset,
            );
          }
        } else {
          Utils.log("You are on latest update");
          if (showFeedback) {
            azyxSnackBar("You are on the latest version ($currentVersion)");
          }
        }
      } else {
        if (showFeedback) {
          azyxSnackBar("Failed to check for updates");
        }
      }
    } catch (e) {
      Utils.log("error when checking update: $e");
      if (showFeedback) {
        azyxSnackBar("Error checking for updates");
      }
    }
  }

  static Future<void> autoCheckUpdate(BuildContext? context) async {
    const url = "https://api.github.com/repos/reyyuuki/AzyX/releases/latest";
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final latestVersion = data['tag_name'].toString().replaceFirst("v", "");
        final changelog = data['body']?.toString() ?? '';
        final releaseTitle = data['name']?.toString() ?? 'Update Available';
        final htmlUrl =
            data['html_url']?.toString() ??
            'https://github.com/reyyuuki/AzyX/releases/latest';
        final asset = _pickAssetForPlatform(data['assets']);
        final packageInfo = await PackageInfo.fromPlatform();
        final currentVersion = packageInfo.version;
        Utils.log("$latestVersion == $currentVersion");
        if (_isNewerVersion(latestVersion, currentVersion)) {
          final targetContext = context ?? Get.context;
          if (targetContext != null && targetContext.mounted) {
            _showUpdateBottomSheet(
              targetContext,
              changelog,
              releaseTitle,
              currentVersion: currentVersion,
              latestVersion: latestVersion,
              releaseUrl: htmlUrl,
              asset: asset,
            );
          }
        }
      }
    } catch (e) {
      Utils.log("error when checking update: $e");
    }
  }

  static void _showUpdateBottomSheet(
    BuildContext context,
    String changelog,
    String name, {
    String? currentVersion,
    String? latestVersion,
    String releaseUrl = 'https://github.com/reyyuuki/AzyX/releases/latest',
    _ReleaseAsset? asset,
    bool isPreview = false,
  }) {
    AzyxBottomSheet.show(
      context,
      maxHeightFactor: 0.78,
      maxWidth: 520,
      child: _UpdateSheetContent(
        changelog: changelog,
        name: name,
        currentVersion: currentVersion,
        latestVersion: latestVersion,
        releaseUrl: releaseUrl,
        asset: asset,
        isPreview: isPreview,
      ),
    );
  }
}

enum _DownloadPhase { idle, downloading, completed, failed }

class _UpdateSheetContent extends StatefulWidget {
  final String changelog;
  final String name;
  final String? currentVersion;
  final String? latestVersion;
  final String releaseUrl;
  final _ReleaseAsset? asset;
  final bool isPreview;

  const _UpdateSheetContent({
    required this.changelog,
    required this.name,
    this.currentVersion,
    this.latestVersion,
    required this.releaseUrl,
    this.asset,
    required this.isPreview,
  });

  @override
  State<_UpdateSheetContent> createState() => _UpdateSheetContentState();
}

class _UpdateSheetContentState extends State<_UpdateSheetContent> {
  _DownloadPhase _phase = _DownloadPhase.idle;
  double _progress = 0.0;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _downloadedPath;
  String? _errorMessage;
  CancelToken? _cancelToken;
  Timer? _previewTimer;

  @override
  void dispose() {
    _previewTimer?.cancel();
    _cancelToken?.cancel();
    super.dispose();
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const mb = 1024 * 1024;
    if (bytes >= mb) {
      return '${(bytes / mb).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }

  Future<void> _startUpdate() async {
    if (widget.isPreview) {
      _startPreviewDownload();
      return;
    }

    final asset = widget.asset;
    if (asset == null || asset.downloadUrl.isEmpty) {
      await launchUrl(Uri.parse(widget.releaseUrl));
      return;
    }

    setState(() {
      _phase = _DownloadPhase.downloading;
      _progress = 0.0;
      _receivedBytes = 0;
      _totalBytes = asset.sizeBytes;
      _errorMessage = null;
    });

    try {
      final dir = await getTemporaryDirectory();
      final savePath = '${dir.path}${Platform.pathSeparator}${asset.name}';
      _cancelToken = CancelToken();

      await Dio().download(
        asset.downloadUrl,
        savePath,
        cancelToken: _cancelToken,
        onReceiveProgress: (received, total) {
          if (!mounted) return;
          final effectiveTotal = total > 0 ? total : asset.sizeBytes;
          setState(() {
            _receivedBytes = received;
            _totalBytes = effectiveTotal;
            _progress = effectiveTotal > 0
                ? (received / effectiveTotal).clamp(0.0, 1.0)
                : 0.0;
          });
        },
      );

      if (!mounted) return;
      setState(() {
        _phase = _DownloadPhase.completed;
        _progress = 1.0;
        _downloadedPath = savePath;
      });
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        if (!mounted) return;
        setState(() {
          _phase = _DownloadPhase.idle;
          _progress = 0.0;
          _receivedBytes = 0;
        });
        return;
      }
      if (!mounted) return;
      setState(() {
        _phase = _DownloadPhase.failed;
        _errorMessage =
            'Download failed. You can open the release page instead.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _phase = _DownloadPhase.failed;
        _errorMessage =
            'Download failed. You can open the release page instead.';
      });
    }
  }

  void _startPreviewDownload() {
    _previewTimer?.cancel();
    final total = widget.asset?.sizeBytes ?? 44879052;
    setState(() {
      _phase = _DownloadPhase.downloading;
      _progress = 0.0;
      _receivedBytes = 0;
      _totalBytes = total;
      _errorMessage = null;
    });

    _previewTimer = Timer.periodic(const Duration(milliseconds: 60), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final next = (_progress + 0.025).clamp(0.0, 1.0);
      setState(() {
        _progress = next;
        _receivedBytes = (total * next).round();
        if (next >= 1.0) {
          _phase = _DownloadPhase.completed;
          timer.cancel();
        }
      });
    });
  }

  void _cancelDownload() {
    if (widget.isPreview) {
      _previewTimer?.cancel();
      setState(() {
        _phase = _DownloadPhase.idle;
        _progress = 0.0;
        _receivedBytes = 0;
      });
      return;
    }
    _cancelToken?.cancel();
  }

  Future<void> _installUpdate() async {
    if (widget.isPreview) {
      azyxSnackBar('Test mode: installer skipped');
      if (mounted) Navigator.pop(context);
      return;
    }

    final path = _downloadedPath;
    if (path == null) {
      await launchUrl(Uri.parse(widget.releaseUrl));
      return;
    }

    try {
      if (Platform.isAndroid) {
        final status = await Permission.requestInstallPackages.status;
        if (!status.isGranted) {
          final requested = await Permission.requestInstallPackages.request();
          if (!requested.isGranted) {
            azyxSnackBar('Allow "Install unknown apps" permission to update');
            return;
          }
        }
        const channel = MethodChannel('com.azyx.app/installer');
        await channel.invokeMethod<bool>('installApk', {'path': path});
      } else if (Platform.isWindows) {
        await Process.start(path, [], mode: ProcessStartMode.detached);
      } else if (Platform.isLinux) {
        await Process.run('chmod', ['+x', path]);
        await Process.start('xdg-open', [
          path,
        ], mode: ProcessStartMode.detached);
      } else if (Platform.isMacOS) {
        await Process.start('open', [path], mode: ProcessStartMode.detached);
      } else {
        await launchUrl(Uri.file(path), mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      Utils.log('Install update error: $e');
      azyxSnackBar('Unable to start installer');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rMult = Get.isRegistered<UiSettingController>()
        ? uiSettingController.radiusMultiplier
        : 1.0;
    final cardRadius = (16.0 * rMult).clamp(8.0, 22.0);
    final buttonRadius = (14.0 * rMult).clamp(8.0, 20.0);
    final versionTag = widget.latestVersion?.isNotEmpty == true
        ? 'v${widget.latestVersion}'
        : (widget.name.isNotEmpty ? widget.name : 'New Release');
    final lowerVersion = '$versionTag ${widget.name}'.toLowerCase();
    final channelLabel = lowerVersion.contains('alpha')
        ? 'Alpha'
        : lowerVersion.contains('beta')
        ? 'Beta'
        : lowerVersion.contains('rc')
        ? 'RC'
        : 'Stable';
    final releaseSubtitle = widget.name.isNotEmpty && widget.name != versionTag
        ? '${widget.name} · $channelLabel Release'
        : '$channelLabel Release';
    final cleanChangelog = widget.changelog.trim().isNotEmpty
        ? widget.changelog.trim()
        : 'Performance improvements and bug fixes.';
    final assetSizeLabel = widget.asset != null && widget.asset!.sizeBytes > 0
        ? _formatBytes(widget.asset!.sizeBytes)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AzyxExpressiveGroup(
          children: [
            AzyxExpressiveTile(
              isFirst: true,
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset('assets/images/icon.jpg', fit: BoxFit.cover),
              ),
              titleWidget: Row(
                children: [
                  Flexible(
                    child: Text(
                      'AzyX $versionTag',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: (channelLabel == 'Stable'
                              ? cs.primary
                              : cs.tertiary)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      channelLabel.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: channelLabel == 'Stable'
                            ? cs.primary
                            : cs.tertiary,
                      ),
                    ),
                  ),
                ],
              ),
              subtitle: releaseSubtitle,
              trailing: IconButton(
                tooltip: 'Open on GitHub',
                onPressed: () => launchUrl(Uri.parse(widget.releaseUrl)),
                icon: Icon(
                  Icons.open_in_new_rounded,
                  size: 18,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
            AzyxExpressiveTile(
              isLast: true,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  if (widget.currentVersion != null &&
                      widget.currentVersion!.isNotEmpty) ...[
                    Text(
                      'v${widget.currentVersion}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: cs.primary,
                      ),
                    ),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      versionTag,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: cs.primary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (widget.asset != null)
                    Flexible(
                      child: Text(
                        assetSizeLabel != null
                            ? '${widget.asset!.name} · $assetSizeLabel'
                            : widget.asset!.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Flexible(
          child: Container(
            decoration: BoxDecoration(
              color: cs.surfaceContainer,
              borderRadius: BorderRadius.circular(cardRadius),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                  child: Row(
                    children: [
                      Text(
                        'Changelog',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                      const Spacer(),
                      if (widget.isPreview)
                        Text(
                          'Preview',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: cs.primary,
                          ),
                        ),
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  thickness: 0.6,
                  color: cs.outlineVariant.withValues(alpha: 0.14),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(14),
                    child: MarkdownBody(
                      data: cleanChangelog,
                      styleSheet: MarkdownStyleSheet(
                        p: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: cs.onSurfaceVariant,
                        ),
                        strong: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
                        ),
                        h1: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
                        ),
                        h2: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: cs.primary,
                        ),
                        h3: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                        code: TextStyle(
                          fontSize: 12,
                          color: cs.primary,
                          backgroundColor: cs.surfaceContainerHigh,
                        ),
                        horizontalRuleDecoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: cs.outlineVariant.withValues(alpha: 0.2),
                            ),
                          ),
                        ),
                        listBullet: TextStyle(color: cs.primary, fontSize: 13),
                        listIndent: 14,
                        blockSpacing: 10,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: _phase == _DownloadPhase.idle
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainer,
                      borderRadius: BorderRadius.circular(cardRadius),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _phase == _DownloadPhase.completed
                                  ? Icons.check_circle_rounded
                                  : (_phase == _DownloadPhase.failed
                                        ? Icons.error_outline_rounded
                                        : Icons.downloading_rounded),
                              size: 18,
                              color: _phase == _DownloadPhase.failed
                                  ? cs.error
                                  : cs.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _phase == _DownloadPhase.completed
                                    ? (widget.isPreview
                                          ? 'Downloaded (Test Mode — install skipped)'
                                          : 'Ready to install')
                                    : (_phase == _DownloadPhase.failed
                                          ? (_errorMessage ?? 'Download failed')
                                          : 'Downloading update...'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: _phase == _DownloadPhase.failed
                                      ? cs.error
                                      : cs.onSurface,
                                ),
                              ),
                            ),
                            if (_phase != _DownloadPhase.failed)
                              Text(
                                '${(_progress * 100).round()}%',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: cs.primary,
                                ),
                              ),
                          ],
                        ),
                        if (_phase != _DownloadPhase.failed) ...[
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: _totalBytes > 0 ? _progress : null,
                              minHeight: 6,
                              backgroundColor: cs.onSurface.withValues(
                                alpha: 0.1,
                              ),
                              valueColor: AlwaysStoppedAnimation(cs.primary),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _totalBytes > 0
                                ? '${_formatBytes(_receivedBytes)} / ${_formatBytes(_totalBytes)}'
                                : _formatBytes(_receivedBytes),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 14),
        _buildActionRow(cs, buttonRadius),
      ],
    );
  }

  Widget _buildActionRow(ColorScheme cs, double buttonRadius) {
    if (_phase == _DownloadPhase.downloading) {
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: cs.onSurfaceVariant,
          side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.28)),
          minimumSize: const Size.fromHeight(46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
        ),
        onPressed: _cancelDownload,
        child: const Text(
          'Cancel Download',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
      );
    }

    if (_phase == _DownloadPhase.completed) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: cs.onSurfaceVariant,
                side: BorderSide(
                  color: cs.outlineVariant.withValues(alpha: 0.28),
                ),
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(buttonRadius),
                ),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Close',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(buttonRadius),
                ),
              ),
              onPressed: _installUpdate,
              icon: Icon(
                widget.isPreview
                    ? Icons.check_rounded
                    : Icons.install_desktop_rounded,
                size: 18,
              ),
              label: Text(
                widget.isPreview ? 'Done' : 'Install Update',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: cs.onSurfaceVariant,
              side: BorderSide(
                color: cs.outlineVariant.withValues(alpha: 0.28),
              ),
              minimumSize: const Size.fromHeight(46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(buttonRadius),
              ),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Later',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: cs.primary,
              foregroundColor: cs.onPrimary,
              minimumSize: const Size.fromHeight(46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(buttonRadius),
              ),
            ),
            onPressed: _startUpdate,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(
              _phase == _DownloadPhase.failed ? 'Retry' : 'Download Update',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
