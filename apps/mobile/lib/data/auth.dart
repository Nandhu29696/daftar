import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/config.dart';

/// What happened after [AuthService.register].
enum RegisterResult {
  /// Signed in straight away (email confirmation is off for the project).
  signedIn,

  /// An email was sent; the account works once the link in it is opened.
  checkEmail,
}

/// A half-finished authenticator set-up: show [qrSvg] (or [secret]) and ask for a code.
class MfaEnrolment {
  const MfaEnrolment({
    required this.factorId,
    required this.qrSvg,
    required this.secret,
    required this.uri,
  });
  final String factorId;

  /// SVG markup of a QR code for [uri].
  final String qrSvg;

  /// The key to type in by hand if the QR code can't be scanned. Never log it.
  final String secret;

  /// otpauth:// link that opens an authenticator app on this phone.
  final String uri;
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

  /// Whether this build can offer "Continue with Google" (D-047).
  bool get googleAvailable;

  /// Signs in with Google; creates the account on first use. Returns quietly if the user
  /// closes the Google sheet. On the web this leaves the page and comes back signed in.
  Future<void> signInWithGoogle();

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

  // --- Two-step sign-in (D-044): an authenticator app (TOTP), no SMS -----------------------

  /// Signed in with a password, but an authenticator app is set up: the six-digit code is
  /// still needed before anything else (the API answers `mfa_required` until then).
  bool get needsMfaCode;

  /// Checks a code from the authenticator app and upgrades the session (aal1 → aal2).
  Future<void> verifyMfaCode(String code);

  /// Whether this account has a working authenticator app.
  Future<bool> hasAuthenticator();

  /// Starts setting up an authenticator app. Any earlier unfinished set-up is discarded.
  Future<MfaEnrolment> startMfaEnrolment();

  /// Finishes the set-up with the first code the app shows.
  Future<void> finishMfaEnrolment(String factorId, String code);

  /// Abandons a set-up that was started but not finished.
  Future<void> cancelMfaEnrolment(String factorId);

  /// Turns two-step sign-in off.
  Future<void> removeAuthenticator();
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
  Future<void> signOut() async {
    await _auth.signOut();
    if (_googleReady) await GoogleSignIn.instance.signOut();
  }

  bool _googleReady = false;

  /// Google takes the hashed nonce once, at initialize; Supabase gets the raw one each time.
  String? _googleNonce;

  @override
  bool get googleAvailable => AppConfig.googleWebClientId.isNotEmpty;

  @override
  Future<void> signInWithGoogle() async {
    if (!googleAvailable) {
      throw const SignInException('Google sign-in is not set up.');
    }
    try {
      if (kIsWeb) {
        // The web build goes through Google's page and returns to this site.
        await _auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: redirectUrl,
        );
        return;
      }
      // Phone: Google's own account sheet, then the ID token goes to Supabase. The nonce ties
      // the token to this sign-in so a stolen token can't be replayed.
      final google = GoogleSignIn.instance;
      if (!_googleReady) {
        final rawNonce = _googleNonce = _randomNonce();
        await google.initialize(
          serverClientId: AppConfig.googleWebClientId,
          clientId: AppConfig.googleIosClientId.isEmpty
              ? null
              : AppConfig.googleIosClientId,
          nonce: sha256.convert(utf8.encode(rawNonce)).toString(),
        );
        _googleReady = true;
      }
      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const SignInException(
          "Google didn't confirm who you are. Try again.",
        );
      }
      await _auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        nonce: _googleNonce,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      throw SignInException(_googleMessage(e));
    } on AuthException catch (e) {
      throw SignInException(_googleAuthMessage(e));
    }
  }

  /// Says which side is not set up, so a tester can fix the right thing (D-047).
  static String _googleMessage(GoogleSignInException e) => switch (e.code) {
    GoogleSignInExceptionCode.clientConfigurationError ||
    GoogleSignInExceptionCode.providerConfigurationError =>
      "Google sign-in isn't set up for this version of the app yet "
          '(Android client and SHA-1 in Google Cloud). Use your email for now.',
    GoogleSignInExceptionCode.interrupted =>
      'Google sign-in was interrupted. Try again.',
    _ => 'Google sign-in did not work. Try again or use your email.',
  };

  static String _googleAuthMessage(AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('provider is not enabled') ||
        m.contains('unsupported provider')) {
      return "Google sign-in isn't switched on for Daftar yet. Use your email for now.";
    }
    if (m.contains('audience') || m.contains('nonce')) {
      return "Google sign-in isn't set up correctly yet (client ID). Use your email for now.";
    }
    return _messageFor(e);
  }

  static String _randomNonce() {
    final r = Random.secure();
    return base64UrlEncode(List<int>.generate(32, (_) => r.nextInt(256)));
  }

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

  @override
  bool get needsMfaCode {
    if (!isSignedIn) return false;
    final aal = _auth.mfa.getAuthenticatorAssuranceLevel();
    return aal.currentLevel == AuthenticatorAssuranceLevels.aal1 &&
        aal.nextLevel == AuthenticatorAssuranceLevels.aal2;
  }

  @override
  Future<void> verifyMfaCode(String code) async {
    final factors = _auth.currentUser?.factors ?? const <Factor>[];
    final factor = factors
        .where(
          (f) =>
              f.factorType == FactorType.totp &&
              f.status == FactorStatus.verified,
        )
        .firstOrNull;
    if (factor == null) {
      throw const SignInException('No authenticator app is set up.');
    }
    await _verify(factor.id, code);
  }

  @override
  Future<bool> hasAuthenticator() async =>
      (await _auth.mfa.listFactors()).totp.isNotEmpty;

  @override
  Future<MfaEnrolment> startMfaEnrolment() async {
    try {
      final all = (await _auth.mfa.listFactors()).all;
      for (final f in all.where((f) => f.status != FactorStatus.verified)) {
        await _auth.mfa.unenroll(f.id);
      }
      final res = await _auth.mfa.enroll(
        factorType: FactorType.totp,
        issuer: 'Daftar',
        friendlyName: 'Authenticator app',
      );
      final totp = res.totp!;
      return MfaEnrolment(
        factorId: res.id,
        qrSvg: totp.qrCode,
        secret: totp.secret,
        uri: totp.uri,
      );
    } on AuthException catch (e) {
      throw SignInException(_messageFor(e));
    }
  }

  @override
  Future<void> finishMfaEnrolment(String factorId, String code) =>
      _verify(factorId, code);

  @override
  Future<void> cancelMfaEnrolment(String factorId) async {
    try {
      await _auth.mfa.unenroll(factorId);
    } on AuthException {
      // Nothing to undo if it is already gone.
    }
  }

  @override
  Future<void> removeAuthenticator() async {
    try {
      for (final f in (await _auth.mfa.listFactors()).all) {
        await _auth.mfa.unenroll(f.id);
      }
      // The session still says aal2; refresh so it matches the account again.
      await _auth.refreshSession();
      notifyListeners();
    } on AuthException catch (e) {
      throw SignInException(_messageFor(e));
    }
  }

  Future<void> _verify(String factorId, String code) async {
    try {
      await _auth.mfa.challengeAndVerify(factorId: factorId, code: code.trim());
      notifyListeners();
    } on AuthException catch (e) {
      throw SignInException(
        e.code == 'mfa_verification_failed' || e.statusCode == '422'
            ? "That code didn't work. Check the time on your phone and try the newest code."
            : _messageFor(e),
      );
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
  bool get googleAvailable => false;

  @override
  Future<void> signInWithGoogle() async => throw _notSetUp;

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

  @override
  bool get needsMfaCode => false;

  @override
  Future<void> verifyMfaCode(String code) async => throw _notSetUp;

  @override
  Future<bool> hasAuthenticator() async => false;

  @override
  Future<MfaEnrolment> startMfaEnrolment() async => throw _notSetUp;

  @override
  Future<void> finishMfaEnrolment(String factorId, String code) async =>
      throw _notSetUp;

  @override
  Future<void> cancelMfaEnrolment(String factorId) async {}

  @override
  Future<void> removeAuthenticator() async => throw _notSetUp;
}
