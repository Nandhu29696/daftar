import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../data/api.dart';
import '../data/auth.dart';
import '../data/push.dart';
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
  });

  final DaftarApi api;
  final AuthService auth;
  final PushService push;
  final DateTime Function() now;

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
    child: MaterialApp.router(
      title: 'Daftar',
      debugShowCheckedModeBanner: false,
      theme: daftarTheme(),
      routerConfig: _router,
      scaffoldMessengerKey: _messenger,
      // English now; Arabic strings and RTL layouts arrive in D-058.
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    ),
  );
}
