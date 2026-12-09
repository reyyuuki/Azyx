import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';

class AnalyticsService {
  static bool get isAvailable => Firebase.apps.isNotEmpty;

  static FirebaseAnalytics? get _instance =>
      isAvailable ? FirebaseAnalytics.instance : null;

  static Future<void> logAppOpen() async {
    try {
      await _instance?.logAppOpen();
    } catch (_) {}
  }

  static Future<void> logEvent(
    String name, {
    Map<String, Object>? parameters,
  }) async {
    try {
      await _instance?.logEvent(name: name, parameters: parameters);
    } catch (_) {}
  }

  static Future<void> logScreenView(String screenName) async {
    try {
      await _instance?.logScreenView(screenName: screenName);
    } catch (_) {}
  }

  static Future<void> logWatchEpisode({
    required String mediaId,
    required String title,
    required String episodeNumber,
  }) async {
    await logEvent(
      'watch_episode',
      parameters: {
        'media_id': mediaId,
        'title': title,
        'episode': episodeNumber,
      },
    );
  }

  static Future<void> logReadChapter({
    required String mediaId,
    required String title,
    required String chapter,
  }) async {
    await logEvent(
      'read_chapter',
      parameters: {
        'media_id': mediaId,
        'title': title,
        'chapter': chapter,
      },
    );
  }
}
