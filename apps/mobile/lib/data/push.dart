import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'api.dart';

/// Renewal reminders on this phone (D-051), behind an interface so screens and tests don't
/// depend on Firebase. The server sends them (daftar-api app/push.py); this registers the phone.
abstract class PushService {
  /// False on builds without Firebase (web, iOS until set up): the switch is hidden.
  bool get available;

  /// Whether this phone is registered for reminders right now.
  Future<bool> isOn();

  /// Asks for notification permission, then registers this phone. False if the user said no.
  Future<bool> turnOn();

  /// Unregisters this phone. Also used on sign-out, so the next account doesn't get them.
  Future<void> turnOff();

  /// Sends "Reminders are on" from the server.
  Future<void> sendTest();

  /// Messages that arrive while the app is open (the system shows the rest).
  Stream<String> get whileOpen;
}

/// Uses the FCM registration token, which the server sends to as `message.token` (FCM HTTP v1).
/// firebase_messaging 17 deprecates getToken/onTokenRefresh in favour of register() and a
/// Firebase Installation ID; switch once the server's send call for an FID is confirmed.
class FirebasePushService implements PushService {
  FirebasePushService(this._api, {FirebaseMessaging? messaging})
    : _fm = messaging ?? FirebaseMessaging.instance {
    // ignore: deprecated_member_use
    _fm.onTokenRefresh.listen((token) async {
      if (_registered) await _register(token);
    });
    FirebaseMessaging.onMessage.listen((m) {
      final n = m.notification;
      if (n != null) _open.add(n.body ?? n.title ?? '');
    });
  }

  final DaftarApi _api;
  final FirebaseMessaging _fm;
  final _open = StreamController<String>.broadcast();
  bool _registered = false;

  static String get _platform => switch (defaultTargetPlatform) {
    TargetPlatform.iOS => 'ios',
    _ => kIsWeb ? 'web' : 'android',
  };

  Future<void> _register(String token) =>
      _api.registerDevice(token: token, platform: _platform);

  @override
  bool get available => true;

  @override
  Future<bool> isOn() async {
    final settings = await _fm.getNotificationSettings();
    if (settings.authorizationStatus != AuthorizationStatus.authorized) {
      return false;
    }
    return _registered = await _api.deviceCount() > 0;
  }

  @override
  Future<bool> turnOn() async {
    final settings = await _fm.requestPermission();
    if (settings.authorizationStatus != AuthorizationStatus.authorized) {
      return false;
    }
    // ignore: deprecated_member_use
    final token = await _fm.getToken();
    if (token == null) return false;
    await _register(token);
    return _registered = true;
  }

  @override
  Future<void> turnOff() async {
    _registered = false;
    // ignore: deprecated_member_use
    final token = await _fm.getToken();
    if (token != null) await _api.removeDevice(token);
  }

  @override
  Future<void> sendTest() => _api.sendTestReminder();

  @override
  Stream<String> get whileOpen => _open.stream;
}

class NoPushService implements PushService {
  const NoPushService();

  @override
  bool get available => false;
  @override
  Future<bool> isOn() async => false;
  @override
  Future<bool> turnOn() async => false;
  @override
  Future<void> turnOff() async {}
  @override
  Future<void> sendTest() async {}
  @override
  Stream<String> get whileOpen => const Stream.empty();
}
