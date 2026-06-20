import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/app_user.dart';
import '../../../../models/location_model.dart';
import '../../../../services/firebase_providers.dart';
import '../models/workplace_model.dart';

class ProfileState {
  const ProfileState({
    this.loading = false,
    this.error,
    this.successMessage,
  });

  final bool loading;
  final String? error;
  final String? successMessage;

  ProfileState copyWith({
    bool? loading,
    String? error,
    String? successMessage,
  }) {
    return ProfileState(
      loading: loading ?? this.loading,
      error: error,
      successMessage: successMessage,
    );
  }
}

final profileProvider = StateNotifierProvider<ProfileController, ProfileState>((ref) {
  return ProfileController(ref);
});

class ProfileController extends StateNotifier<ProfileState> {
  ProfileController(this._ref) : super(const ProfileState());

  final Ref _ref;

  List<WorkplaceModel> parseSecondaryWorkplaces(AppUser user) {
    final raw = user.secondaryWorkplaceId != null
        ? <Map<String, dynamic>>[
            <String, dynamic>{
              'id': user.secondaryWorkplaceId,
              'name': user.secondaryWorkplaceName ?? '',
              'type': user.secondaryWorkplaceType ?? '',
            },
          ]
        : <Map<String, dynamic>>[];
    return raw.map(WorkplaceModel.fromJson).toList();
  }

  Future<List<LocationModel>> fetchLocationsByType(String type) {
    return _ref.read(locationServiceProvider).fetchLocationsByType(type);
  }

  Future<void> updateMainWorkplace({
    required AppUser user,
    required LocationModel location,
  }) async {
    state = state.copyWith(loading: true, error: null, successMessage: null);
    try {
      await _ref.read(userServiceProvider).updateUser(
        uid: user.uid,
        data: <String, dynamic>{
          'workplaceType': location.type,
          'workplaceId': location.id,
          'workplaceName': location.name,
        },
      );
      state = state.copyWith(
        loading: false,
        error: null,
        successMessage: 'Main workplace updated',
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> addSecondaryWorkplace({
    required AppUser user,
    required WorkplaceModel workplace,
  }) async {
    state = state.copyWith(loading: true, error: null, successMessage: null);

    if (user.secondaryWorkplaceId != null) {
      state = state.copyWith(loading: false, error: 'You can only add one secondary workplace.');
      throw StateError('Only one secondary workplace allowed');
    }

    final isSameAsMain = user.workplaceId == workplace.id;
    if (isSameAsMain) {
      state = state.copyWith(loading: false, error: 'This is already your main workplace.');
      throw StateError('Same as main workplace');
    }

    try {
      await _ref.read(userServiceProvider).updateUser(
        uid: user.uid,
        data: <String, dynamic>{
          'secondaryWorkplaceId': workplace.id,
          'secondaryWorkplaceName': workplace.name,
          'secondaryWorkplaceType': workplace.type,
        },
      );
      state = state.copyWith(loading: false, successMessage: 'Workplace added successfully.');
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> removeSecondaryWorkplace({
    required AppUser user,
    required String workplaceId,
  }) async {
    state = state.copyWith(loading: true, error: null, successMessage: null);

    try {
      await _ref.read(userServiceProvider).updateUser(
        uid: user.uid,
        data: <String, dynamic>{
          'secondaryWorkplaceId': null,
          'secondaryWorkplaceName': null,
          'secondaryWorkplaceType': null,
          'extraWorkplaces': null,
        },
      );
      state = state.copyWith(loading: false, successMessage: 'Workplace removed.');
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
    state = state.copyWith(loading: true, error: null, successMessage: null);
    try {
      await _ref.read(userServiceProvider).updateUser(
        uid: user.uid,
        data: <String, dynamic>{
          'fname': fname,
          'lname': lname,
          'phone': phone,
          'vehicle': vehicle,
        },
      );
      state = state.copyWith(loading: false, successMessage: 'Profile saved.');
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  void clearFeedback() {
    state = state.copyWith(error: null, successMessage: null);
  }
}
