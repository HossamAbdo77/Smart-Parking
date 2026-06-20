import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/queue_entry.dart';

class QueueService {
  QueueService(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _queues =>
      _firestore.collection('queues');

  Stream<List<QueueEntry>> streamMyQueues(String uid) {
    return _queues
        .where('userId', isEqualTo: uid)
        .where('status', isEqualTo: 'waiting')
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) {
          final List<QueueEntry> list =
              snap.docs.map(QueueEntry.fromDoc).toList();
          list.sort(
            (QueueEntry a, QueueEntry b) => a.createdAt.compareTo(b.createdAt),
          );
          return list;
        });
  }

  Stream<List<QueueEntry>> streamWaitingBySlot(String slotId) {
    return _queues
        .where('slotId', isEqualTo: slotId)
        .where('status', isEqualTo: 'waiting')
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) {
          final List<QueueEntry> list =
              snap.docs.map(QueueEntry.fromDoc).toList();
          list.sort(
            (QueueEntry a, QueueEntry b) => a.createdAt.compareTo(b.createdAt),
          );
          return list;
        });
  }

  Future<bool> userAlreadyWaiting({
    required String uid,
    required String slotId,
  }) async {
    final QuerySnapshot<Map<String, dynamic>> snap =
        await _queues
            .where('slotId', isEqualTo: slotId)
            .where('userId', isEqualTo: uid)
            .where('status', isEqualTo: 'waiting')
            .limit(1)
            .get();
    return snap.docs.isNotEmpty;
  }

  Future<String> joinQueue(Map<String, dynamic> data) async {
    final DocumentReference<Map<String, dynamic>> ref = await _queues.add(data);
    return ref.id;
  }

  Future<void> updateQueueEntry({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return _queues.doc(id).set(data, SetOptions(merge: true));
  }

  Future<void> cancelQueueForUserSlot({
    required String uid,
    required String slotId,
  }) async {
    final QuerySnapshot<Map<String, dynamic>> snap =
        await _queues
            .where('slotId', isEqualTo: slotId)
            .where('userId', isEqualTo: uid)
            .where('status', isEqualTo: 'waiting')
            .get();

    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
      await updateQueueEntry(
        id: doc.id,
        data: <String, dynamic>{'status': 'cancelled'},
      );
    }
  }
}
