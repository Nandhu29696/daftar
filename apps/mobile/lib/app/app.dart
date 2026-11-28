import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../widgets/text.dart';

import '../data/api.dart';
import '../data/auth.dart';
import '../data/location.dart';
import '../data/push.dart';
import 'l10n.dart';
import 'router.dart';
import 'services.dart';
import 'theme.dart';

class DaftarApp extends StatefulWidget {
  const DaftarApp({
    super.key,
    required this.api,
    required this.auth,
    this.push = const NoPushService(),
    this.now = DateTime.now,
    this.location = const DeviceLocationService(),
  });

  final DaftarApi api;
  final AuthService auth;
  final PushService push;
  final DateTime Function() now;
  final LocationService location;

  @override
  State<DaftarApp> createState() => _DaftarAppState();
}

class _DaftarAppState extends State<DaftarApp> {
  late final GoRouter _router = buildRouter(widget.auth);
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<String>? _pushWhileOpen;

  @override
  void initState() {
    super.initState();
    // A reminder that arrives while Daftar is open shows as a snack bar, not a system banner.
    _pushWhileOpen = widget.push.whileOpen.listen(
      (text) =>
          _messenger.currentState?.showSnackBar(SnackBar(content: Text(text))),
    );
  }

  @override
  void dispose() {
    _pushWhileOpen?.cancel();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Services(
    api: widget.api,
    auth: widget.auth,
    push: widget.push,
    now: widget.now,
    location: widget.location,
    child: ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, language, _) => MaterialApp.router(
        // Rebuilt whole on a language change (rare), on the same route.
        key: ValueKey(language),
        title: 'Daftar',
        debugShowCheckedModeBanner: false,
        theme: daftarTheme(),
        routerConfig: _router,
        scaffoldMessengerKey: _messenger,
        // D-058: Arabic switches every screen to right-to-left.
        locale: Locale(language),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
      ),
    ),
  );
}
