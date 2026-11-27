import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'app/config.dart';
import 'data/api.dart';
import 'data/auth.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final AuthService auth;
  if (AppConfig.hasSupabase) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
    auth = SupabaseAuthService(Supabase.instance.client.auth);
  } else {
    auth = UnconfiguredAuthService();
  }

  final api = HttpDaftarApi(
    baseUrl: AppConfig.apiBaseUrl,
    accessToken: () => auth.accessToken,
  );
  runApp(DaftarApp(api: api, auth: auth));
}
