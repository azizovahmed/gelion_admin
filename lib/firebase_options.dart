// Firebase configuration for Gelion Admin (Flutter Web).
// Generated to match the Gelion project (`gelion-d57cd`).

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return web; // Admin is web-first; safe fallback.
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
      apiKey: "AIzaSyDQjmrYr_puH6ck259J-YVr8_nA_u2t1ys",
       authDomain: "gelion-99b07.firebaseapp.com",
   projectId: "gelion-99b07",
   storageBucket: "gelion-99b07.firebasestorage.app",
       messagingSenderId: "385827232786",
       appId: "1:385827232786:web:5159d77404f6848dbccccb",
   measurementId: "G-GEBJLJCRK4"
  );
}
