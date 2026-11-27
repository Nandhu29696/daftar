import 'package:daftar/app/router.dart';
import 'package:daftar/widgets/legal_links.dart';
import 'package:daftar/features/privacy/privacy_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

Finder field(String label) => find.widgetWithText(TextField, label);

void main() {
  group('redirects', () {
    test('signed out: only the public screens', () {
      final auth = FakeAuth(signedIn: false);
      expect(authRedirect(auth, '/login'), isNull);
      expect(authRedirect(auth, '/register'), isNull);
      expect(authRedirect(auth, '/forgot-password'), isNull);
      expect(authRedirect(auth, '/'), '/login');
      expect(authRedirect(auth, '/reset-password'), '/login');
      expect(authRedirect(auth, '/account/password'), '/login');
    });

    test('signed in: public screens go Home', () {
      final auth = FakeAuth();
      expect(authRedirect(auth, '/login'), '/');
      expect(authRedirect(auth, '/register'), '/');
      expect(authRedirect(auth, '/reset-password'), '/');
      expect(authRedirect(auth, '/documents'), isNull);
      expect(authRedirect(auth, '/account/password'), isNull);
    });

    test('after a reset link: held on the new-password screen', () {
      final auth = FakeAuth(signedIn: false)..openResetLink();
      expect(authRedirect(auth, '/'), '/reset-password');
      expect(authRedirect(auth, '/privacy'), '/reset-password');
      expect(authRedirect(auth, '/reset-password'), isNull);
    });
  });

  testWidgets('register checks the form, then asks to confirm by email', (
    tester,
  ) async {
    final auth = FakeAuth(signedIn: false);
    await pumpApp(tester, auth: auth);
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();

    await tester.enterText(field('Your name'), 'Aisha Rahman');
    await tester.enterText(field('Email'), 'aisha@example.test');
    await tester.enterText(field('Password'), 'short');
    await tester.enterText(field('Type the password again'), 'short');
    await tester.tap(find.byKey(const Key('register')));
    await tester.pumpAndSettle();
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    expect(auth.registered, isEmpty);

    await tester.enterText(field('Password'), 'long enough 1');
    await tester.enterText(field('Type the password again'), 'long enough 2');
    await tester.tap(find.byKey(const Key('register')));
    await tester.pumpAndSettle();
    expect(find.text('The two passwords are not the same.'), findsOneWidget);

    await tester.enterText(field('Type the password again'), 'long enough 1');
    await tester.tap(find.byKey(const Key('register')));
    await tester.pumpAndSettle();
    expect(auth.registered.single.name, 'Aisha Rahman');
    expect(find.text('Check your email'), findsOneWidget);
    expect(auth.isSignedIn, isFalse);
  });

  testWidgets('register goes straight Home when no confirmation is needed', (
    tester,
  ) async {
    final auth = FakeAuth(signedIn: false, confirmEmail: false);
    await pumpApp(tester, auth: auth);
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Your name'), 'Aisha');
    await tester.enterText(field('Email'), 'aisha@example.test');
    await tester.enterText(field('Password'), 'long enough 1');
    await tester.enterText(field('Type the password again'), 'long enough 1');
    await tester.tap(find.byKey(const Key('register')));
    await tester.pumpAndSettle();
    expect(find.text('Good morning, Aisha'), findsOneWidget);
  });

  testWidgets('forgot password: link sent, opening it asks for a new one', (
    tester,
  ) async {
    final auth = FakeAuth(signedIn: false);
    await pumpApp(tester, auth: auth);
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Email'), 'aisha@example.test');
    await tester.tap(find.byKey(const Key('send-reset')));
    await tester.pumpAndSettle();
    expect(auth.resetEmailsSentTo, ['aisha@example.test']);
    expect(find.text('Check your email'), findsOneWidget);

    auth.openResetLink();
    await tester.pumpAndSettle();
    expect(find.text('Choose a new password'), findsOneWidget);

    await tester.enterText(field('New password'), 'a new password');
    await tester.enterText(field('Type it again'), 'a new password');
    await tester.tap(find.byKey(const Key('save-new-password')));
    await tester.pumpAndSettle();
    expect(auth.password, 'a new password');
    expect(find.text('Good morning, Aisha'), findsOneWidget);
  });

  testWidgets('change password from Privacy checks the current one', (
    tester,
  ) async {
    final auth = FakeAuth();
    await pumpApp(tester, auth: auth);
    await tester.tap(find.text('Privacy'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Change password'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(PrivacyScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text('Change password'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();

    await tester.enterText(field('Current password'), 'wrong');
    await tester.enterText(field('New password'), 'a new password');
    await tester.enterText(field('Type it again'), 'a new password');
    await tester.tap(find.byKey(const Key('change-password')));
    await tester.pumpAndSettle();
    expect(find.text('Your current password is not right.'), findsOneWidget);

    await tester.enterText(field('Current password'), 'right');
    await tester.tap(find.byKey(const Key('change-password')));
    await tester.pumpAndSettle();
    expect(auth.password, 'a new password');
    expect(find.text('Password changed.'), findsOneWidget);
    expect(find.text('Privacy and data'), findsOneWidget);
  });

  testWidgets('register says what creating an account agrees to', (
    tester,
  ) async {
    await pumpApp(tester, auth: FakeAuth(signedIn: false));
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('you agree to the Terms of use'),
      findsOneWidget,
    );
  });

  test('legal pages hang off the web address', () {
    // Tests run without WEB_BASE_URL, so the phone app hides the links.
    expect(legalUrl('privacy.html'), isNull);
  });

  testWidgets('no Google button unless the build has a client ID', (
    tester,
  ) async {
    await pumpApp(tester, auth: FakeAuth(signedIn: false));
    expect(find.byKey(const Key('google')), findsNothing);
  });

  testWidgets('Continue with Google signs in and goes Home', (tester) async {
    final auth = FakeAuth(signedIn: false)..googleAvailable = true;
    await pumpApp(tester, auth: auth);
    await tester.tap(find.byKey(const Key('google')));
    await tester.pumpAndSettle();
    expect(auth.googleSignIns, 1);
    expect(find.text('Good morning, Aisha'), findsOneWidget);
  });
}
