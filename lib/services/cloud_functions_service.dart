import 'package:cloud_functions/cloud_functions.dart';

class CloudFunctionsService {
  CloudFunctionsService(this._functions);

  final FirebaseFunctions _functions;

  Future<Map<String, dynamic>> call(String name, {Map<String, dynamic>? params}) async {
    final callable = _functions.httpsCallable(name);
    final result = await callable.call(params ?? {});
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<Map<String, dynamic>> deleteUserFully(String targetUid) =>
      call('deleteUserFully', params: {'targetUid': targetUid});

  Future<Map<String, dynamic>> changeUserPassword({
    required String targetUid,
    required String newPassword,
  }) => call('changeUserPassword', params: {
    'targetUid': targetUid,
    'newPassword': newPassword,
  });

  Future<Map<String, dynamic>> changeUserEmail({
    required String targetUid,
    required String newEmail,
  }) => call('changeUserEmail', params: {
    'targetUid': targetUid,
    'newEmail': newEmail,
  });

  Future<Map<String, dynamic>> forceLogout(String targetUid) =>
      call('forceLogoutUser', params: {'targetUid': targetUid});
}
