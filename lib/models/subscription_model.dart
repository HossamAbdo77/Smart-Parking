import 'package:cloud_firestore/cloud_firestore.dart';

class SubscriptionModel {
  const SubscriptionModel({
    required this.id,
    required this.userId,
    required this.plan,
    required this.status,
    required this.startDate,
    required this.endDate,
    this.payment,
    this.hoursUsed,
    this.durationDays,
    this.cancelledAt,
    this.expiredAt,
    this.grantedBy,
    this.grantedAt,
    this.revokedAt,
    this.revokedBy,
    this.extendedAt,
    this.paymentMethod,
  });

  final String id;
  final String userId;
  final String plan;
  final String status;
  final DateTime startDate;
  final DateTime endDate;
  final String? payment;
  final int? hoursUsed;
  final int? durationDays;
  final DateTime? cancelledAt;
  final DateTime? expiredAt;
  final String? grantedBy;
  final DateTime? grantedAt;
  final DateTime? revokedAt;
  final String? revokedBy;
  final DateTime? extendedAt;
  final String? paymentMethod;

  bool get isActive => status == 'active' && endDate.isAfter(DateTime.now());
  bool get isValid => (status == 'active' || status == 'cancelled') && endDate.isAfter(DateTime.now());
  bool get isCancelled => status == 'cancelled';
  bool get isRevoked => status == 'revoked';
  bool get isExpired => status == 'expired' || endDate.isBefore(DateTime.now());

  int get daysRemaining => DateTime.now().difference(endDate).inDays.abs();

  factory SubscriptionModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return SubscriptionModel(
      id: doc.id,
      userId: (data['userId'] as String?) ?? '',
      plan: (data['plan'] as String?) ?? 'basic',
      status: (data['status'] as String?) ?? 'active',
      startDate: _toDateTime(data['startDate']) ?? DateTime.now(),
      endDate: _toDateTime(data['endDate']) ?? DateTime.now(),
      payment: data['payment'] as String?,
      hoursUsed: (data['hoursUsed'] as num?)?.toInt(),
      durationDays: (data['durationDays'] as num?)?.toInt(),
      cancelledAt: _toDateTime(data['cancelledAt']),
      expiredAt: _toDateTime(data['expiredAt']),
      grantedBy: data['grantedBy'] as String?,
      grantedAt: _toDateTime(data['grantedAt']),
      revokedAt: _toDateTime(data['revokedAt']),
      revokedBy: data['revokedBy'] as String?,
      extendedAt: _toDateTime(data['extendedAt']),
      paymentMethod: data['paymentMethod'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'userId': userId,
      'plan': plan,
      'status': status,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'payment': payment,
      'hoursUsed': hoursUsed,
      'durationDays': durationDays,
      'cancelledAt': cancelledAt?.toIso8601String(),
      'expiredAt': expiredAt?.toIso8601String(),
      'grantedBy': grantedBy,
      'grantedAt': grantedAt?.toIso8601String(),
      'revokedAt': revokedAt?.toIso8601String(),
      'revokedBy': revokedBy,
      'extendedAt': extendedAt?.toIso8601String(),
      'paymentMethod': paymentMethod,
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
