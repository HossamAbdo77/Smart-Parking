import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/reservation.dart';

/// Schedules in-app expiry warnings 10 minutes before booking end time.
/// Also auto-expires fixed bookings past their endTime.
class BookingExpiryService {
  BookingExpiryService(this._firestore);

  final FirebaseFirestore _firestore;

  final Map<String, Timer> _expiryTimers = <String, Timer>{};

  /// Called after creating/extending a reservation to schedule the 10-min warning.
  void scheduleExpiryWarning({
    required Reservation reservation,
    required void Function(Reservation) onWarning,
    required void Function(Reservation) onExpired,
  }) {
    cancelTimer(reservation.id);

    if (reservation.endTime == null) return;

    final DateTime warnAt =
        reservation.endTime!.subtract(const Duration(minutes: 10));
    final Duration warnDelay = warnAt.difference(DateTime.now());
    final Duration expireDelay = reservation.endTime!.difference(DateTime.now());

    // Schedule warning 10 min before expiry
    if (warnDelay > Duration.zero) {
      _expiryTimers[reservation.id] = Timer(warnDelay, () {
        onWarning(reservation);
      });
    }

    // Schedule auto-expire
    if (expireDelay > Duration.zero) {
      Timer(expireDelay, () {
        onExpired(reservation);
        _autoExpireReservation(reservation);
      });
    }
  }

  /// Extend the timer when a booking is extended.
  void rescheduleExpiryWarning({
    required Reservation reservation,
    required void Function(Reservation) onWarning,
    required void Function(Reservation) onExpired,
  }) {
    cancelTimer(reservation.id);
    scheduleExpiryWarning(
      reservation: reservation,
      onWarning: onWarning,
      onExpired: onExpired,
    );
  }

  void cancelTimer(String reservationId) {
    _expiryTimers.remove(reservationId)?.cancel();
  }

  void cancelAll() {
    for (final Timer t in _expiryTimers.values) {
      t.cancel();
    }
    _expiryTimers.clear();
  }

  Future<void> _autoExpireReservation(Reservation reservation) async {
    try {
      await _firestore.collection('reservations').doc(reservation.id).set(
        <String, dynamic>{'status': 'done'},
        SetOptions(merge: true),
      );
    } catch (_) {}
  }
}
