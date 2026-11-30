import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

Future<FirebaseApp> storefrontFirebase() async {
  if (Firebase.apps.isNotEmpty) return Firebase.app();
  if (!kIsWeb) return Firebase.initializeApp();
  const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  const appId = String.fromEnvironment('FIREBASE_APP_ID');
  const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  if ([apiKey, appId, projectId, senderId].any((value) => value.isEmpty)) {
    throw StateError('Google services are unavailable.');
  }
  return Firebase.initializeApp(
      options: const FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    projectId: projectId,
    messagingSenderId: senderId,
    authDomain: String.fromEnvironment('FIREBASE_AUTH_DOMAIN'),
  ));
}

Future<String?> googleCustomerToken() async {
  final auth = FirebaseAuth.instanceFor(app: await storefrontFirebase());
  final provider = GoogleAuthProvider();
  final result = kIsWeb
      ? await auth.signInWithPopup(provider)
      : await auth.signInWithProvider(provider);
  try {
    return await result.user?.getIdToken();
  } finally {
    await auth.signOut();
  }
}
