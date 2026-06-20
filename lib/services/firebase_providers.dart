import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../firebase_options.dart';
import 'admin_service.dart';
import 'auth_service.dart';
import 'cloud_functions_service.dart';
import 'emailjs_service.dart';
import 'force_logout_service.dart';
import 'location_service.dart';
import 'notification_service.dart';
import 'queue_service.dart';
import 'reservation_service.dart';
import 'sha7nawy_service.dart';
import 'storage_service.dart';
import 'subscription_service.dart';
import 'user_service.dart';

Future<void> initializeFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') rethrow;
  }
}

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final databaseProvider = Provider<FirebaseDatabase>((ref) {
  return FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL:
        'https://know-your-spot-802d7-default-rtdb.europe-west1.firebasedatabase.app',
  );
});

final storageProvider = Provider<FirebaseStorage>((ref) {
  return FirebaseStorage.instance;
});

final functionsProvider = Provider<FirebaseFunctions>((ref) {
  return FirebaseFunctions.instanceFor(region: 'us-central1');
});

final firebaseMessagingProvider = Provider<FirebaseMessaging>((ref) {
  return FirebaseMessaging.instance;
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    ref.watch(firebaseAuthProvider),
    ref.watch(firestoreProvider),
  );
});

final userServiceProvider = Provider<UserService>((ref) {
  return UserService(ref.watch(firestoreProvider));
});

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService(ref.watch(firestoreProvider));
});

final reservationServiceProvider = Provider<ReservationService>((ref) {
  return ReservationService(ref.watch(firestoreProvider));
});

final queueServiceProvider = Provider<QueueService>((ref) {
  return QueueService(ref.watch(firestoreProvider));
});

final subscriptionServiceProvider = Provider<SubscriptionService>((ref) {
  return SubscriptionService(ref.watch(firestoreProvider));
});

final adminServiceProvider = Provider<AdminService>((ref) {
  return AdminService(
    firestore: ref.watch(firestoreProvider),
    functions: ref.watch(functionsProvider),
  );
});

final authStateChangesProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges();
});

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService(ref.watch(storageProvider));
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref.watch(firebaseMessagingProvider));
});

final cloudFunctionsServiceProvider = Provider<CloudFunctionsService>((ref) {
  return CloudFunctionsService(ref.watch(functionsProvider));
});

final forceLogoutServiceProvider = Provider<ForceLogoutService>((ref) {
  return ForceLogoutService(ref.watch(firestoreProvider));
});

final emailJSServiceProvider = Provider<EmailJSService>((ref) {
  return EmailJSService(
    serviceId: 'default_service',
    templateId: 'template_contact',
    userId: 'user_id',
  );
});

final sha7nawyServiceProvider = Provider<Sha7nawyService>((ref) {
  return Sha7nawyService();
});
