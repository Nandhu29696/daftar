import 'package:flutter/widgets.dart';

import '../data/api.dart';
import '../data/auth.dart';
import '../data/location.dart';
import '../data/push.dart';

/// What every screen needs, handed down the tree. Tests pass fakes and a fixed clock.
class Services extends InheritedWidget {
  const Services({
    super.key,
    required this.api,
    required this.auth,
    required this.push,
    required this.now,
    this.location = const NoLocationService(),
    required super.child,
  });

  final DaftarApi api;
  final AuthService auth;
  final PushService push;
  final DateTime Function() now;
  final LocationService location;

  static Services of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Services>()!;

  @override
  bool updateShouldNotify(Services oldWidget) =>
      api != oldWidget.api || auth != oldWidget.auth || push != oldWidget.push;
}
