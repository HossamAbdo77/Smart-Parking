import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/reservation.dart';

class ReservationService {
  ReservationService(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _reservations =>
      _firestore.collection('reservations');

  Stream<List<Reservation>> streamMyReservations(String uid) {
    return _reservations
        .where('userId', isEqualTo: uid)
        .orderBy('startTime', descending: true)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) {
          return snap.docs.map(Reservation.fromDoc).toList();
        });
  }

  Stream<List<Reservation>> streamAllReservations() {
    return _reservations.snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snap,
    ) {
      final List<Reservation> list =
          snap.docs.map(Reservation.fromDoc).toList();
      list.sort(
        (Reservation a, Reservation b) => b.startTime.compareTo(a.startTime),
      );
      return list;
    });
  }

  Stream<List<Reservation>> streamActiveReservationsByLocation(
    String locationId,
  ) {
    return _reservations
        .where('locationId', isEqualTo: locationId)
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) {
          return snap.docs.map(Reservation.fromDoc).toList();
        });
  }

  Future<bool> isSlotOccupied(String slotId) async {
    final QuerySnapshot<Map<String, dynamic>> snap =
        await _reservations
            .where('slotId', isEqualTo: slotId)
            .where('status', isEqualTo: 'active')
            .limit(1)
            .get();
    return snap.docs.isNotEmpty;
  }

  Future<bool> isVehicleAlreadyBooked(String vehicleId) async {
    final QuerySnapshot<Map<String, dynamic>> snap =
        await _reservations
            .where('vehicleId', isEqualTo: vehicleId)
            .where('status', isEqualTo: 'active')
            .limit(1)
            .get();
    return snap.docs.isNotEmpty;
  }

  Future<String> createReservation(Map<String, dynamic> data) async {
    final DocumentReference<Map<String, dynamic>> ref = await _reservations.add(
      data,
    );
    return ref.id;
  }

  Future<void> updateReservation({
    required String reservationId,
    required Map<String, dynamic> data,
  }) {
    return _reservations.doc(reservationId).set(data, SetOptions(merge: true));
  }

  Future<void> cancelReservation(String reservationId) {
    return updateReservation(
      reservationId: reservationId,
      data: <String, dynamic>{'status': 'cancelled'},
    );
  }
}
