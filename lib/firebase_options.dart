
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;

      default:
        throw UnsupportedError(
          'Firebase-asetuksia ei ole määritetty tälle alustalle.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA3EpviL6w4sXZsI0ZYm4E7RiwEZgBeZcE',
    appId: '1:456039292976:web:71d5f52d94b3d39841cdf5',
    messagingSenderId: '456039292976',
    projectId: 'huoltovahti-ab727',
    authDomain: 'huoltovahti-ab727.firebaseapp.com',
    storageBucket: 'huoltovahti-ab727.firebasestorage.app',
    measurementId: 'G-39N807XXTF',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA3a08URSMnO3J9gfHYd504bV2R0GrzV3s',
    appId: '1:456039292976:android:ba4a548a7ad4b5d641cdf5',
    messagingSenderId: '456039292976',
    projectId: 'huoltovahti-ab727',
    storageBucket: 'huoltovahti-ab727.firebasestorage.app',
  );
}
