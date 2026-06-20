import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../models/app_user.dart';
import '../../../services/firebase_providers.dart';

class AuthLoginResult {
  const AuthLoginResult._({
    required this.user,
    required this.requireNidVerification,
    this.message,
  });

  final AppUser user;
  final bool requireNidVerification;
  final String? message;

  factory AuthLoginResult.success(AppUser user) {
    return AuthLoginResult._(user: user, requireNidVerification: false);
  }

  factory AuthLoginResult.requireNid(AppUser user) {
    return AuthLoginResult._(
      user: user,
      requireNidVerification: true,
      message: 'National ID verification is required for this device.',
    );
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AsyncValue<void>>((ref) {
      return AuthController(ref);
    });

class AuthController extends StateNotifier<AsyncValue<void>> {
  AuthController(this._ref) : super(const AsyncData<void>(null));

  static const String _savedEmailKey = 'kys_saved_email';
  static const String _trustedUidListKey = 'kys_saved_nid';

  final Ref _ref;

  FirebaseAuth get _auth => _ref.read(firebaseAuthProvider);

  Future<AuthLoginResult> login({
    required String email,
    required String password,
    required bool rememberEmail,
  }) async {
    state = const AsyncLoading<void>();
    try {
      await _ref
          .read(authServiceProvider)
          .signInWithEmailPassword(email: email, password: password);

      final AppUser? user =
          await _ref.read(authServiceProvider).loadCurrentUserProfile();
      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-profile-not-found',
          message: 'User profile does not exist in users collection.',
        );
      }

      if (rememberEmail) {
        await saveRememberedEmail(email);
      } else {
        await clearRememberedEmail();
      }

      if (user.status == 'suspended') {
        await _ref.read(authServiceProvider).signOut();
        throw FirebaseAuthException(
          code: 'account-suspended',
          message: 'Your account is suspended by admin.',
        );
      }

      if (user.status == 'pending') {
        await _ref.read(authServiceProvider).signOut();
        throw FirebaseAuthException(
          code: 'account-pending',
          message: 'Your account is under review.',
        );
      }

      if (user.forceLogout == true &&
          user.status != 'suspended' &&
          user.status != 'pending') {
        await _ref.read(userServiceProvider).clearForceLogout(uid: user.uid);
      }

      final bool trusted = await isDeviceTrustedForUser(user.uid);
      state = const AsyncData<void>(null);
      if (!trusted) {
        return AuthLoginResult.requireNid(user);
      }
      return AuthLoginResult.success(user);
    } catch (e, st) {
      state = AsyncError<void>(e, st);
      rethrow;
    }
  }

  Future<void> register({
    required String fname,
    required String lname,
    required String phone,
    required String email,
    required String password,
    required String nid,
    required String sid,
    required String category,
    required String? workplaceType,
    required String? workplaceId,
    required String? workplaceName,
    required String vehicle,
    required String carModel,
    required String carColor,
  }) async {
    state = const AsyncLoading<void>();
    try {
      final bool nidTaken = await _ref
          .read(userServiceProvider)
          .isNidTaken(nid);
      if (nidTaken) {
        throw FirebaseAuthException(
          code: 'nid-already-in-use',
          message: 'National ID already exists.',
        );
      }

      final UserCredential cred = await _ref
          .read(authServiceProvider)
          .registerWithEmailPassword(email: email, password: password);

      await _ref
          .read(userServiceProvider)
          .createUser(
            uid: cred.user!.uid,
            data: <String, dynamic>{
              'fname': fname,
              'lname': lname,
              'phone': phone,
              'nid': nid,
              'email': email,
              'authEmail': email,
              'vehicle': vehicle,
              'carModel': carModel,
              'carColor': carColor,
              'sid': sid,
              'category': category,
              'workplaceType': workplaceType,
              'workplaceId': workplaceId,
              'workplaceName': workplaceName,
              'status': 'active',
              'walletBalance': 0,
              'plan': 'basic',
              'planHoursUsed': 0,
              'createdAt': DateTime.now().toIso8601String(),
            },
          );

      await _ref.read(authServiceProvider).sendEmailVerification();
      state = const AsyncData<void>(null);
    } catch (e, st) {
      state = AsyncError<void>(e, st);
      rethrow;
    }
  }

  Future<void> signInWithGoogle() async {
    state = const AsyncLoading<void>();
    try {
      final UserCredential? cred =
          await _ref.read(authServiceProvider).signInWithGoogle();
      if (cred == null) {
        state = const AsyncData<void>(null);
        return;
      }

      final String uid = cred.user!.uid;
      final AppUser? existing = await _ref
          .read(userServiceProvider)
          .getUser(uid);

      if (existing != null) {
        await trustCurrentDeviceForUser(uid);

        if (existing.forceLogout == true &&
            existing.status != 'suspended' &&
            existing.status != 'pending') {
          await _ref.read(userServiceProvider).clearForceLogout(uid: uid);
        }
      }

      await trustCurrentDeviceForUser(uid);

      state = const AsyncData<void>(null);
    } catch (e, st) {
      state = AsyncError<void>(e, st);
      rethrow;
    }
  }

  Future<void> completeGoogleRegistration({
    required String uid,
    required String fname,
    required String lname,
    required String email,
    required String phone,
    required String nid,
    required String sid,
    required String category,
    required String? workplaceType,
    required String? workplaceId,
    required String? workplaceName,
    required String vehicle,
    required String carModel,
    required String carColor,
  }) async {
    state = const AsyncLoading<void>();
    try {
      final AppUser? existing = await _ref
          .read(userServiceProvider)
          .getUser(uid);
      if (existing != null) {
        state = const AsyncData<void>(null);
        return;
      }

      await _ref
          .read(userServiceProvider)
          .createUser(
            uid: uid,
            data: <String, dynamic>{
              'fname': fname,
              'lname': lname,
              'phone': phone,
              'nid': nid,
              'email': email,
              'authEmail': email,
              'vehicle': vehicle,
              'carModel': carModel,
              'carColor': carColor,
              'sid': sid,
              'category': category,
              'workplaceType': workplaceType,
              'workplaceId': workplaceId,
              'workplaceName': workplaceName,
              'status': 'active',
              'walletBalance': 0,
              'plan': 'basic',
              'planHoursUsed': 0,
              'createdAt': DateTime.now().toIso8601String(),
            },
          );

      await trustCurrentDeviceForUser(uid);

      state = const AsyncData<void>(null);
    } catch (e, st) {
      state = AsyncError<void>(e, st);
      rethrow;
    }
  }

  Future<void> signOut() => _ref.read(authServiceProvider).signOut();

  Future<bool> verifyNidForCurrentDevice({
    required AppUser user,
    required String enteredNid,
  }) async {
    final String clean = enteredNid.trim();
    if (clean.length != 14) return false;

    if ((user.nid ?? '').isEmpty) {
      await _ref
          .read(userServiceProvider)
          .updateUser(uid: user.uid, data: <String, dynamic>{'nid': clean});
      await trustCurrentDeviceForUser(user.uid);
      return true;
    }

    if (user.nid == clean) {
      await trustCurrentDeviceForUser(user.uid);
      return true;
    }

    return false;
  }

  Future<void> checkAndFinalizeVerification() async {
    await _ref.read(authServiceProvider).reloadCurrentUser();
    final User? user = _auth.currentUser;
    if (user == null || !user.emailVerified) {
      throw FirebaseAuthException(
        code: 'email-not-verified',
        message: 'Email is not verified yet.',
      );
    }

    await trustCurrentDeviceForUser(user.uid);
  }

  Future<AppUser?> findAccountByNid(String nid) async {
    final List<AppUser> users = await _ref
        .read(userServiceProvider)
        .findUsersByNid(nid);
    if (users.isEmpty) return null;
    return users.first;
  }

  Future<void> sendResetEmailForUser(AppUser user) async {
    final String? email = user.authEmail ?? user.email;
    if (email == null || email.isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-email',
        message: 'No email attached to this account.',
      );
    }
    await _ref.read(authServiceProvider).sendPasswordResetEmail(email: email);
  }

  Future<void> changePasswordForSyntheticEmail({
    required String email,
    required String oldPassword,
    required String newPassword,
  }) async {
    await _ref
        .read(authServiceProvider)
        .changePasswordWithCredentials(
          email: email,
          oldPassword: oldPassword,
          newPassword: newPassword,
        );
  }

  Future<void> saveRememberedEmail(String email) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_savedEmailKey, email);
  }

  Future<void> clearRememberedEmail() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_savedEmailKey);
  }

  Future<String?> getRememberedEmail() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(_savedEmailKey);
  }

  Future<bool> isDeviceTrustedForUser(String uid) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> trusted = _readTrustedUids(prefs);
    return trusted.contains(uid);
  }

  Future<void> trustCurrentDeviceForUser(String uid) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> trusted = _readTrustedUids(prefs);
    if (!trusted.contains(uid)) {
      trusted.add(uid);
      await prefs.setString(_trustedUidListKey, jsonEncode(trusted));
    }
  }

  List<String> _readTrustedUids(SharedPreferences prefs) {
    final String? raw = prefs.getString(_trustedUidListKey);
    if (raw == null || raw.isEmpty) return <String>[];
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.whereType<String>().toList();
    } catch (_) {
      return <String>[];
    }
  }
}
