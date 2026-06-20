import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {
  NotificationService(this._messaging);

  final FirebaseMessaging _messaging;

  Future<String?> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      return _messaging.getToken();
    }
    return null;
  }

  Future<String?> getToken() => _messaging.getToken();

  Stream<String?> get onTokenRefresh => _messaging.onTokenRefresh;

  void configure({
    void Function(RemoteMessage)? onForeground,
    void Function(RemoteMessage)? onBackground,
  }) {
    FirebaseMessaging.onMessage.listen(onForeground);
    FirebaseMessaging.onMessageOpenedApp.listen(onBackground);
  }
}
