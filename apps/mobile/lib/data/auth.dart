import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/config.dart';

/// What happened after [AuthService.register].
enum RegisterResult {
  /// Signed in straight away (email confirmation is off for the project).
  signedIn,

  /// An email was sent; the account works once the link in it is opened.
  checkEmail,
}

/// Shortest password the app accepts. Supabase's own minimum is lower; this is ours.
const minPasswordLength = 8;

/// Sign-in and account management, behind an interface so screens and tests don't depend on
/// Supabase directly. It is a [Listenable] so the router can redirect when the user signs in
/// or out, or opens a password-reset link.
abstract class AuthService implements Listenable {
  bool get isSignedIn;
  String? get accessToken;

  /// The email of the signed-in user, if any.
  String? get email;

  /// True after the user opened a password-reset link: they are signed in, but must choose
  /// a new password before going anywhere else.
  bool get isRecoveringPassword;

  Future<void> signIn(String email, String password);
  Future<void> signOut();

  /// Creates an account. [name] becomes the "self" person (see handle_new_user).
  Future<RegisterResult> register({
    required String name,
    required String email,
    required String password,
  });

  /// Emails a link that opens the app on the new-password screen. Always succeeds for
  /// unknown emails too, so the screen can't be used to find out who has an account.
  Future<void> sendPasswordReset(String email);

  /// Sets a new password after a reset link (no current password needed).
  Future<void> setNewPassword(String password);

  /// Changes the password of a signed-in user; checks [current] first.
  Future<void> changePassword({required String current, required String next});
}

class SupabaseAuthService extends ChangeNotifier implements AuthService {
  SupabaseAuthService(this._auth) {
    _auth.onAuthStateChange.listen((state) {
      switch (state.event) {
        case AuthChangeEvent.passwordRecovery:
          _recovering = true;
        case AuthChangeEvent.signedOut:
          _recovering = false;
        default:
          break;
      }
      notifyListeners();
    });
  }

  final GoTrueClient _auth;
  bool _recovering = false;

  /// Where email links (confirm sign-up, reset password) send the user back to.
  /// The phone app opens on this custom scheme; the web build returns to its own origin.
  /// Both must be listed under Supabase → Authentication → URL Configuration → Redirect URLs.
  static String get redirectUrl =>
      kIsWeb ? Uri.base.origin : AppConfig.authRedirectUrl;

  @override
  bool get isSignedIn => _auth.currentSession != null;

  @override
  String? get accessToken => _auth.currentSession?.accessToken;

  @override
  String? get email => _auth.currentUser?.email;

  @override
  bool get isRecoveringPassword => _recovering && isSignedIn;

  @override
  Future<void> signIn(String email, String password) async {
    try {
      await _auth.signInWithPassword(email: email, password: password);
    } on AuthException catch (e) {
      throw SignInException(_messageFor(e));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<RegisterResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final res = await _auth.signUp(
        email: email,
        password: password,
        data: {'name': name},
        emailRedirectTo: redirectUrl,
      );
      // With "Confirm email" on, Supabase returns a user with no identities instead of an
      // error when the email is taken (so it can't be used to probe accounts). Say the same
      // thing either way.
      return res.session != null
          ? RegisterResult.signedIn
          : RegisterResult.checkEmail;
    } on AuthException catch (e) {
      throw SignInException(_messageFor(e));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.resetPasswordForEmail(email, redirectTo: redirectUrl);
    } on AuthException catch (e) {
      // Rate limits are worth telling the user about; anything else stays vague on purpose.
      if (_isRateLimit(e)) throw SignInException(_messageFor(e));
    }
  }

  @override
  Future<void> setNewPassword(String password) async {
    try {
      await _auth.updateUser(UserAttributes(password: password));
      _recovering = false;
      notifyListeners();
    } on AuthException catch (e) {
      throw SignInException(_messageFor(e));
    }
  }

  @override
  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    final email = this.email;
    if (email == null) throw const SignInException('Sign in again first.');
    try {
      await _auth.signInWithPassword(email: email, password: current);
    } on AuthException catch (e) {
      throw SignInException(
        _isBadCredentials(e)
            ? 'Your current password is not right.'
            : _messageFor(e),
      );
    }
    try {
      await _auth.updateUser(UserAttributes(password: next));
    } on AuthException catch (e) {
      throw SignInException(_messageFor(e));
    }
  }

  static bool _isBadCredentials(AuthException e) =>
      e.code == 'invalid_credentials' || e.statusCode == '400';

  static bool _isRateLimit(AuthException e) =>
      e.statusCode == '429' || (e.code?.startsWith('over_') ?? false);

  static String _messageFor(AuthException e) => switch (e.code) {
    'invalid_credentials' => "That email and password don't match.",
    'email_not_confirmed' =>
      'Open the link we emailed you to confirm your address, then sign in.',
    'user_already_exists' || 'email_exists' => 'There is already an account with that email. Sign in or reset your password.',
    'weak_password' =>
      'Choose a stronger password: at least $minPasswordLength characters, not a common one.',
    'same_password' => 'The new password must be different from the old one.',
    'email_address_invalid' => 'That email address does not look right.',
    'signup_disabled' => 'New accounts are closed at the moment.',
    _ when _isRateLimit(e) =>
      'Too many tries. Wait a few minutes and try again.',
    _ when e.statusCode == '400' && e.code == null =>
      "That email and password don't match.",
    _ => e.message,
  };
}

class SignInException implements Exception {
  const SignInException(this.message);
  final String message;
}

/// Used when SUPABASE_URL / SUPABASE_ANON_KEY were not given at build time.
class UnconfiguredAuthService extends ChangeNotifier implements AuthService {
  static const _notSetUp = SignInException(
    'Sign-in is not set up in this build. Run with '
    '--dart-define-from-file=env/local.json (see env/README.md).',
  );

  @override
  bool get isSignedIn => false;

  @override
  String? get accessToken => null;

  @override
  String? get email => null;

  @override
  bool get isRecoveringPassword => false;

  @override
  Future<void> signIn(String email, String password) async => throw _notSetUp;

  @override
  Future<void> signOut() async {}

  @override
  Future<RegisterResult> register({
    required String name,
    required String email,
    required String password,
  }) async => throw _notSetUp;

  @override
  Future<void> sendPasswordReset(String email) async => throw _notSetUp;

  @override
  Future<void> setNewPassword(String password) async => throw _notSetUp;

  @override
  Future<void> changePassword({
    required String current,
    required String next,
  }) async => throw _notSetUp;
}
