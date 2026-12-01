// Firebase configuration for project `aqualoop` (aqualoop-820ad).
//
// Values below were copied from android/app/google-services.json.
// To regenerate them automatically, run `flutterfire configure`.
//
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] used for your Firebase app.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'Web is not configured yet. Run `flutterfire configure` first.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        throw UnsupportedError(
          'Only Android is configured. Run `flutterfire configure` to add '
          'this platform.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD3nXjIB4J-4YXQ6eLENOVeZZ7FaYe612g',
    appId: '1:711853755498:android:4bd84d93ce1650be6a8e13',
    messagingSenderId: '711853755498',
    projectId: 'aqualoop-820ad',
    storageBucket: 'aqualoop-820ad.firebasestorage.app',
  );
}
