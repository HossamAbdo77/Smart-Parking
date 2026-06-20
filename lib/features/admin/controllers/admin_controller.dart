import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/app_user.dart';
import '../../../services/app_data_providers.dart';
import '../../../services/firebase_providers.dart';

class AdminState {
  const AdminState({this.tabIndex = 0, this.loading = false, this.error});

  final int tabIndex;
  final bool loading;
  final String? error;

  AdminState copyWith({int? tabIndex, bool? loading, String? error}) {
    return AdminState(
      tabIndex: tabIndex ?? this.tabIndex,
      loading: loading ?? this.loading,
      error: error,
    );
  }
}

final adminControllerProvider =
    StateNotifierProvider<AdminController, AdminState>((ref) {
      return AdminController(ref);
    });

class AdminController extends StateNotifier<AdminState> {
  AdminController(this._ref) : super(const AdminState());

  final Ref _ref;

  void setTab(int index) {
    state = state.copyWith(tabIndex: index);
  }

  Future<void> _logActivity({
    required String action,
    required String targetUid,
    required String targetName,
    String details = '',
  }) async {
    final admin = _ref.read(currentUserProfileProvider).valueOrNull;
    if (admin == null) return;
    try {
      await _ref.read(adminServiceProvider).logActivity(
        action: action,
        adminUid: admin.uid,
        adminName: admin.displayName,
        targetUid: targetUid,
        targetName: targetName,
        details: details,
      );
    } catch (_) {}
  }

  Future<void> updateUser({
    required String uid,
    required Map<String, dynamic> payload,
    String? targetName,
    String? logAction,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _ref
          .read(adminServiceProvider)
          .updateUser(uid: uid, payload: payload);
      if (logAction != null && targetName != null) {
        await _logActivity(
          action: logAction,
          targetUid: uid,
          targetName: targetName,
          details: '${payload.keys.join(', ')} updated',
        );
      }
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> walletOperation({
    required AppUser target,
    required int amount,
    required bool add,
    required AppUser admin,
    String? note,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _ref
          .read(adminServiceProvider)
          .walletOperation(
            target: target,
            amount: amount,
            add: add,
            adminUid: admin.uid,
            adminName: admin.displayName,
            note: note,
          );
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> cancelReservation(String reservationId) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _ref.read(adminServiceProvider).cancelReservation(reservationId);
      _ref.invalidate(myReservationsProvider);
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> saveLocation({
    String? id,
    required String name,
    required String type,
    required int employeeSlots,
    required int visitorSlots,
    int studentSlots = 0,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _ref
          .read(locationServiceProvider)
          .saveLocation(
            id: id,
            name: name,
            type: type,
            employeeSlots: employeeSlots,
            visitorSlots: visitorSlots,
            studentSlots: studentSlots,
          );
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> deleteLocation(String id) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _ref.read(locationServiceProvider).deleteLocation(id);
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> deleteUserFully(String targetUid, String targetName) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _ref.read(adminServiceProvider).callDeleteUserFully(targetUid);
      await _logActivity(
        action: 'user_delete',
        targetUid: targetUid,
        targetName: targetName,
      );
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> addSubscription({
    required String uid,
    required String plan,
    required int durationDays,
    required int hoursUsed,
    String? targetName,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final DateTime now = DateTime.now();
      final DateTime end = now.add(Duration(days: durationDays));
      final admin = _ref.read(currentUserProfileProvider).valueOrNull;

      // If user already has a valid subscription, extend from its end date
      final existing = await _ref
          .read(adminServiceProvider)
          .fetchUserSubscription(uid);
      DateTime startFrom = now;
      if (existing != null && existing.isActive && existing.endDate.isAfter(now)) {
        startFrom = existing.endDate;
      }

      final DateTime effectiveEnd = startFrom.add(Duration(days: durationDays));

      final String subId = await _ref
          .read(adminServiceProvider)
          .createSubscription(<String, dynamic>{
        'userId': uid,
        'plan': plan,
        'status': 'active',
        'startDate': now.toIso8601String(),
        'endDate': effectiveEnd.toIso8601String(),
        'payment': 'admin',
        'hoursUsed': hoursUsed,
        'durationDays': durationDays,
        'grantedBy': admin?.uid ?? 'admin',
        'grantedAt': now.toIso8601String(),
        'paymentMethod': 'admin_grant',
      });

      final userUpdate = <String, dynamic>{
        'plan': plan,
        'planHoursUsed': hoursUsed,
        'planStartDate': now.toIso8601String(),
        'planEndDate': effectiveEnd.toIso8601String(),
        'planNextPayment': effectiveEnd.toIso8601String(),
        'planGrantedBy': admin?.uid ?? 'admin',
        'planDurationDays': durationDays,
        'planAutoRenew': false,
        'planCancelledAt': null,
        'planRevokedAt': null,
        'subId': subId,
      };

      await _ref
          .read(adminServiceProvider)
          .updateUser(uid: uid, payload: userUpdate);

      if (targetName != null) {
        await _logActivity(
          action: 'plan_upgrade',
          targetUid: uid,
          targetName: targetName,
          details: '$durationDays days / Pro',
        );
      }
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> cancelSubscription(String? subId, String uid, String targetName) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final DateTime now = DateTime.now();
      final admin = _ref.read(currentUserProfileProvider).valueOrNull;

      if (subId != null) {
        await _ref
            .read(adminServiceProvider)
            .updateSubscription(subId, <String, dynamic>{
          'status': 'revoked',
          'revokedAt': now.toIso8601String(),
          'revokedBy': admin?.uid ?? 'admin',
        });
      }
      // Admin revoke — revert to basic immediately
      await _ref
          .read(adminServiceProvider)
          .updateUser(
            uid: uid,
            payload: <String, dynamic>{
              'plan': 'basic',
              'planHoursUsed': 0,
              'planEndDate': null,
              'planNextPayment': null,
              'planStartDate': null,
              'planGrantedBy': null,
              'planDurationDays': null,
              'planAutoRenew': null,
              'planCancelledAt': null,
              'planRevokedAt': now.toIso8601String(),
              'planRevokedBy': admin?.uid ?? 'admin',
              'subId': null,
            },
          );
      await _logActivity(
        action: 'plan_cancel',
        targetUid: uid,
        targetName: targetName,
      );
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> changePassword({
    required String targetUid,
    required String newPassword,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _ref.read(cloudFunctionsServiceProvider).changeUserPassword(
        targetUid: targetUid,
        newPassword: newPassword,
      );
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }
}
