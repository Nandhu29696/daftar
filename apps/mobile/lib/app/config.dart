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

  /// Where sign-up and password-reset emails send the phone app back to. The scheme is
  /// registered in AndroidManifest.xml and Info.plist.
  static const authRedirectUrl = String.fromEnvironment(
    'AUTH_REDIRECT_URL',
    defaultValue: 'ae.daftar.daftar://auth-callback',
  );

  /// Address of the web app, which also serves privacy.html and terms.html (D-086).
  /// Empty: the phone app hides those links.
  static const webBaseUrl = String.fromEnvironment('WEB_BASE_URL');

  /// Google sign-in (D-047): the OAuth "Web application" client ID from Google Cloud, the
  /// same one entered in Supabase. Public, not a secret. Empty: no Google button.
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  /// iOS only: the iOS OAuth client ID. Empty on Android and web.
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );

  static bool get isProd => envName == 'prod';

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseAnonKey.startsWith('REPLACE');
}
