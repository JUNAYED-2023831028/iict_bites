import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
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
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBzKyWKpNCMx2hoOKsKcQofw29cBE_4N2o',
    appId: '1:366978173456:web:f6a7cfb26b6bfc19405895',
    messagingSenderId: '366978173456',
    projectId: 'iict-bites',
    authDomain: 'iict-bites.firebaseapp.com',
    storageBucket: 'iict-bites.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBbm-avXBns4v5sTibBDin_IRDa8JqCWtk',
    appId: '1:366978173456:android:f4e3555ea80e4730405895',
    messagingSenderId: '366978173456',
    projectId: 'iict-bites',
    storageBucket: 'iict-bites.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDcfmiUwId4NcI_KXNPdJx_74Kyo7Zc0_w',
    appId: '1:366978173456:ios:7ae3d7ad3bd5bd66405895',
    messagingSenderId: '366978173456',
    projectId: 'iict-bites',
    storageBucket: 'iict-bites.firebasestorage.app',
    iosBundleId: 'com.example.iictBites',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyDcfmiUwId4NcI_KXNPdJx_74Kyo7Zc0_w',
    appId: '1:366978173456:ios:7ae3d7ad3bd5bd66405895',
    messagingSenderId: '366978173456',
    projectId: 'iict-bites',
    storageBucket: 'iict-bites.firebasestorage.app',
    iosBundleId: 'com.example.iictBites',
  );
}
