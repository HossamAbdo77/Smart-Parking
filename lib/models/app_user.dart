import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  const AppUser({
    required this.uid,
    this.fname,
    this.lname,
    this.phone,
    this.nid,
    this.email,
    this.authEmail,
    this.vehicle,
    this.carModel,
    this.carColor,
    this.sid,
    this.category,
    this.requestedCategory,
    this.workplaceType,
    this.workplaceId,
    this.workplaceName,
    this.workplaceCategory,
    this.secondaryWorkplaceId,
    this.secondaryWorkplaceName,
    this.secondaryWorkplaceType,
    this.secondaryWorkplaceCategory,
    this.requestedSecondaryWorkplaceId,
    this.requestedSecondaryWorkplaceName,
    this.requestedSecondaryWorkplaceType,
    this.requestedSecondaryWorkplaceIdCardUrl,
    this.rfidCardUID,
    this.status,
    this.suspendReason,
    this.suspendedAt,
    this.suspendedByAdmin,
    this.reinstatedAt,
    this.reinstatedBy,
    this.permanentAt,
    this.permanentBy,
    this.walletBalance,
    this.createdAt,
    this.photoURL,
    this.plan,
    this.planHoursUsed,
    this.planStartDate,
    this.planEndDate,
    this.planNextPayment,
    this.planGrantedBy,
    this.planRevokedAt,
    this.planDurationDays,
    this.planCancelledAt,
    this.planAutoRenew,
    this.forceLogout,
    this.forceLogoutReason,
    this.notifConsent,
    this.vehicles,
    this.idCardUrl,
    this.approvedAt,
    this.approvedBy,
    this.swpApprovedAt,
    this.activeSlot,
    this.previousCategory,
    this.previousWorkplaceId,
    this.previousWorkplaceName,
    this.previousWorkplaceType,
    this.previousWorkplaceCategory,
    this.previousSecondaryWorkplaceId,
    this.previousSecondaryWorkplaceName,
    this.previousSecondaryWorkplaceType,
    this.previousSecondaryWorkplaceCategory,
  });

  final String uid;
  final String? fname;
  final String? lname;
  final String? phone;
  final String? nid;
  final String? email;
  final String? authEmail;
  final String? vehicle;
  final String? carModel;
  final String? carColor;
  final String? sid;
  final String? category;

  /// Pending role request: student, employee
  final String? requestedCategory;

  final String? workplaceType;
  final String? workplaceId;
  final String? workplaceName;
  final String? workplaceCategory;

  final String? secondaryWorkplaceId;
  final String? secondaryWorkplaceName;
  final String? secondaryWorkplaceType;
  final String? secondaryWorkplaceCategory;

  /// Pending secondary workplace request
  final String? requestedSecondaryWorkplaceId;
  final String? requestedSecondaryWorkplaceName;
  final String? requestedSecondaryWorkplaceType;
  final String? requestedSecondaryWorkplaceIdCardUrl;

  /// RFID card UID linked to this user
  final String? rfidCardUID;

  final String? status;
  final String? suspendReason;
  final DateTime? suspendedAt;
  final String? suspendedByAdmin;
  final DateTime? reinstatedAt;
  final String? reinstatedBy;
  final DateTime? permanentAt;
  final String? permanentBy;

  final int? walletBalance;
  final DateTime? createdAt;
  final String? photoURL;
  final String? plan;
  final int? planHoursUsed;
  final DateTime? planStartDate;
  final DateTime? planEndDate;
  final DateTime? planNextPayment;
  final String? planGrantedBy;
  final DateTime? planRevokedAt;
  final int? planDurationDays;
  final DateTime? planCancelledAt;
  final bool? planAutoRenew;

  final bool? forceLogout;
  final String? forceLogoutReason;
  final String? notifConsent;
  final List<Map<String, dynamic>>? vehicles;

  /// ID card image URL for approval
  final String? idCardUrl;
  final DateTime? approvedAt;
  final String? approvedBy;
  final DateTime? swpApprovedAt;

  /// Currently active slot ID (for quick lookup)
  final String? activeSlot;

  /// Previous category before promotion to admin (for restore on demote)
  final String? previousCategory;
  final String? previousWorkplaceId;
  final String? previousWorkplaceName;
  final String? previousWorkplaceType;
  final String? previousWorkplaceCategory;
  final String? previousSecondaryWorkplaceId;
  final String? previousSecondaryWorkplaceName;
  final String? previousSecondaryWorkplaceType;
  final String? previousSecondaryWorkplaceCategory;

  bool get isAdmin => category == 'admin' || category == 'owner';
  bool get isOwner => category == 'owner';
  bool get isPro => plan == 'pro';
  bool get isSuspended => status == 'suspended';
  bool get isPending => status == 'pending';
  bool get isActive => status == 'active';

  String get displayName => '${fname ?? ''} ${lname ?? ''}'.trim();

  AppUser copyWith({
    String? uid,
    String? fname,
    String? lname,
    String? phone,
    String? nid,
    String? email,
    String? authEmail,
    String? vehicle,
    String? carModel,
    String? carColor,
    String? sid,
    String? category,
    String? requestedCategory,
    String? workplaceType,
    String? workplaceId,
    String? workplaceName,
    String? workplaceCategory,
    String? secondaryWorkplaceId,
    String? secondaryWorkplaceName,
    String? secondaryWorkplaceType,
    String? secondaryWorkplaceCategory,
    String? requestedSecondaryWorkplaceId,
    String? requestedSecondaryWorkplaceName,
    String? requestedSecondaryWorkplaceType,
    String? requestedSecondaryWorkplaceIdCardUrl,
    String? rfidCardUID,
    String? status,
    String? suspendReason,
    DateTime? suspendedAt,
    String? suspendedByAdmin,
    DateTime? reinstatedAt,
    String? reinstatedBy,
    DateTime? permanentAt,
    String? permanentBy,
    int? walletBalance,
    DateTime? createdAt,
    String? photoURL,
    String? plan,
    int? planHoursUsed,
    DateTime? planStartDate,
    DateTime? planEndDate,
    DateTime? planNextPayment,
    String? planGrantedBy,
    DateTime? planRevokedAt,
    int? planDurationDays,
    DateTime? planCancelledAt,
    bool? planAutoRenew,
    bool? forceLogout,
    String? forceLogoutReason,
    String? notifConsent,
    List<Map<String, dynamic>>? vehicles,
    String? idCardUrl,
    DateTime? approvedAt,
    String? approvedBy,
    DateTime? swpApprovedAt,
    String? activeSlot,
    String? previousCategory,
    String? previousWorkplaceId,
    String? previousWorkplaceName,
    String? previousWorkplaceType,
    String? previousWorkplaceCategory,
    String? previousSecondaryWorkplaceId,
    String? previousSecondaryWorkplaceName,
    String? previousSecondaryWorkplaceType,
    String? previousSecondaryWorkplaceCategory,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      fname: fname ?? this.fname,
      lname: lname ?? this.lname,
      phone: phone ?? this.phone,
      nid: nid ?? this.nid,
      email: email ?? this.email,
      authEmail: authEmail ?? this.authEmail,
      vehicle: vehicle ?? this.vehicle,
      carModel: carModel ?? this.carModel,
      carColor: carColor ?? this.carColor,
      sid: sid ?? this.sid,
      category: category ?? this.category,
      requestedCategory: requestedCategory ?? this.requestedCategory,
      workplaceType: workplaceType ?? this.workplaceType,
      workplaceId: workplaceId ?? this.workplaceId,
      workplaceName: workplaceName ?? this.workplaceName,
      workplaceCategory: workplaceCategory ?? this.workplaceCategory,
      secondaryWorkplaceId: secondaryWorkplaceId ?? this.secondaryWorkplaceId,
      secondaryWorkplaceName: secondaryWorkplaceName ?? this.secondaryWorkplaceName,
      secondaryWorkplaceType: secondaryWorkplaceType ?? this.secondaryWorkplaceType,
      secondaryWorkplaceCategory: secondaryWorkplaceCategory ?? this.secondaryWorkplaceCategory,
      requestedSecondaryWorkplaceId: requestedSecondaryWorkplaceId ?? this.requestedSecondaryWorkplaceId,
      requestedSecondaryWorkplaceName: requestedSecondaryWorkplaceName ?? this.requestedSecondaryWorkplaceName,
      requestedSecondaryWorkplaceType: requestedSecondaryWorkplaceType ?? this.requestedSecondaryWorkplaceType,
      requestedSecondaryWorkplaceIdCardUrl: requestedSecondaryWorkplaceIdCardUrl ?? this.requestedSecondaryWorkplaceIdCardUrl,
      rfidCardUID: rfidCardUID ?? this.rfidCardUID,
      status: status ?? this.status,
      suspendReason: suspendReason ?? this.suspendReason,
      suspendedAt: suspendedAt ?? this.suspendedAt,
      suspendedByAdmin: suspendedByAdmin ?? this.suspendedByAdmin,
      reinstatedAt: reinstatedAt ?? this.reinstatedAt,
      reinstatedBy: reinstatedBy ?? this.reinstatedBy,
      permanentAt: permanentAt ?? this.permanentAt,
      permanentBy: permanentBy ?? this.permanentBy,
      walletBalance: walletBalance ?? this.walletBalance,
      createdAt: createdAt ?? this.createdAt,
      photoURL: photoURL ?? this.photoURL,
      plan: plan ?? this.plan,
      planHoursUsed: planHoursUsed ?? this.planHoursUsed,
      planStartDate: planStartDate ?? this.planStartDate,
      planEndDate: planEndDate ?? this.planEndDate,
      planNextPayment: planNextPayment ?? this.planNextPayment,
      planGrantedBy: planGrantedBy ?? this.planGrantedBy,
      planRevokedAt: planRevokedAt ?? this.planRevokedAt,
      planDurationDays: planDurationDays ?? this.planDurationDays,
      planCancelledAt: planCancelledAt ?? this.planCancelledAt,
      planAutoRenew: planAutoRenew ?? this.planAutoRenew,
      forceLogout: forceLogout ?? this.forceLogout,
      forceLogoutReason: forceLogoutReason ?? this.forceLogoutReason,
      notifConsent: notifConsent ?? this.notifConsent,
      vehicles: vehicles ?? this.vehicles,
      idCardUrl: idCardUrl ?? this.idCardUrl,
      approvedAt: approvedAt ?? this.approvedAt,
      approvedBy: approvedBy ?? this.approvedBy,
      swpApprovedAt: swpApprovedAt ?? this.swpApprovedAt,
      activeSlot: activeSlot ?? this.activeSlot,
      previousCategory: previousCategory ?? this.previousCategory,
      previousWorkplaceId: previousWorkplaceId ?? this.previousWorkplaceId,
      previousWorkplaceName: previousWorkplaceName ?? this.previousWorkplaceName,
      previousWorkplaceType: previousWorkplaceType ?? this.previousWorkplaceType,
      previousWorkplaceCategory: previousWorkplaceCategory ?? this.previousWorkplaceCategory,
      previousSecondaryWorkplaceId: previousSecondaryWorkplaceId ?? this.previousSecondaryWorkplaceId,
      previousSecondaryWorkplaceName: previousSecondaryWorkplaceName ?? this.previousSecondaryWorkplaceName,
      previousSecondaryWorkplaceType: previousSecondaryWorkplaceType ?? this.previousSecondaryWorkplaceType,
      previousSecondaryWorkplaceCategory: previousSecondaryWorkplaceCategory ?? this.previousSecondaryWorkplaceCategory,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'fname': fname,
      'lname': lname,
      'phone': phone,
      'nid': nid,
      'email': email,
      'authEmail': authEmail,
      'vehicle': vehicle,
      'carModel': carModel,
      'carColor': carColor,
      'sid': sid,
      'category': category,
      'requestedCategory': requestedCategory,
      'workplaceType': workplaceType,
      'workplaceId': workplaceId,
      'workplaceName': workplaceName,
      'workplaceCategory': workplaceCategory,
      'secondaryWorkplaceId': secondaryWorkplaceId,
      'secondaryWorkplaceName': secondaryWorkplaceName,
      'secondaryWorkplaceType': secondaryWorkplaceType,
      'secondaryWorkplaceCategory': secondaryWorkplaceCategory,
      'requestedSecondaryWorkplaceId': requestedSecondaryWorkplaceId,
      'requestedSecondaryWorkplaceName': requestedSecondaryWorkplaceName,
      'requestedSecondaryWorkplaceType': requestedSecondaryWorkplaceType,
      'requestedSecondaryWorkplaceIdCardUrl': requestedSecondaryWorkplaceIdCardUrl,
      'rfidCardUID': rfidCardUID,
      'status': status,
      'suspendReason': suspendReason,
      'suspendedAt': suspendedAt?.toIso8601String(),
      'suspendedByAdmin': suspendedByAdmin,
      'reinstatedAt': reinstatedAt?.toIso8601String(),
      'reinstatedBy': reinstatedBy,
      'permanentAt': permanentAt?.toIso8601String(),
      'permanentBy': permanentBy,
      'walletBalance': walletBalance,
      'createdAt': createdAt?.toIso8601String(),
      'photoURL': photoURL,
      'plan': plan,
      'planHoursUsed': planHoursUsed,
      'planStartDate': planStartDate?.toIso8601String(),
      'planEndDate': planEndDate?.toIso8601String(),
      'planNextPayment': planNextPayment?.toIso8601String(),
      'planGrantedBy': planGrantedBy,
      'planRevokedAt': planRevokedAt?.toIso8601String(),
      'planDurationDays': planDurationDays,
      'planCancelledAt': planCancelledAt?.toIso8601String(),
      'planAutoRenew': planAutoRenew,
      'forceLogout': forceLogout,
      'forceLogoutReason': forceLogoutReason,
      'notifConsent': notifConsent,
      'vehicles': vehicles,
      'idCardUrl': idCardUrl,
      'approvedAt': approvedAt?.toIso8601String(),
      'approvedBy': approvedBy,
      'swpApprovedAt': swpApprovedAt?.toIso8601String(),
      'activeSlot': activeSlot,
      'previousCategory': previousCategory,
      'previousWorkplaceId': previousWorkplaceId,
      'previousWorkplaceName': previousWorkplaceName,
      'previousWorkplaceType': previousWorkplaceType,
      'previousWorkplaceCategory': previousWorkplaceCategory,
      'previousSecondaryWorkplaceId': previousSecondaryWorkplaceId,
      'previousSecondaryWorkplaceName': previousSecondaryWorkplaceName,
      'previousSecondaryWorkplaceType': previousSecondaryWorkplaceType,
      'previousSecondaryWorkplaceCategory': previousSecondaryWorkplaceCategory,
    }..removeWhere((String key, dynamic value) => value == null);
  }

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return AppUser(
      uid: doc.id,
      fname: data['fname'] as String?,
      lname: data['lname'] as String?,
      phone: data['phone'] as String?,
      nid: data['nid'] as String?,
      email: data['email'] as String?,
      authEmail: data['authEmail'] as String?,
      vehicle: data['vehicle'] as String?,
      carModel: data['carModel'] as String?,
      carColor: data['carColor'] as String?,
      sid: data['sid'] as String?,
      category: data['category'] as String?,
      requestedCategory: data['requestedCategory'] as String?,
      workplaceType: data['workplaceType'] as String?,
      workplaceId: data['workplaceId'] as String?,
      workplaceName: data['workplaceName'] as String?,
      workplaceCategory: data['workplaceCategory'] as String?,
      secondaryWorkplaceId: data['secondaryWorkplaceId'] as String?,
      secondaryWorkplaceName: data['secondaryWorkplaceName'] as String?,
      secondaryWorkplaceType: data['secondaryWorkplaceType'] as String?,
      secondaryWorkplaceCategory: data['secondaryWorkplaceCategory'] as String?,
      requestedSecondaryWorkplaceId: data['requestedSecondaryWorkplaceId'] as String?,
      requestedSecondaryWorkplaceName: data['requestedSecondaryWorkplaceName'] as String?,
      requestedSecondaryWorkplaceType: data['requestedSecondaryWorkplaceType'] as String?,
      requestedSecondaryWorkplaceIdCardUrl: data['requestedSecondaryWorkplaceIdCardUrl'] as String?,
      rfidCardUID: data['rfidCardUID'] as String?,
      status: data['status'] as String?,
      suspendReason: data['suspendReason'] as String?,
      suspendedAt: _asDateTime(data['suspendedAt']),
      suspendedByAdmin: data['suspendedByAdmin'] as String?,
      reinstatedAt: _asDateTime(data['reinstatedAt']),
      reinstatedBy: data['reinstatedBy'] as String?,
      permanentAt: _asDateTime(data['permanentAt']),
      permanentBy: data['permanentBy'] as String?,
      walletBalance: (data['walletBalance'] as num?)?.toInt(),
      createdAt: _asDateTime(data['createdAt']),
      photoURL: data['photoURL'] as String?,
      plan: data['plan'] as String?,
      planHoursUsed: (data['planHoursUsed'] as num?)?.toInt(),
      planStartDate: _asDateTime(data['planStartDate']),
      planEndDate: _asDateTime(data['planEndDate']),
      planNextPayment: _asDateTime(data['planNextPayment']),
      planGrantedBy: data['planGrantedBy'] as String?,
      planRevokedAt: _asDateTime(data['planRevokedAt']),
      planDurationDays: (data['planDurationDays'] as num?)?.toInt(),
      planCancelledAt: _asDateTime(data['planCancelledAt']),
      planAutoRenew: data['planAutoRenew'] as bool?,
      forceLogout: data['forceLogout'] as bool?,
      forceLogoutReason: data['forceLogoutReason'] as String?,
      notifConsent: data['notifConsent'] as String?,
      vehicles: (data['vehicles'] as List<dynamic>?)
          ?.whereType<Map<dynamic, dynamic>>()
          .map((Map<dynamic, dynamic> e) => Map<String, dynamic>.from(e))
          .toList(),
      idCardUrl: data['idCardUrl'] as String?,
      approvedAt: _asDateTime(data['approvedAt']),
      approvedBy: data['approvedBy'] as String?,
      swpApprovedAt: _asDateTime(data['swpApprovedAt']),
      activeSlot: data['_activeSlot'] as String?,
      previousCategory: data['previousCategory'] as String?,
      previousWorkplaceId: data['previousWorkplaceId'] as String?,
      previousWorkplaceName: data['previousWorkplaceName'] as String?,
      previousWorkplaceType: data['previousWorkplaceType'] as String?,
      previousWorkplaceCategory: data['previousWorkplaceCategory'] as String?,
      previousSecondaryWorkplaceId: data['previousSecondaryWorkplaceId'] as String?,
      previousSecondaryWorkplaceName: data['previousSecondaryWorkplaceName'] as String?,
      previousSecondaryWorkplaceType: data['previousSecondaryWorkplaceType'] as String?,
      previousSecondaryWorkplaceCategory: data['previousSecondaryWorkplaceCategory'] as String?,
    );
  }

  static DateTime? _asDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
