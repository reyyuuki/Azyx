import 'dart:convert';
import 'package:azyx/Widgets/AzyXWidgets/azyx_bottom_sheet.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:get/get_navigation/get_navigation.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:get/utils.dart';
import "package:http/http.dart" as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdateNotifier extends GetxController {
  @override
  void onInit() {
    super.onInit();
    // checkUpdate();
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
    return false;
  }

  static Future<void> checkUpdate({bool showFeedback = false}) async {
    const url = "https://api.github.com/repos/reyyuuki/AzyX/releases/latest";
    try {
      if (showFeedback) {
        azyxSnackBar("Checking for updates...");
      }
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        String latestVersion = data['tag_name'].toString().replaceFirst(
          "v",
          "",
        );
        String changelog = data['body'] ?? '';
        String releaseTitle = data['name'] ?? '';
        PackageInfo packageInfo = await PackageInfo.fromPlatform();
        String currentVersion = packageInfo.version;
        Utils.log("$latestVersion == $currentVersion");
        if (_isNewerVersion(latestVersion, currentVersion)) {
          if (Get.context != null) {
            _showUpdateBottomSheet(Get.context!, changelog, releaseTitle);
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
        String latestVersion = data['tag_name'].toString().replaceFirst(
          "v",
          "",
        );
        String changelog = data['body']?.toString() ?? '';
        String releaseTitle = data['name']?.toString() ?? 'Update Available';
        PackageInfo packageInfo = await PackageInfo.fromPlatform();
        String currentVersion = packageInfo.version;
        Utils.log("$latestVersion == $currentVersion");
        if (_isNewerVersion(latestVersion, currentVersion)) {
          final targetContext = context ?? Get.context;
          if (targetContext != null && targetContext.mounted) {
            _showUpdateBottomSheet(targetContext, changelog, releaseTitle);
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
    String name,
  ) {
    final cs = Theme.of(context).colorScheme;
    final versionLabel = name.isNotEmpty ? name : 'New Release';
    final cleanChangelog = changelog.trim().isNotEmpty
        ? changelog.trim()
        : 'Performance improvements and bug fixes.';

    AzyxBottomSheet.show(
      context,
      maxHeightFactor: 0.7,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: Image.asset(
                  'assets/images/icon.jpg',
                  width: 38,
                  height: 38,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Update Available',
                      style: TextStyle(
                        fontFamily: 'Poppins-Bold',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'A new version of AzyX is ready',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: cs.primary.withValues(alpha: 0.32),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  versionLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: cs.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Flexible(
            child: Container(
              decoration: BoxDecoration(
                color: cs.surface.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.14),
                  width: 0.8,
                ),
              ),
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, Colors.white, Colors.transparent],
                  stops: [0.0, 0.9, 1.0],
                ).createShader(bounds),
                blendMode: BlendMode.dstIn,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 22),
                  child: MarkdownBody(
                    data: cleanChangelog,
                    styleSheet: MarkdownStyleSheet(
                      p: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: cs.onSurfaceVariant,
                      ),
                      h1: TextStyle(
                        fontFamily: 'Poppins-Bold',
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                      h2: TextStyle(
                        fontFamily: 'Poppins-Bold',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                      h3: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                      listBullet: TextStyle(color: cs.primary, fontSize: 13),
                      listIndent: 14,
                      blockSpacing: 10,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: cs.onSurfaceVariant,
                    side: BorderSide(
                      color: cs.outlineVariant.withValues(alpha: 0.28),
                      width: 0.9,
                    ),
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Later',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                    elevation: 0,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    launchUrl(
                      Uri.parse(
                        'https://github.com/reyyuuki/AzyX/releases/latest',
                      ),
                    );
                  },
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text(
                    'Update Now',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
