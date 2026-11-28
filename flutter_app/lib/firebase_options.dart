import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Pre-configured FirebaseOptions for project exalted-scion-kmln4
/// and named Firestore database ai-studio-baiyaaiapartment-b30a207f-b1a4-4905-a309-e3a8ab37c12b
class DefaultFirebaseOptions {
  static const String firestoreDatabaseId =
      'ai-studio-baiyaaiapartment-b30a207f-b1a4-4905-a309-e3a8ab37c12b';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDiCJSzH0vXotiq1MeWIYtI5KSfUboEJP0',
    appId: '1:999578863406:web:80f4ed264e04a1f5041cbf',
    messagingSenderId: '999578863406',
    projectId: 'exalted-scion-kmln4',
    authDomain: 'exalted-scion-kmln4.firebaseapp.com',
    storageBucket: 'exalted-scion-kmln4.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDiCJSzH0vXotiq1MeWIYtI5KSfUboEJP0',
    appId: '1:999578863406:web:80f4ed264e04a1f5041cbf',
    messagingSenderId: '999578863406',
    projectId: 'exalted-scion-kmln4',
    storageBucket: 'exalted-scion-kmln4.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDiCJSzH0vXotiq1MeWIYtI5KSfUboEJP0',
    appId: '1:999578863406:web:80f4ed264e04a1f5041cbf',
    messagingSenderId: '999578863406',
    projectId: 'exalted-scion-kmln4',
    storageBucket: 'exalted-scion-kmln4.firebasestorage.app',
    iosBundleId: 'com.baiya.app.baiyaMobile',
  );
}
