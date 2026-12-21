// File generated for Firebase project kafinit-dev.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Dev [FirebaseOptions] for Firebase project `kafinit-dev`.
class DefaultFirebaseOptionsDev {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptionsDev have not been configured for linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptionsDev are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDRqRPJq-C0ojEpbDoIQvJ6tVHrQYvLNjo',
    appId: '1:886636466117:web:4ec9f6b84a6ae64e10c5ac',
    messagingSenderId: '886636466117',
    projectId: 'kafinit-dev',
    authDomain: 'kafinit-dev.firebaseapp.com',
    storageBucket: 'kafinit-dev.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBeOA0kKdweAu2VFZDtNqEELbUMktRCGf8',
    appId: '1:886636466117:android:aa0d224bb1eb76f910c5ac',
    messagingSenderId: '886636466117',
    projectId: 'kafinit-dev',
    storageBucket: 'kafinit-dev.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBE6vvQsiFEA6_0mvSyO5aeAj__W-LDzUQ',
    appId: '1:886636466117:ios:9c56731655aced1e10c5ac',
    messagingSenderId: '886636466117',
    projectId: 'kafinit-dev',
    storageBucket: 'kafinit-dev.firebasestorage.app',
    iosBundleId: 'com.example.clbApp.dev',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBE6vvQsiFEA6_0mvSyO5aeAj__W-LDzUQ',
    appId: '1:886636466117:ios:9c56731655aced1e10c5ac',
    messagingSenderId: '886636466117',
    projectId: 'kafinit-dev',
    storageBucket: 'kafinit-dev.firebasestorage.app',
    iosBundleId: 'com.example.clbApp.dev',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDRqRPJq-C0ojEpbDoIQvJ6tVHrQYvLNjo',
    appId: '1:886636466117:web:4ec9f6b84a6ae64e10c5ac',
    messagingSenderId: '886636466117',
    projectId: 'kafinit-dev',
    authDomain: 'kafinit-dev.firebaseapp.com',
    storageBucket: 'kafinit-dev.firebasestorage.app',
  );
}
