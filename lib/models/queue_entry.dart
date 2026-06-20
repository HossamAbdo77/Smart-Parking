import 'package:cloud_firestore/cloud_firestore.dart';

class QueueEntry {
  const QueueEntry({
    required this.id,
    required this.userId,
    required this.slotId,
    required this.hours,
    required this.payment,
    required this.status,
    required this.createdAt,
    this.vehiclePlate,
    this.vehicleModel,
    this.vehicleId,
    this.bookedAt,
    this.reservationId,
  });

  final String id;
  final String userId;
  final String slotId;
  final int hours;
  final String payment;
  final String status;
  final DateTime createdAt;
  final String? vehiclePlate;
  final String? vehicleModel;
  final String? vehicleId;
  final DateTime? bookedAt;
  final String? reservationId;

  factory QueueEntry.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return QueueEntry(
      id: doc.id,
      userId: (data['userId'] as String?) ?? '',
      slotId: (data['slotId'] as String?) ?? '',
      hours: (data['hours'] as num?)?.toInt() ?? 2,
      payment: (data['payment'] as String?) ?? 'cash',
      status: (data['status'] as String?) ?? 'waiting',
      createdAt: _toDateTime(data['createdAt']) ?? DateTime.now(),
      vehiclePlate: data['vehiclePlate'] as String?,
      vehicleModel: data['vehicleModel'] as String?,
      vehicleId: data['vehicleId'] as String?,
      bookedAt: _toDateTime(data['bookedAt']),
      reservationId: data['reservationId'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'userId': userId,
      'slotId': slotId,
      'hours': hours,
      'payment': payment,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'vehiclePlate': vehiclePlate,
      'vehicleModel': vehicleModel,
      'vehicleId': vehicleId,
      'bookedAt': bookedAt?.toIso8601String(),
      'reservationId': reservationId,
    }..removeWhere((String key, dynamic value) => value == null);
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
