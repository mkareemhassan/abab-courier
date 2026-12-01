// Firebase options for the courier app (project abab-delivery), Android only.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError('DefaultFirebaseOptions are configured for Android only.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDN9NFTUfJH-GWCkY9WvkQh7TX4llamkUI',
    appId: '1:446109931718:android:f8decb165608dd48c0dfc7',
    messagingSenderId: '446109931718',
    projectId: 'abab-delivery',
    storageBucket: 'abab-delivery.firebasestorage.app',
  );
}
