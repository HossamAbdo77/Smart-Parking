import 'package:firebase_core/firebase_core.dart';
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
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAh7JsUQvJyeKk7P_I_acm8fuM9XvpEL38',
    appId: '1:1029819166910:web:b5901926179e84af9e2eef',
    messagingSenderId: '1029819166910',
    projectId: 'know-your-spot-802d7',
    authDomain: 'know-your-spot-802d7.firebaseapp.com',
    storageBucket: 'know-your-spot-802d7.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBgkkrOKph1FwLf5C4Y4vFlRW64E_usPwc',
    appId: '1:1029819166910:android:859d74e23d6d17e99e2eef',
    messagingSenderId: '1029819166910',
    projectId: 'know-your-spot-802d7',
    storageBucket: 'know-your-spot-802d7.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAh7JsUQvJyeKk7P_I_acm8fuM9XvpEL38',
    appId: '1:1029819166910:ios:REPLACE_WITH_IOS_APP_ID',
    messagingSenderId: '1029819166910',
    projectId: 'know-your-spot-802d7',
    storageBucket: 'know-your-spot-802d7.firebasestorage.app',
    iosBundleId: 'com.knowyourspot.flutterApp',
  );
}
