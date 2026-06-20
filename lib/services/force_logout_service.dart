import 'package:cloud_firestore/cloud_firestore.dart';

class ForceLogoutService {
  ForceLogoutService(this._firestore);

  final FirebaseFirestore _firestore;

  Stream<Map<String, dynamic>?> watchForceLogout(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((snap) {
      if (!snap.exists) return null;
      final data = snap.data();
      if (data == null) return null;
      final forceLogout = data['forceLogout'] as bool?;
      if (forceLogout != true) return null;
      return {
        'reason': data['forceLogoutReason'] as String? ?? '',
        'uid': uid,
      };
    });
  }

  Future<void> clearForceLogout(String uid) async {
    await _firestore.collection('users').doc(uid).set({
      'forceLogout': false,
      'forceLogoutReason': FieldValue.delete(),
    }, SetOptions(merge: true));
  }

  Future<void> setForceLogout({
    required String uid,
    String reason = '',
  }) async {
    await _firestore.collection('users').doc(uid).set({
      'forceLogout': true,
      'forceLogoutReason': reason,
    }, SetOptions(merge: true));
  }
}
