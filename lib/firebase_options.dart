import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase configuration options for POKA-7.
///
/// Replace this file by running `flutterfire configure` against your Firebase
/// project, or supply credentials via `--dart-define` environment flags.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions are configured for Android and iOS targets.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for $defaultTargetPlatform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyALrUPwLJZCGzdJ-K6Q8LAc8GKuSIaE6Oc',
    appId: '1:733573975232:android:4270eb7dbb80dd1ab17125',
    messagingSenderId: '733573975232',
    projectId: 'poka7-research-707',
    databaseURL: 'https://poka7-research-707-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'poka7-research-707.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAZsJoIR-VZ1Q12rAyEgc9xr07zTqcbM1k',
    appId: '1:733573975232:ios:b8a9cbe8a01ae669b17125',
    messagingSenderId: '733573975232',
    projectId: 'poka7-research-707',
    databaseURL: 'https://poka7-research-707-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'poka7-research-707.firebasestorage.app',
    iosBundleId: 'id.ac.poka7.poka7App',
  );
}
