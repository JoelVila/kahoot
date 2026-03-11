import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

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
        return web;
      case TargetPlatform.linux:
        return web;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBZjrC24MUmr__t2ficnA0vmFE6_6YRauo',
    appId: '1:846073096819:web:4d029433dc7443fd571806',
    messagingSenderId: '846073096819',
    projectId: 'kahoot-app-b8ce3',
    authDomain: 'kahoot-app-b8ce3.firebaseapp.com',
    storageBucket: 'kahoot-app-b8ce3.firebasestorage.app',
    measurementId: 'G-RLH2EFJDF4',
    databaseURL: 'https://kahoot-app-b8ce3-default-rtdb.firebaseio.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDc339tdg7qtKHIeVo7YUvHoyRVsou2PBk',
    appId: '1:846073096819:android:a55de961d17b5be2571806',
    messagingSenderId: '846073096819',
    projectId: 'kahoot-app-b8ce3',
    storageBucket: 'kahoot-app-b8ce3.firebasestorage.app',
    databaseURL: 'https://kahoot-app-b8ce3-default-rtdb.firebaseio.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBZjrC24MUmr__t2ficnA0vmFE6_6YRauo',
    appId: '1:846073096819:web:4d029433dc7443fd571806',
    messagingSenderId: '846073096819',
    projectId: 'kahoot-app-b8ce3',
    storageBucket: 'kahoot-app-b8ce3.firebasestorage.app',
    databaseURL: 'https://kahoot-app-b8ce3-default-rtdb.firebaseio.com',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBZjrC24MUmr__t2ficnA0vmFE6_6YRauo',
    appId: '1:846073096819:web:4d029433dc7443fd571806',
    messagingSenderId: '846073096819',
    projectId: 'kahoot-app-b8ce3',
    storageBucket: 'kahoot-app-b8ce3.firebasestorage.app',
    databaseURL: 'https://kahoot-app-b8ce3-default-rtdb.firebaseio.com',
  );
}
