import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../core/constants/app_constants.dart';
import '../models/app_user.dart';
import '../models/reservation.dart';
import '../models/subscription_model.dart';

class AdminService {
  AdminService({
    required FirebaseFirestore firestore,
    required FirebaseFunctions functions,
  }) : _firestore = firestore,
       _functions = functions;

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  Future<List<AppUser>> fetchRecentUsers({int limit = 50}) async {
    final snap = await _firestore
        .collection('users')
        .limit(limit)
        .get();
    final List<AppUser> users = snap.docs
        .map((d) => AppUser.fromDoc(d))
        .toList();
    users.sort(
      (AppUser a, AppUser b) => a.displayName.compareTo(b.displayName),
    );
    return users;
  }

  Future<List<Reservation>> fetchRecentReservations({int limit = 20}) async {
    final snap = await _firestore
        .collection('reservations')
        .limit(limit)
        .get();
    final list = snap.docs.map(Reservation.fromDoc).toList();
    list.sort((a, b) => b.startTime.compareTo(a.startTime));
    return list;
  }

  Future<void> updateUser({
    required String uid,
    required Map<String, dynamic> payload,
  }) {
    return _firestore
        .collection('users')
        .doc(uid)
        .set(payload, SetOptions(merge: true));
  }

  Future<List<Reservation>> fetchUserReservations(String uid) async {
    final snap = await _firestore
        .collection('reservations')
        .where('userId', isEqualTo: uid)
        .orderBy('startTime', descending: true)
        .get();
    return snap.docs.map(Reservation.fromDoc).toList();
  }

  Future<SubscriptionModel?> fetchUserSubscription(String uid) async {
    final snap = await _firestore
        .collection('subscriptions')
        .where('userId', isEqualTo: uid)
        .get();
    final docs = snap.docs
        .map((d) => SubscriptionModel.fromDoc(d))
        .toList()
      ..sort((a, b) => b.startDate.compareTo(a.startDate));
    return docs.isNotEmpty ? docs.first : null;
  }

  Future<String> createSubscription(Map<String, dynamic> data) async {
    final ref = await _firestore.collection('subscriptions').add(data);
    return ref.id;
  }

  Future<void> updateSubscription(String id, Map<String, dynamic> data) async {
    return _firestore.collection('subscriptions').doc(id).set(data, SetOptions(merge: true));
  }

  Future<void> cancelReservation(String reservationId) {
    return _firestore.collection('reservations').doc(reservationId).set(
      <String, dynamic>{'status': 'cancelled'},
      SetOptions(merge: true),
    );
  }

  Future<void> extendReservation({
    required String reservationId,
    required int extraHours,
    required int newHours,
    required int newCost,
    required DateTime newEnd,
  }) {
    return _firestore.collection('reservations').doc(reservationId).set(
      <String, dynamic>{
        'hours': newHours,
        'cost': newCost,
        'endTime': newEnd.toIso8601String(),
        'extendedAt': DateTime.now().toIso8601String(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> walletOperation({
    required AppUser target,
    required int amount,
    required bool add,
    required String adminUid,
    String? adminName,
    String? note,
  }) async {
    final int current = target.walletBalance ?? 0;
    final int updated =
        add ? current + amount : (current - amount).clamp(0, 1 << 31).toInt();
    final bool suspicious = add && updated >= AppConstants.walletLimit;

    await _firestore.collection('walletLogs').add(<String, dynamic>{
      'uid': target.uid,
      'name': target.displayName,
      'type': add ? 'admin_topup' : 'admin_deduct',
      'amount': amount,
      'oldBal': current,
      'newBal': updated,
      'time': DateTime.now(),
      'adminUid': adminUid,
      'adminName': adminName,
      'note': note,
      'suspicious': suspicious,
    });

    await updateUser(
      uid: target.uid,
      payload: <String, dynamic>{
        'walletBalance': updated,
        if (suspicious) 'status': 'suspended',
        if (suspicious) 'suspendReason': 'wallet_limit_exceeded',
        if (suspicious) 'suspendedAt': DateTime.now().toIso8601String(),
      },
    );
  }

  Future<void> logActivity({
    required String action,
    required String adminUid,
    required String adminName,
    required String targetUid,
    required String targetName,
    String details = '',
  }) async {
    await _firestore.collection('activityLog').add(<String, dynamic>{
      'action': action,
      'adminUid': adminUid,
      'adminName': adminName,
      'targetUid': targetUid,
      'targetName': targetName,
      'details': details,
      'time': DateTime.now(),
    });
  }

  Future<Map<String, dynamic>> callDeleteUserFully(String targetUid) async {
    final HttpsCallable callable = _functions.httpsCallable('deleteUserFully');
    final HttpsCallableResult<dynamic> result = await callable.call(
      <String, dynamic>{'targetUid': targetUid},
    );
    return Map<String, dynamic>.from(result.data as Map<dynamic, dynamic>);
  }

  Future<Map<String, dynamic>> callChangeUserPassword({
    required String targetUid,
    required String newPassword,
  }) async {
    final HttpsCallable callable = _functions.httpsCallable(
      'changeUserPassword',
    );
    final HttpsCallableResult<dynamic> result = await callable.call(
      <String, dynamic>{'targetUid': targetUid, 'newPassword': newPassword},
    );
    return Map<String, dynamic>.from(result.data as Map<dynamic, dynamic>);
  }

  Future<List<AppUser>> fetchAllUsersForRfid() async {
    final snap = await _firestore
        .collection('users')
        .get();
    final List<AppUser> users = snap.docs
        .map((d) => AppUser.fromDoc(d))
        .toList();
    users.sort(
      (AppUser a, AppUser b) => a.displayName.compareTo(b.displayName),
    );
    return users;
  }

  Future<List<AppUser>> searchRfidUsers(String query) async {
    final snap = await _firestore
        .collection('users')
        .get();
    final q = query.toLowerCase();
    return snap.docs
        .map((d) => AppUser.fromDoc(d))
        .where((u) =>
            u.displayName.toLowerCase().contains(q) ||
            (u.nid ?? '').contains(q) ||
            (u.rfidCardUID ?? '').toLowerCase().contains(q))
        .toList()
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
  }

  Future<void> unlinkRfidCard(String userId) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .set({'rfidCardUID': ''}, SetOptions(merge: true));
  }

  Future<bool> manualLinkRfidCard(String userId, String cardUID) async {
    cardUID = cardUID.trim().toUpperCase();
    final existing = await _firestore
        .collection('users')
        .where('rfidCardUID', isEqualTo: cardUID)
        .get();
    if (!existing.docs.isEmpty && existing.docs.first.id != userId) {
      return false; // card already linked to another user
    }
    await _firestore
        .collection('users')
        .doc(userId)
        .set({'rfidCardUID': cardUID}, SetOptions(merge: true));
    return true;
  }

  Future<int> countUnpaidSessions() async {
    final snap = await _firestore
        .collection('reservations')
        .where('pendingPayment', isEqualTo: true)
        .get();
    return snap.docs.length;
  }

  Future<Map<String, dynamic>> callChangeUserEmail({
    required String targetUid,
    required String newEmail,
  }) async {
    final HttpsCallable callable = _functions.httpsCallable('changeUserEmail');
    final HttpsCallableResult<dynamic> result = await callable.call(
      <String, dynamic>{'targetUid': targetUid, 'newEmail': newEmail},
    );
    return Map<String, dynamic>.from(result.data as Map<dynamic, dynamic>);
  }
}
