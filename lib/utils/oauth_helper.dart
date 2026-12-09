import 'dart:io';
import 'package:azyx/Widgets/AzyXWidgets/azyx_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:url_launcher/url_launcher_string.dart';

enum OauthBrowserMode { inApp, external }

class OauthHelper {
  static Future<String?> authenticateInApp({
    required BuildContext context,
    required String url,
    required String callbackUrlScheme,
  }) async {
    try {
      final result = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (context) => OauthWebViewPage(
            url: url,
            callbackUrlScheme: callbackUrlScheme,
          ),
          fullscreenDialog: true,
        ),
      );
      if (result != null && result.isNotEmpty) {
        return result;
      }
    } catch (e) {
      debugPrint('WebView login error: $e');
    }
    return null;
  }

  static Future<String?> authenticateExternal({
    required String url,
    required String callbackUrlScheme,
  }) async {
    try {
      final result = await FlutterWebAuth2.authenticate(
        url: url,
        callbackUrlScheme: callbackUrlScheme,
      );
      if (result.isNotEmpty) {
        return result;
      }
    } catch (e) {
      debugPrint('FlutterWebAuth2 error: $e');
    }

    try {
      await launchUrlString(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('launchUrlString error: $e');
    }
    return null;
  }

  static Future<String?> authenticate({
    required BuildContext context,
    required String url,
    required String callbackUrlScheme,
    bool forceWebAuth = false,
    OauthBrowserMode? mode,
  }) async {
    final resolvedMode =
        mode ??
        ((!forceWebAuth && (Platform.isAndroid || Platform.isIOS))
            ? OauthBrowserMode.inApp
            : OauthBrowserMode.external);

    if (resolvedMode == OauthBrowserMode.inApp) {
      return authenticateInApp(
        context: context,
        url: url,
        callbackUrlScheme: callbackUrlScheme,
      );
    }
    return authenticateExternal(
      url: url,
      callbackUrlScheme: callbackUrlScheme,
    );
  }

  static Future<String?> chooseBrowserAndAuthenticate({
    required BuildContext context,
    required String url,
    required String callbackUrlScheme,
    required String serviceName,
  }) async {
    final cs = Theme.of(context).colorScheme;
    final mode = await AzyxBottomSheet.show<OauthBrowserMode>(
      context,
      maxWidth: 440,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
      child: Builder(
        builder: (sheetCtx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Login to $serviceName',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            _OauthModeTile(
              icon: Icons.web_rounded,
              title: 'In-App Browser',
              subtitle: 'Auto-closes as soon as login completes',
              onTap: () => Navigator.of(sheetCtx).pop(OauthBrowserMode.inApp),
            ),
            const SizedBox(height: 10),
            _OauthModeTile(
              icon: Icons.open_in_browser_rounded,
              title: 'External Browser',
              subtitle: 'Open in your default system browser',
              onTap: () =>
                  Navigator.of(sheetCtx).pop(OauthBrowserMode.external),
            ),
          ],
        ),
      ),
    );
    if (mode == null || !context.mounted) return null;
    return authenticate(
      context: context,
      url: url,
      callbackUrlScheme: callbackUrlScheme,
      mode: mode,
    );
  }
}

class _OauthModeTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _OauthModeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: cs.outlineVariant.withValues(alpha: 0.2),
              width: 0.8,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: cs.primary, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: cs.onSurfaceVariant,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OauthWebViewPage extends StatefulWidget {
  final String url;
  final String callbackUrlScheme;

  const OauthWebViewPage({
    super.key,
    required this.url,
    required this.callbackUrlScheme,
  });

  @override
  State<OauthWebViewPage> createState() => _OauthWebViewPageState();
}

class _OauthWebViewPageState extends State<OauthWebViewPage> {
  bool _finished = false;

  void _completeWithUrl(String urlString) {
    if (_finished || !mounted) return;
    _finished = true;
    Navigator.of(context).pop(urlString);
  }

  bool _isAuthResultUrl(String urlString) {
    return urlString.startsWith('${widget.callbackUrlScheme}://') ||
        urlString.contains('code=') ||
        urlString.contains('access_token=');
  }

  void _checkUrl(WebUri? url) {
    if (url == null || _finished) return;
    final urlString = url.toString();
    if (_isAuthResultUrl(urlString)) {
      _completeWithUrl(urlString);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWindows = Platform.isWindows;
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(
          kToolbarHeight + (isWindows ? 40.0 : 0.0),
        ),
        child: Padding(
          padding: EdgeInsets.only(top: isWindows ? 40.0 : 0.0),
          child: AppBar(
            title: const Text('Sign In'),
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      ),
      body: InAppWebView(
        initialUrlRequest: URLRequest(url: WebUri(widget.url)),
        initialSettings: InAppWebViewSettings(
          javaScriptEnabled: true,
          domStorageEnabled: true,
          databaseEnabled: true,
          useShouldOverrideUrlLoading: true,
          transparentBackground: false,
          supportZoom: false,
          userAgent: Platform.isWindows || Platform.isLinux || Platform.isMacOS
              ? "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
              : null,
        ),
        onLoadStart: (controller, url) => _checkUrl(url),
        onPageCommitVisible: (controller, url) => _checkUrl(url),
        onLoadStop: (controller, url) => _checkUrl(url),
        onUpdateVisitedHistory: (controller, url, isReload) => _checkUrl(url),
        onReceivedHttpError: (controller, request, errorResponse) {
          _checkUrl(request.url);
        },
        onReceivedError: (controller, request, error) {
          final url = request.url;
          _checkUrl(url);
          controller.getUrl().then((u) => _checkUrl(u));
          final text = '${url.toString()} ${error.description}';
          if (text.contains('code=') ||
              text.contains('access_token=') ||
              text.contains('${widget.callbackUrlScheme}://')) {
            final pattern =
                r'(' +
                widget.callbackUrlScheme +
                r'://[^\s"\x27<>]+|https?://[^\s"\x27<>]+[?&](?:code|access_token)=[^\s"\x27<>]+)';
            final match = RegExp(pattern).firstMatch(text);
            if (match != null) {
              _completeWithUrl(match.group(0)!);
            }
          }
        },
        shouldOverrideUrlLoading: (controller, navigationAction) async {
          final url = navigationAction.request.url;
          if (url != null) {
            final urlString = url.toString();
            if (_isAuthResultUrl(urlString)) {
              _completeWithUrl(urlString);
              return NavigationActionPolicy.CANCEL;
            }
          }
          return NavigationActionPolicy.ALLOW;
        },
      ),
    );
  }
}
