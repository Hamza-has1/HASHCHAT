// Generated for Firebase project `hashchat-app-live` (HashChat)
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
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return web;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCzcjIZxgQqS_zTGFYmpMqcUdcoOTp5ZWM',
    appId: '1:586261732541:web:92f831dd42b0ca59b5abd4',
    messagingSenderId: '586261732541',
    projectId: 'hashchat-app-live',
    authDomain: 'hashchat-app-live.firebaseapp.com',
    storageBucket: 'hashchat-app-live.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAeMM21Pivd0y_zxSK_CjLWL7QyZDCPpYI',
    appId: '1:586261732541:android:4e8eab3a08b99d82b5abd4',
    messagingSenderId: '586261732541',
    projectId: 'hashchat-app-live',
    storageBucket: 'hashchat-app-live.firebasestorage.app',
  );
}
