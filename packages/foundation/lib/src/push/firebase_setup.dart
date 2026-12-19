import 'dart:developer' as developer;

import 'package:firebase_core/firebase_core.dart';

Future<bool> initializeFirebase(FirebaseOptions Function() options) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: options());
    }
    return true;
  } catch (error, stackTrace) {
    developer.log(
      'Firebase is unavailable, so push notifications and Google sign-in are off.',
      error: error,
      stackTrace: stackTrace,
    );
    return false;
  }
}
