/// Build-time settings from one environment file (never secrets: the anon key is public).
///
///   flutter run -d chrome --dart-define-from-file=env/local.json
///   flutter build apk --dart-define-from-file=env/uat.json
///
/// See env/README.md.
abstract final class AppConfig {
  /// "local", "uat" or "prod". Builds other than prod show a small badge for testers.
  static const envName = String.fromEnvironment(
    'DAFTAR_ENV',
    defaultValue: 'local',
  );
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isProd => envName == 'prod';

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseAnonKey.startsWith('REPLACE');
}
