import 'package:cloud_firestore/cloud_firestore.dart';

class LocationModel {
  const LocationModel({
    required this.id,
    required this.name,
    required this.type,
    required this.employeeSlots,
    this.studentSlots = 0,
    required this.visitorSlots,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String type;
  final int employeeSlots;
  final int studentSlots;
  final int visitorSlots;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  int get totalSlots => employeeSlots + studentSlots + visitorSlots;
  bool get isUniversity => type == 'university';

  factory LocationModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return LocationModel(
      id: doc.id,
      name: (data['name'] as String?) ?? 'Unknown',
      type: (data['type'] as String?) ?? 'bank',
      employeeSlots: (data['employeeSlots'] as num?)?.toInt() ?? 0,
      studentSlots: (data['studentSlots'] as num?)?.toInt() ?? 0,
      visitorSlots: (data['visitorSlots'] as num?)?.toInt() ?? 0,
      createdAt: _toDateTime(data['createdAt']),
      updatedAt: _toDateTime(data['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'name': name,
      'type': type,
      'employeeSlots': employeeSlots,
      'studentSlots': studentSlots,
      'visitorSlots': visitorSlots,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    }..removeWhere((String key, dynamic value) => value == null);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocationModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
