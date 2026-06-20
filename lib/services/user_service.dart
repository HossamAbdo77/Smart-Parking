import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';

class UserService {
  UserService(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Stream<AppUser?> streamUser(String uid) {
    return _users.doc(uid).snapshots().map((
      DocumentSnapshot<Map<String, dynamic>> doc,
    ) {
      if (!doc.exists) return null;
      return AppUser.fromDoc(doc);
    });
  }

  Future<AppUser?> getUser(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> doc =
        await _users.doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromDoc(doc);
  }

  Future<List<AppUser>> findUsersByNid(String nid) async {
    final QuerySnapshot<Map<String, dynamic>> snap =
        await _users.where('nid', isEqualTo: nid).limit(1).get();
    return snap.docs.map(AppUser.fromDoc).toList();
  }

  Future<bool> isNidTaken(String nid) async {
    final QuerySnapshot<Map<String, dynamic>> snap =
        await _users.where('nid', isEqualTo: nid).limit(1).get();
    return snap.docs.isNotEmpty;
  }

  Future<void> createUser({
    required String uid,
    required Map<String, dynamic> data,
  }) async {
    await _users.doc(uid).set(data);
  }

  Future<void> updateUser({
    required String uid,
    required Map<String, dynamic> data,
  }) async {
    await _users.doc(uid).set(data, SetOptions(merge: true));
  }

  Future<void> clearForceLogout({required String uid}) {
    return updateUser(
      uid: uid,
      data: <String, dynamic>{'forceLogout': false, 'forceLogoutReason': ''},
    );
  }

  Stream<List<AppUser>> streamAllUsers() {
    return _users.snapshots().map((QuerySnapshot<Map<String, dynamic>> snap) {
      return snap.docs.map(AppUser.fromDoc).toList();
    });
  }
}
