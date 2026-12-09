import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions? get currentPlatformOrNull {
    if (kIsWeb) return null;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return null;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAM_wUBRNXvI67cdKS07JdV6NEPPJL3G_I',
    appId: '1:859650900287:android:b2b200adcf29474360d38a',
    messagingSenderId: '859650900287',
    projectId: 'azyx-404',
    storageBucket: 'azyx-404.firebasestorage.app',
  );
}
