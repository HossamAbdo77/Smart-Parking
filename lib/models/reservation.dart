import 'package:cloud_firestore/cloud_firestore.dart';

class Reservation {
  const Reservation({
    required this.id,
    required this.userId,
    required this.slotId,
    required this.type,
    required this.hours,
    required this.payment,
    required this.cost,
    required this.status,
    required this.startTime,
    this.endTime,
    this.locationId,
    this.locationName,
    this.slotType,
    this.vehicle,
    this.vehiclePlate,
    this.vehicleModel,
    this.vehicleId,
    this.autoBooked,
    this.hoursDeducted,
    this.elapsedMins,
    this.fixedBy,
    this.rfidCardUID,
    this.pendingPayment,
    this.paymentMethod,
    this.paymentTime,
  });

  final String id;
  final String userId;
  final String slotId;
  final String type;
  final int hours;
  final String payment;
  final int cost;
  final String status;
  final DateTime startTime;
  final DateTime? endTime;
  final String? locationId;
  final String? locationName;
  final String? slotType;
  final String? vehicle;
  final String? vehiclePlate;
  final String? vehicleModel;
  final String? vehicleId;
  final bool? autoBooked;

  /// Free Pro hours deducted for this booking
  final int? hoursDeducted;

  /// Actual elapsed minutes (for open sessions)
  final int? elapsedMins;

  /// 'admin' if fixed by admin
  final String? fixedBy;

  /// RFID card UID used for this reservation
  final String? rfidCardUID;

  /// Whether payment is pending (for RFID gate exit)
  final bool? pendingPayment;

  /// Payment method used (wallet, card)
  final String? paymentMethod;

  /// Time of payment
  final DateTime? paymentTime;

  bool get isActive => status == 'active';
  bool get isOpen => type == 'open';
  bool get isFixed => type == 'fixed';
  bool get isDone => status == 'done';
  bool get isCancelled => status == 'cancelled';

  factory Reservation.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return Reservation(
      id: doc.id,
      userId: (data['userId'] as String?) ?? '',
      slotId: (data['slotId'] as String?) ?? '',
      type: (data['type'] as String?) ?? 'fixed',
      hours: (data['hours'] as num?)?.toInt() ?? 1,
      payment: (data['payment'] as String?) ?? 'cash',
      cost: (data['cost'] as num?)?.toInt() ?? 0,
      status: (data['status'] as String?) ?? 'active',
      startTime: _toDateTime(data['startTime']) ?? DateTime.now(),
      endTime: _toDateTime(data['endTime']),
      locationId: data['locationId'] as String?,
      locationName: data['locationName'] as String?,
      slotType: data['slotType'] as String?,
      vehicle: data['vehicle'] as String?,
      vehiclePlate: data['vehiclePlate'] as String?,
      vehicleModel: data['vehicleModel'] as String?,
      vehicleId: data['vehicleId'] as String?,
      autoBooked: data['autoBooked'] as bool?,
      hoursDeducted: (data['hoursDeducted'] as num?)?.toInt(),
      elapsedMins: (data['elapsedMins'] as num?)?.toInt(),
      fixedBy: data['fixedBy'] as String?,
      rfidCardUID: data['rfidCardUID'] as String?,
      pendingPayment: data['pendingPayment'] as bool?,
      paymentMethod: data['paymentMethod'] as String?,
      paymentTime: _toDateTime(data['paymentTime']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'userId': userId,
      'slotId': slotId,
      'type': type,
      'hours': hours,
      'payment': payment,
      'cost': cost,
      'status': status,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'locationId': locationId,
      'locationName': locationName,
      'slotType': slotType,
      'vehicle': vehicle,
      'vehiclePlate': vehiclePlate,
      'vehicleModel': vehicleModel,
      'vehicleId': vehicleId,
      'autoBooked': autoBooked,
      'hoursDeducted': hoursDeducted,
      'elapsedMins': elapsedMins,
      'fixedBy': fixedBy,
      'rfidCardUID': rfidCardUID,
      'pendingPayment': pendingPayment,
      'paymentMethod': paymentMethod,
      'paymentTime': paymentTime?.toIso8601String(),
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
