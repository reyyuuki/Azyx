import 'dart:async';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:flutter/material.dart';
import 'package:webview_all/webview_all.dart';

class DiscordLoginPage extends StatefulWidget {
  final Function(String) onTokenExtracted;

  const DiscordLoginPage({
    super.key,
    required this.onTokenExtracted,
  });

  @override
  State<DiscordLoginPage> createState() => _DiscordLoginPageState();
}

class _DiscordLoginPageState extends State<DiscordLoginPage> {
  late final WebViewController _controller;
  bool _tokenExtracted = false;
  bool _isLoading = true;
  double _progress = 0.0;
  Timer? _pollingTimer;

  static const String _interceptScript = r'''
    (function() {
      if (window.__tokenListenerInstalled) return;
      window.__tokenListenerInstalled = true;

      function sendToken(token) {
        if (!token || typeof token !== 'string') return;
        token = token.trim().replace(/^"|"$/g, '');
        if (token.indexOf('Bearer ') === 0) {
          token = token.substring(7).trim();
        }
        if (token.length < 25 || token === 'null' || token === 'undefined') return;
        window.__discordToken = token;
        try {
          if (window.onTokenFound && window.onTokenFound.postMessage) {
            window.onTokenFound.postMessage(token);
          }
        } catch(e) {}
      }

      function getFromIframe() {
        try {
          var iframe = document.createElement('iframe');
          iframe.style.display = 'none';
          document.body.appendChild(iframe);
          var t = iframe.contentWindow.localStorage.getItem('token');
          iframe.remove();
          if (t) sendToken(t);
        } catch(e) {}
      }

      function getFromWebpack() {
        try {
          var req;
          if (window.webpackChunkdiscord_app && Array.isArray(window.webpackChunkdiscord_app)) {
            window.webpackChunkdiscord_app.push([
              [Symbol()],
              {},
              function(r) { req = r; }
            ]);
          } else if (window.__webpack_require__) {
            req = window.__webpack_require__;
          }
          if (req && req.c) {
            for (var id in req.c) {
              try {
                var exp = req.c[id] && req.c[id].exports;
                if (!exp) continue;
                if (exp.default && typeof exp.default.getToken === 'function') {
                  var t = exp.default.getToken();
                  if (t) sendToken(t);
                }
                if (typeof exp.getToken === 'function') {
                  var t = exp.getToken();
                  if (t) sendToken(t);
                }
              } catch(e) {}
            }
          }
        } catch(e) {}
      }

      function getFromStorage() {
        try {
          var t = localStorage.getItem('token');
          if (t) sendToken(t);
        } catch(e) {}
        try {
          for (var i = 0; i < localStorage.length; i++) {
            var val = localStorage.getItem(localStorage.key(i));
            if (val && val.length > 25 && (val.indexOf('.') > -1 || val.indexOf('mfa.') === 0)) {
              sendToken(val);
            }
          }
        } catch(e) {}
      }

      try {
        var _fetch = window.fetch;
        if (_fetch) {
          window.fetch = function(input, init) {
            try {
              if (init && init.headers) {
                var auth;
                if (typeof Headers !== 'undefined' && init.headers instanceof Headers) {
                  auth = init.headers.get('authorization') || init.headers.get('Authorization');
                } else if (Array.isArray(init.headers)) {
                  for (var i = 0; i < init.headers.length; i++) {
                    if (init.headers[i][0].toLowerCase() === 'authorization') {
                      auth = init.headers[i][1];
                      break;
                    }
                  }
                } else if (typeof init.headers === 'object') {
                  auth = init.headers['Authorization'] || init.headers['authorization'];
                }
                if (auth) sendToken(auth);
              }
            } catch(e) {}
            return _fetch.apply(this, arguments).then(function(res) {
              try {
                var clone = res.clone();
                clone.json().then(function(json) {
                  if (json && json.token) sendToken(json.token);
                }).catch(function(){});
              } catch(e) {}
              return res;
            });
          };
        }
      } catch(e) {}

      var attempts = 0;
      var interval = setInterval(function() {
        attempts++;
        if (window.__discordToken) {
          sendToken(window.__discordToken);
        }
        getFromIframe();
        getFromWebpack();
        getFromStorage();
        if (attempts > 120 && !window.__discordToken) {
          clearInterval(interval);
        }
      }, 400);
    })();
  ''';

  @override
  void initState() {
    super.initState();
    _initController();
    _startPolling();
  }

  void _initController() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'onTokenFound',
        onMessageReceived: (message) {
          if (message.message.isNotEmpty) {
            _handleToken(message.message);
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (mounted) setState(() => _isLoading = true);
          },
          onPageFinished: (url) async {
            if (mounted) {
              setState(() {
                _isLoading = false;
                _progress = 1.0;
              });
            }
            await _controller.runJavaScript(_interceptScript);
            await _checkAndExtractToken();
          },
          onProgress: (progress) {
            if (mounted) setState(() => _progress = progress / 100);
          },
          onUrlChange: (change) async {
            await _controller.runJavaScript(_interceptScript);
            await _checkAndExtractToken();
          },
          onNavigationRequest: (request) => NavigationDecision.navigate,
        ),
      )
      ..loadRequest(Uri.parse('https://discord.com/login'));
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(
      const Duration(milliseconds: 400),
      (timer) async {
        if (_tokenExtracted || !mounted) {
          timer.cancel();
          return;
        }
        await _checkAndExtractToken();
      },
    );
  }

  Future<void> _checkAndExtractToken() async {
    if (_tokenExtracted) return;
    try {
      final result = await _controller.runJavaScriptReturningResult(r'''
        (function() {
          if (window.__discordToken) return window.__discordToken;
          try {
            var iframe = document.createElement('iframe');
            iframe.style.display = 'none';
            document.body.appendChild(iframe);
            var t = iframe.contentWindow.localStorage.getItem('token');
            iframe.remove();
            if (t && t !== 'null' && t.length > 25) return t.replace(/"/g, '');
          } catch(e) {}
          try {
            var req;
            if (window.webpackChunkdiscord_app && Array.isArray(window.webpackChunkdiscord_app)) {
              window.webpackChunkdiscord_app.push([[Symbol()], {}, function(r) { req = r; }]);
            } else if (window.__webpack_require__) {
              req = window.__webpack_require__;
            }
            if (req && req.c) {
              for (var id in req.c) {
                try {
                  var exp = req.c[id] && req.c[id].exports;
                  if (exp && exp.default && typeof exp.default.getToken === 'function') {
                    var tok = exp.default.getToken();
                    if (tok && tok.length > 25) return tok;
                  }
                } catch(e) {}
              }
            }
          } catch(e) {}
          return '';
        })();
      ''');

      var token = result.toString().replaceAll('"', '').trim();
      if (token.startsWith('Bearer ')) {
        token = token.substring(7).trim();
      }
      if (token.length >= 25 && token != 'null' && token != 'undefined') {
        _handleToken(token);
      }
    } catch (_) {}
  }

  void _handleToken(String rawToken) {
    if (_tokenExtracted) return;
    var token = rawToken.trim().replaceAll('"', '');
    if (token.startsWith('Bearer ')) {
      token = token.substring(7).trim();
    }
    if (token.length < 25) return;
    _tokenExtracted = true;
    _pollingTimer?.cancel();
    widget.onTokenExtracted(token);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const AzyXText(
          text: 'Login to Discord',
          fontSize: 17,
          fontVariant: FontVariant.bold,
        ),
        backgroundColor: cs.surface,
        elevation: 0,
        bottom: _isLoading
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: _progress > 0 ? _progress : null,
                  color: cs.primary,
                ),
              )
            : null,
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
