import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/subscription_model.dart';

class SubscriptionService {
  SubscriptionService(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _subscriptions =>
      _firestore.collection('subscriptions');

  /// Streams the most recent valid subscription (active or cancelled but still within period)
  Stream<SubscriptionModel?> streamActiveSubscription(String uid) {
    return _subscriptions
        .where('userId', isEqualTo: uid)
        .where(
          'status',
          whereIn: <String>['active', 'pending_payment', 'cancelled'],
        )
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) {
          if (snap.docs.isEmpty) return null;
          final List<SubscriptionModel> list =
              snap.docs.map(SubscriptionModel.fromDoc).toList();
          list.sort(
            (SubscriptionModel a, SubscriptionModel b) =>
                b.startDate.compareTo(a.startDate),
          );
          return list.first;
        });
  }

  /// Fetches all valid subscriptions for a user (active + cancelled still in period)
  Future<SubscriptionModel?> fetchValidSubscription(String uid) async {
    final now = DateTime.now();
    final snap = await _subscriptions
        .where('userId', isEqualTo: uid)
        .where('status', whereIn: <String>['active', 'cancelled'])
        .get();
    final subs = snap.docs
        .map(SubscriptionModel.fromDoc)
        .where((sub) => sub.endDate.isAfter(now) && sub.plan == 'pro')
        .toList();
    subs.sort((a, b) => b.startDate.compareTo(a.startDate));
    return subs.isNotEmpty ? subs.first : null;
  }

  /// Fetches all active subscriptions for a user (for expiry check)
  Future<List<SubscriptionModel>> fetchActiveSubscriptions(String uid) async {
    final snap = await _subscriptions
        .where('userId', isEqualTo: uid)
        .where('status', whereIn: <String>['active', 'cancelled'])
        .get();
    return snap.docs.map(SubscriptionModel.fromDoc).toList();
  }

  /// Marks expired subscriptions and returns those that were updated
  Future<List<SubscriptionModel>> markExpiredSubscriptions(String uid) async {
    final now = DateTime.now();
    final subs = await fetchActiveSubscriptions(uid);
    final expired = subs.where((s) => s.endDate.isBefore(now)).toList();
    for (final sub in expired) {
      await _subscriptions.doc(sub.id).set({
        'status': 'expired',
        'expiredAt': now.toIso8601String(),
      }, SetOptions(merge: true));
    }
    return expired;
  }

  Future<String> createSubscription(Map<String, dynamic> data) async {
    final DocumentReference<Map<String, dynamic>> ref = await _subscriptions
        .add(data);
    return ref.id;
  }

  Future<void> updateSubscription({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return _subscriptions.doc(id).set(data, SetOptions(merge: true));
  }

  Future<List<SubscriptionModel>> fetchAllActiveForPlanCheck() async {
    final now = DateTime.now();
    final snap = await _subscriptions
        .where('status', whereIn: <String>['active', 'cancelled'])
        .get();
    return snap.docs
        .map(SubscriptionModel.fromDoc)
        .where((s) => s.plan == 'pro' && s.endDate.isAfter(now))
        .toList();
  }
}
