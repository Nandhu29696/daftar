import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'app/config.dart';
import 'data/api.dart';
import 'data/auth.dart';
import 'data/push.dart';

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
  // Push reminders (D-051): Android reads its Firebase settings from google-services.json.
  // Web and iOS have no Firebase config yet, so they run without reminders.
  PushService push = NoPushService();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      await Firebase.initializeApp();
      push = FirebasePushService(api);
    } on Object catch (e) {
      debugPrint('Reminders off: Firebase did not start ($e)');
    }
  }
  runApp(DaftarApp(api: api, auth: auth, push: push));
}
