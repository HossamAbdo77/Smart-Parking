import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../models/app_user.dart';
import '../../../models/location_model.dart';
import '../../../models/reservation.dart';
import '../../../models/subscription_model.dart';
import '../../../models/vehicle_model.dart';
import '../../../services/app_data_providers.dart';
import '../../../services/firebase_providers.dart';

class DashboardState {
  const DashboardState({
    this.tabIndex = 0,
    this.selectedLocation,
    this.selectedLocationType,
    this.loading = false,
    this.error,
  });

  final int tabIndex;
  final LocationModel? selectedLocation;
  final String? selectedLocationType;
  final bool loading;
  final String? error;

  DashboardState copyWith({
    int? tabIndex,
    LocationModel? selectedLocation,
    String? selectedLocationType,
    bool? loading,
    String? error,
  }) {
    return DashboardState(
      tabIndex: tabIndex ?? this.tabIndex,
      selectedLocation: selectedLocation ?? this.selectedLocation,
      selectedLocationType: selectedLocationType ?? this.selectedLocationType,
      loading: loading ?? this.loading,
      error: error,
    );
  }
}

final dashboardControllerProvider =
    StateNotifierProvider<DashboardController, DashboardState>((ref) {
      return DashboardController(ref);
    });

class DashboardController extends StateNotifier<DashboardState> {
  DashboardController(this._ref) : super(const DashboardState());

  final Ref _ref;

  void setTab(int index) {
    state = state.copyWith(tabIndex: index);
  }

  void selectLocation(LocationModel? location) {
    state = state.copyWith(selectedLocation: location);
  }

  void selectLocationType(String? type) {
    state = state.copyWith(selectedLocationType: type, selectedLocation: null);
  }

  Future<void> bookSlot({
    required AppUser user,
    required String slotId,
    required int hours,
    required String payment,
    required VehicleModel vehicle,
    required SubscriptionModel? activeSubscription,
    bool isOpen = false,
    String? ewalletPhone,
    String? ewalletMethod,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final bool occupied = await _ref
          .read(reservationServiceProvider)
          .isSlotOccupied(slotId);
      if (occupied) {
        throw StateError('Slot is already occupied.');
      }

      final bool vehicleBooked = await _ref
          .read(reservationServiceProvider)
          .isVehicleAlreadyBooked(vehicle.id);
      if (vehicleBooked) {
        throw StateError('This vehicle already has an active reservation.');
      }

      final int usedHours = user.planHoursUsed ?? 0;
      int finalCost;
      int hoursDeducted = 0;

      if (isOpen) {
        finalCost = 0;
      } else {
        finalCost = hours * AppConstants.fixedBookingPerHour;
        final int freeHours = (30 - usedHours).clamp(0, 30);
        final bool hasPro =
            activeSubscription?.isValid == true && user.plan == 'pro';
        if (hasPro) {
          if (freeHours >= hours) {
            finalCost = 0;
            hoursDeducted = hours;
          } else if (freeHours > 0) {
            finalCost = (hours - freeHours) * AppConstants.fixedBookingPerHour;
            hoursDeducted = freeHours;
          }
        }
      }

      int newWallet = user.walletBalance ?? 0;
      if (!isOpen && payment == 'wallet') {
        if (newWallet < finalCost) {
          throw StateError('Insufficient wallet balance.');
        }
        newWallet -= finalCost;
        await _ref
            .read(userServiceProvider)
            .updateUser(
              uid: user.uid,
              data: <String, dynamic>{'walletBalance': newWallet},
            );
      }

      final DateTime now = DateTime.now();
      final DateTime? end = isOpen ? null : now.add(Duration(hours: hours));

      await _ref
          .read(reservationServiceProvider)
          .createReservation(<String, dynamic>{
            'userId': user.uid,
            'slotId': slotId,
            'locationId': state.selectedLocation?.id,
            'locationName': state.selectedLocation?.name,
            'slotType':
                slotId.contains('_E')
                    ? 'employee'
                    : slotId.contains('_V')
                    ? 'visitor'
                    : 'general',
            'type': isOpen ? 'open' : 'fixed',
            'hours': hours,
            'payment': payment,
            'cost': finalCost,
            'startTime': now.toIso8601String(),
            if (end != null) 'endTime': end.toIso8601String(),
            'status': 'active',
            'vehicle': user.vehicle ?? '',
            'vehiclePlate': vehicle.plate,
            'vehicleModel': vehicle.model ?? '',
            'vehicleId': vehicle.id,
            if (payment == 'ewallet') 'ewalletPhone': ewalletPhone,
            if (payment == 'ewallet') 'ewalletMethod': ewalletMethod,
            if (payment == 'ewallet') 'pendingPayment': true,
          });

      if (hoursDeducted > 0) {
        await _ref
            .read(userServiceProvider)
            .updateUser(
              uid: user.uid,
              data: <String, dynamic>{
                'planHoursUsed': usedHours + hoursDeducted,
              },
            );
      }

      _ref.invalidate(myReservationsProvider);
      _ref.invalidate(currentUserProfileProvider);
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> cancelReservation(Reservation reservation) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _ref
          .read(reservationServiceProvider)
          .cancelReservation(reservation.id);
      _ref.invalidate(myReservationsProvider);
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> extendReservation({
    required String reservationId,
    required int extraHours,
    required int currentHours,
    required int currentCost,
    required int hoursDeducted,
    required DateTime currentEndTime,
    required AppUser user,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final extraCost = (extraHours - hoursDeducted) * 10;
      final newHours = currentHours + extraHours;
      final newCost = currentCost + extraCost;
      final newEnd = currentEndTime.add(Duration(hours: extraHours));

      await _ref.read(adminServiceProvider).extendReservation(
        reservationId: reservationId,
        extraHours: extraHours,
        newHours: newHours,
        newCost: newCost,
        newEnd: newEnd,
      );

      if (hoursDeducted > 0) {
        final newUsed = (user.planHoursUsed ?? 0) + hoursDeducted;
        await _ref.read(userServiceProvider).updateUser(
          uid: user.uid,
          data: <String, dynamic>{'planHoursUsed': newUsed},
        );
      }

      _ref.invalidate(myReservationsProvider);
      _ref.invalidate(currentUserProfileProvider);
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> topUpWallet({
    required AppUser user,
    required int amount,
    required String cardLast4,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final int oldBal = user.walletBalance ?? 0;
      final int newBal = oldBal + amount;
      final bool suspicious = newBal >= AppConstants.walletLimit;

      await _ref
          .read(firestoreProvider)
          .collection('walletLogs')
          .add(<String, dynamic>{
            'uid': user.uid,
            'name': user.displayName,
            'amount': amount,
            'oldBal': oldBal,
            'newBal': newBal,
            'type': 'self_topup',
            'cardLast4': cardLast4,
            'time': DateTime.now(),
            'suspicious': suspicious,
          });

      await _ref
          .read(userServiceProvider)
          .updateUser(
            uid: user.uid,
            data: <String, dynamic>{
              'walletBalance': newBal,
              if (suspicious) 'status': 'suspended',
              if (suspicious) 'suspendReason': 'wallet_limit_exceeded',
              if (suspicious) 'suspendedAt': DateTime.now().toIso8601String(),
            },
          );

      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> subscribePro({
    required AppUser user,
    required String payment,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final DateTime now = DateTime.now();
      final DateTime end = now.add(const Duration(days: 30));

      int wallet = user.walletBalance ?? 0;
      if (payment == 'wallet') {
        if (wallet < AppConstants.proMonthlyPrice) {
          throw StateError('Insufficient wallet balance for Pro subscription.');
        }
        wallet -= AppConstants.proMonthlyPrice;
        await _ref
            .read(userServiceProvider)
            .updateUser(
              uid: user.uid,
              data: <String, dynamic>{'walletBalance': wallet},
            );
      }

      final String subId = await _ref
          .read(subscriptionServiceProvider)
          .createSubscription(<String, dynamic>{
            'userId': user.uid,
            'plan': 'pro',
            'startDate': now.toIso8601String(),
            'endDate': end.toIso8601String(),
            'status': payment == 'cash' ? 'pending_payment' : 'active',
            'payment': payment,
            'hoursUsed': 0,
            'durationDays': 30,
          });

      // Mark as self-subscribed so the real-time listener can suppress duplicate toast
      _kysSelfSubscribed = true;
      Future.delayed(const Duration(seconds: 8), () {
        _kysSelfSubscribed = false;
      });

      await _ref
          .read(userServiceProvider)
          .updateUser(
            uid: user.uid,
            data: <String, dynamic>{
              'plan': 'pro',
              'planHoursUsed': 0,
              'planStartDate': now.toIso8601String(),
              'planEndDate': end.toIso8601String(),
              'planNextPayment': end.toIso8601String(),
              'planDurationDays': 30,
              'planAutoRenew': true,
              'planCancelledAt': null,
              'subId': subId,
            },
          );

      if (payment == 'cash') {
        await _ref
            .read(subscriptionServiceProvider)
            .updateSubscription(
              id: subId,
              data: <String, dynamic>{'status': 'active'},
            );
      }

      _ref.invalidate(mySubscriptionProvider);
      _ref.invalidate(currentUserProfileProvider);
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  bool _kysSelfSubscribed = false;

  Future<void> completeOpenReservation({
    required Reservation reservation,
    required String payment,
    required AppUser user,
    required SubscriptionModel? activeSubscription,
    String? ewalletPhone,
    String? ewalletMethod,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final DateTime now = DateTime.now();
      final Duration elapsed = now.difference(reservation.startTime);
      final int elapsedHours = elapsed.inHours.clamp(1, 999);

      final int usedHours = user.planHoursUsed ?? 0;
      int finalCost = elapsedHours * AppConstants.fixedBookingPerHour;
      int hoursDeducted = 0;

      final bool hasPro =
          activeSubscription?.isValid == true && user.plan == 'pro';
      if (hasPro) {
        final int freeHours = (30 - usedHours).clamp(0, 30);
        if (freeHours >= elapsedHours) {
          finalCost = 0;
          hoursDeducted = elapsedHours;
        } else if (freeHours > 0) {
          finalCost =
              (elapsedHours - freeHours) * AppConstants.fixedBookingPerHour;
          hoursDeducted = freeHours;
        }
      }

      String effectivePayment = payment;
      int newWallet = user.walletBalance ?? 0;
      if (payment == 'wallet') {
        if (newWallet < finalCost) {
          final int covered = newWallet;
          newWallet = 0;
          await _ref
              .read(userServiceProvider)
              .updateUser(
                uid: user.uid,
                data: <String, dynamic>{'walletBalance': 0},
              );
          effectivePayment = 'cash';
        } else {
          newWallet -= finalCost;
          await _ref
              .read(userServiceProvider)
              .updateUser(
                uid: user.uid,
                data: <String, dynamic>{'walletBalance': newWallet},
              );
        }
      }

      // E-Wallet — لا خصم، نسجل بيانات الدفع
      if (payment == 'ewallet') {
        effectivePayment = 'ewallet';
      }

      await _ref
          .read(reservationServiceProvider)
          .updateReservation(
            reservationId: reservation.id,
            data: <String, dynamic>{
              'hours': elapsedHours,
              'cost': finalCost,
              'payment': effectivePayment,
              'status': 'done',
              'endTime': now.toIso8601String(),
              if (payment == 'ewallet') 'ewalletPhone': ewalletPhone,
              if (payment == 'ewallet') 'ewalletMethod': ewalletMethod,
              if (payment == 'ewallet') 'pendingPayment': true,
            },
          );

      if (hoursDeducted > 0) {
        await _ref
            .read(userServiceProvider)
            .updateUser(
              uid: user.uid,
              data: <String, dynamic>{
                'planHoursUsed': usedHours + hoursDeducted,
              },
            );
      }

      _ref.invalidate(myReservationsProvider);
      _ref.invalidate(currentUserProfileProvider);
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  /// Checks if the user's subscription has expired and auto-resets to Basic.
  /// This runs when opening the subscription tab (matching knowyourspot behavior).
  Future<SubscriptionModel?> checkSubscriptionExpiry(AppUser user) async {
    try {
      final expired = await _ref
          .read(subscriptionServiceProvider)
          .markExpiredSubscriptions(user.uid);
      if (expired.isNotEmpty) {
        // Reset user to basic plan
        await _ref.read(userServiceProvider).updateUser(
          uid: user.uid,
          data: <String, dynamic>{
            'plan': 'basic',
            'planHoursUsed': 0,
            'planEndDate': null,
            'planNextPayment': null,
            'planAutoRenew': null,
            'planCancelledAt': null,
          },
        );
        _ref.invalidate(currentUserProfileProvider);
        _ref.invalidate(mySubscriptionProvider);
        return null;
      }
      // Return the current valid subscription
      return await _ref
          .read(subscriptionServiceProvider)
          .fetchValidSubscription(user.uid);
    } catch (_) {
      return null;
    }
  }

  Future<void> cancelSubscription(String subId, String uid) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final DateTime now = DateTime.now();
      await _ref
          .read(subscriptionServiceProvider)
          .updateSubscription(
            id: subId,
            data: <String, dynamic>{
              'status': 'cancelled',
              'cancelledAt': now.toIso8601String(),
            },
          );
      // User keeps Pro benefits until endDate — only cancel auto-renewal
      await _ref
          .read(userServiceProvider)
          .updateUser(
            uid: uid,
            data: <String, dynamic>{
              'planCancelledAt': now.toIso8601String(),
              'planAutoRenew': false,
            },
          );
      _ref.invalidate(mySubscriptionProvider);
      _ref.invalidate(currentUserProfileProvider);
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> saveProfile({
    required AppUser user,
    required String fname,
    required String lname,
    required String phone,
    required String vehicle,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _ref
          .read(userServiceProvider)
          .updateUser(
            uid: user.uid,
            data: <String, dynamic>{
              'fname': fname,
              'lname': lname,
              'phone': phone,
              'vehicle': vehicle,
            },
          );
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> addSecondaryWorkplace({
    required AppUser user,
    required LocationModel location,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _ref
          .read(userServiceProvider)
          .updateUser(
            uid: user.uid,
            data: <String, dynamic>{
              'secondaryWorkplaceId': location.id,
              'secondaryWorkplaceName': location.name,
              'secondaryWorkplaceType': location.type,
            },
          );
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> removeSecondaryWorkplace(AppUser user) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _ref
          .read(userServiceProvider)
          .updateUser(
            uid: user.uid,
            data: <String, dynamic>{
              'secondaryWorkplaceId': null,
              'secondaryWorkplaceName': null,
              'secondaryWorkplaceType': null,
            },
          );
      state = state.copyWith(loading: false, error: null);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }
}
