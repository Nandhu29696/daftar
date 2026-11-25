import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../data/api.dart';
import '../data/auth.dart';
import 'router.dart';
import 'services.dart';
import 'theme.dart';

class DaftarApp extends StatefulWidget {
  const DaftarApp({
    super.key,
    required this.api,
    required this.auth,
    this.now = DateTime.now,
  });

  final DaftarApi api;
  final AuthService auth;
  final DateTime Function() now;

  @override
  State<DaftarApp> createState() => _DaftarAppState();
}

class _DaftarAppState extends State<DaftarApp> {
  late final GoRouter _router = buildRouter(widget.auth);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Services(
    api: widget.api,
    auth: widget.auth,
    now: widget.now,
    child: MaterialApp.router(
      title: 'Daftar',
      debugShowCheckedModeBanner: false,
      theme: daftarTheme(),
      routerConfig: _router,
      // English now; Arabic strings and RTL layouts arrive in D-058.
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    ),
  );
}
