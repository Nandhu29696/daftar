import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Sign-in, behind an interface so screens and tests don't depend on Supabase directly.
/// It is a [Listenable] so the router can redirect when the user signs in or out.
abstract class AuthService implements Listenable {
  bool get isSignedIn;
  String? get accessToken;
  Future<void> signIn(String email, String password);
  Future<void> signOut();
}

class SupabaseAuthService extends ChangeNotifier implements AuthService {
  SupabaseAuthService(this._auth) {
    _auth.onAuthStateChange.listen((_) => notifyListeners());
  }

  final GoTrueClient _auth;

  @override
  bool get isSignedIn => _auth.currentSession != null;

  @override
  String? get accessToken => _auth.currentSession?.accessToken;

  @override
  Future<void> signIn(String email, String password) async {
    try {
      await _auth.signInWithPassword(email: email, password: password);
    } on AuthException catch (e) {
      throw SignInException(
        e.statusCode == '400'
            ? 'That email and password don\'t match.'
            : e.message,
      );
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}

class SignInException implements Exception {
  const SignInException(this.message);
  final String message;
}

/// Used when SUPABASE_URL / SUPABASE_ANON_KEY were not given at build time.
class UnconfiguredAuthService extends ChangeNotifier implements AuthService {
  @override
  bool get isSignedIn => false;

  @override
  String? get accessToken => null;

  @override
  Future<void> signIn(String email, String password) async =>
      throw const SignInException(
        'Sign-in is not set up in this build. Run with --dart-define=SUPABASE_URL=… '
        'and --dart-define=SUPABASE_ANON_KEY=….',
      );

  @override
  Future<void> signOut() async {}
}
