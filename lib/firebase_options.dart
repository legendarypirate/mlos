// Firebase options for mlos (Android google-services.json + iOS GoogleService-Info.plist).
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Web is not configured for mlos.');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBN-Q1cgriwucQ5ZiK6deVL6MJPIyMurww',
    appId: '1:241470794666:android:a56a3b8e4ae4d2410d19d3',
    messagingSenderId: '241470794666',
    projectId: 'dailyexpress-acb54',
    storageBucket: 'dailyexpress-acb54.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAAGtLkq3UsizXnQnDkhPR91vt6BmuuZiY',
    appId: '1:241470794666:ios:f779ec6d0806d86e0d19d3',
    messagingSenderId: '241470794666',
    projectId: 'dailyexpress-acb54',
    storageBucket: 'dailyexpress-acb54.firebasestorage.app',
    iosBundleId: 'com.chuchu.driverpack',
  );
}
