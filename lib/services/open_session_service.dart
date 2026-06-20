import 'package:cloud_firestore/cloud_firestore.dart';

/// Auto-fixes open-ended booking sessions that exceed 12 hours.
/// This mirrors the web app's `fixStuckBookings()` logic.
class OpenSessionService {
  OpenSessionService(this._firestore);

  final FirebaseFirestore _firestore;

  /// Finds all open sessions older than 12 hours and marks them as 'done'.
  /// Should be called on app start and periodically.
  Future<int> fixStuckSessions() async {
    final DateTime cutoff = DateTime.now().subtract(const Duration(hours: 12));
    final QuerySnapshot<Map<String, dynamic>> snap = await _firestore
        .collection('reservations')
        .where('type', isEqualTo: 'open')
        .where('status', isEqualTo: 'active')
        .get();

    int fixed = 0;
    final WriteBatch batch = _firestore.batch();

    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
      final Timestamp? start = doc.data()['startTime'] as Timestamp?;
      if (start == null) continue;

      final DateTime startTime = start.toDate();
      if (startTime.isBefore(cutoff)) {
        final Duration elapsed = DateTime.now().difference(startTime);
        final int elapsedHours = elapsed.inHours.clamp(1, 999);
        final int cost = elapsedHours * 10;

        batch.update(doc.reference, <String, dynamic>{
          'status': 'done',
          'cost': cost,
          'hours': elapsedHours,
          'elapsedMins': elapsed.inMinutes,
          'fixedBy': 'admin',
          'endTime': DateTime.now().toIso8601String(),
        });
        fixed++;
      }
    }

    if (fixed > 0) {
      await batch.commit();
    }

    return fixed;
  }
}
