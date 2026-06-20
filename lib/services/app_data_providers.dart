import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';
import '../models/location_model.dart';
import '../models/queue_entry.dart';
import '../models/reservation.dart';
import '../models/subscription_model.dart';
import 'firebase_providers.dart';

final currentUidProvider = Provider<String?>((ref) {
  final authState = ref.watch(authStateChangesProvider);
  return authState.valueOrNull?.uid;
});

final currentUserProfileProvider = StreamProvider<AppUser?>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) {
    return const Stream<AppUser?>.empty();
  }
  return ref.watch(userServiceProvider).streamUser(uid);
});

final locationsProvider = StreamProvider<List<LocationModel>>((ref) {
  return ref.watch(locationServiceProvider).streamLocations();
});

final myReservationsProvider = StreamProvider<List<Reservation>>((ref) {
  ref.keepAlive();
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return const Stream<List<Reservation>>.empty();
  return ref.watch(reservationServiceProvider).streamMyReservations(uid);
});

final mySubscriptionProvider = StreamProvider<SubscriptionModel?>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return const Stream<SubscriptionModel?>.empty();
  return ref.watch(subscriptionServiceProvider).streamActiveSubscription(uid);
});

final myQueueProvider = StreamProvider<List<QueueEntry>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return const Stream<List<QueueEntry>>.empty();
  return ref.watch(queueServiceProvider).streamMyQueues(uid);
});

final activeReservationsByLocationProvider =
    StreamProvider.family<List<Reservation>, String>((ref, locationId) {
  return ref
      .watch(reservationServiceProvider)
      .streamActiveReservationsByLocation(locationId);
});

final forceLogoutWatchProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return const Stream<Map<String, dynamic>?>.empty();
  return ref.watch(forceLogoutServiceProvider).watchForceLogout(uid);
});


