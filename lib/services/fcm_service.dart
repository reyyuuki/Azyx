import 'dart:io';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/firebase_options.dart';
import 'package:azyx/utils/deeplink.dart';
import 'package:azyx/utils/update_notifier.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  final options = DefaultFirebaseOptions.currentPlatformOrNull;
  if (options != null && Firebase.apps.isEmpty) {
    await Firebase.initializeApp(options: options);
  }
}

class FcmService {
  static String? _lastHandledMessageId;

  static Future<void> init() async {
    if (!Platform.isAndroid && !Platform.isIOS && !Platform.isMacOS) {
      return;
    }
    if (Firebase.apps.isEmpty) {
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    await messaging.setForegroundNotificationPresentationOptions(
      alert: false,
      badge: true,
      sound: true,
    );

    try {
      await messaging.subscribeToTopic('all');
    } catch (_) {}

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _handleForegroundMessage(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleOpenedMessage(message);
    });

    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleOpenedMessage(initialMessage);
    }
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    if (message.messageId != null &&
        message.messageId == _lastHandledMessageId) {
      return;
    }
    _lastHandledMessageId = message.messageId;

    final title =
        message.data['title']?.toString() ??
        message.notification?.title ??
        'AzyX';
    final body =
        message.data['body']?.toString() ??
        message.data['message']?.toString() ??
        message.notification?.body ??
        '';
    final text = body.isNotEmpty ? '$title: $body' : title;
    azyxSnackBar(text);

    if (message.data['type']?.toString() == 'update' && Get.context != null) {
      UpdateNotifier.checkUpdate();
    }
  }

  static void _handleOpenedMessage(RemoteMessage message) {
    if (message.data['type']?.toString() == 'update') {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (Get.context != null) {
          UpdateNotifier.checkUpdate();
        }
      });
      return;
    }

    final url =
        message.data['url']?.toString() ??
        message.notification?.android?.link ??
        '';
    if (url.isEmpty) return;

    final uri = Uri.tryParse(url);
    if (uri == null) return;

    if (uri.scheme == 'http' || uri.scheme == 'https') {
      launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      Deeplink.handleDeepLink(uri);
    }
  }
}
